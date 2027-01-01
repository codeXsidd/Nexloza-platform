# Grok / xAI Integration

## Provider Configuration

- **Endpoint**: `https://api.x.ai/v1`
- **Model**: `grok-3`
- **Max context tokens**: 131,072
- **Max output tokens**: 131,072
- **Streaming**: Supported
- **Function calling**: Supported

Configuration is defined in `app/lib/core/ai/ai_provider_config.dart`:
- `GrokModelConfig` — model parameters and capabilities
- `AiProviderConfig` — endpoint, timeouts, retry policy

## BYOK (Bring Your Own Key) Model

Each organization manages its own xAI API key:

1. **Admin enters key** in AI Settings screen
2. **Key sent to `ai-save-key` edge function** — stored encrypted in `ai_api_keys` table
3. **Validation** via `ai-validate-key` — makes a test request to xAI API
4. **Key info** retrieved via `ai-key-info` — returns masked hint only (e.g., `xai-****1234`)
5. **Revocation** via `ai-revoke-key` — deletes key from server

Keys are **never** sent to the Flutter client. The client only receives:
- `isConfigured: bool`
- `status: AiProviderStatus` (notConfigured | validating | active | invalid | error | rateLimited | unavailable)
- `maskedKey: String?` (e.g., `xai-****5678`)

## AI Gateway

All AI requests are proxied through the `ai-gateway` Supabase Edge Function:

```
Flutter Client  →  ai-gateway edge function  →  xAI API (api.x.ai/v1)
```

The gateway:
- Retrieves the org's API key from `ai_api_keys` table
- Adds system prompt with IoT context
- Forwards request to xAI
- Parses response into structured `AiResponseBlock` types
- Logs usage to `ai_usage_logs`
- Enforces rate limits from `ai_usage_limits`

## Provider Status

`AiProviderStatus` enum tracks real-time provider health:

| Status | Meaning |
|---|---|
| `notConfigured` | No API key saved for this org |
| `validating` | Key validation in progress |
| `active` | Key validated, provider operational |
| `invalid` | Key rejected by xAI |
| `error` | Unexpected error |
| `rateLimited` | xAI rate limit hit |
| `unavailable` | xAI API unreachable |

## Reference Files

| File | Purpose |
|---|---|
| `app/lib/core/ai/ai_provider_config.dart` | Provider and model configuration |
| `app/lib/core/ai/ai_gateway_service.dart` | Gateway client, request/response types, response blocks |
| `app/lib/core/ai/byok_key_service.dart` | BYOK key management client |
| `supabase/functions/ai-gateway/index.ts` | Gateway edge function |
| `supabase/functions/ai-save-key/index.ts` | Key storage edge function |
| `supabase/functions/ai-validate-key/index.ts` | Key validation edge function |
| `supabase/functions/ai-revoke-key/index.ts` | Key revocation edge function |
| `supabase/functions/ai-key-info/index.ts` | Key info edge function |
