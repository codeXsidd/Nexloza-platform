# AI Context and Data Access

## Overview

`AiContextService` assembles bounded, authorized context payloads for AI requests. It pulls data from existing repositories (device, telemetry, alarm, twin, rule) and packages it into a structured `AiContextPayload` that the AI gateway includes in the system prompt.

## Context Types

| Type | Enum Value | Data Included |
|---|---|---|
| General | `AiContextType.general` | Project overview: device list, online/offline counts, active alarms |
| Device | `AiContextType.device` | Single device details, telemetry, device-specific alarms, twin state |
| Alarm | `AiContextType.alarm` | Active alarms with severity, status, occurrence details |
| Telemetry | `AiContextType.telemetry` | Device list with latest readings per device |
| Automation | `AiContextType.automation` | Rule list with status, trigger/node counts |
| Digital Twin | `AiContextType.digitalTwin` | Twin state, mismatches, recent telemetry |

## Bounded Payloads

Context assembly is bounded to prevent token overflow:

| Parameter | Default | Purpose |
|---|---|---|
| `maxDevices` | 10 | Max devices in general/telemetry context |
| `maxTelemetryPerDevice` | 20 | Max readings per device |
| `maxAlarms` | 10 | Max alarms in context |

Telemetry context fetches readings for at most 5 devices to keep payloads reasonable.

## AiContextPayload Structure

```dart
class AiContextPayload {
  final String summary;                        // Human-readable summary
  final List<Map<String, dynamic>>? devices;   // Device data
  final List<Map<String, dynamic>>? telemetry; // Telemetry readings
  final List<Map<String, dynamic>>? alarms;    // Active alarms
  final Map<String, dynamic>? twinState;       // Digital twin state
  final List<Map<String, dynamic>>? rules;     // Automation rules
  final Map<String, dynamic>? metadata;        // Counts, aggregates
}
```

Null fields are omitted from JSON serialization to minimize payload size.

## Organization Isolation

- All repository calls operate within the authenticated user's project scope
- `projectId` is required for every context build
- `deviceId` is required for device and digitalTwin context types
- RLS on underlying tables ensures users only see their org's data
- The AI gateway passes the authenticated user's JWT to Supabase

## Data Flow

```
User sends message
  → AiChatNotifier determines context type and IDs
  → AiContextService.buildContext() called
  → Repositories fetch bounded data (devices, telemetry, alarms, twin, rules)
  → AiContextPayload assembled
  → Payload included in AiRequest.metadata
  → ai-gateway edge function injects into system prompt
  → Grok responds with context-aware answer
```

## Reference

| File | Purpose |
|---|---|
| `app/lib/core/ai/ai_context_service.dart` | Context assembly service |
| `app/lib/core/ai/ai_gateway_service.dart` | AiContextType enum, AiRequest |
