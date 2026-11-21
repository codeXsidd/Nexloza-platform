# NexIoza Architecture

## System Overview

```
┌──────────────────────────────────────────────────────────────┐
│                     Flutter Application                       │
│  ┌─────────┐ ┌──────────┐ ┌───────────┐ ┌───────────────┐  │
│  │  Auth    │ │ Devices  │ │ Dashboard │ │ Automation    │  │
│  │  Module  │ │ Module   │ │ Builder   │ │ Engine        │  │
│  └────┬────┘ └────┬─────┘ └─────┬─────┘ └──────┬────────┘  │
│       │           │              │               │           │
│  ┌────┴───────────┴──────────────┴───────────────┴────────┐  │
│  │              Riverpod State Management                  │  │
│  └────────────────────────┬───────────────────────────────┘  │
│                           │                                   │
│  ┌──────────────┐  ┌─────┴──────┐  ┌──────────────────────┐ │
│  │ SQLite Cache │  │ Supabase   │  │ MQTT Client          │ │
│  │ (Offline)    │  │ Client     │  │ (mqtt_client)        │ │
│  └──────────────┘  └─────┬──────┘  └──────────┬───────────┘ │
└───────────────────────────┼────────────────────┼─────────────┘
                            │                    │
                     ┌──────┴──────┐      ┌──────┴──────┐
                     │  Supabase   │      │   NanoMQ    │
                     │  Backend    │      │   Broker    │
                     │             │      │             │
                     │ • Auth      │      │ • TCP 1883  │
                     │ • REST API  │      │ • WS  8083  │
                     │ • Realtime  │      │ • Auth hook │
                     │ • Storage   │      └──────┬──────┘
                     │ • Edge Fns  │             │
                     └──────┬──────┘      ┌──────┴──────┐
                            │             │ MQTT Bridge │
                            └─────────────│ Service     │
                                          │             │
                                          │ • Cmd relay │
                                          │ • Telemetry │
                                          │ • Auth hook │
                                          └─────────────┘
```

## Flutter Application

**Pattern**: Feature-first architecture with repository pattern.

- **State**: Riverpod (StateNotifierProvider, FutureProvider)
- **Navigation**: GoRouter with named routes
- **Error Handling**: `Result<T>` sealed class with `Success`/`ResultFailure`
- **Data Flow**: Screen → Provider → Repository → Supabase/MQTT

**37 feature modules** under `app/lib/features/`:
ai_assistant, alarms, analytics, api_gateway, app_health, audit, authentication, automations, billing, dashboards, data_pipeline, developer_tools, device_studio, device_templates, devices, firmware, fleet, home, integrations, invitations, notifications, organizations, profiles, projects, provisioning, push, rbac, realtime, rule_engine, scenes, scheduling, sdk_portal, security, settings, usage, virtual_devices, voice

## Database

**56 PostgreSQL tables** with Row Level Security on every table. Key relationships:

```
organizations ─┬─ organization_members ── profiles (auth.users)
               └─ projects ─┬─ project_members
                             ├─ devices ─┬─ device_credentials
                             │           ├─ sensor_definitions
                             │           ├─ actuator_definitions
                             │           ├─ telemetry
                             │           └─ device_commands
                             ├─ dashboards ── dashboard_widgets
                             ├─ automations
                             └─ alarms
```

## MQTT Data Flow

**Device → Dashboard**:
1. ESP32 publishes telemetry to `nexloza/v1/{org}/{project}/{device}/telemetry`
2. MQTT Bridge subscribes, inserts into `telemetry` table
3. Supabase Realtime notifies Flutter app
4. Dashboard widget updates in real-time

**Dashboard → Device**:
1. User taps control widget in Flutter
2. Flutter calls `device-command` Edge Function
3. Edge Function inserts command into `device_commands` (status: pending)
4. MQTT Bridge polls pending commands, publishes to MQTT
5. Device receives command, executes, publishes ack
6. MQTT Bridge updates command status to completed

## Security Model

- **Authentication**: Supabase Auth (email/password, OAuth)
- **Authorization**: RLS policies enforce organization/project isolation
- **MQTT Auth**: Per-device credentials verified via HTTP webhook
- **MQTT ACL**: Device-scoped topic access via HTTP ACL webhook
- **API Keys**: Device API key + secret hash stored in `device_credentials`
