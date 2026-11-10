# Natural-Language IoT Queries

## Overview

The NL query engine translates natural-language questions into typed, allowlisted data operations. No raw SQL is ever executed. AI generates a structured query plan; the engine validates and dispatches it to typed repository calls.

## Architecture

```
User: "How many devices are online?"
  → Grok generates query plan JSON: { "operation": "onlineDeviceCount", "project_id": "..." }
  → AiQueryPlan.parsePlanFromAi() validates and parses
  → AiQueryEngine.executeQuery() dispatches to DeviceRepository
  → AiQueryResult returned with data and metadata
```

## Operations (19 total)

### Device Operations
| Operation | Description |
|---|---|
| `deviceCount` | Total device count for project |
| `deviceList` | List devices with name, type, status |
| `onlineDeviceCount` | Count of online devices |
| `offlineDeviceCount` | Count of offline devices |
| `deviceStatus` | Single device status details |

### Telemetry Operations
| Operation | Description |
|---|---|
| `telemetryLatest` | Latest readings for a device |
| `telemetryHistory` | Historical readings with time range |
| `telemetryAggregate` | Aggregated telemetry (min/max/avg) |
| `telemetryMinMax` | Min and max values for a sensor |
| `telemetryAverage` | Average value for a sensor |
| `telemetrySum` | Sum of values for a sensor |

### Alarm Operations
| Operation | Description |
|---|---|
| `alarmCount` | Active alarm count |
| `alarmList` | Active alarms with details |
| `alarmHistory` | Historical alarm records |

### Automation & Twin Operations
| Operation | Description |
|---|---|
| `ruleExecutionSummary` | Rule execution statistics |
| `ruleList` | List rules with status |
| `digitalTwinStatus` | Twin state and mismatches |
| `sensorFreshness` | Age of latest reading per sensor |
| `projectSummary` | Overall project health summary |

## Safety Bounds

### Record Limit
- Default: 50 records per query
- Maximum: 500 records (clamped by parser)
- Minimum: 1 record

### Time Range
- Maximum: 30 days
- If `from_time` to `to_time` exceeds 30 days, `to_time` is clamped to `from_time + 30 days`

### What Is NOT Allowed
- Raw SQL queries
- INSERT / UPDATE / DELETE operations
- Arbitrary function execution
- Cross-project data access
- Unbounded result sets

## Query Plan Schema

```json
{
  "operation": "telemetryHistory",
  "project_id": "proj-123",
  "device_id": "dev-456",
  "sensor_key": "temperature",
  "from_time": "2026-11-01T00:00:00Z",
  "to_time": "2026-11-10T00:00:00Z",
  "limit": 100,
  "aggregation": "avg",
  "filters": {}
}
```

Only `operation` and `project_id` are required. All other fields are optional.

## Query Result

```dart
class AiQueryResult {
  final AiQueryOperation operation;  // Which operation ran
  final dynamic data;                // Result data
  final int recordCount;             // Number of records
  final String? timeRange;           // Time range if applicable
  final String? unit;                // Unit of measurement
  final String? deviceScope;         // Device scope description
  final bool partial;                // True if results were truncated
  final String? message;             // Human-readable summary
}
```

## Validation

- `AiQueryPlan.parsePlanFromAi()` returns `null` for invalid operations
- `AiQueryEngine.executeQuery()` returns `ValidationFailure` if `projectId` is empty
- Repository calls use existing RLS — no additional auth bypass possible

## Reference

| File | Purpose |
|---|---|
| `app/lib/core/ai/ai_query_engine.dart` | Query engine, plan parser, operations enum |
