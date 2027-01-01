# AI Usage Tracking and Budget Limits

## Overview

The `AiUsageService` (`lib/core/ai/ai_usage_service.dart`) tracks all AI API requests and enforces configurable rate limits per organization. Usage data is isolated via Supabase Row Level Security (RLS).

## Usage Logging

Every AI request is logged to the `ai_usage_logs` table via `trackUsage()`.

### AiUsageRecord Fields

| Field            | Type     | Description                          |
|------------------|----------|--------------------------------------|
| `organizationId` | String   | Owning organization (required)       |
| `projectId`      | String?  | Project context                      |
| `userId`         | String?  | Requesting user                      |
| `provider`       | String   | AI provider name (e.g., `grok`)      |
| `model`          | String?  | Model used (e.g., `grok-3`)         |
| `inputTokens`    | int?     | Prompt tokens consumed               |
| `outputTokens`   | int?     | Response tokens generated            |
| `successful`     | bool     | Whether the request succeeded        |
| `latencyMs`      | int?     | Round-trip latency in milliseconds   |
| `errorCategory`  | String?  | Error classification if failed       |

## Rate Limits

### AiUsageLimits

Configurable per organization in the `ai_usage_limits` table.

| Limit                 | Default  | Description                      |
|-----------------------|----------|----------------------------------|
| `maxRequestsPerHour`  | 100      | Maximum AI requests per hour     |
| `maxRequestsPerDay`   | 1000     | Maximum AI requests per day      |
| `maxContextTokens`    | 131072   | Maximum input tokens per request |
| `maxResponseTokens`   | 131072   | Maximum output tokens per request|
| `enabled`             | true     | AI feature toggle                |

Limits are loaded via `AiUsageLimits.fromJson()` with safe defaults for missing fields.

## Usage Summary

`getUsageSummary()` aggregates usage for a given organization and time range.

### AiUsageSummary Fields

| Field               | Description                                |
|---------------------|--------------------------------------------|
| `totalRequests`     | Total API calls in period                  |
| `successfulRequests`| Successful API calls                       |
| `failedRequests`    | Failed API calls                           |
| `totalInputTokens`  | Sum of input tokens                        |
| `totalOutputTokens` | Sum of output tokens                       |
| `averageLatencyMs`  | Mean response time                         |
| `period`            | Human-readable period description          |

Default time range: last 30 days. `AiUsageSummary.empty()` factory for zero-state display.

## Database Schema

```sql
-- ai_usage_logs: per-request tracking
-- ai_usage_limits: per-org configuration
-- Both tables have RLS policies scoped to organization membership
```

See `supabase/migrations/00021_ai_intelligence.sql`.

## Provider

```dart
final aiUsageServiceProvider = Provider<AiUsageService>((ref) {
  return AiUsageService(ref.watch(supabaseClientProvider));
});
```
