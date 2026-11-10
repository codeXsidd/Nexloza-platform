# Intelligent Telemetry Analytics

## Overview

The `TelemetryAnalyzer` class (`lib/core/ai/telemetry_analyzer.dart`) provides statistical analysis of IoT telemetry data. All computations run client-side on real data — no fabricated metrics.

## Trend Analysis — `analyzeTrend()`

Applies **linear regression** to numeric telemetry readings.

| Output Field   | Description                                      |
|----------------|--------------------------------------------------|
| `direction`    | `rising`, `falling`, `stable`, `insufficientData`|
| `slope`        | Rate of change per minute                        |
| `rSquared`     | Coefficient of determination (fit quality)       |
| `startValue`   | First reading value                              |
| `endValue`     | Last reading value                               |
| `changePercent` | Percentage change over the period               |

- Requires minimum 5 numeric readings.
- Direction threshold is based on standard deviation (`stdDev * 0.01`).

## Anomaly Detection — `detectAnomalies()`

Uses **z-score** statistical method with configurable threshold (default: 2.5).

### Anomaly Types

| Type           | Detection Method                                  |
|----------------|---------------------------------------------------|
| `spike`        | Value above mean by > threshold × stdDev          |
| `drop`         | Value below mean by > threshold × stdDev          |
| `suddenChange` | Consecutive reading change > 3 × stdDev           |
| `stale`        | Time gap > 5× median interval and > 5 minutes     |
| `outOfRange`   | Reserved for future threshold-based detection      |
| `highVariance` | Reserved for future rolling-window detection       |

Each anomaly includes severity (`low`, `medium`, `high`) based on z-score magnitude.

## Device Health Scoring — `computeDeviceHealth()`

Produces a 0–100 health score from five weighted components:

| Component      | Weight | Scoring Logic                                |
|----------------|--------|----------------------------------------------|
| Connection     | 30%    | Online = 30, recently seen = 15, else 0      |
| Telemetry      | 25%    | Ratio of fresh sensors (< 30 min) × 25       |
| Alarms         | 20%    | 20 minus deductions: critical −20, high −10, medium −5, low −2 |
| Commands       | 15%    | 15 × (1 − failed/total ratio)                |
| Twin Sync      | 10%    | synced = 10, pending = 5, failed/stale = 0   |

**Inputs:** `Device`, `List<TelemetryReading>`, `List<Alarm>`, `List<DeviceCommand>`, optional `DigitalTwinState`.

**Output:** `DeviceHealthMetrics` with overall score + per-component breakdown via `toJson()`.

## Forecasting — `simpleForecast()`

Linear extrapolation from historical data.

- Requires minimum 20 data points.
- Generates `horizonPoints` (default 12) future predictions.
- Confidence derived from R² and horizon-to-history ratio, clamped [0.3, 1.0].
- Includes explicit `limitations` string warning users about linear-only assumptions.
- Returns both `predictions` and `historical` data points as `(DateTime, double)` tuples.

## Provider

```dart
final telemetryAnalyzerProvider = Provider<TelemetryAnalyzer>((ref) {
  return const TelemetryAnalyzer();
});
```

Stateless — safe to use as a singleton.
