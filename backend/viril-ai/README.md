# Viril AI Worker

Cloudflare Worker backend for the Viril AI chat.

## Current model

The Worker is configured for `@cf/google/gemma-4-26b-a4b-it` (Gemma 4, 26B total / 4B active parameters).

The older `@cf/google/gemma-2b-it-lora` model was retired by Cloudflare on 20 November 2026, so this project does not use that obsolete model ID.

## Deploy

1. In Cloudflare, create a Worker named `viril-ai`.
2. Connect this folder as the Worker source (or deploy it with Wrangler from this directory).
3. Ensure the Workers AI binding is enabled with the binding name `AI`.
4. Deploy the Worker.
5. Set the Flutter build define `VIRIL_AI_API_URL` to the deployed Worker origin, for example:
   `--dart-define=VIRIL_AI_API_URL=https://viril-ai.<your-subdomain>.workers.dev`

## API

- `GET /` — health check.
- `POST /api/chat` — accepts `{ "messages": [{ "role": "user", "content": "..." }] }` and returns `{ "response": "..." }`.

## Voice

The current Worker provides text chat only. Speech-to-text and text-to-speech need separate model/service integration and should be added after the text endpoint is deployed and tested. The Flutter UI currently labels the voice feature as not yet connected.


## AI usage protection

The chat endpoint validates the Supabase access token before running the model. The authenticated Supabase Auth UUID is used as the user scope; the client cannot choose or spoof it.

Current server-side guardrails:
- 20 AI requests per user per UTC day.
- 4 requests per user per minute.
- 300 AI requests total for the whole Viril account per UTC day.
- 30 requests total per minute across Viril.
- At most 6 recent chat messages are sent to the model.
- At most 3,000 characters per message and 9,000 characters across the recent context.
- Model output is capped at 180 tokens.
- The system prompt asks for 2–4 short sentences (about 70 words maximum) and concise 3–4 item plans; server-side response cleanup removes common Markdown decoration. The per-minute guard checks the current and preceding UTC minute buckets to prevent boundary bursts.

These are request-count safety limits, not an exact Neurons meter. Workers AI billing remains authoritative for actual Neurons consumption. The global request cap is deliberately conservative and can be adjusted after observing production usage.

Before deploying the updated Worker, apply the new D1 migration:

```bash
wrangler d1 migrations apply viril-progress --remote
wrangler deploy
```

The migration creates `ai_usage_counters`. Do not deploy the updated Worker before applying it, or chat requests will fail because the counter table will be missing.
