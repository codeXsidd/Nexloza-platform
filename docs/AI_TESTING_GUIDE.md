# AI Testing Guide

## Overview

Phase 11 adds 98 new tests (157 total in `app_completion_test.dart`), bringing the project total to **977 tests**. All Phase 11 tests are pure unit tests that validate data classes, serialization, business logic, and security constraints without requiring Supabase mocking.

## Test Groups

### Provider Config (8 tests)
- `GrokModelConfig` defaults and `toJson()`
- `AiProviderConfig` defaults, factory, and serialization
- `AiProviderType` enum values (only `grok` — no claude runtime)
- `AiProviderStatus` enum: 7 states, `isUsable` logic

### BYOK Key Service (5 tests)
- `ByokKeyInfo.notConfigured()` factory
- `fromJson()` with active, invalid, and unknown statuses
- Status mapping completeness for all 7 status strings
- Unknown status defaults to `notConfigured`

### Response Block Parsing (12 tests)
- Each `AiResponseBlock` subtype from JSON: `TextBlock`, `MetricBlock`, `DeviceRefBlock`, `AlarmRefBlock`, `ChartDataBlock`, `WarningBlock`, `SuggestedActionBlock`, `RulePreviewBlock`, `DataSourceBlock`
- Unknown block type fallback to `TextBlock`
- `AiContextType` enum (6 values with display names)
- `AiRequest` serialization including null-field omission

### Usage Service (5 tests)
- `AiUsageRecord.toInsertJson()`
- `AiUsageLimits` defaults, `fromJson()`, missing-field defaults, round-trip
- `AiUsageSummary.empty()`

### NL Query Engine (9 tests)
- 19 `AiQueryOperation` enum values
- `parsePlanFromAi()`: valid JSON, missing operation, invalid operation
- Limit clamping: max 500, min 1
- Time range bounding: max 30 days
- Default limit (50)
- No write/mutation operations in the enum

### Telemetry Analyzer (19 tests)
- **Trend analysis**: rising, falling, stable, insufficient data, `toJson()` keys
- **Anomaly detection**: uniform (no anomalies), spike, drop, insufficient data, result `toJson()`
- **Device health**: healthy device (high score), offline (lower), critical alarm impact, failed commands impact, twin sync status, score clamping 0–100, `toJson()` completeness
- **Forecasting**: insufficient data, prediction generation, future timestamps, limitations string

### Context Service (2 tests)
- `AiContextPayload.toJson()` with all fields populated
- Null-field omission in `toJson()`

### Alarm Intelligence (3 tests)
- `AlarmExplanationContext.toContextMap()` structure
- `AlarmPatternSummary` field access
- `IncidentSummary` field access

### Twin Intelligence (5 tests)
- `TwinMismatchDetail.toJson()` with age
- Mismatch with hours-scale age
- Mismatch with null age
- `TwinDiagnosticContext.toContextMap()` structure
- `DigitalTwinState.getMismatches()` diff detection

### Rule Suggestion Service (9 tests)
- Node type catalog completeness (all categories and node types)
- `parseSuggestionFromAi()`: valid JSON and empty JSON
- `validateSuggestion()`: unknown node type, invalid edge references
- `suggestionToGraph()`: valid graph creation
- `getExamplePrompts()`: 5 prompts
- `SuggestedNode` and `SuggestedEdge` round-trip serialization
- `RuleSuggestion.toJson()`

### Security Constraints (7 tests)
- Only `grok` provider type (no claude runtime)
- No SQL/write/mutation operations in query engine
- Query limit bounded ≤ 500
- Time range bounded ≤ 30 days
- BYOK key info exposes masked key only
- Usage limits within reasonable defaults
- AI requests require organization + project IDs

### Route Registration (1 test)
- Phase 11 route names defined: `aiSettings`, `ruleAiAssistant`

## Running Tests

```bash
# Phase 11 tests only
flutter test test/app_completion_test.dart

# Full suite
flutter test
```

## Test Philosophy

- Data classes and serialization tested via direct construction and `fromJson`/`toJson`
- Statistical algorithms (trend, anomaly, health) tested with synthetic data
- Security invariants tested as explicit assertions
- No Supabase client mocking — service methods that call Supabase are tested at integration level
