<p align="center">
  <img src="app/assets/images/nexloza_logo.png" alt="NexIoza Logo" width="200" />
</p>

<h1 align="center">NexIoza</h1>

<p align="center">
  <strong>One Platform. Unlimited IoT Possibilities.</strong>
</p>

<p align="center">
  <a href="https://github.com/codeXsidd/Nexloza-platform/actions"><img src="https://github.com/codeXsidd/Nexloza-platform/actions/workflows/ci.yml/badge.svg" alt="CI" /></a>
  <a href="https://github.com/codeXsidd/Nexloza-platform/blob/main/LICENSE"><img src="https://img.shields.io/github/license/codeXsidd/Nexloza-platform" alt="License" /></a>
  <a href="https://flutter.dev"><img src="https://img.shields.io/badge/Flutter-3.47+-02569B?logo=flutter" alt="Flutter" /></a>
  <a href="https://supabase.com"><img src="https://img.shields.io/badge/Supabase-Backend-3ECF8E?logo=supabase" alt="Supabase" /></a>
  <a href="https://nanomq.io"><img src="https://img.shields.io/badge/NanoMQ-MQTT-00B4D8" alt="MQTT" /></a>
</p>

---

## What is NexIoza?

NexIoza is an open-source, universal IoT platform that lets anyone create and manage multiple independent IoT projects — smart home, agriculture, industrial monitoring, energy metering, and more — from a single application.

Think of it as **Blynk + IFTTT + Home Assistant + AWS IoT**, fully open-source and self-hostable.

## Features

### Core Platform
- **Multi-Organization & Multi-Project** — Isolated data, devices, dashboards, and team members per project
- **Universal Device Support** — ESP32, ESP8266, Raspberry Pi, Arduino, and any MQTT-compatible device
- **Role-Based Access Control** — 7 platform roles with 12 granular permissions per organization

### Real-Time IoT
- **MQTT Telemetry** — Live sensor data via NanoMQ with QoS 0/1/2, persistent sessions, and LWT
- **MQTT Bridge Service** — Relays commands from Supabase to MQTT, persists telemetry, handles device auth
- **Device Commands** — Send commands to devices with acknowledgement tracking and expiry
- **Online/Offline Detection** — Automatic device presence via Last Will and Testament

### Dashboards & Visualization
- **Dynamic Dashboard Builder** — Drag-and-drop widgets: gauges, charts, switches, sliders, maps, and 20+ widget types
- **Real-Time Widgets** — Live-updating charts, device status, telemetry feeds
- **Historical Analytics** — Time-series data, trends, aggregations, and data export (CSV/JSON)

### Automation & Intelligence
- **Visual Rule Engine** — 42 node types with if/then, AND/OR conditions, thresholds, time triggers, and webhooks
- **Alarm Engine** — Configurable alarms with escalation policies and notification outbox
- **Task Scheduling** — Cron-based and one-shot scheduled device actions
- **AI Assistant** — Grok (xAI) as optional in-app AI provider with BYOK; AWS Bedrock for development

### Voice & Integrations
- **Voice Control** — Native speech-to-text with device command mapping
- **Alexa Smart Home** — Skill scaffold with OAuth, device discovery, and control (requires Amazon Developer Console)
- **Google Home** — Cloud-to-Cloud scaffold with SYNC/QUERY/EXECUTE (requires Google Developer Console)
- **Webhooks** — HMAC-signed webhook handler for external integrations

### Device Ecosystem
- **Arduino SDK** — C++ library for ESP32/ESP8266 with WiFi provisioning, MQTT, sensors, actuators, and OTA
- **22 Firmware Examples** — Ready-to-flash projects for common sensor/actuator configurations
- **Virtual Device Simulator** — Built-in simulator for testing without physical hardware
- **Device Fleet Management** — Groups, geolocation, bulk operations, health monitoring

### Security & Compliance
- **Row Level Security** — RLS on all 56 PostgreSQL tables
- **MQTT Authentication** — Per-device credentials with dynamic auth webhook
- **2FA Configuration** — TOTP, SMS, and email second factor
- **GDPR Compliance** — Data export, deletion, anonymization, and consent tracking
- **Audit Trail** — Complete activity logging across all operations

### Offline & Mobile
- **SQLite Offline Cache** — 6 local tables for projects, devices, dashboards, telemetry, and pending commands
- **Background Sync** — Automatic reconnection and command queue replay
- **Push Notifications** — 5 notification channels with device token management

## Tech Stack

| Layer | Technology |
|---|---|
| Mobile & Web | Flutter 3.47, Dart 3.13, Riverpod, GoRouter, Material 3 |
| Backend | Supabase (PostgreSQL + RLS, Auth, Realtime, Edge Functions, Storage) |
| IoT Communication | MQTT 3.1.1/5 via NanoMQ, WebSockets, MQTT Bridge Service |
| AI | Grok (xAI) — optional in-app AI; AWS Bedrock — development only |
| Voice | Native speech-to-text/TTS; Alexa & Google Home scaffolds |
| Firmware | Arduino C++ SDK (ESP32/ESP8266), 22 examples, PlatformIO |
| Infrastructure | Docker Compose (11 services), GitHub Actions CI/CD |

## Quick Start

### Prerequisites

- [Flutter](https://flutter.dev/docs/get-started/install) 3.47+
- [Docker](https://docs.docker.com/get-docker/) & Docker Compose
- Git

### 1. Clone the Repository

```bash
git clone https://github.com/codeXsidd/nexloza.git
cd nexloza
```

### 2. Configure Environment

```bash
cp .env.example .env
# Edit .env with your Supabase, MQTT, and optional AI credentials
```

### 3. Start Backend Services

```bash
docker compose up -d
```

This starts PostgreSQL, Supabase services (Auth, REST, Realtime, Storage, Studio), NanoMQ MQTT broker, and the MQTT bridge service.

### 4. Run Database Migrations

```bash
cd backend/supabase
supabase db push
```

Or apply migrations manually in order from `backend/supabase/migrations/`.

### 5. Run the App

```bash
cd app
flutter pub get
flutter run
```

## Architecture

```
nexloza/
├── app/                        # Flutter application
│   └── lib/
│       ├── core/               # Theme, routing, constants, services
│       ├── features/           # 37 feature-first modules
│       ├── shared/             # Shared widgets, models, providers
│       └── routing/            # GoRouter configuration
├── backend/
│   ├── supabase/
│   │   ├── migrations/         # 25 PostgreSQL migrations with RLS
│   │   └── functions/          # 7 Supabase Edge Functions
│   └── services/
│       └── mqtt-bridge/        # MQTT bridge (command relay + device auth)
├── firmware/
│   ├── nexloza-sdk/            # Arduino C++ device SDK
│   └── examples/               # 22 ready-to-flash examples
├── infra/
│   └── nanomq/                 # NanoMQ broker configuration
├── integrations/               # Alexa, Google Home, webhooks
├── docs/                       # 100+ documentation files
└── docker-compose.yml          # 11-service local development stack
```

## Edge Functions

| Function | Purpose |
|---|---|
| `device-auth` | Validates device API key/secret, returns MQTT topics |
| `telemetry-ingest` | Batch telemetry ingestion with rate limiting |
| `device-command` | Creates device commands with MQTT topic routing |
| `ai-assistant` | Grok/Bedrock AI with conversation history and project context |
| `automation-engine` | Graph-based rule execution with loop protection |
| `alarm-processor` | Alarm escalation, notification outbox, quiet hours |
| `webhook-handler` | HMAC-signed external webhook processing |

## Documentation

- [Architecture](docs/ARCHITECTURE.md)
- [Installation](docs/INSTALLATION.md)
- [Supabase Setup](docs/SUPABASE_SETUP.md)
- [MQTT Setup](docs/MQTT_SETUP.md)
- [Firmware Guide](docs/FIRMWARE_GUIDE.md)
- [Security Policy](SECURITY.md)
- [Contributing Guide](CONTRIBUTING.md)
- [Troubleshooting](docs/TROUBLESHOOTING.md)

## Contributing

We welcome contributions! Please read our [Contributing Guide](CONTRIBUTING.md) and [Code of Conduct](CODE_OF_CONDUCT.md) before submitting a pull request.

## License

NexIoza is released under the [Apache License 2.0](LICENSE).

---

<p align="center">Built with purpose by the NexIoza community.</p>
