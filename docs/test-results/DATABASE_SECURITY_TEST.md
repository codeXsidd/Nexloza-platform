# Database & Security Test Report

**Date:** 2026-12-28 | **Branch:** `main` (`b7d04f8`)

## Production Supabase Verification (Read-Only)

- **CLI:** Supabase CLI `3.2.0`
- **Linked Project:** `Nexloza-platform` (`gwxaansxqdxkofrplfqx`, `production`)
- **Migrations (`supabase migration list --linked`):** All **29** local migrations (`00001`–`00029`) are applied on remote production, including `00021_ai_intelligence.sql`, `00022_voice_integrations.sql`, and `00023_fleet_analytics_geospatial.sql`.
- **Root vs CI copy:** Root `supabase/migrations/` matches production (29 files). `backend/supabase/migrations/` has 26 files (missing `00021`–`00023`).

## Static Security Checks Completed

| Area | Finding | Status |
| --- | --- | --- |
| `ai-assistant` Edge Functions | Defaulted to Claude; bypassed RLS with service role on `ai_messages` | **FIXED** (Grok-only default, RLS-scoped client, `user_id` & `project_id` checks, 8,000-char limit) |
| `ai-gateway` Edge Function | Used service key for `supabaseUser`; missing project org check & conversation ownership check | **FIXED** (`SUPABASE_ANON_KEY`, org/project & ownership verification, sanitized 500s, CORS on errors) |
| Function drift | Duplicate `ai-assistant/index.ts` copies | Guarded by `scripts/check_ai_function_sync.ps1` (exit `0`) |
| `.gitignore` signing rules | Protects `*.jks`, `**/android/key.properties`, `**/android/**/*.keystore` | Verified present |

## Blocked Live Database Tests

- Local PostgreSQL / RLS authenticated-role gateway tests are **BLOCKED** because Docker Desktop daemon is not running.
- Never run destructive tests or migration pushes against production `gwxaansxqdxkofrplfqx`.
