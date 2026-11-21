# NexIoza Installation Guide

## Prerequisites

| Requirement | Version | Purpose |
|-------------|---------|---------|
| Flutter | 3.47+ | Mobile & web application |
| Dart | 3.13+ | Included with Flutter |
| Docker | 24+ | Backend services |
| Docker Compose | v2+ | Service orchestration |
| Git | 2.30+ | Version control |
| Node.js | 20+ | MQTT bridge service (development) |

### Optional

| Requirement | Purpose |
|-------------|---------|
| Android Studio | Android emulator and SDK |
| Xcode | iOS development (macOS only) |
| PlatformIO | Firmware compilation |
| Supabase CLI | Migration management |

## Quick Install

```bash
# 1. Clone
git clone https://github.com/codeXsidd/nexloza.git
cd nexloza

# 2. Configure environment
cp .env.example .env
# Edit .env — at minimum set SUPABASE_URL and SUPABASE_ANON_KEY

# 3. Start backend
docker compose up -d

# 4. Apply database migrations
# Option A: Supabase CLI
cd backend/supabase && supabase db push

# Option B: Manual (apply each file in order)
# psql -h localhost -p 54322 -U postgres -d postgres -f backend/supabase/migrations/00001_profiles.sql
# ... repeat for each migration file

# 5. Run Flutter app
cd app
flutter pub get
flutter run
```

## Environment Variables

See `.env.example` for the full list of 28 configurable variables. Critical ones:

| Variable | Required | Description |
|----------|----------|-------------|
| `SUPABASE_URL` | Yes | Supabase REST API URL |
| `SUPABASE_ANON_KEY` | Yes | Supabase anonymous/public key |
| `SUPABASE_SERVICE_ROLE_KEY` | For backend | Supabase service role key |
| `MQTT_BROKER_URL` | For IoT | NanoMQ broker URL |
| `NANOMQ_ADMIN_PASSWORD` | For IoT | MQTT admin password |

## Platform-Specific Setup

### Android

```bash
cd app
flutter build apk --debug
# or for release:
flutter build apk --release
```

### Web

```bash
cd app
flutter build web --release
# Output in app/build/web/
```

### iOS (macOS only)

```bash
cd app
flutter build ios --release
```

Requires Xcode and Apple Developer account for device deployment.

## Verify Installation

1. Open `http://localhost:54326` for Supabase Studio
2. Open `http://localhost:54328` for Inbucket (email testing)
3. Run `flutter test` in the `app/` directory — all 1,226 tests should pass
4. Run `flutter analyze` — should report 0 issues

## Troubleshooting

See [docs/TROUBLESHOOTING.md](TROUBLESHOOTING.md) for common issues.
