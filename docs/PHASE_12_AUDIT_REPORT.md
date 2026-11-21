# Phase 12 Pre-Implementation Audit Report

**Date:** 2026-11-10
**Auditor:** Claude (automated)
**Purpose:** Document actual repository state before Phase 12 implementation

---

## 1. Repository State

| Item | Actual Value |
|---|---|
| Branch | `main` |
| HEAD commit | `96388c7` — Phase 11 |
| Remote status | Ahead of `origin/main` by 1 commit (not pushed) |
| Working tree | Clean |
| Tests | **977 passing** (verified) |
| Analyzer | **0 issues** (verified) |
| Android build | Successful |
| Web build | Successful |

## 2. Device Architecture

### Device Entity
- Fields: id, projectId, name, deviceType, hardwarePlatform, isOnline, lastSeenAt, isVirtual, metadata
- HardwarePlatform enum: esp32, esp8266, raspberryPi, arduino, genericMqtt, other

### Actuator Model (16 types)
relay, light, fan, pump, motor, servo, buzzer, switch, smartPlug, valve, heater, cooler, lock, rgbLed, display, custom

### Control Types (6)
toggle, slider, numeric, multiLevel, color, custom

### ActuatorDefinition
Key fields: commandKey, minValue, maxValue, step, currentState (Map), safetyLimits (Map), isActive, isOn getter, currentValue getter

### Sensor Model (24 types)
temperature, humidity, pressure, gas, smoke, motion, ultrasonic, waterLevel, soilMoisture, light, sound, vibration, current, voltage, energy, gps, airQuality, ph, flowRate, weight, color, uv, magnetic, custom

### SensorDefinition
Key fields: telemetryKey, unit, thresholds (warning/critical low/high), isActive

## 3. Command Service

`CommandRepository.sendCommand()` → calls `device-command` edge function → returns command + MQTT topic → publishes to MQTT → ack returns via `command-ack` topic → status updated in DB.

Command status lifecycle: pending → sent → acknowledged → executed (or failed/timeout).

**Critical:** External assistants must use the same command service, not bypass it.

## 4. Digital Twin

`DigitalTwinState`: reportedState, desiredState, reportedVersion, desiredVersion, syncStatus (synced/pending/failed/stale), getMismatches().

Twin repo: getState, updateReported, updateDesired, setSyncStatus, watchState.

## 5. MQTT Infrastructure

Topic pattern: `nexloza/v1/{org_id}/{project_id}/{device_id}/{channel}`
Channels: telemetry, command, command-ack, state, status, config
Auth: device_id as username, api_key as password. NanoMQ ACL enforced.

## 6. Authentication

Supabase GoTrueClient with email/password. No OAuth provider login. No account-linking infrastructure.
**Phase 12 needs:** New OAuth authorization code flow for Alexa/Google account linking.

## 7. Existing Integrations Framework

IntegrationType enum: webhook, mqtt, httpApi, slack, email, telegram, custom.
IntegrationRepository: CRUD for project-level integrations.
**No Alexa/Google Home types present.** Need to extend or build alongside.

## 8. Current Packages

- `permission_handler: ^11.3.1` — present, can handle microphone
- `mqtt_client: ^10.6.0` — MQTT client
- **No speech_to_text, flutter_tts, or voice packages**

## 9. Android Permissions

No RECORD_AUDIO or speech recognition permissions declared.

## 10. Navigation

104 route constants. 5-tab shell (Home/Devices/Automations/Analytics/Settings). Existing `RouteNames.integrations` route.

## 11. Existing Voice/Speech Code

**None.** Grep for voice/speech/alexa/google_home across all .dart files returned zero functional matches.

## 12. Phase 12 Capability Mapping Plan

| ActuatorType | ControlType | Voice Capability | Alexa Interface | Google Trait |
|---|---|---|---|---|
| light | toggle | Power on/off | PowerController | OnOff |
| light | slider | Brightness | BrightnessController | Brightness |
| rgbLed | color | Color control | ColorController | ColorSetting |
| fan | slider | Fan speed | PercentageController | FanSpeed |
| smartPlug | toggle | Power on/off | PowerController | OnOff |
| relay | toggle | Power on/off | PowerController | OnOff |
| switch | toggle | Power on/off | PowerController | OnOff |
| heater | toggle/slider | Thermostat mode | ThermostatController | TemperatureSetting |
| cooler | toggle/slider | Thermostat mode | ThermostatController | TemperatureSetting |
| lock | toggle | Lock/unlock | LockController | LockUnlock |
| valve | toggle | Open/close | PowerController | OpenClose |
| Sensors | read-only | Temperature/humidity query | TemperatureSensor | TemperatureControl |

## 13. Key Design Decisions

1. **speech_to_text** package for STT (well-maintained, Android+iOS+Web, MIT license)
2. **flutter_tts** package for TTS (Android+iOS+Web, BSD license)
3. Intent resolution works without Grok — deterministic parser first, Grok optional
4. OAuth authorization code flow via new Supabase edge functions
5. Shared VoiceDeviceAdapter for all three entry points
6. External assistants use existing command service, never direct MQTT
7. Virtual devices hidden from external assistants by default
