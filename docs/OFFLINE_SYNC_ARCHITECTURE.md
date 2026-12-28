# Offline Sync & SQLite Architecture

**Date:** 2026-12-28 | **Branch:** `main` (`b7d04f8`)

## Current State on Local `main`

- **`app/lib/core/services/local_database_service.dart`:** `sqflite`-based native cache (`nexloza_cache.db`, v1) with tables `cached_projects`, `cached_devices`, `cached_dashboards`, `cached_telemetry`, `pending_commands`, and `sync_metadata`.
- **`app/lib/core/services/offline_sync_service.dart`:** `SharedPreferences`-backed JSON operation queue with retry counter (max 5 retries).

## Continuation Branch Architecture (`origin/codex/continuation-baseline`)

The remote continuation branch (`43edc1d`) introduces a cross-platform SQLite implementation that supersedes the local `main` draft:
- `app/lib/core/storage/offline_database.dart` (account-scoped cache, offline project-edit queue, conflict tracking)
- `app/lib/core/storage/offline_connection_native.dart` (native SQLite)
- `app/lib/core/storage/offline_connection_web.dart` + `app/web/sqlite3.wasm` (browser IndexedDB/WASM)
- `app/test/offline_database_test.dart`

## Consolidation Plan

1. Preserve both Git branches and do **not** duplicate a third SQLite implementation.
2. During branch reconciliation (see [MIGRATION_RECONCILIATION_PLAN.md](MIGRATION_RECONCILIATION_PLAN.md)), port `OfflineDatabase` from `origin/codex/continuation-baseline` and migrate callers off `LocalDatabaseService`.
3. Never cache passwords, tokens, service-role keys, or private credentials. Do not auto-execute expired or unsafe device commands after reconnect.
