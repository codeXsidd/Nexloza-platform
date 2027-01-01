# NexIoza Hardware Validation Report

**Date**: 2026-11-22
**Version**: 0.2.0+2
**Branch**: main

---

## 1. Summary

| Area | Status |
|------|--------|
| Arduino SDK | IMPLEMENTED (6 library files) |
| Firmware Examples | IMPLEMENTED (22 examples) |
| PlatformIO Configuration | IMPLEMENTED |
| Firmware Compilation | NOT TESTED (requires PlatformIO CLI) |
| Physical Device Testing | NOT TESTED (no hardware available) |
| TLS Certificate Validation | NOT TESTED (uses `setInsecure()` in development) |

---

## 2. Arduino SDK

**Location**: `firmware/nexloza-sdk/`

### Library Files

| File | Purpose |
|------|---------|
| `NexlozaDevice.h` | Main device class — WiFi, MQTT, sensors, actuators |
| `NexlozaDevice.cpp` | Implementation of connection, telemetry, command handling |
| `NexlozaSensors.h` | Sensor abstraction — DHT22, analog, digital |
| `NexlozaSensors.cpp` | Sensor reading, calibration, filtering |
| `NexlozaActuators.h` | Actuator abstraction — relay, PWM, servo |
| `NexlozaActuators.cpp` | Actuator control, state reporting |

### SDK Features

- WiFi connection with automatic reconnection
- MQTT client with QoS 1 support
- JSON telemetry serialization (ArduinoJson)
- Command reception and acknowledgement
- Last Will and Testament (LWT) for offline detection
- Keepalive with configurable interval
- OTA firmware update support
- NVS credential storage (ESP32)
- Captive portal provisioning (ESP32)
- Sensor abstraction with configurable read intervals
- Actuator control with state feedback

---

## 3. Firmware Examples

**Location**: `firmware/nexloza-sdk/examples/`

### ESP32 Examples

| Example | Sensors/Actuators | Description |
|---------|------------------|-------------|
| esp32-dht22 | DHT22 | Temperature and humidity monitoring |
| esp32-motion | PIR | Motion detection and alerting |
| esp32-light | LDR | Ambient light level monitoring |
| esp32-relay | Relay module | On/off switching via MQTT commands |
| esp32-fan | PWM motor | Variable speed fan control |
| esp32-multi-sensor | DHT22 + PIR + LDR | Combined sensor station |
| esp32-smart-plug | Relay + current sensor | Energy monitoring smart plug |
| esp32-thermostat | DHT22 + relay | Temperature-controlled relay |
| esp32-doorbell | Button + buzzer | IoT doorbell with notifications |
| esp32-provisioning | Captive portal | WiFi + MQTT credential setup via web portal |
| esp32-ota | OTA updates | Firmware update over-the-air |

### ESP8266 Examples

| Example | Sensors/Actuators | Description |
|---------|------------------|-------------|
| esp8266-dht22 | DHT22 | Temperature and humidity monitoring |
| esp8266-motion | PIR | Motion detection |
| esp8266-light | LDR | Light level monitoring |
| esp8266-relay | Relay module | On/off control |
| esp8266-fan | PWM motor | Fan speed control |
| esp8266-multi-sensor | DHT22 + PIR + LDR | Combined station |
| esp8266-smart-plug | Relay | Basic smart plug |
| esp8266-thermostat | DHT22 + relay | Temperature control |
| esp8266-doorbell | Button + buzzer | IoT doorbell |
| esp8266-basic | LED | Minimal "hello world" |
| esp8266-deep-sleep | DHT22 | Battery-optimized with deep sleep |

---

## 4. MQTT Protocol Compliance

| Feature | Implemented | Tested |
|---------|------------|--------|
| QoS 0 (at most once) | Yes | NOT TESTED |
| QoS 1 (at least once) | Yes (default) | NOT TESTED |
| QoS 2 (exactly once) | No | N/A |
| Clean session | Configurable | NOT TESTED |
| Persistent session | Configurable | NOT TESTED |
| Last Will and Testament | Yes | NOT TESTED |
| Keepalive | Yes (60s default) | NOT TESTED |
| Retained messages | Yes (status) | NOT TESTED |
| Topic pattern | `nexloza/v1/{org}/{project}/{device}/{channel}` | NOT TESTED |
| JSON payload | Yes (ArduinoJson) | NOT TESTED |

---

## 5. Security Assessment

| Check | Status | Notes |
|-------|--------|-------|
| No hardcoded credentials | **PASS** | All examples use PlatformIO build flags with placeholder values |
| NVS credential storage | **PASS** | ESP32 provisioning example stores creds in NVS |
| Captive portal provisioning | **PASS** | Credentials entered at runtime, not compiled |
| TLS support | **PARTIAL** | Code supports TLS but uses `setInsecure()` in development |
| CA certificate validation | **NOT IMPLEMENTED** | Production requires CA cert embedded in firmware |
| OTA integrity check | **IMPLEMENTED** | Firmware hash verification before applying update |
| OTA authorization | **IMPLEMENTED** | Device must authenticate to download firmware |

---

## 6. Hardware Test Plan

The following tests should be performed when physical hardware is available.

### Test Matrix

| # | Component | Test Description | Expected Result | Actual Result | Status |
|---|-----------|-----------------|-----------------|---------------|--------|
| 1 | ESP32 DevKit V1 | Compile and flash esp32-dht22 example | Firmware uploads, device boots | — | NOT TESTED |
| 2 | ESP32 DevKit V1 | WiFi connection | Connects to configured SSID within 10s | — | NOT TESTED |
| 3 | ESP32 DevKit V1 | MQTT connection | Authenticates and connects to NanoMQ | — | NOT TESTED |
| 4 | ESP32 DevKit V1 | MQTT reconnection | Reconnects within 5s after broker restart | — | NOT TESTED |
| 5 | ESP32 DevKit V1 | LWT offline detection | Bridge detects device offline within 90s | — | NOT TESTED |
| 6 | ESP8266 NodeMCU | Compile and flash esp8266-basic example | Firmware uploads, LED blinks | — | NOT TESTED |
| 7 | ESP8266 NodeMCU | WiFi + MQTT connection | Connects and authenticates | — | NOT TESTED |
| 8 | DHT22 | Read temperature | Value between -40 and 80 C, updates every 5s | — | NOT TESTED |
| 9 | DHT22 | Read humidity | Value between 0 and 100 %, updates every 5s | — | NOT TESTED |
| 10 | DHT22 | Telemetry reaches Supabase | Row inserted in `telemetry` table within 3s | — | NOT TESTED |
| 11 | PIR Motion Sensor | Detect motion | Publishes "detected" on movement | — | NOT TESTED |
| 12 | PIR Motion Sensor | No-motion timeout | Publishes "clear" after 10s inactivity | — | NOT TESTED |
| 13 | LDR | Read light level | Value 0-1023, proportional to ambient light | — | NOT TESTED |
| 14 | Relay Module | Turn on via command | Relay closes, GPIO goes HIGH | — | NOT TESTED |
| 15 | Relay Module | Turn off via command | Relay opens, GPIO goes LOW | — | NOT TESTED |
| 16 | Relay Module | Command acknowledgement | Bridge receives ack within 1s | — | NOT TESTED |
| 17 | Fan (PWM) | Set speed 0% | Fan stops | — | NOT TESTED |
| 18 | Fan (PWM) | Set speed 50% | Fan runs at half speed | — | NOT TESTED |
| 19 | Fan (PWM) | Set speed 100% | Fan runs at full speed | — | NOT TESTED |
| 20 | ESP32 Provisioning | Captive portal | Opens WiFi AP, serves config page | — | NOT TESTED |
| 21 | ESP32 OTA | Firmware update | Downloads, verifies, installs new firmware | — | NOT TESTED |
| 22 | Multi-Sensor | All sensors report | DHT22 + PIR + LDR telemetry in single payload | — | NOT TESTED |

### Required Hardware

| Component | Quantity | Estimated Cost | Purpose |
|-----------|----------|---------------|---------|
| ESP32 DevKit V1 | 2 | $8 each | Primary microcontroller |
| ESP8266 NodeMCU | 1 | $5 | Secondary MCU compatibility test |
| DHT22 | 2 | $4 each | Temperature and humidity sensor |
| PIR HC-SR501 | 1 | $2 | Motion detection |
| LDR + 10k resistor | 1 | $1 | Light level sensing |
| 5V Relay Module | 1 | $3 | Switching control |
| 5V DC Fan | 1 | $5 | PWM speed control test |
| Breadboard + jumper wires | 1 set | $5 | Prototyping |
| USB cables (Micro-USB) | 3 | $3 each | Flashing and power |
| **Total** | | **~$52** | |

---

## 7. Recommendations

1. **Immediate**: Install PlatformIO CLI and attempt compilation of all 22 examples to verify they build without errors.
2. **Short-term**: Acquire the hardware listed above (~$52) and execute the 22-point test plan.
3. **Production**: Replace `setInsecure()` with proper CA certificate validation. Embed the NanoMQ server's CA cert in the firmware or use a well-known CA.
4. **Security**: Ensure all production devices use the captive portal provisioning flow (esp32-provisioning example) rather than compiled-in credentials.
