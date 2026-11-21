# NexIoza Live Deployment Report

**Date**: 2026-11-22
**Project**: Nexloza-platform (`gwxaansxqdxkofrplfqx`)
**URL**: https://gwxaansxqdxkofrplfqx.supabase.co
**Version**: 0.2.0

---

## 1. Database Migrations

| Migration | Description | Status |
|-----------|-------------|--------|
| 00001_profiles | User profiles extending auth.users | PASS |
| 00002_organizations | Organizations and members | PASS |
| 00003_projects | Projects and members | PASS |
| 00004_devices | Devices, credentials, connections | PASS |
| 00005_sensors_actuators | Sensor and actuator definitions | PASS |
| 00006_telemetry | Telemetry storage and device commands | PASS |
| 00007_dashboards | Dashboards and widgets | PASS |
| 00008_automations | Automation rules, triggers, actions | PASS |
| 00009_scenes | Scenes and scene actions | PASS |
| 00010_notifications | Notification system | PASS |
| 00011_integrations | External integrations and credentials | PASS |
| 00012_ai | AI conversations and messages | PASS |
| 00013_audit | Audit logs | PASS |
| 00014_firmware | Firmware versions and OTA deployments | PASS |
| 00015_validation_fixes | RLS policy fixes and helper functions | PASS |
| 00016_invitations | Organization invitations | PASS |
| 00017_dashboard_phase6 | Dashboard widgets Phase 6 enhancements | PASS |
| 00018_virtual_devices_phase7 | Virtual device simulator | PASS |
| 00019_rule_engine_phase8 | Visual rule engine (42 node types) | PASS |
| 00020_alarm_engine_phase9 | Alarm engine and escalation | PASS |
| 00021_ai_intelligence | AI API keys (BYOK), usage logs, limits | PASS |
| 00022_voice_integrations | Voice commands, OAuth, external accounts | PASS |
| 00023_fleet_analytics_geospatial | Fleet, geofencing, data exports | PASS |
| 00024_data_pipeline_provisioning | Data pipelines and provisioning | PASS |
| 00025_rbac_usage_billing | RBAC, usage records, billing | PASS |
| 00026_push_scheduling | Push notifications and task scheduling | PASS |
| 00027_api_gateway | API endpoints and usage logs | PASS |
| 00028_security_health | User sessions and GDPR requests | PASS |
| 00029_storage_buckets | Storage buckets and object RLS policies | PASS |

**Total**: 29 migrations applied. All local and remote in sync.

### Migration Bugs Fixed During Deployment

| Migration | Bug | Fix |
|-----------|-----|-----|
| 00023 | `update_updated_at_column()` function does not exist | Changed to `update_updated_at()` (defined in 00001) |
| 00027 | `user_id` column does not exist on `ai_api_keys` | Changed to `created_by` (actual column name) |

Both fixes applied to `supabase/migrations/` and `backend/supabase/migrations/`.

---

## 2. Edge Functions

All 16 functions deployed and ACTIVE.

| Function | verify_jwt | Purpose | Status |
|----------|-----------|---------|--------|
| ai-assistant | false | Grok + Bedrock AI with SigV4 | ACTIVE |
| ai-gateway | true | AI chat gateway with project context | ACTIVE |
| ai-key-info | true | Retrieve AI API key metadata | ACTIVE |
| ai-revoke-key | true | Revoke an AI API key | ACTIVE |
| ai-save-key | true | Store an encrypted AI API key | ACTIVE |
| ai-validate-key | true | Validate an AI API key | ACTIVE |
| alarm-processor | true | Process alarm rules and escalation | ACTIVE |
| alexa-fulfillment | true | Alexa Smart Home skill handler | ACTIVE |
| automation-engine | false | Execute automation rules | ACTIVE |
| device-auth | false | Device authentication (API key/secret) | ACTIVE |
| device-command | false | Dispatch commands to devices | ACTIVE |
| google-fulfillment | true | Google Home Cloud-to-Cloud handler | ACTIVE |
| oauth-authorize | true | OAuth authorization endpoint | ACTIVE |
| oauth-token | true | OAuth token exchange endpoint | ACTIVE |
| telemetry-ingest | false | Ingest device telemetry | ACTIVE |
| webhook-handler | false | External webhook processor | ACTIVE |

Functions with `verify_jwt: false` perform their own authentication (API key, service role, or device credentials).

All functions now use a shared CORS module (`_shared/cors.ts`) reading `CORS_ALLOWED_ORIGIN` from environment, removing the previous wildcard `*` default.

---

## 3. Storage Buckets

Created via migration 00029.

| Bucket | Public | Size Limit | Allowed MIME Types | RLS Policies |
|--------|--------|------------|-------------------|-------------|
| avatars | Yes | 2 MB | JPEG, PNG, WebP | Users upload/update/delete own (by folder = user ID) |
| project-images | Yes | 5 MB | JPEG, PNG, WebP, SVG | Project members upload; owners/admins delete |
| firmware | No | 50 MB | Octet-stream, ZIP | Project members download; owners/admins upload/delete |

---

## 4. Database Schema

- **56 tables** with Row Level Security enabled on every table
- **148+ RLS policies** enforcing organization, project, and user isolation
- Helper functions: `update_updated_at()`, `handle_new_user()`, `is_org_member()`, `is_project_member()`

---

## 5. Authentication

- Email/password signup: enabled
- Email confirmation: disabled (development default; enable via Supabase dashboard for production)
- JWT expiry: 3600 seconds (1 hour)
- OAuth providers: configurable via Supabase dashboard

---

## 6. Integration Status

| Component | Implemented | Configured | Deployed | Live Tested | Status |
|-----------|:---------:|:----------:|:--------:|:-----------:|--------|
| Supabase Auth | Yes | Cloud | Yes | NOT TESTED | Deployed |
| Supabase REST API | Yes | Cloud | Yes | NOT TESTED | Deployed |
| Supabase Realtime | Yes | Cloud | Yes | NOT TESTED | Deployed |
| Supabase Storage | Yes | Cloud (3 buckets) | Yes | NOT TESTED | Deployed |
| Edge Functions (16) | Yes | Cloud | Yes | NOT TESTED | Deployed |
| NanoMQ MQTT Broker | Yes | Docker config | NOT DEPLOYED | NOT TESTED | BLOCKED — needs Docker/VPS |
| MQTT Bridge Service | Yes | Docker config | NOT DEPLOYED | NOT TESTED | BLOCKED — needs Docker/VPS |
| NanoMQ TLS | Yes | nanomq.prod.conf | NOT DEPLOYED | NOT TESTED | BLOCKED — needs TLS certs |
| NanoMQ Auth Webhook | Yes | nanomq.prod.conf | NOT DEPLOYED | NOT TESTED | BLOCKED — needs bridge deployed |
| SQLite Offline Cache | Yes | In-app | N/A | PASS (unit tests) | Working |
| Grok AI | Yes | Edge Function | Deployed | NOT TESTED | BLOCKED — needs XAI_API_KEY |
| Bedrock AI (SigV4) | Yes | Edge Function | Deployed | NOT TESTED | BLOCKED — needs AWS credentials |
| Alexa Smart Home | Yes | Edge Function | Deployed | NOT TESTED | BLOCKED — needs Amazon Dev Console |
| Google Home | Yes | Edge Function | Deployed | NOT TESTED | BLOCKED — needs Google Dev Console |
| Push Notifications (FCM) | Yes | Edge Function | Deployed | NOT TESTED | BLOCKED — needs Firebase credentials |
| Arduino SDK | Yes | PlatformIO | N/A | NOT TESTED | BLOCKED — needs hardware |

---

## 7. MQTT Infrastructure (Not Yet Deployed)

### Bridge Service

- Code: `backend/services/mqtt-bridge/` — complete with:
  - Command relay (DB to MQTT)
  - Telemetry ingestion (MQTT to DB)
  - Command acknowledgement handling
  - Device status tracking (online/offline)
  - HTTP auth webhook for NanoMQ
  - HTTP ACL webhook for per-device topic isolation
  - Duplicate message detection
  - Retry with exponential backoff
  - Graceful shutdown (SIGTERM/SIGINT)
  - Health endpoint with metrics at `/health`
  - Metrics endpoint at `/metrics`
- Docker: Dockerfile ready (Node 20 Alpine, healthcheck via wget)
- Deployment: requires Docker host or VPS with access to Supabase and MQTT broker

### NanoMQ Production Config

- File: `infra/nanomq/config/nanomq.prod.conf`
- Features: TLS on 8883, WSS on 8084, HTTP auth webhook, persistent sessions (SQLite), structured logging, deny-on-no-match, auth cache

---

## 8. Deployment Timeline

| Step | Timestamp | Result |
|------|-----------|--------|
| Supabase CLI installed | 2026-11-22 | v3.2.0 |
| Project linked | 2026-11-22 | gwxaansxqdxkofrplfqx |
| Migrations 00001-00016 | Previously applied | PASS |
| Migrations 00017-00022 | 2026-11-22 | PASS |
| Migration 00023 | 2026-11-22 | FAIL → fixed → PASS |
| Migrations 00024-00026 | 2026-11-22 | PASS |
| Migration 00027 | 2026-11-22 | FAIL → fixed → PASS |
| Migration 00028 | 2026-11-22 | PASS |
| Migration 00029 (storage) | 2026-11-22 | PASS |
| Edge Functions (16) deployed | 2026-11-22 | PASS |
| CORS fix redeployed | 2026-11-22 | PASS |
| Storage buckets verified | 2026-11-22 | 3 buckets confirmed |
