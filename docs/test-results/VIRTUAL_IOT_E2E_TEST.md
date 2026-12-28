# Virtual IoT End-to-End Test Report

**Date:** 2026-12-28
**Branch:** `main` (`b7d04f8`)

## Status: BLOCKED (Local Live E2E)

| Layer | Status | Evidence |
| --- | --- | --- |
| Docker Desktop / NanoMQ broker | **BLOCKED** | Docker CLI `29.6.2` and Compose `v5.3.1` are installed, but the Docker Desktop daemon is **not running** (`//./pipe/dockerDesktopLinuxEngine` not found). |
| Disposable IoT kit (`scripts/iot/Test-Iot.ps1`) | **Not on local `main`** | Present on `origin/main` and `origin/codex/continuation-baseline`, not on local `main`. |
| Flutter MQTT lifecycle unit tests | **PASSED (6/6)** | [app/test/mqtt_lifecycle_test.dart](../../app/test/mqtt_lifecycle_test.dart) verified credentials/TLS forwarding, partial/empty credential rejection, reconnect deduplication, cross-project/device ack isolation, and disconnect subscription cleanup. |
| Dual-write hazard check | **OPEN** | [telemetry_publisher.dart](../../app/lib/features/virtual_devices/data/telemetry_publisher.dart) publishes to MQTT when connected **and** also inserts directly into Supabase `telemetry`. Use a single ingestion path during live broker E2E runs to avoid duplicate writes. |
| Live broker roundtrip (App → Backend → MQTT → Virtual Device → Ack → DB → App) | **NOT EXECUTED** | Blocked until Docker Desktop / NanoMQ and a disposable dev Supabase stack are started. |
| Physical hardware (ESP32 / ESP8266) | **UNTESTED** | No physical hardware connected or flashed this session. |

## Next Steps to Complete

1. Start Docker Desktop manually and verify `docker info`.
2. Reconcile/port `scripts/iot/` from `origin/codex/continuation-baseline` (without blindly merging).
3. Start NanoMQ with scoped credentials + disposable dev Supabase stack (never production).
4. Execute end-to-end telemetry ingestion, command acknowledgement, duplicate prevention, reconnect, and Last Will tests.
