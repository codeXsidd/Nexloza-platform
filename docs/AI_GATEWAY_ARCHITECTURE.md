# AI Gateway Architecture

## Request Flow

```
┌─────────────┐     ┌──────────────────────┐     ┌─────────────┐
│   Flutter    │────▶│  Supabase Edge Fn    │────▶│  xAI API    │
│   Client     │◀────│  (ai-gateway)        │◀────│  (Grok)     │
└─────────────┘     └──────────────────────┘     └─────────────┘
                           │
                    ┌──────┴──────┐
                    │  Supabase   │
                    │  Database   │
                    │             │
                    │ ai_api_keys │
                    │ ai_usage_*  │
                    └─────────────┘
```

## Edge Functions

All edge functions are in `supabase/functions/`:

| Function | Method | Purpose |
|---|---|---|
| `ai-gateway` | POST | Proxy AI requests to xAI, enforce limits, log usage |
| `ai-save-key` | POST | Store an org's xAI API key (encrypted) |
| `ai-validate-key` | POST | Validate a stored key against xAI API |
| `ai-revoke-key` | POST | Delete a stored key |
| `ai-key-info` | POST | Return key status and masked hint |

All functions require a valid Supabase JWT. The gateway extracts `organization_id` from the request body and verifies the user belongs to that org.

## Database Schema (Migration 21)

### `ai_api_keys`
| Column | Type | Notes |
|---|---|---|
| `id` | uuid | PK |
| `organization_id` | uuid | FK → organizations, unique per provider |
| `provider` | text | e.g., `grok` |
| `encrypted_key` | text | Server-side encrypted API key |
| `key_hint` | text | Masked display (e.g., `xai-****1234`) |
| `status` | text | `active`, `invalid`, `revoked` |
| `validated_at` | timestamptz | Last successful validation |
| `created_at` | timestamptz | |
| `updated_at` | timestamptz | |

**RLS**: Members of the organization can read; only admins can write.

### `ai_usage_logs`
| Column | Type | Notes |
|---|---|---|
| `id` | uuid | PK |
| `organization_id` | uuid | FK → organizations |
| `project_id` | uuid | Nullable |
| `user_id` | uuid | FK → auth.users |
| `provider` | text | |
| `model` | text | |
| `input_tokens` | int | |
| `output_tokens` | int | |
| `successful` | bool | |
| `latency_ms` | int | |
| `error_category` | text | Nullable |
| `created_at` | timestamptz | |

**RLS**: Org members can read; insert via service role only (edge function).

### `ai_usage_limits`
| Column | Type | Notes |
|---|---|---|
| `id` | uuid | PK |
| `organization_id` | uuid | FK → organizations, unique |
| `max_requests_per_hour` | int | Default 100 |
| `max_requests_per_day` | int | Default 1000 |
| `max_context_tokens` | int | Default 131072 |
| `max_response_tokens` | int | Default 131072 |
| `ai_enabled` | bool | Default true |

**RLS**: Org members can read; only admins can update.

## Response Block Types

The gateway parses AI responses into typed `AiResponseBlock` subtypes:

| Type | Class | Use Case |
|---|---|---|
| `text` | `TextBlock` | Plain text explanation |
| `metric` | `MetricBlock` | Single metric with label, value, unit, trend |
| `device_ref` | `DeviceRefBlock` | Clickable device reference |
| `alarm_ref` | `AlarmRefBlock` | Clickable alarm reference |
| `chart_data` | `ChartDataBlock` | Data points for charting |
| `warning` | `WarningBlock` | Warning or caveat |
| `suggested_action` | `SuggestedActionBlock` | Navigable action with route |
| `rule_preview` | `RulePreviewBlock` | Rule graph preview |
| `data_source` | `DataSourceBlock` | Attribution for data source |

## Flutter Client

`AiGatewayService` (`app/lib/core/ai/ai_gateway_service.dart`) handles:
- Building `AiRequest` with conversation, context, and org/project IDs
- Calling the `ai-gateway` edge function
- Parsing `AiResponse` with structured blocks and usage info
