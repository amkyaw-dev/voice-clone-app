# dlp worker — Telegram download bot + app bridge

Deployed at https://dlp.burme.workers.dev from `worker.js` (no build step).

| Route | Auth | Purpose |
|---|---|---|
| `GET /health` | none | `{ok, service, version}` |
| `POST /telegram/webhook` | `X-Telegram-Bot-Api-Secret-Token` | Bot webhook: link in → video back in chat |
| `GET /api/auth/verify?post=&key=` | `key` | Auth page check: Post ID from the link, post author must be `@amkyaw.dev` |
| `GET /api/resolve?url=&key=` | `key` | Link → title/author/media list |
| `GET /api/download?url=&key=` | `key` | Resolve + fetch + stream the video (single request) |
| `GET /api/media?u=&key=` | `key` | Proxy any allowed media URL (Range aware) |
| `GET /api/inbox?key=` | `key` | Jobs the bot resolved, newest first |
| `POST /api/inbox/ack?key=` | `key` | `{ "ids": [...] }` — drop pulled jobs |

Bindings: `API_KEY`, `TG_TOKEN`, `TG_SECRET`, `AUTH_POST_IDS` (comma-separated
allowlist of Post IDs accepted by the Auth page; empty = any post by
`@amkyaw.dev`).

How it works:

1. A Telegram message with a TikTok link hits `/telegram/webhook`.
2. The worker scrapes `tiktok.com/.../video/<id>` (fallback: `tikwm` API) for the
   caption/author, then uses tikwm's per-id media URL
   (`https://www.tikwm.com/video/media/hdplay/<id>.mp4`) because TikTok's own
   CDN links are bound to the fetching IP.
3. The video bytes are uploaded to the chat (`sendVideo`, fallback
   `sendDocument`, then a link) and the job is stored in the inbox.
4. ANT Studio App's Downloader → Telegram Bot reads `/api/inbox` and pulls new
   jobs through `/api/download`, then acks them.

YouTube links resolve through the InnerTube player endpoint with the
ANDROID_VR client (the old ANDROID client + API key is rejected with HTTP 400).
Progressive mp4 URLs from that client are fetchable from the worker's own IP,
so `/api/download` streams them like TikTok media; the bot also sends them to
the chat when they fit in the upload limit.

## Deploy

```bash
CF_TOKEN=... ACCOUNT_ID=... API_KEY=... TG_TOKEN=... TG_SECRET=... ./deploy.sh
```

Then point the bot at the worker (once):

```bash
curl "https://api.telegram.org/bot$TG_TOKEN/setWebhook?url=https://dlp.burme.workers.dev/telegram/webhook&secret_token=$TG_SECRET"
```
