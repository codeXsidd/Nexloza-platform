# NexIoza — Repository Audit

**Date:** 2026-12-28
**Branch:** `main` at `b7d04f8` (three-way divergence vs `origin/main` `5702ee7` and `origin/codex/continuation-baseline` `43edc1d`)
**App Name / Package ID:** `NexIoza` / `com.nexloza.nexloza`
**Version (`app/pubspec.yaml`):** `0.2.0+2`
**Flutter / Dart:** `3.47.5` stable / `3.13.4` stable

## Recalculated Repository Inventory

| Category | Verified Count | Path |
| --- | --- | --- |
| Flutter Dart source files | 307 | `app/lib/**/*.dart` |
| Flutter test files (`*_test.dart`) | 26 | `app/test/` |
| Supabase migrations (root, matches prod) | 29 | `supabase/migrations/*.sql` |
| Supabase migrations (CI copy) | 26 | `backend/supabase/migrations/*.sql` (missing `00021`–`00023`) |
| Edge Functions (root, excl. `_shared`) | 16 | `supabase/functions/` |
| Edge Functions (CI copy, excl. `_shared`) | 7 | `backend/supabase/functions/` |
| Firmware files | 58 | `firmware/` |
| Documentation files | 130 | `docs/**/*.md` |

## Toolchain & Service Status

| Tool / Service | Status |
| --- | --- |
| Flutter Doctor (`flutter doctor -v`) | No issues found |
| Android SDK | API 37.0.0, build-tools 37.0.0 (`%LOCALAPPDATA%\Android\Sdk`) |
| `adb.exe` | Version `1.0.41` / `37.0.1` (not on system `PATH`) |
| Android Emulator (`Pixel_8`) | AVD exists, not attached (`adb devices -l` empty) |
| Supabase CLI | `3.2.0` — linked to prod `Nexloza-platform` (`gwxaansxqdxkofrplfqx`), `00001`–`00029` applied |
| Docker Desktop | Installed (CLI `29.6.2`, Compose `v5.3.1`), **daemon not running** |
| `docker compose config --quiet` | Exit `0` (warnings: `MQTT_ADMIN_PASSWORD` unset; obsolete `version` key) |
| Android release signing | **No `key.properties` or keystore** — release builds fall back to debug signing |

## Open-Source Files Checked

- `LICENSE`: Present
- `NOTICE`: Present
- `README.md`: Present (badge URLs updated to `codeXsidd/Nexloza-platform`)
- `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, `SECURITY.md`, `CHANGELOG.md`: Present
- `vercel.json`: Not present (needed for Flutter Web SPA rewrites on Vercel)

## Release Blockers Summary

1. **No production Android keystore / `key.properties`** — release APK/AAB are debug-signed and not suitable for Google Play or public production distribution.
2. **Three-way Git divergence** with migration collision on `00021`–`00023` (documented in [MIGRATION_RECONCILIATION_PLAN.md](MIGRATION_RECONCILIATION_PLAN.md)).
3. **Android emulator (`Pixel_8`)** did not attach to `adb` for live runtime testing of the release APK.
4. **Docker Desktop daemon not running** — live NanoMQ broker & disposable Supabase E2E tests could not run locally.
5. **External dependencies:** Physical ESP32/ESP8266 hardware untested; Alexa/Google Home remain scaffolds without certification.
