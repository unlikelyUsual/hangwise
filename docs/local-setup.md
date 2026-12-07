# Local setup

Commands below assume the repo root:

`/Users/prabhat/Documents/Side Projects/Hangwise`

## Toolchain used while building this skeleton

| Tool | Result |
| --- | --- |
| Node.js | Default `/usr/local/bin/node` is v14.17.3 and is too old. Use nvm Node **24.22.2** (`>=24.9`). |
| npm | 11.19.1, from that Node install |
| PostgreSQL | Postgres 16 in Docker Compose (`hangwise-pg`) on `127.0.0.1:5432`. A Homebrew Postgres 14.18 temporary cluster was also used during the build, on the same port 5432 (see Option B). |
| Docker | `docker` exists and Docker.app is installed, but the daemon was not running. Compose was not executed. |
| Flutter | SDK 3.47.9 (Dart 3.13.7) at `~/.local/share/flutter`. |
| JDK | Amazon Corretto 17.0.21.0.11 at `~/.local/share/jdks/amazon-corretto-17.jdk`. Temurin’s GitHub download returned HTTP 504, and the Homebrew OpenJDK 17 bottle download was reset, so Corretto was used. SHA-256 checked against `corretto.aws`. The project compiles with Java 17. |
| Android SDK | Command-line tools 15859902, platform android-36, build-tools 36.0.0, platform-tools 37.0.1 (adb), NDK 28.2.13676358. Root: `~/.local/share/android-sdk`. No emulator and no system images. |
| Xcode | Still absent. `xcode-select` points at Command Line Tools. CocoaPods 1.17.0 is installed from Homebrew and uses Homebrew Ruby 4.0.9. System Ruby remains 2.6.10. |

## API

`npm start` and `npm run worker` load `apps/api/.env` automatically (via `dotenv`). You do not need to export those variables in the shell. Copy the example first, start Postgres (Docker or the Homebrew alternative below), then point `DATABASE_URL` at that database before migrate, seed, or start.

```bash
export PATH="$HOME/.nvm/versions/node/v24.22.2/bin:$PATH"
cp apps/api/.env.example apps/api/.env
# Start Postgres and set DATABASE_URL (see below), then:
npm ci
npm run db:migrate
npm run db:seed
npm test
npm run lint
npm run build
npm run test:integration
npm start
```

`npm test` does not need Postgres. It uses an in-memory repository. `npm run test:integration` needs `DATABASE_URL` pointing at a migrated database. Jest is started with `NODE_OPTIONS=--experimental-vm-modules` because NestJS 12 ships ESM and this Node build only exposes `vm.SourceTextModule` behind that flag.

OpenAPI UI: `http://127.0.0.1:3000/docs`. JSON: `http://127.0.0.1:3000/openapi.json`. Regenerate the committed file with `npm run build && npm run openapi`.

One-shot hold expiry, not a scheduler:

```bash
npm run build
npm run worker
```

### Postgres, Docker or Homebrew

**Option A — Docker** (Postgres 16 on port 5432), when the Docker daemon is running:

```bash
docker compose up -d hangwise-pg
```

`apps/api/.env.example` already uses `DATABASE_URL=postgresql://hangwise:hangwise@127.0.0.1:5432/hangwise`. The password is a local default, not a production secret.

**Option B — temporary Homebrew Postgres 14 on port 5432**, when Docker is not running. Only one server can listen on 5432, so stop the Docker container first if it is running: `docker compose stop hangwise-pg`.

```bash
PGB=/opt/homebrew/opt/postgresql@14/bin
$PGB/initdb -D /tmp/hangwise-pgdata -U postgres --auth=trust -E UTF8
$PGB/pg_ctl -D /tmp/hangwise-pgdata -o "-p 5432 -c listen_addresses=127.0.0.1 -c unix_socket_directories=/tmp" -l /tmp/hangwise-pg.log -w start
$PGB/psql -h 127.0.0.1 -p 5432 -U postgres -c "create role hangwise login superuser password 'hangwise'"
$PGB/psql -h 127.0.0.1 -p 5432 -U postgres -c "create database hangwise owner hangwise"
```

Then set this in `apps/api/.env`:

```
DATABASE_URL=postgresql://hangwise:hangwise@127.0.0.1:5432/hangwise
```

The `hangwise` role is a superuser so Prisma can create the `btree_gist` extension used by the overlap exclusion constraint. This cluster is not a launchd service; its data directory is `/tmp/hangwise-pgdata` and it will disappear on reboot.

Stop the temporary database with:

```bash
/opt/homebrew/opt/postgresql@14/bin/pg_ctl -D /tmp/hangwise-pgdata stop
```

### Demo auth

`AUTH_MODE=development` plus `NODE_ENV=development` or `test` accepts:

- `X-Hangwise-Dev-User`: a demo user id
- `X-Hangwise-Dev-Secret`: `hangwise-dev-secret` unless you change the example

Any other auth mode rejects protected routes. The role comes from the database row, not from the header. Non-demo users are rejected. There is no signup.

| Persona | Id | Role |
| --- | --- | --- |
| Alex Demo | `11111111-1111-4111-8111-111111111111` | customer |
| Priya Demo | `11111111-1111-4111-8111-111111111112` | customer |
| Maya Srisai | `22222222-2222-4222-8222-222222222221` | companion |
| Arun Desai | `22222222-2222-4222-8222-222222222222` | companion |
| Lena Moretti | `22222222-2222-4222-8222-222222222223` | companion |
| Kenji Aoki | `22222222-2222-4222-8222-222222222224` | companion |
| Admin Demo | `33333333-3333-4333-8333-333333333333` | admin |

Create booking requests with header `Idempotency-Key` (8–80 letters, numbers, `_`, or `-`).

### Manual testing in the mobile app

The app opens on a sign-in screen. There is no password. Picking a persona sends its id and the dev secret as headers. Companion cards need that sign-in too.

- **As a user:** tap Alex, Priya, or a companion. Account has Sign out.
- **As admin (tester):** tap "Sign in as admin", then pick any user on "Act as a user". A yellow bar shows who you are acting as. "Back to admin" returns to the picker. Account has "Act as another user".

Acting as a user only changes which demo headers the app sends. The API has no login endpoint and no impersonation of its own.

For `curl` or Swagger, send `X-Hangwise-Dev-User` (a persona id from the table above) and `X-Hangwise-Dev-Secret` yourself.

### Sample prices

Minor units are satang. 1 THB = 100 satang. This skeleton assumes a 2-digit exponent and only snapshots THB.

| Companion | Listed rate |
| --- | --- |
| Maya Srisai | 1,500.00 THB/hour = 150000 |
| Arun Desai | 1,200.00 THB/hour = 120000 |
| Lena Moretti | 1,800.00 THB/hour = 180000 |
| Kenji Aoki | 1,600.00 THB/hour = 160000 |

A two-hour Maya request snapshots 300000. `platformFeeMinor` is null and `feePolicy` is `unknown` unless `PLATFORM_FEE_BPS` is set to an integer from 0 to 10000. There is no default take rate.

Seeded availability is 11:00–23:00 Asia/Bangkok (a companion can change their own hours; re-run `npm run db:seed` after pulling this change to reset the demo data), stored as UTC, for several days around the seed time. Windows are half-open. A booking may start when another ends.

## Mobile build tools

Flutter is pointed at the JDK and SDK with user-level `flutter config` (`jdk-dir` and `android-sdk`). Gradle uses `org.gradle.java.home` in `~/.gradle/gradle.properties`. No shell profile was edited. Those paths are machine-local and are not committed. `apps/mobile/android/local.properties` is gitignored.

```bash
export JAVA_HOME="$HOME/.local/share/jdks/amazon-corretto-17.jdk/Contents/Home"
export ANDROID_HOME="$HOME/.local/share/android-sdk"
export PATH="$JAVA_HOME/bin:$HOME/.local/share/flutter/bin:$PATH"
cd apps/mobile
flutter doctor -v
flutter analyze
flutter test
flutter build apk --debug
```

The debug APK from this machine is `apps/mobile/build/app/outputs/flutter-apk/app-debug.apk` (debug signing only). `flutter doctor` still warns that some Android licenses are not accepted. The Android CLI printed the SDK terms at <https://developer.android.com/studio/terms> and installed the packages above. To review and accept the remaining licenses yourself:

```bash
export JAVA_HOME="$HOME/.local/share/jdks/amazon-corretto-17.jdk/Contents/Home"
"$HOME/.local/share/android-sdk/cmdline-tools/latest/bin/sdkmanager" --sdk_root="$HOME/.local/share/android-sdk" --licenses
```

Type `y` only for the licenses you agree to. Do not pipe `yes` into that command.

### iOS, still needs you

Full Xcode is not installed, and this session cannot sign into the App Store or Apple Developer downloads. Command Line Tools stay as they are.

1. Install Xcode from the Mac App Store (free; your Apple ID login in the App Store app) or from <https://developer.apple.com/download/all/> after you sign in. Put `Xcode.app` in `/Applications`.
2. In Terminal, enter your Mac password and accept Apple’s license:

```bash
sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
sudo xcodebuild -runFirstLaunch
```

3. Then, still without a signing team:

```bash
export PATH="$HOME/.local/share/flutter/bin:$PATH"
cd apps/mobile
flutter build ios --simulator
```

`--no-codesign` is the device-style alternative. Do not add a development team or submit the app. CocoaPods is already available as `pod` 1.17.0.

## Mobile

```bash
export PATH="$HOME/.local/share/flutter/bin:$PATH"
cd apps/mobile
flutter pub get
flutter analyze
flutter test
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:3000 --dart-define=DEV_AUTH_SECRET=hangwise-dev-secret
```

| Target | API base URL |
| --- | --- |
| iOS Simulator | `http://127.0.0.1:3000` |
| Android emulator | `http://10.0.2.2:3000` |
| Physical device | `http://<computer-lan-ip>:3000` |

The API listens on `0.0.0.0` in the example env so an emulator on the same machine can connect. That bind is for local demo only.

Debug Android allows cleartext HTTP. iOS allows local networking. A release build has no HTTPS endpoint in this skeleton, so a store build would not be able to call this API.

The in-app persona switcher sends the development headers. If the API is down, screens show an error. They do not fill in fictional cards after a failure. The people you see on a successful response come from the seeded API.
