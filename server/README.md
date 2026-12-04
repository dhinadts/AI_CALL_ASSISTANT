# DHINADTS Chat API

NestJS backend for the Flutter AI chat feature. Provider credentials are read from this server process and are never sent to or embedded in the mobile app.

## Configure

Copy `.env.example` to `.env`, then replace `AI_API_KEY` with a key from your provider account. For OpenRouter, sign in and create a key at <https://openrouter.ai/settings/keys>. The sample is configured for OpenRouter's OpenAI-compatible API and its `openrouter/free` model router. Free model availability, limits, and quality can change; check the provider's current terms and model list. Keep `.env` on the server only. Never put provider credentials in Flutter `--dart-define` values, source control, screenshots, or client builds.

To use another OpenAI-compatible provider, set `AI_BASE_URL`, `AI_API_KEY`, and `AI_MODEL` to that provider's documented values. For example, OpenRouter uses `https://openrouter.ai/api/v1`; Groq documents `https://api.groq.com/openai/v1`. These are configuration examples, not keys issued by this project. `CHAT_ALLOWED_ORIGINS` is a comma-separated CORS allowlist for browser clients; native Android and iOS clients do not use browser CORS. `PORT` defaults to `3000`.

The API accepts at most 20 conversation turns with content up to 4,000 characters per turn, permits `auto`, `en`, and `ta` language modes, applies a 12-request-per-minute throttle per client IP, and times out upstream requests. `POST /api/reminders/extract` accepts user-provided text and returns up to 10 proposed reminders with optional timezone-aware due dates. It does not persist the source text or proposals; Flutter requires user review and confirmation before saving them locally.

## Run and test

```sh
npm install
npm run start:dev
npm test -- --runInBand
npm run test:e2e -- --runInBand
npm run build
```

`GET /api/health` is the health endpoint. `POST /api/chat` accepts `{ "language": "auto", "messages": [{ "role": "user", "content": "Hello" }] }` and returns `{ "reply": "..." }`. The extraction endpoint accepts `{ "text": "Call Arun tomorrow", "language": "auto", "timeZone": "Asia/Kolkata" }` and returns `{ "proposals": [{ "title": "Call Arun", "dueAt": null }] }`.

For Android Emulator, Flutter defaults to `http://10.0.2.2:3000/api/`. Override it with `--dart-define=CHAT_API_BASE_URL=https://your-api.example/api/` for deployed endpoints. For a physical Android device, use a reachable LAN address for development; Flutter debug builds allow cleartext HTTP, release builds do not. iOS deployments should use HTTPS.

This development API has throttling but no authentication. Do not expose it directly to the public internet; use an authenticated gateway, HTTPS, and provider cost controls before production deployment.
