# Viril AI Worker

Cloudflare Worker backend for the Viril AI chat.

## Current model

The Worker is configured for `@cf/google/gemma-4-26b-a4b-it` (Gemma 4, 26B total / 4B active parameters).

The older `@cf/google/gemma-2b-it-lora` model was retired by Cloudflare on 20 November 2026, so this project does not use that obsolete model ID.

## Deploy

1. In Cloudflare, create a Worker named `viril-ai`.
2. Connect this folder as the Worker source (or deploy it with Wrangler from this directory).
3. Ensure the Workers AI binding is enabled with the binding name `AI`.
4. In **Settings → Variables and Secrets**, add these Worker bindings:
   - `SUPABASE_URL` (text): your Supabase project URL, e.g. `https://your-project.supabase.co`.
   - `SUPABASE_ANON_KEY` (secret): the project's **publishable key** (`sb_publishable_...`) or legacy anon key. Use the same project as the Flutter app. Do not use a service-role/secret key.
5. Deploy or redeploy the Worker after saving the bindings.
6. Set the Flutter build define `VIRIL_AI_API_URL` to the deployed Worker origin, for example:
   `--dart-define=VIRIL_AI_API_URL=https://viril-ai.<your-subdomain>.workers.dev`

## API

- `GET /` — health check.
- `POST /api/chat` — accepts `{ "messages": [{ "role": "user", "content": "..." }] }` and returns `{ "response": "..." }`.

## Voice

The current Worker provides text chat only. Speech-to-text and text-to-speech need separate model/service integration and should be added after the text endpoint is deployed and tested. The Flutter UI currently labels the voice feature as not yet connected.


## AI usage protection

The chat endpoint validates the Supabase access token before running the model. The authenticated Supabase Auth UUID is used as the user scope; the client cannot choose or spoof it.

Current server-side guardrails:
- Each authenticated Supabase user can send 3 chat requests per UTC day. The limit is enforced on the Worker using the authenticated user UUID and D1, so it applies across devices and cannot be bypassed by clearing app storage.
- Every model request has a hard output cap of 80 tokens, including plan requests.
- Responses are instructed to be short and plain text. The Worker removes Markdown emphasis and heading markers (`*` and `#`) before returning the answer.
- The Flutter app mirrors the daily count for immediate feedback; the Worker remains the authoritative limit.

Before deploying the updated Worker, apply the new D1 migration:

```bash
wrangler d1 migrations apply viril-progress --remote
wrangler deploy
```

The migration creates `ai_usage_counters`. Do not deploy the updated Worker before applying it, or chat requests will fail because the counter table will be missing.
