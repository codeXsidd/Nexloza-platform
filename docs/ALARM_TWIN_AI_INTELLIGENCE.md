# Alarm and Digital Twin AI Intelligence

## Overview

Two services provide AI-ready context for alarm investigation and digital twin diagnostics. Both assemble data from existing repositories without modifying alarm or twin state.

## AlarmIntelligenceService

**File:** `lib/core/ai/alarm_intelligence_service.dart`

### Alarm Explanation — `buildAlarmExplanation()`

Assembles full context for a single alarm:

| Data Source | What's Included |
|-------------|-----------------|
| Alarm | ID, title, message, severity, status, condition/threshold values, occurrence count, timestamps, duration |
| Telemetry | Up to 50 latest readings from the alarm's device |
| Device | Device name for display |
| History | Up to 10 recent alarms with the same `alarmKey` |
| Patterns | Occurrence pattern (first occurrence vs. recurring with frequency) |
| Escalation | Stage and timestamp if escalated |

Returns `AlarmExplanationContext` with a `toContextMap()` for passing to the AI gateway.

### Pattern Summary — `buildPatternSummary()`

Aggregates active alarms for a project:

- **By severity**: count per severity level
- **By device**: top 5 devices with most alarms
- **Recurring**: alarms with `occurrenceCount > 1`
- **Unacknowledged count**: alarms still in `active` status

### Incident Summary — `buildIncidentSummary()`

Time-bounded incident report (up to 200 alarms from history):

- Total raised and cleared in period
- Escalation count
- Top 5 categories by alarm count
- Critical events with timestamps and device IDs

### Provider

```dart
final alarmIntelligenceServiceProvider = Provider<AlarmIntelligenceService>((ref) {
  return AlarmIntelligenceService(
    ref.watch(alarmRepositoryProvider),
    ref.watch(telemetryRepositoryProvider),
    ref.watch(deviceRepositoryProvider),
  );
});
```

## TwinIntelligenceService

**File:** `lib/core/ai/twin_intelligence_service.dart`

### Diagnostic Context — `buildDiagnosticContext()`

Assembles diagnostic data for a digital twin:

| Data Source | What's Included |
|-------------|-----------------|
| Twin State | Reported/desired state, sync status, versions, timestamps |
| Mismatches | Per-attribute comparison with age of divergence |
| Commands | Up to 20 recent; split into pending and failed |
| Telemetry | Up to 50 latest readings |
| Device | Device name |
| Diagnostics | Auto-generated suggestion list |

### Auto-Generated Diagnostics

The service produces contextual suggestions based on observed state:

| Condition | Suggestion |
|-----------|------------|
| Pending commands exist | "Check if device is responding to commands (N pending)" |
| Failed commands exist | "Review failed command error messages (N failed)" |
| Twin stale | "Device may be offline or not reporting state" |
| Many mismatches (>3) | "Multiple attributes out of sync — check network connectivity" |
| Old reported state (>30 min) | "Last reported state is N minutes old" |
| No issues | "Twin state appears healthy" |

### Mismatch Explanation — `explainMismatch()`

Generates a human-readable sentence for a single attribute mismatch:

```
"The desired fan_speed is 100, but the device reports 0.
 The desired state was set 45 minutes ago."
```

Age formatting: hours if ≥1h, minutes otherwise, "unknown time" if age is null.

### Data Classes

**TwinMismatchDetail:**
- `attributeKey`, `desiredValue`, `reportedValue`
- `lastDesiredUpdate`, `lastReportedUpdate`, `ageOfMismatch`
- `toJson()` with `age_minutes`

**TwinDiagnosticContext:**
- Full twin state + mismatches + commands + telemetry + diagnostics
- `toContextMap()` for AI gateway

### Provider

```dart
final twinIntelligenceServiceProvider = Provider<TwinIntelligenceService>((ref) {
  return TwinIntelligenceService(
    ref.watch(digitalTwinRepositoryProvider),
    ref.watch(commandRepositoryProvider),
    ref.watch(telemetryRepositoryProvider),
    ref.watch(deviceRepositoryProvider),
  );
});
```
