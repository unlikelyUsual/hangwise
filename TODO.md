# TODO

Open work that is not started. Facts below come from the current repo. Check items off as they land.

## 0. Manual testing (resume here)

Tick each item by hand. Nothing here is automated. Run through it on the iPhone 18 Pro simulator with the API on `http://127.0.0.1:3000`.

### Resume: start everything

- [ ] Start Docker Desktop, then `docker compose up -d hangwise-pg`
- [ ] Terminal 1 (API): `npm run db:migrate`, `npm run db:seed` (first time only), `npm run build`, `npm start`
- [ ] Check `http://127.0.0.1:3000/health` returns `status: ok`
- [ ] Terminal 2 (app): `cd apps/mobile && flutter run -d iphone --dart-define=API_BASE_URL=http://127.0.0.1:3000 --dart-define=DEV_AUTH_SECRET=hangwise-dev-secret`
- [ ] Hot-restart (`R`) after pulling router or persona changes. A hot reload is not enough.

### Sign-in and sessions

- [ ] Opening the app shows the sign-in screen, and no companion cards are visible behind it
- [ ] Sign in as Alex Demo. Discover shows companion cards
- [ ] Account, then Sign out, returns to the sign-in screen
- [ ] Sign in as admin. "Act as a user" lists Alex, Priya, and the companions, not admin
- [ ] Act as Priya. A yellow bar reads "Admin acting as Priya Demo (customer)"
- [ ] Tap "Back to admin". The picker returns and the yellow bar goes away
- [ ] Sign out from admin ends the session. Signing in as a regular user shows no "Act as" button
- [ ] API check: `GET /v1/companions` with no headers returns `401 AUTH_REQUIRED`. With the Alex headers it returns `200`

### Discover and profile

- [ ] Pass (X or swipe left) moves to the next card
- [ ] Swipe right, or the calendar button, opens that companion's profile. It does not open the request form
- [ ] The info button opens the profile
- [ ] On the profile, "Request a public date" opens the booking form. Back returns to the profile, and Back again returns to Discover
- [ ] After passing everyone, "You're all caught up" appears, and Refresh brings the cards back

### Bookings (API or app)

- [ ] As Alex, request a time with Maya on one day, with a From and To time inside her hours (default Bangkok 11:00 to 23:00), 1 to 8 hours, in the future, with the policy box ticked
- [ ] Booking form: "Choose a date" opens a calendar where only days with published hours can be tapped. After picking, From and To default to 11:00 and 13:00, and To never offers more than 8 hours
- [ ] Sign in as Maya, Account, "My hours". Change Opens to 12:30, Save. As Alex, the booking form's From now starts at 12:30. "Use the default" restores 11:00 to 23:00
- [ ] Saving hours that leave Maya's accepted booking outside them shows the `HOURS_CONFLICT` message
- [ ] After pulling the 11:00 to 23:00 change, run `npm run db:seed` once so the demo windows and bookings move
- [ ] Sign-in screen has an email field and Continue. Continue says email is not set up yet. The "Developer sign-in" section still works
- [ ] Replaying the same request with the same `Idempotency-Key` returns the stored booking. A different body with that key is rejected
- [ ] Seed booking "overlap request" for Maya is accepted only if no accepted booking overlaps it. Accepting it gives `409`
- [ ] As Maya (companion), accept a requested booking. Status becomes `accepted`
- [ ] As Maya, place a 30-minute hold. Status becomes `hold`, and no charge or payment is authorized
- [ ] As Maya, mark an accepted booking complete
- [ ] As Alex, cancel a requested booking
- [ ] `POST /v1/payments/checkout` returns `501 PAYMENTS_UNAVAILABLE`

### Chat, reviews, safety

- [ ] Alex sees the conversation for a booking. Sending a message shows it in the thread
- [ ] Switch to the other party. The message is there
- [ ] A message over 2000 characters is rejected
- [ ] After a completed booking, a review can be left. A second review for the same booking is rejected
- [ ] Safety: the policy screen loads, and a report can be submitted
- [ ] Block a user, then confirm they can't message each other

### Worker

- [ ] `npm run build && npm run worker` prints one JSON line with `"worker":"expire-holds"` and an `expired` count. It runs once and exits

### Known gotchas

- [ ] `open -a Simulator` fails because Simulator.app is missing from this Xcode install. Use `flutter run -d iphone` instead
- [ ] If port 3000 is busy, find the old process with `lsof -nP -iTCP:3000 -sTCP:LISTEN` and stop it before `npm start`
- [ ] Use Node 24 (`node -v` should show `v24.x`). API tests fail to load on Node 22

### Last known state

- Flutter: `flutter analyze` clean, 18 tests pass
- API: 42 tests pass on Node 24, lint clean
- Not deployed. Local demo only

## 1. Server setup and domain

- [ ] Pick where the API runs. It is NestJS on Fastify with Prisma, so it needs a normal Node host (a VPS, Render, Railway, Fly.io, or similar). It does not run on Cloudflare Workers as written.
- [ ] Choose a domain and where its DNS is managed. Email (item 2) needs DNS records on the same domain.
- [ ] Put the API behind HTTPS. Today there is no HTTPS endpoint, so a release mobile build cannot call it (see `docs/local-setup.md`).
- [ ] Decide what a deployed environment is. The API refuses to boot with `NODE_ENV=production` on purpose (payments, verification, and legal review are unresolved). A server today is a demo environment unless that guard is lifted deliberately.
- [ ] Set `CORS_ORIGINS`, and point the mobile app at the real URL with `--dart-define=API_BASE_URL=...`.
- [ ] Replace the shared dev secret (`DEV_AUTH_SECRET`). Anyone who knows it can act as any demo user.

## 2. Email service

Nothing sends email today. `UnconfiguredNotificationProvider` returns `{ delivered: false, reason: "not_configured" }` and nothing calls it.

- [ ] Choose a provider. Leading option: Resend (simple API, small-volume free tier). Others considered: Cloudflare Email Sending, Postmark, Amazon SES.
- [ ] Create the account and an API key. Keep the key in env or a secrets manager, never in git.
- [ ] Verify the sending domain (SPF, DKIM, DMARC) and pick a from address such as `no-reply@<domain>`.
- [ ] Add a small mail interface in `apps/api/src/providers/` with a real sender and a dev sender that prints the message to the API log, so flows can be tested without an account.
- [ ] Add the env vars to `.env.example` and the config validation.
- [ ] Use it for email-code login. That also needs a `username` column, a token guard in place of `DevAuthGuard`, and a consent screen that sets `terms_accepted_at` and `privacy_accepted_at`.

## 3. Run API and database with Docker Compose on one instance

Today `docker-compose.yml` runs only Postgres (`hangwise-pg`). The API runs on the host with `npm start`, and there is no Dockerfile.

- [ ] Write a Dockerfile for `apps/api` (build with `nest build`, run `node dist/main.js`).
- [ ] Add an `api` service to `docker-compose.yml` that waits for the `hangwise-pg` healthcheck and reads its env from a file.
- [ ] Run `prisma migrate deploy` on deploy. Do not use `prisma db push`, because it can drop the SQL exclusion constraint that blocks overlapping bookings.
- [ ] Do not publish port 5432 on a public host, and replace the default `hangwise` password.
- [ ] Back up the `hangwise_postgres` volume. One instance means the disk is the only copy.
- [ ] Schedule the hold-expiry worker. `npm run worker` is one-shot with no scheduler, so add a cron or a compose job.

### What more load will change on one instance

- [ ] Rate limiting is an in-memory map per process. It stops working as a limit once there is more than one API process, so move it to a shared store (such as Redis) before scaling out.
- [ ] Connection pool. Every API process opens its own Postgres connections through the `pg` adapter. Size the pool against Postgres `max_connections` before adding replicas.
- [ ] Bookings stay correct across replicas. Overlap is enforced by a transaction and the Postgres exclusion constraint, and idempotency keys are stored in the database.
- [ ] Chat is plain REST and clients refetch, so load grows with how often the app polls. Choose the poll interval on purpose. Adding WebSockets later would need sticky connections or a shared pub/sub.
- [ ] Scale in this order: more CPU and RAM on the one instance, then move Postgres to its own host or a managed database, then run several API containers behind a load balancer.
- [ ] Run a load test (for example on `GET /v1/companions` and `POST /v1/bookings`) and add basic monitoring (CPU, memory, DB connections, p95 latency) before deciding how far to scale.

## 4. Photo uploads

Profiles show drawn placeholders today. The API has no photo field and `Companion.photoUrls` in the app is always empty, so nothing real is uploaded or stored. The app already uses `photoUrls` when it is present (swipe card and profile page) and falls back to the placeholder if an image fails to load.

- [ ] Quick step: add a `photo_urls` column (or a `companion_photos` table with `position`) and return `photoUrls` from `GET /v1/companions` and `GET /v1/companions/:id`. Seed it with URLs of licensed or generated images, never photos of real people without consent.
- [ ] Choose storage. Leading option: Cloudflare R2 (S3-compatible, no egress fees, fits the Cloudflare domain/DNS plan). Others: S3, Supabase Storage.
- [ ] Upload flow: the app asks the API for a short-lived presigned upload URL, uploads straight to storage, then confirms. Do not stream image bytes through the NestJS API.
- [ ] Endpoints, companion only: request upload URL, confirm photo, reorder photos, delete photo. Cap the count (for example 6) and the file size, and accept only JPEG, PNG or WebP by checking the real content type, not the extension.
- [ ] Resize and re-encode on the server side or at the edge, strip EXIF (location and device data), and serve a thumbnail for cards and a larger size for the profile.
- [ ] Moderation: new photos stay hidden until reviewed, admin can remove any photo, and users can report a photo through the existing report flow. Decide who reviews and how fast, because this is a dating-style app.
- [ ] Identity: a photo is not verification. Keep "Age & ID not verified" until a real verification provider exists, and consider a selfie check later.
- [ ] Public vs private bucket: serve through a CDN domain with signed or unguessable URLs, and delete the files when a companion deletes their account (ties into `deleted_at`).
- [ ] Mobile: add `image_picker`, a "My photos" screen under Account (companions only) with add, reorder and delete, plus iOS `NSPhotoLibraryUsageDescription` and Android permissions. Show upload progress and a clear error if it fails.
- [ ] Tests: API (validation, limits, ownership, a customer can't upload) and widget tests for the picker screen with a fake client.
