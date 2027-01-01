# Flutter Test Results

**Date:** 2026-12-28 | **Branch:** `main` (`b7d04f8`)
**Toolchain:** Flutter `3.47.5` stable | Dart `3.13.4` stable

| Check | Command | Exit | Result |
| --- | --- | --- | --- |
| Format | `dart format --output=none --set-exit-if-changed .` | `0` | 333 files formatted, 0 changed |
| Analyze | `flutter analyze --no-fatal-infos` | `0` | **0 issues found** (7.5s) |
| Full Suite (baseline) | `flutter test --reporter compact` | `0` | **1,226 passed, 0 failed, 0 skipped** (23s) |
| MQTT Lifecycle Regression | `flutter test test/mqtt_lifecycle_test.dart --reporter expanded` | `0` | **6 passed, 0 failed, 0 skipped** |
| Combined Verified Total | — | `0` | **1,232 passed, 0 failed, 0 skipped** |
| Web Release Build | `flutter build web --release` | `0` | Built `app/build/web` (76.3s; Wasm dry-run warnings on `flutter_secure_storage_web` & `flutter_tts_web`) |
| Android Debug APK | `flutter build apk --debug` | `0` | Built `app/build/app/outputs/flutter-apk/app-debug.apk` (214.5s; KGP warning on `flutter_tts`) |

## New Regression Tests (`app/test/mqtt_lifecycle_test.dart`)

1. `passes credentials and TLS settings to MqttService.connect`
2. `rejects partial or empty credentials and invalid scope`
3. `does not duplicate listeners or ack processing on reconnect`
4. `ignores ack messages from other projects or devices`
5. `cancels ack listener on disconnectFromDevice`
6. `MqttService rejects partial credentials without throwing`
