# NexIoza MQTT Setup

## Architecture

```
ESP32/ESP8266  ──MQTT──▶  NanoMQ Broker  ◀──MQTT──  MQTT Bridge Service
                              │                           │
                              │                      ┌────┴────┐
                              │                      │ Supabase │
                              │                      │   DB     │
                              │                      └────┬────┘
                              │                           │
                         Flutter App  ◀──Realtime/REST──┘
```

## Components

### 1. NanoMQ Broker

NanoMQ is the primary MQTT broker. Configuration lives in `infra/nanomq/config/`.

**Files:**
- `nanomq.conf` — Main config (ports, auth, protocol settings)
- `pw.conf` — Static user passwords (admin, app)
- `acl.conf` — Access control rules

**Ports:**
| Port | Protocol | Purpose |
|------|----------|---------|
| 1883 | MQTT TCP | Device connections |
| 8083 | MQTT WS | WebSocket connections (Flutter web) |
| 8081 | HTTP | Management API and health checks |

### 2. MQTT Bridge Service

Located at `backend/services/mqtt-bridge/`. A Node.js service that:

1. **Relays commands**: Polls `device_commands` table for `status=pending`, publishes to MQTT
2. **Ingests telemetry**: Subscribes to `nexloza/v1/+/+/+/telemetry`, inserts into `telemetry` table
3. **Tracks acks**: Subscribes to `command-ack` topics, updates command status
4. **Device presence**: Subscribes to `status` topics, updates `devices.is_online`
5. **Auth webhook**: HTTP endpoint for NanoMQ to authenticate device connections dynamically

### 3. Topic Pattern

```
nexloza/v1/{org_id}/{project_id}/{device_id}/{channel}
```

**Channels:**
| Channel | Direction | Purpose |
|---------|-----------|---------|
| `telemetry` | Device → Bridge | Sensor readings |
| `command` | Bridge → Device | Device commands |
| `command-ack` | Device → Bridge | Command acknowledgements |
| `state` | Device → Bridge | Device state updates |
| `status` | Device → Bridge | Online/offline status |
| `config` | Bridge → Device | Configuration updates |

## Setup

### Local Development

```bash
# Start NanoMQ via Docker Compose
docker compose up -d nanomq mqtt-bridge

# Verify NanoMQ is running
curl http://localhost:8081/api/v4

# Verify bridge health
curl http://localhost:3100/health
```

### Device Authentication Flow

1. Device calls `POST /functions/v1/device-auth` with API key + secret
2. Edge Function validates credentials, returns MQTT topics
3. Device connects to NanoMQ with `username=device_id`, `password=api_secret`
4. NanoMQ forwards auth to bridge webhook (`POST /auth`)
5. Bridge verifies credentials against `device_credentials` table
6. NanoMQ allows/denies connection

### ACL Rules

- **Admin** (`nexloza_admin`): Full pub/sub access
- **App** (`nexloza_app`): Subscribe all `nexloza/v1/#`, publish to command topics
- **Devices**: Restricted to their own topic namespace via HTTP ACL webhook
- **Default**: Deny all

## Production Considerations

1. **Enable TLS**: Uncomment the `listeners.ssl` block in `nanomq.conf`
2. **Enable HTTP Auth**: Uncomment `auth.http` block in `nanomq.conf`
3. **Change passwords**: Replace defaults in `pw.conf` and `.env`
4. **Restrict CORS**: Update Edge Function CORS headers to your domain
5. **Monitor**: Use NanoMQ HTTP API for connection and message metrics
