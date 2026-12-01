interface Env {
  AI: Ai;
  DB: D1Database;
  SUPABASE_URL: string;
  SUPABASE_ANON_KEY: string;
}

interface ChatMessage {
  role: "system" | "user" | "assistant";
  content: string;
}

interface ModelResult {
  response?: unknown;
  choices?: Array<{
    message?: {
      content?: unknown;
    };
  }>;
  [key: string]: unknown;
}

interface SupabaseAuthUser {
  id?: string;
}

const MODEL = "@cf/google/gemma-4-26b-a4b-it";
const MAX_MESSAGES = 20;
const MAX_MESSAGE_LENGTH = 3000;
const MAX_TOTAL_INPUT_CHARS = 9000;
const MAX_OUTPUT_TOKENS = 120;
const USER_DAILY_REQUEST_LIMIT = 20;
const GLOBAL_DAILY_REQUEST_LIMIT = 300;
const USER_MINUTE_REQUEST_LIMIT = 4;
const GLOBAL_MINUTE_REQUEST_LIMIT = 30;
const MAX_PROGRESS_BYTES = 900_000;

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET, POST, PUT, OPTIONS",
  "Access-Control-Allow-Headers": "Content-Type, Authorization",
  "Content-Type": "application/json; charset=utf-8",
};

function json(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: corsHeaders,
  });
}

function isChatMessage(value: unknown): value is ChatMessage {
  if (!value || typeof value !== "object") return false;
  const item = value as Record<string, unknown>;
  return (
    ["user", "assistant"].includes(String(item.role)) &&
    typeof item.content === "string" &&
    item.content.length > 0 &&
    item.content.length <= MAX_MESSAGE_LENGTH
  );
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return value !== null && typeof value === "object" && !Array.isArray(value);
}

async function authenticate(request: Request, env: Env): Promise<string | null> {
  const authorization = request.headers.get("Authorization") ?? "";
  const match = authorization.match(/^Bearer\s+(.+)$/i);
  if (!match || !env.SUPABASE_URL || !env.SUPABASE_ANON_KEY) return null;

  const response = await fetch(new URL("/auth/v1/user", env.SUPABASE_URL), {
    method: "GET",
    headers: {
      apikey: env.SUPABASE_ANON_KEY,
      Authorization: `Bearer ${match[1]}`,
    },
  });
  if (!response.ok) return null;

  const user = await response.json() as SupabaseAuthUser;
  return typeof user.id === "string" && user.id.length > 0 ? user.id : null;
}


async function reserveAiUsage(env: Env, userId: string): Promise<"ok" | "user_daily" | "global_daily" | "user_minute" | "global_minute"> {
  const now = new Date();
  const dayKey = now.toISOString().slice(0, 10);
  const minuteKey = now.toISOString().slice(0, 16);
  const previousMinuteKey = new Date(Date.now() - 60_000).toISOString().slice(0, 16);
  const counters = [
    { key: `user:${userId}`, period: dayKey, previousPeriod: undefined, limit: USER_DAILY_REQUEST_LIMIT, kind: "user_daily" as const },
    { key: "global", period: dayKey, previousPeriod: undefined, limit: GLOBAL_DAILY_REQUEST_LIMIT, kind: "global_daily" as const },
    { key: `user:${userId}`, period: minuteKey, previousPeriod: previousMinuteKey, limit: USER_MINUTE_REQUEST_LIMIT, kind: "user_minute" as const },
    { key: "global", period: minuteKey, previousPeriod: previousMinuteKey, limit: GLOBAL_MINUTE_REQUEST_LIMIT, kind: "global_minute" as const },
  ];
  const results = await env.DB.batch(counters.map((counter) => {
    if (counter.previousPeriod) {
      // Count this and the previous UTC minute bucket to prevent bursts
      // across a minute boundary from bypassing the per-minute limit.
      return env.DB.prepare(
        "INSERT INTO ai_usage_counters (scope_key, period_key, request_count) " +
        "SELECT ?1, ?2, 1 WHERE COALESCE((SELECT SUM(request_count) FROM ai_usage_counters " +
        "WHERE scope_key = ?1 AND period_key IN (?2, ?4)), 0) < ?3 " +
        "ON CONFLICT(scope_key, period_key) DO UPDATE SET request_count = request_count + 1 " +
        "WHERE COALESCE((SELECT SUM(request_count) FROM ai_usage_counters " +
        "WHERE scope_key = ?1 AND period_key IN (?2, ?4)), 0) < ?3",
      ).bind(counter.key, counter.period, counter.limit, counter.previousPeriod);
    }
    return env.DB.prepare(
      "INSERT INTO ai_usage_counters (scope_key, period_key, request_count) VALUES (?1, ?2, 1) " +
      "ON CONFLICT(scope_key, period_key) DO UPDATE SET request_count = request_count + 1 " +
      "WHERE request_count < ?3",
    ).bind(counter.key, counter.period, counter.limit);
  }));
  const failed = counters.findIndex((_, index) => results[index]?.meta?.changes !== 1);
  if (failed === -1) return "ok";

  // Undo the reservations made by this request. Each decrement corresponds to
  // one increment in the preceding atomic batch.
  const rollback = counters
    .filter((_, index) => results[index]?.meta?.changes === 1)
    .map((counter) => env.DB.prepare(
      "UPDATE ai_usage_counters SET request_count = MAX(0, request_count - 1) WHERE scope_key = ?1 AND period_key = ?2",
    ).bind(counter.key, counter.period));
  if (rollback.length) await env.DB.batch(rollback);
  return counters[failed].kind;
}

function cleanAssistantText(value: string): string {
  return value
    .replace(/```[a-zA-Z0-9_-]*\s*/g, "")
    .replace(/\*\*(.*?)\*\*/gs, "$1")
    .replace(/__(.*?)__/gs, "$1")
    .replace(/`([^`]+)`/g, "$1")
    .replace(/^\s{0,3}#{1,6}\s*/gm, "")
    .replace(/^\s*>\s?/gm, "")
    .replace(/^\s*[-*_]{3,}\s*$/gm, "")
    .replace(/^\s*[-*+]\s+/gm, "• ")
    .replace(/\[([^\]]+)\]\([^)]+\)/g, "$1")
    .replace(/^\s*\$1\s*$/gm, "")
    .replace(/\$1/g, "")
    .replace(/^\s*\$\s*$/gm, "")
    .replace(/[ \t]+$/gm, "")
    .replace(/\n{3,}/g, "\n\n")
    .trim();
}

async function handleProgress(request: Request, env: Env): Promise<Response> {
  let userId: string | null;
  try {
    userId = await authenticate(request, env);
  } catch (error) {
    console.error("Supabase token validation failed", error);
    return json({ error: "Authentication service is temporarily unavailable" }, 503);
  }
  if (!userId) return json({ error: "Authentication required" }, 401);

  if (request.method === "GET") {
    const row = await env.DB.prepare(
      "SELECT snapshot_json, revision, updated_at FROM progress_snapshots WHERE user_id = ?1",
    ).bind(userId).first<{
      snapshot_json: string;
      revision: number;
      updated_at: string;
    }>();

    if (!row) return json({ exists: false, revision: 0, snapshot: null });
    try {
      return json({
        exists: true,
        revision: row.revision,
        updatedAt: row.updated_at,
        snapshot: JSON.parse(row.snapshot_json),
      });
    } catch (error) {
      console.error("Stored progress snapshot is invalid JSON", error);
      return json({ error: "Stored progress data could not be read" }, 500);
    }
  }

  if (request.method !== "PUT") {
    return json({ error: "Method not allowed" }, 405);
  }

  const contentLength = Number(request.headers.get("Content-Length") ?? "0");
  if (contentLength > MAX_PROGRESS_BYTES) {
    return json({ error: "Progress snapshot is too large" }, 413);
  }

  let body: unknown;
  try {
    const raw = await request.text();
    if (new TextEncoder().encode(raw).byteLength > MAX_PROGRESS_BYTES) {
      return json({ error: "Progress snapshot is too large" }, 413);
    }
    body = JSON.parse(raw);
  } catch {
    return json({ error: "Invalid JSON body" }, 400);
  }

  if (!isRecord(body) || !isRecord(body.snapshot)) {
    return json({ error: "snapshot must be a JSON object" }, 400);
  }

  const snapshotJson = JSON.stringify(body.snapshot);
  if (new TextEncoder().encode(snapshotJson).byteLength > MAX_PROGRESS_BYTES) {
    return json({ error: "Progress snapshot is too large" }, 413);
  }

  const expectedRevision = body.expectedRevision;
  const now = new Date().toISOString();

  if (expectedRevision === null || expectedRevision === undefined) {
    const inserted = await env.DB.prepare(
      "INSERT OR IGNORE INTO progress_snapshots (user_id, snapshot_json, revision, updated_at) VALUES (?1, ?2, 1, ?3)",
    ).bind(userId, snapshotJson, now).run();

    if (inserted.meta.changes !== 1) {
      return json({ error: "A progress snapshot already exists", conflict: true }, 409);
    }
    return json({ saved: true, revision: 1, updatedAt: now }, 201);
  }

  if (!Number.isInteger(expectedRevision) || expectedRevision < 1) {
    return json({ error: "expectedRevision must be a positive integer or null" }, 400);
  }

  const updated = await env.DB.prepare(
    "UPDATE progress_snapshots SET snapshot_json = ?1, revision = revision + 1, updated_at = ?2 WHERE user_id = ?3 AND revision = ?4",
  ).bind(snapshotJson, now, userId, expectedRevision).run();

  if (updated.meta.changes !== 1) {
    return json({ error: "Progress changed on another device; reload before saving", conflict: true }, 409);
  }
  return json({ saved: true, revision: expectedRevision + 1, updatedAt: now });
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers: corsHeaders });
    }

    const url = new URL(request.url);
    if (request.method === "GET" && url.pathname === "/") {
      return json({ service: "Viril AI", status: "ok", version: "ai-guardrails-v2", limits: { userDaily: USER_DAILY_REQUEST_LIMIT, userPerMinute: USER_MINUTE_REQUEST_LIMIT, globalDaily: GLOBAL_DAILY_REQUEST_LIMIT, globalPerMinute: GLOBAL_MINUTE_REQUEST_LIMIT, maxOutputTokens: MAX_OUTPUT_TOKENS } });
    }

    if (url.pathname === "/api/progress") {
      try {
        return await handleProgress(request, env);
      } catch (error) {
        console.error("Viril progress storage failed", error);
        return json({ error: "Progress storage is temporarily unavailable" }, 500);
      }
    }

    if (request.method !== "POST" || url.pathname !== "/api/chat") {
      return json({ error: "Not found" }, 404);
    }

    let userId: string | null;
    try {
      userId = await authenticate(request, env);
    } catch (error) {
      console.error("Supabase token validation failed for AI", error);
      return json({ error: "Сервис авторизации временно недоступен. Попробуй позже." }, 503);
    }
    if (!userId) return json({ error: "Для использования Viril AI войди в свой аккаунт." }, 401);

    let body: { messages?: unknown };
    try {
      body = await request.json() as { messages?: unknown };
    } catch {
      return json({ error: "Invalid JSON body" }, 400);
    }

    if (!Array.isArray(body.messages) || body.messages.length === 0 || body.messages.length > MAX_MESSAGES) {
      return json({ error: `messages must contain between 1 and ${MAX_MESSAGES} items` }, 400);
    }

    if (!body.messages.every(isChatMessage)) {
      return json({ error: "Каждое сообщение должно содержать текст допустимой длины." }, 400);
    }

    const recentMessages = (body.messages as ChatMessage[]).slice(-6);
    const totalInputChars = recentMessages.reduce((sum, item) => sum + item.content.length, 0);
    if (totalInputChars > MAX_TOTAL_INPUT_CHARS) {
      return json({ error: "Сообщение и история слишком длинные. Сократи запрос и попробуй снова." }, 413);
    }

    const usage = await reserveAiUsage(env, userId);
    if (usage !== "ok") {
      const messages: Record<string, string> = {
        user_daily: "Ты достиг дневного лимита AI-запросов. Лимит обновится завтра.",
        global_daily: "Дневная нагрузка Viril AI достигла безопасного предела. Попробуй завтра.",
        user_minute: "Слишком много запросов подряд. Подожди минуту и попробуй снова.",
        global_minute: "Сейчас Viril AI получает много запросов. Подожди немного.",
      };
      return json({ error: messages[usage], limitReached: true, limitType: usage }, 429);
    }

    try {
      const result = await env.AI.run(MODEL, {
        messages: [
          {
            role: "system",
            content:
              "Ты — Viril AI, краткий и точный помощник. Отвечай на языке пользователя. Отвечай только на последний заданный вопрос: не пересказывай профиль пользователя, статистику, XP, уровень, задачи, разделы или возможности приложения, если пользователь прямо об этом не спросил. Не добавляй общий обзор, повторения, приветствия, вступления, заключения и предложения продолжить разговор. Обычно достаточно 1–3 коротких предложений, максимум 45 слов. Если вопрос простой, ответь одной короткой фразой. Не используй Markdown, звёздочки, решётки, декоративные символы или заголовки. Пиши обычным текстом. Подробности давай только по прямой просьбе. Если нужен JSON для плана, верни только корректный JSON без Markdown.",
          },
          ...recentMessages,
        ],
        max_tokens: MAX_OUTPUT_TOKENS,
        chat_template_kwargs: {
          enable_thinking: false,
        },
      });

      const output = result as ModelResult;
      const choiceContent = output.choices?.[0]?.message?.content;
      const responseText =
        typeof output.response === "string"
          ? output.response
          : typeof choiceContent === "string"
            ? choiceContent
            : "";

      if (responseText.trim().length === 0) {
        console.error("Workers AI returned no text", {
          model: MODEL,
          resultKeys: Object.keys(output),
        });
        return json({ error: "The AI model returned no text. Check the Worker logs for the model response format." }, 502);
      }

      return json({ response: cleanAssistantText(responseText) });
    } catch (error) {
      console.error("Viril AI inference failed", error);
      return json({ error: "AI inference is temporarily unavailable" }, 502);
    }
  },
};
