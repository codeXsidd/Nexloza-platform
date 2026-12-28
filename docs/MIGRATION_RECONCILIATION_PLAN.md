# NexIoza — Three-Way Git Divergence & Migration Reconciliation Plan

**Date:** 2026-12-28
**Status:** Investigation Complete — **NO MERGE PERFORMED**

## 1. Three-Way Branch Comparison

All three refs share the Phase 10 merge base `e486d66077a4cd452dd4fe72b669b2091504a2e4`:

| Ref | HEAD | Relationship | Key Contents |
| --- | --- | --- | --- |
| Local `main` | `b7d04f8` | Ahead 18, behind 12 vs `origin/main` | Phases 11–20, Grok AI gateway (`supabase/functions/`), Voice/Alexa/Google scaffolds, `LocalDatabaseService` (`sqflite`), NexIoza branding, NanoMQ TLS, E2E simulator, splash screen fix, migrations `00021`–`00029` |
| `origin/main` | `5702ee7` | PR #1 & PR #2 from `codex/continuation-baseline` | Pinned Flutter CI, `scripts/iot/Test-Iot.ps1`, `scripts/iot/runtime.py`, migration `00021_telemetry_delivery.sql` |
| `origin/codex/continuation-baseline` | `43edc1d` | Ahead 8, behind 2 vs `origin/main` | Account-scoped `offline_database.dart` (native + WASM), `app/web/sqlite3.wasm`, `offline_browser_smoke.dart`, `virtual-device-runtime`, migrations `00022_offline_project_replay.sql` & `00023_virtual_command_transport.sql` |

## 2. Migration Inventory (00001–00029)

Migrations `00001_profiles.sql` through `00020_alarm_engine_phase9.sql` are shared across all three branches (Phase 10 baseline).

| Version | Local `main` (`backend/supabase/migrations/`) | Local `main` (`supabase/migrations/`) | `origin/main` (`backend/supabase/migrations/`) | `origin/codex/continuation-baseline` | Conflict? |
| --- | --- | --- | --- | --- | --- |
| `00001`–`00020` | Present | Present | Present | Present | Shared baseline |
| `00021` | **Missing** (gap) | `00021_ai_intelligence.sql` | `00021_telemetry_delivery.sql` | `00021_telemetry_delivery.sql` | **CONFLICT** |
| `00022` | **Missing** (gap) | `00022_voice_integrations.sql` | — | `00022_offline_project_replay.sql` | **CONFLICT** |
| `00023` | **Missing** (gap) | `00023_fleet_analytics_geospatial.sql` | — | `00023_virtual_command_transport.sql` | **CONFLICT** |
| `00024` | `00024_data_pipeline_provisioning.sql` | `00024_data_pipeline_provisioning.sql` | — | — | Local only |
| `00025` | `00025_rbac_usage_billing.sql` | `00025_rbac_usage_billing.sql` | — | — | Local only |
| `00026` | `00026_push_scheduling.sql` | `00026_push_scheduling.sql` | — | — | Local only |
| `00027` | `00027_api_gateway.sql` | `00027_api_gateway.sql` | — | — | Local only |
| `00028` | `00028_security_health.sql` | `00028_security_health.sql` | — | — | Local only |
| `00029` | `00029_storage_buckets.sql` | `00029_storage_buckets.sql` | — | — | Local only |

**Verified via Supabase CLI `3.2.0` (`supabase migration list --linked`, read-only, 2026-12-28):**
- Both `supabase/` and `backend/supabase/` are linked to production project `Nexloza-platform` (`gwxaansxqdxkofrplfqx`).
- **All 29 local `main` migrations (`00001`–`00029`) are already applied on remote production**, including `00021_ai_intelligence.sql`, `00022_voice_integrations.sql`, and `00023_fleet_analytics_geospatial.sql`.
- **Therefore, `00021`–`00029` MUST NEVER be renumbered.** The three continuation-branch migrations (`telemetry_delivery`, `offline_project_replay`, `virtual_command_transport`) **must** be appended as `00030`–`00032` (after testing on a disposable dev database).

## 3. SQLite Offline Storage Comparison

| Dimension | Local `main`: `LocalDatabaseService` (`app/lib/core/services/local_database_service.dart`) | `codex/continuation-baseline`: `OfflineDatabase` (`app/lib/core/storage/offline_database.dart`) |
| --- | --- | --- |
| Engine | `sqflite` (mobile/native only) | Drift/SQLite native + `sqlite3.wasm` (web IndexedDB) |
| Account Isolation | Not account-scoped in cache tables | Account-scoped cache & offline replay queue |
| Web Support | No WASM connection layer | Yes (`offline_connection_web.dart` + `app/web/sqlite3.wasm`) |
| Conflict Tracking | Basic `pending_commands` table | Offline project-edit queue with conflict tracking |
| Assessment | **Competing / overlapping architectures** — continuation branch is more complete for cross-platform & account-scoped security |

## 4. Recommended Unified Migration Sequence (After Checking Applied State)

Before creating any merge commit:
1. Query `supabase_migrations.schema_migrations` on any target cloud/dev DB to see which filenames/versions are already recorded.
2. **Do not renumber** any already-applied migration.
3. If `00021_telemetry_delivery.sql`, `00022_offline_project_replay.sql`, and `00023_virtual_command_transport.sql` have **not** been applied to the cloud DB that already has `00021`–`00029`, append them as:
   - `00030_telemetry_delivery.sql`
   - `00031_offline_project_replay.sql`
   - `00032_virtual_command_transport.sql`
4. Keep **one** canonical migration directory (`backend/supabase/migrations/` referenced by CI and `scripts/setup.sh`, or explicitly point Supabase CLI/CI to root `supabase/`). Do **not** maintain two diverging copies.
5. Reconcile `LocalDatabaseService` → migrate callers to `OfflineDatabase` (preserving account isolation, web WASM, and redaction) in a dedicated PR after branch integration.

## 5. Safe Integration Strategy

1. Create a temporary integration branch from local `main` (`b7d04f8`) after user authorization — preserve both `main` and `codex/continuation-baseline` refs untouched.
2. Cherry-pick/port the non-conflicting continuation assets (`scripts/iot/`, `offline_database.dart`, `offline_connection_*.dart`, `app/web/sqlite3.wasm`, `offline_database_test.dart`, `virtual-device-runtime`).
3. Add the three continuation SQL migrations at `00030`–`00032` (only after verifying target DB state).
4. Test all migrations on a **disposable local PostgreSQL/Supabase instance** (never production).
5. Run RLS tests with authenticated roles, `flutter analyze`, `flutter test`, `flutter build web --release`, and `flutter build apk --debug`.

## 6. Edge Function Source Status

- CI (`.github/workflows/ci.yml`) and `scripts/setup.sh` reference `backend/supabase/functions/`.
- Root `supabase/functions/` holds additional Phase 11–12 cloud functions (`ai-gateway`, `ai-key-*`, `alexa-fulfillment`, `google-fulfillment`, `oauth-*`).
- Drift protection added: [scripts/check_ai_function_sync.ps1](../scripts/check_ai_function_sync.ps1) verifies SHA-256 equality and Grok/security guards on both `ai-assistant/index.ts` copies.
