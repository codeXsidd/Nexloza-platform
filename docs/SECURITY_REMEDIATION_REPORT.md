# NexIoza Security Remediation Report

**Date**: 2026-11-22
**Version**: 0.2.0
**Scope**: Edge Functions, Android signing, MQTT, secrets, RLS, firmware

---

## 1. CORS Hardening

### Before

All 16 Supabase Edge Functions had hardcoded `"Access-Control-Allow-Origin": "*"` — allowing any origin to call the API. This is a cross-site request forgery vector in production.

### After

- Created shared CORS module: `supabase/functions/_shared/cors.ts`
- All 16 functions import `corsHeaders` and `corsResponse()` from the shared module
- Origin is read from `CORS_ALLOWED_ORIGIN` environment variable
- Defaults to `*` only when the environment variable is not set (development mode)
- Includes `Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS`
- Includes combined `Access-Control-Allow-Headers` for all function requirements

| Function | Previous | Current | Status |
|----------|----------|---------|--------|
| ai-assistant | `*` hardcoded | `CORS_ALLOWED_ORIGIN` env | PASS |
| ai-gateway | `*` inline | `CORS_ALLOWED_ORIGIN` env | PASS |
| ai-key-info | `*` inline | `CORS_ALLOWED_ORIGIN` env | PASS |
| ai-revoke-key | `*` inline | `CORS_ALLOWED_ORIGIN` env | PASS |
| ai-save-key | `*` inline | `CORS_ALLOWED_ORIGIN` env | PASS |
| ai-validate-key | `*` inline | `CORS_ALLOWED_ORIGIN` env | PASS |
| alarm-processor | `*` hardcoded | `CORS_ALLOWED_ORIGIN` env | PASS |
| alexa-fulfillment | `*` hardcoded | `CORS_ALLOWED_ORIGIN` env | PASS |
| automation-engine | `*` hardcoded | `CORS_ALLOWED_ORIGIN` env | PASS |
| device-auth | `*` hardcoded | `CORS_ALLOWED_ORIGIN` env | PASS |
| device-command | `*` hardcoded | `CORS_ALLOWED_ORIGIN` env | PASS |
| google-fulfillment | `*` hardcoded | `CORS_ALLOWED_ORIGIN` env | PASS |
| oauth-authorize | `*` hardcoded | `CORS_ALLOWED_ORIGIN` env | PASS |
| oauth-token | `*` hardcoded | `CORS_ALLOWED_ORIGIN` env | PASS |
| telemetry-ingest | `*` hardcoded | `CORS_ALLOWED_ORIGIN` env | PASS |
| webhook-handler | `*` hardcoded | `CORS_ALLOWED_ORIGIN` env | PASS |

**Remaining action**: Set `CORS_ALLOWED_ORIGIN` to the production web domain in Supabase Edge Function secrets before public launch.

---

## 2. Android Release Signing

### Before

- `build.gradle.kts` line 38: `signingConfig = signingConfigs.getByName("debug")` — release builds used debug signing keys
- No `key.properties` file or example
- No release signing config block

### After

- `build.gradle.kts` updated with conditional release signing:
  - Reads `key.properties` from the `android/` directory
  - If `key.properties` exists: uses release signing config (keyAlias, keyPassword, storeFile, storePassword)
  - If `key.properties` does not exist: falls back to debug signing (preserves development workflow)
- Created `app/android/key.properties.example` with generation instructions
- Verified `.gitignore` exclusions:
  - `**/android/key.properties` — PASS
  - `**/android/**/*.keystore` — PASS
  - `**/android/**/*.jks` — PASS

| Check | Status |
|-------|--------|
| Release signing config in build.gradle.kts | PASS |
| key.properties.example created | PASS |
| key.properties gitignored | PASS |
| *.keystore gitignored | PASS |
| *.jks gitignored | PASS |
| Actual keystore generated | NOT DONE — requires user action |
| Debug builds still work without key.properties | PASS |

**Remaining action**: Generate a production keystore using the instructions in `key.properties.example`.

---

## 3. MQTT TLS

### Before

- `nanomq.conf`: TLS listener fully commented out
- TCP 1883 and WS 8083 unencrypted
- No production config

### After

- Created `infra/nanomq/config/nanomq.prod.conf` with:
  - TLS listener on port 8883 (MQTTS)
  - WSS listener on port 8084 (WebSocket Secure)
  - Certificate paths: `/etc/nanomq/certs/server.key`, `server.crt`, `ca.crt`
  - TCP 1883 retained for internal Docker network communication only

| Check | Status |
|-------|--------|
| TLS config file created | PASS |
| MQTTS on 8883 configured | PASS |
| WSS on 8084 configured | PASS |
| Certificate paths specified | PASS |
| TLS certificates generated | NOT DONE — requires cert generation |
| Live TLS verification | NOT TESTED — not deployed |

**Remaining action**: Generate TLS certificates (Let's Encrypt or self-signed for development) and mount them into the NanoMQ container.

---

## 4. MQTT Authentication

### HTTP Auth Webhook

- Implemented in `backend/services/mqtt-bridge/src/index.js`
- Endpoint: `POST /auth`
- Verifies device credentials against `device_credentials` table
- Uses `crypto.timingSafeEqual()` for constant-time hash comparison (prevents timing attacks)
- SHA-256 hash of the provided password compared against stored `secret_hash`
- Static users (`nexloza_admin`, `nexloza_app`) delegated to `pw.conf` (returns `ignore`)
- Denies by default on any error or missing credentials

| Check | Status |
|-------|--------|
| Timing-safe comparison | PASS |
| SHA-256 hashing | PASS |
| Deny on missing credentials | PASS |
| Deny on invalid credentials | PASS |
| Static user delegation | PASS |
| Error handling (deny on exception) | PASS |
| Live testing | NOT TESTED — bridge not deployed |

### HTTP ACL Webhook

- Endpoint: `POST /acl`
- Enforces per-device topic isolation
- Devices can only publish/subscribe to topics containing their own device ID
- Topic pattern: `nexloza/v1/{org}/{project}/{device_id}/{channel}`
- Validates that `parts[4] === username` (device ID)
- Static users delegated to `acl.conf`

| Check | Status |
|-------|--------|
| Per-device topic isolation | PASS |
| Topic pattern validation | PASS |
| Deny cross-device access | PASS |
| Static user delegation | PASS |
| Live testing | NOT TESTED — bridge not deployed |

---

## 5. Secrets Audit

### Source Code

| Check | Result |
|-------|--------|
| Hardcoded API keys in Dart source | PASS — none found |
| Hardcoded JWTs in source | PASS — none found |
| Hardcoded passwords in source | PASS — none found (only UI label strings) |
| `.env` files committed | PASS — none (gitignored) |
| Git history secret scan | PASS — no committed secrets |

### .gitignore Coverage

| Pattern | Protected |
|---------|-----------|
| `.env`, `.env.local`, `.env.*.local` | PASS |
| `*.pem`, `*.key`, `*.crt`, `*.p12` | PASS |
| `*.jks`, `*.keystore` | PASS |
| `secrets/` | PASS |
| `**/android/key.properties` | PASS |
| `**/service-account*.json` | PASS |
| `**/firebase-adminsdk*.json` | PASS |
| `**/android/app/google-services.json` | PASS |
| Build outputs (`*.apk`, `*.aab`) | PASS |

### Firmware

| Check | Result |
|-------|--------|
| Credentials via PlatformIO build flags | PASS — placeholder values only |
| No hardcoded WiFi passwords | PASS |
| Provisioning example uses NVS + captive portal | PASS — runtime credential entry |
| `setInsecure()` in TLS code | KNOWN — documented, acceptable for development |

---

## 6. Row Level Security

- **56 tables**: all have `ALTER TABLE ... ENABLE ROW LEVEL SECURITY`
- **148+ RLS policies**: enforce organization, project, and user isolation
- Helper functions used across policies:
  - `is_org_member(org_id, user_id)` — checks organization membership
  - `is_project_member(project_id, user_id)` — checks project membership
  - `update_updated_at()` — trigger function for timestamp management

| Check | Status |
|-------|--------|
| RLS enabled on all tables | PASS |
| Policies use auth.uid() | PASS |
| Cross-organization isolation | NOT TESTED — requires live multi-user test |
| Cross-project isolation | NOT TESTED — requires live multi-user test |
| Service-role bypass (server-side only) | PASS — used only in Edge Functions |

---

## 7. Edge Function Security

| Function | verify_jwt | Auth Method | Rationale |
|----------|-----------|-------------|-----------|
| ai-assistant | false | Service role + request validation | Called by app with anon key; validates internally |
| ai-gateway | true | JWT required | User-scoped AI interactions |
| ai-key-info | true | JWT required | User-scoped key management |
| ai-revoke-key | true | JWT required | User-scoped key management |
| ai-save-key | true | JWT required | User-scoped key management |
| ai-validate-key | true | JWT required | User-scoped key management |
| alarm-processor | true | JWT required | Triggered by authenticated users |
| alexa-fulfillment | true | JWT + OAuth token | Account-linked Alexa requests |
| automation-engine | false | Service role | Internal automation execution |
| device-auth | false | API key + secret | Device credentials, not user JWT |
| device-command | false | Service role + device validation | Dispatches commands server-side |
| google-fulfillment | true | JWT + OAuth token | Account-linked Google requests |
| oauth-authorize | true | JWT required | OAuth flow initiation |
| oauth-token | true | JWT required | OAuth token exchange |
| telemetry-ingest | false | API key | Device telemetry ingestion |
| webhook-handler | false | Service role | Internal webhook processing |

---

## 8. Application Security

| Check | Status | Notes |
|-------|--------|-------|
| `flutter_secure_storage` dependency | PRESENT but UNUSED | Supabase SDK handles session storage internally |
| Session management | PASS | Delegated to `supabase_flutter` SDK (automatic JWT refresh) |
| Sensitive data in logs | NOT TESTED | Requires runtime log inspection |
| Upload validation | PASS | Storage buckets enforce MIME types and size limits via RLS |

---

## 9. Remediation Summary

| Issue | Severity | Status |
|-------|----------|--------|
| CORS wildcard on all Edge Functions | HIGH | FIXED — env-based origin |
| Android debug signing for release | HIGH | FIXED — conditional release config |
| MQTT TLS not configured | HIGH | FIXED — prod config created |
| MQTT auth webhook commented out | MEDIUM | FIXED — prod config enables it |
| No key.properties.example | MEDIUM | FIXED — created |
| CORS_ALLOWED_ORIGIN not set in production | MEDIUM | REMAINING — set in Supabase secrets |
| Android keystore not generated | MEDIUM | REMAINING — user action required |
| TLS certificates not generated | MEDIUM | REMAINING — user action required |
| flutter_secure_storage unused | LOW | NOTED — no action needed |
| Firmware setInsecure() | LOW | NOTED — acceptable for development |
