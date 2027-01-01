# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.2.0] - 2026-11-22

### Added

- **Supabase Cloud Deployment** — 29 migrations applied to production, 16 edge functions deployed, 3 storage buckets created with RLS
- **MQTT Bridge Service** — persistent Node.js service with command relay, telemetry ingestion, device auth webhook, graceful shutdown, retry logic, duplicate detection, metrics endpoint
- **NanoMQ HTTP Auth Webhook** — dynamic per-device MQTT authentication via device_credentials table with timing-safe comparison
- **AWS SigV4 Signing** — Bedrock AI assistant now properly signs requests with AWS Signature V4
- **SQLite Offline Cache** — 6 local tables (projects, devices, dashboards, telemetry, pending commands, sync metadata) via sqflite
- **App Logo** — custom NexIoza branding across Android (adaptive icon), iOS, Web, splash, and login screens
- **iOS Privacy Descriptions** — 5 NS*UsageDescription entries for microphone, speech, camera, photos, network
- **Shared CORS Module** — environment-based origin control via `CORS_ALLOWED_ORIGIN` for all edge functions
- **Storage Buckets** — avatars (public, 2MB), project-images (public, 5MB), firmware (private, 50MB) with RLS policies
- **NanoMQ Production Config** — TLS on 8883, WSS on 8084, persistent sessions, auth webhook, rate limits
- **Android Release Signing** — key.properties-based signing config with fallback to debug for development
- **MQTT Device Simulator** — E2E test tool with multi-device support, sensor simulation, disconnect/reconnect testing
- **Alexa Smart Home** — full fulfillment handler: AcceptGrant, Discovery, PowerController, BrightnessController, PercentageController, ReportState
- **Google Home Cloud-to-Cloud** — full fulfillment handler: SYNC, QUERY, EXECUTE, DISCONNECT with OnOff, Brightness, Color, FanSpeed, Lock, Thermostat traits

### Changed

- Version bumped to 0.2.0+2
- NanoMQ replaces EMQX as the primary MQTT broker (EMQX still available via Docker profile)
- Docker Compose: added mqtt-bridge service, fixed inbucket port conflict (54324 → 54328), now 11 services
- README rewritten with correct branding, NanoMQ references, complete feature list
- Web manifest and index.html updated with NexIoza branding and descriptions
- CI workflow validates all 7 edge functions and mqtt-bridge service
- All 16 edge functions use shared CORS module instead of hardcoded wildcard

### Fixed

- 63 Dart files reformatted to pass `dart format --set-exit-if-changed`
- 9 `curly_braces_in_flow_control_structures` lint issues
- Replaced all empty `onPressed: () {}` callbacks with actionable feedback
- Bedrock API calls no longer return 403 (was missing SigV4 signing)
- Migration 00023: `update_updated_at_column()` → `update_updated_at()` (function name mismatch)
- Migration 00027: `user_id` → `created_by` in api_usage_logs RLS policy (column name mismatch)

### Security

- Removed CORS wildcard (`*`) from all 16 edge functions
- Added environment-based CORS origin control (`CORS_ALLOWED_ORIGIN`)
- Configured Android release signing (key.properties, gitignored)
- Created NanoMQ production config with TLS and auth webhooks
- MQTT bridge uses timing-safe credential comparison
- All 56 tables retain Row Level Security with 148+ policies

## [0.1.0] - 2024-11-07

### Added

- Flutter application foundation with Material 3 theming (light/dark)
- Feature-first clean architecture with Riverpod and GoRouter
- Authentication module (login, register, forgot password, email verification)
- Multi-project management with organizations and invitations
- Device management (registration, pairing, provisioning, status tracking)
- Dashboard builder with 20+ widget types and real-time data binding
- Visual rule engine with 42 node types and automation builder
- Alarm engine with escalation policies and notification outbox
- Virtual device simulator for testing without hardware
- AI assistant with Grok (xAI) and AWS Bedrock dual-provider support
- Voice control with native speech-to-text and TTS
- Alexa Smart Home and Google Home Cloud-to-Cloud scaffolds
- Device fleet management with geolocation and data analytics
- Audit trail and activity logging
- OTA firmware deployment management
- Data pipeline with 7 processing stages
- RBAC with 7 roles and 12 granular permissions
- Usage analytics and billing interfaces
- Push notifications with 5 channels and task scheduling
- API gateway with rate limiting and SDK portal (8 languages)
- Security module: 2FA, session management, GDPR compliance
- App health monitoring with performance metrics and error reporting
- Supabase backend: 56 tables, 25 migrations, RLS on all tables, 7 Edge Functions
- ESP32/ESP8266 Arduino SDK with 22 firmware examples
- Docker Compose local development stack (10 services)
- GitHub Actions CI/CD pipeline
- Apache 2.0 license with NOTICE file
- 100+ documentation files
