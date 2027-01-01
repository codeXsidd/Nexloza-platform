# BYOK Security Model

## Overview

NexIoza uses a Bring Your Own Key (BYOK) model for AI provider integration. Each organization manages its own xAI API key. Keys are stored server-side and never exposed to the Flutter client.

## Key Lifecycle

```
1. Admin enters API key in AI Settings UI
2. Client calls ai-save-key edge function with (org_id, provider, api_key)
3. Edge function encrypts key and stores in ai_api_keys table
4. Edge function calls xAI API to validate key
5. Returns status + masked hint to client (e.g., xai-****1234)
```

### Operations

| Operation | Edge Function | What it does |
|---|---|---|
| Save | `ai-save-key` | Encrypts and stores key, returns status |
| Validate | `ai-validate-key` | Tests key against xAI, updates status |
| Revoke | `ai-revoke-key` | Deletes key from database |
| Info | `ai-key-info` | Returns status and masked hint |

## Security Guarantees

### Key Storage
- API keys are stored in the `ai_api_keys` table with server-side encryption
- Only the `encrypted_key` column holds the actual key material
- The `key_hint` column stores a masked version for display (e.g., `xai-****5678`)
- Keys are accessed only by edge functions running with service role

### Client Isolation
- The Flutter client **never** receives the raw API key
- `ByokKeyInfo` returned to the client contains only:
  - `organizationId`
  - `provider`
  - `isConfigured` (bool)
  - `status` (enum)
  - `maskedKey` (masked hint)
  - `lastValidatedAt`

### Organization Isolation
- RLS on `ai_api_keys`: only members of the org can read key status
- RLS on `ai_api_keys`: only admins of the org can write/delete
- Each org has at most one key per provider (unique constraint)
- The `ai-gateway` edge function retrieves keys by org ID from the JWT-authenticated request

### What Is NOT Allowed
- API keys in Flutter source code, assets, local storage, or logs
- Cross-org key access (RLS enforced)
- Client-side direct calls to xAI API (must go through gateway)

## Status Tracking

The `AiProviderStatus` enum tracks key health:

| Status | Meaning | Action |
|---|---|---|
| `notConfigured` | No key saved | Admin needs to enter key |
| `validating` | Validation in progress | Wait |
| `active` | Key works | Ready for AI requests |
| `invalid` | xAI rejected the key | Admin needs to update key |
| `error` | Unexpected failure | Retry or check logs |
| `rateLimited` | xAI rate limit hit | Wait or upgrade plan |
| `unavailable` | xAI API down | Wait for recovery |

## Reference Files

| File | Role |
|---|---|
| `app/lib/core/ai/byok_key_service.dart` | Client-side key management service |
| `supabase/functions/ai-save-key/index.ts` | Key storage |
| `supabase/functions/ai-validate-key/index.ts` | Key validation |
| `supabase/functions/ai-revoke-key/index.ts` | Key revocation |
| `supabase/functions/ai-key-info/index.ts` | Key status retrieval |
| `supabase/migrations/00021_ai_intelligence.sql` | Table and RLS definitions |
