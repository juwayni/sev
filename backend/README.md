# Sevgilim API — Cloudflare Workers backend

A complete backend for the Sevgilim app, built to run entirely on
Cloudflare's **free tier**:

- **Hono** — the web framework, running on Cloudflare Workers
- **D1** — SQLite database (users, conversations, messages, likes, stories...)
- **R2** — object storage for avatars/chat media/stories, with **zero egress
  fees** (this is what makes serving images/video free even as you grow)
- **Durable Objects** (SQLite-backed, free-tier eligible since 2025) — one
  global `ChatHub` instance handling realtime chat + presence over plain
  WebSockets

No credit card charge as long as you stay under the free-tier limits (see
"Free tier limits" below) — Cloudflare's free plan doesn't require a card
at all for Workers/D1/R2/DO.

## 1. Prerequisites

```bash
npm install -g wrangler
wrangler login
```

## 2. Create your resources

```bash
cd backend
npm install

# Database
wrangler d1 create sevgilim-db
# ^ copy the returned database_id into wrangler.toml's [[d1_databases]] block

# Media bucket
wrangler r2 bucket create sevgilim-media
```

## 3. Configure secrets

```bash
# Any random 32+ character string — used to sign session JWTs
wrangler secret put JWT_SECRET

# Your Google OAuth "Web application" client ID (Google Cloud Console >
# APIs & Services > Credentials). This is the audience the backend checks
# Google ID tokens against — it must be the SAME id you put in
# lib/main.dart's GoogleSignIn.instance.initialize(serverClientId: ...)
wrangler secret put GOOGLE_WEB_CLIENT_ID
```

### Push notifications (optional but recommended)

The backend sends real FCM pushes for chat messages when the recipient
isn't actively connected (they get it live via the socket instead if they
are). To enable:

1. Firebase Console > Project Settings > Service Accounts > **Generate new
   private key** — downloads a JSON file.
2. From that JSON, set three secrets:

```bash
wrangler secret put FCM_PROJECT_ID
# paste the "project_id" field

wrangler secret put FCM_CLIENT_EMAIL
# paste the "client_email" field

wrangler secret put FCM_PRIVATE_KEY
# paste the "private_key" field, including the -----BEGIN/END----- lines
```

If these aren't set, push sending is silently skipped — everything else
(in-app realtime delivery) still works fine without it.

## 4. Run migrations

```bash
npm run db:migrate:local   # for `wrangler dev` testing
npm run db:migrate:remote  # for production
```

## 5. Deploy

```bash
npm run deploy
```

This prints your Worker URL, e.g. `https://sevgilim-api.yourname.workers.dev`.

Now update the Flutter app:
- `lib/services/dio_service.dart` → set `apiBaseUrl` to that URL (with a
  trailing slash)
- `lib/services/socket_service.dart` → set the WebSocket URL's host to the
  same Worker (see that file's top constant)
- `lib/main.dart` → set `serverClientId` to your Google OAuth Web client ID

## Local development

```bash
npm run dev
```

Runs against local D1/R2 emulation. The Flutter app can point at
`http://localhost:8787/` for local testing (use your machine's LAN IP
instead of `localhost` when testing on a physical device/emulator).

## API surface

Every endpoint the Flutter app calls is implemented:

| Method | Path                     | Notes                                   |
|--------|--------------------------|------------------------------------------|
| POST   | `/user/login`            | email/password or `{google:true,id_token}` |
| POST   | `/user/create`           | registration (multipart)                |
| GET    | `/user/my`                | current profile                        |
| POST   | `/user/update`            | edit profile (multipart or JSON)       |
| POST   | `/user/credit`            | spend credit, returns new balance      |
| POST   | `/user/device`            | register push token                    |
| POST   | `/user/device/logout`     | clear push token                       |
| GET    | `/app`                    | credit-cost config                     |
| GET    | `/interests`, `/desireds` | static lookup lists                    |
| GET    | `/randoms`, `/nearbys`    | discovery feed                         |
| POST   | `/like/:id`, `/unlike/:id`, `/pass/:id` | matching       |
| GET    | `/likeme`                 | who liked me                           |
| POST   | `/visit/:id`              | record profile visit                   |
| GET    | `/visitors`               | who visited me                         |
| POST   | `/report/profile/:id`, `/report/user/banned` | moderation |
| GET    | `/conversations`          | chat list                              |
| GET/POST | `/conversations/:id`    | history / send (text, image, video, voice, gift) |
| GET    | `/storylists`             | active stories                         |
| POST   | `/story`                  | upload a story                         |
| POST   | `/story/watch/:id`        | mark viewed                            |
| GET    | `/media/*`                | serves R2 objects, edge-cached         |
| WS     | `/ws?token=...`           | realtime chat + presence               |

## Realtime protocol

Cloudflare Workers don't support the actual Socket.IO wire protocol, so
this backend uses **plain WebSockets with a small JSON envelope** instead
(the Flutter app's `socket_service.dart` was rewritten to match — see
`FIXES_APPLIED.md`). One global Durable Object holds every connected
user's socket via the Hibernation API, so idle connections cost close to
nothing.

```
Client -> Server:  {"op":"subscribe","channel":"room.3-7"}
                    {"op":"unsubscribe","channel":"room.3-7"}
Server -> Client:   {"event":"CreateMessageEvent","channel":"room.3-7","data":{...}}
                     {"event":"PresenceEvent","channel":"presence","data":{"user_id":7,"online":true,"last_seen":null}}
```

Every client is auto-subscribed to `presence` and `chats.{myId}` on
connect. `room.{min(a,b)}-{max(a,b)}` is joined while a chat screen is
open (see `SocketProvider.joinRoom`).

## Credit costs & gifts

`src/types.ts` has `COSTS` and `GIFTS` — **the backend is the source of
truth for pricing**, never the client. `GIFTS` must stay in sync with
`lib/utils/gifts.dart` if you add/change gifts. `COSTS` is also exposed via
`GET /app` so the client's `UtilProvider` picks up changes without a
redeploy.

## Free tier limits (as of writing — verify current numbers on Cloudflare's
pricing page before launch)

| Resource | Free tier |
|---|---|
| Workers requests | 100,000 / day |
| D1 reads | 5,000,000 / day |
| D1 writes | 100,000 / day |
| D1 storage | 5 GB |
| R2 storage | 10 GB |
| R2 Class A ops (writes) | 1,000,000 / month |
| R2 Class B ops (reads) | 10,000,000 / month |
| R2 egress | **always free**, no limit |
| Durable Objects | included on free plan (SQLite-backed) |

For a small-to-medium user base this comfortably costs $0/month. Watch D1
writes first if you scale — that's the tightest free-tier limit here (each
message send is 1-2 writes).

## Known simplifications (documented, not hidden)

- **Age filtering** in `/randoms` is exact to the day (SQLite's `date()`
  modifier correctly handles leap years/month lengths) — the only precision
  that's meaningful anyway, since `birth_date` has no time component.
- **`/nearbys`** now computes true great-circle (haversine) distance in
  `src/geo.ts`, after a cheap SQL bounding-box pre-filter (SQLite has no
  built-in trig functions, so exact distance can't be computed in SQL
  directly). Accurate at any scale, including cross-timezone/long-distance
  comparisons. Search radius is 100km by default — adjust `RADIUS_KM` in
  `src/routes/users.ts` if you want a wider/narrower default.
- **Push notifications**: implemented via FCM's v1 HTTP API (`src/fcm.ts`),
  triggered from `POST /conversations/:id` whenever the recipient isn't
  currently connected via WebSocket. See "Push notifications" above to
  enable.
- **Registration's `googleid` field**: `RegisterProvider.setGoogleId()` in
  the Flutter app is currently dead code (never called from any screen), so
  `/user/create` doesn't do Google-token verification — only `/user/login`
  does. If you wire up "continue with Google" on the registration/welcome
  screen, route it through `googleLogin()`'s verified-id_token pattern
  instead of a raw client-supplied id.
