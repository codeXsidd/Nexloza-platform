# NexIoza Production Deployment Guide

Step-by-step instructions for deploying the NexIoza IoT platform to production.

---

## Prerequisites

| Tool | Version | Purpose |
|------|---------|---------|
| Node.js | 20+ | MQTT bridge, Supabase CLI |
| Flutter | 3.47+ | App builds |
| Dart | 3.13+ | Included with Flutter |
| Docker | 24+ | NanoMQ, MQTT bridge containers |
| Supabase CLI | 3.x | Database migrations, function deploys |
| PlatformIO | 6+ | Firmware compilation (optional) |
| keytool | JDK 17+ | Android keystore generation |

---

## 1. Supabase Cloud Setup

### 1.1 Create Project

1. Go to [supabase.com/dashboard](https://supabase.com/dashboard)
2. Create a new project (note the project reference ID)
3. Save the following from Project Settings > API:
   - **Project URL** (e.g., `https://xxxxx.supabase.co`)
   - **anon/public key** (safe for client-side use)
   - **service_role key** (server-side only, never expose to clients)

### 1.2 Link and Push Migrations

```bash
# Install Supabase CLI
npm install -g supabase

# Initialize and link
cd nexloza
supabase init       # if not already done
supabase link --project-ref <your-project-ref>

# Push all 29 migrations
supabase db push --remote --yes
```

Verify:
```bash
supabase migration list --remote
```

All 29 migrations should show both local and remote columns populated.

### 1.3 Deploy Edge Functions

```bash
supabase functions deploy --remote --yes
```

This deploys all 16 functions. Verify in the Supabase dashboard under Edge Functions — all should show status ACTIVE.

### 1.4 Configure Edge Function Secrets

Set the following secrets via the Supabase dashboard (Project Settings > Edge Functions > Secrets) or CLI:

```bash
# Required
supabase secrets set CORS_ALLOWED_ORIGIN=https://your-production-domain.com

# AI — Grok (optional)
supabase secrets set XAI_API_KEY=xai-your-key

# AI — Bedrock (optional)
supabase secrets set AWS_ACCESS_KEY_ID=your-key
supabase secrets set AWS_SECRET_ACCESS_KEY=your-secret
supabase secrets set BEDROCK_REGION=us-east-1
```

### 1.5 Storage Buckets

Storage buckets (`avatars`, `project-images`, `firmware`) are created automatically by migration 00029. No manual setup required.

Verify in the Supabase dashboard under Storage — three buckets should be listed.

### 1.6 Authentication Settings

Configure in the Supabase dashboard under Authentication > Settings:

- **Site URL**: `https://your-production-domain.com`
- **Redirect URLs**: add your app's deep link URLs
- **Email confirmations**: enable for production
- **Rate limiting**: configure per your needs

---

## 2. MQTT Broker Deployment

### 2.1 TLS Certificate Generation

Generate certificates before deployment:

```bash
# Self-signed (development/staging)
mkdir -p infra/nanomq/certs
openssl req -x509 -nodes -days 365 \
  -newkey rsa:2048 \
  -keyout infra/nanomq/certs/server.key \
  -out infra/nanomq/certs/server.crt \
  -subj "/CN=mqtt.your-domain.com"
cp infra/nanomq/certs/server.crt infra/nanomq/certs/ca.crt

# Production: use Let's Encrypt or a trusted CA
```

### 2.2 Deploy NanoMQ

Use the production configuration:

```bash
# Copy production config
cp infra/nanomq/config/nanomq.prod.conf infra/nanomq/config/nanomq.conf

# Set the HTTP API password
export NANOMQ_HTTP_PASSWORD=your-secure-password

# Start with Docker Compose (NanoMQ + MQTT Bridge)
docker compose up -d nanomq mqtt-bridge
```

Production ports:
| Port | Protocol | Purpose |
|------|----------|---------|
| 1883 | MQTT TCP | Internal only (Docker network) |
| 8883 | MQTTS | External devices (TLS encrypted) |
| 8083 | MQTT WS | Internal WebSocket |
| 8084 | MQTT WSS | External WebSocket (TLS encrypted) |
| 8081 | HTTP | NanoMQ management API |

### 2.3 Verify Broker Health

```bash
# NanoMQ health
curl http://localhost:8081/api/v4/brokers -u admin:your-password

# MQTT Bridge health
curl http://localhost:3100/health
```

Expected bridge health response:
```json
{
  "status": "ok",
  "mqtt": "connected",
  "uptime": 123.45,
  "metrics": {
    "telemetryIngested": 0,
    "commandsSent": 0,
    "commandAcks": 0,
    "authRequests": 0,
    "authDenied": 0,
    "errors": 0,
    "startedAt": "2026-11-22T00:00:00.000Z"
  }
}
```

---

## 3. MQTT Bridge Deployment

### 3.1 Environment Variables

Create `.env` in `backend/services/mqtt-bridge/`:

```env
SUPABASE_URL=https://xxxxx.supabase.co
SUPABASE_SERVICE_ROLE_KEY=your-service-role-key
MQTT_BROKER_URL=mqtt://nanomq:1883
MQTT_USERNAME=nexloza_admin
MQTT_PASSWORD=your-mqtt-admin-password
AUTH_PORT=3100
COMMAND_POLL_INTERVAL_MS=2000
```

### 3.2 Docker Deployment

```bash
# Build and start
docker compose up -d mqtt-bridge

# Check logs
docker logs nexloza-mqtt-bridge -f

# Verify health
curl http://localhost:3100/health
```

### 3.3 Standalone Deployment (without Docker)

```bash
cd backend/services/mqtt-bridge
npm install --production
node src/index.js
```

For process management, use PM2:
```bash
npm install -g pm2
pm2 start src/index.js --name nexloza-mqtt-bridge
pm2 save
```

---

## 4. Flutter App Build

### 4.1 Web Build

```bash
cd app
flutter build web \
  --dart-define=SUPABASE_URL=https://xxxxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=your-anon-key
```

Output: `app/build/web/` — deploy to any static hosting.

### 4.2 Android APK Build

```bash
cd app
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://xxxxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=your-anon-key
```

Output: `app/build/app/outputs/flutter-apk/app-release.apk`

### 4.3 Android App Bundle (AAB)

```bash
flutter build appbundle --release \
  --dart-define=SUPABASE_URL=https://xxxxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=your-anon-key
```

Output: `app/build/app/outputs/bundle/release/app-release.aab`

---

## 5. Android Release Signing

### 5.1 Generate Keystore

```bash
keytool -genkey -v \
  -keystore nexloza-release.keystore \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias nexloza
```

Store the keystore file **outside** the repository. Back it up securely — losing it means you cannot update published apps.

### 5.2 Configure key.properties

Copy the example and fill in your values:

```bash
cp app/android/key.properties.example app/android/key.properties
```

Edit `app/android/key.properties`:
```properties
storePassword=your-keystore-password
keyPassword=your-key-password
keyAlias=nexloza
storeFile=../nexloza-release.keystore
```

The `storeFile` path is relative to the `app/android/app/` directory.

### 5.3 Verify Signing

```bash
cd app
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://xxxxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=your-anon-key

# Verify signature
keytool -printcert -jarfile build/app/outputs/flutter-apk/app-release.apk
```

---

## 6. CORS Configuration

After deployment, set the production origin in Supabase Edge Function secrets:

```bash
supabase secrets set CORS_ALLOWED_ORIGIN=https://your-production-domain.com
```

For multiple origins (e.g., web + subdomain), update `_shared/cors.ts` to parse a comma-separated list.

Native Flutter apps (Android/iOS) do not send `Origin` headers, so CORS restrictions only affect web browser requests.

---

## 7. Environment Variables Reference

### Supabase Edge Functions

| Variable | Required | Description |
|----------|----------|-------------|
| `SUPABASE_URL` | Auto | Set automatically by Supabase |
| `SUPABASE_SERVICE_ROLE_KEY` | Auto | Set automatically by Supabase |
| `CORS_ALLOWED_ORIGIN` | Yes | Production web domain |
| `XAI_API_KEY` | Optional | Grok AI provider key |
| `AWS_ACCESS_KEY_ID` | Optional | Bedrock AI access key |
| `AWS_SECRET_ACCESS_KEY` | Optional | Bedrock AI secret key |
| `BEDROCK_REGION` | Optional | AWS region (default: us-east-1) |

### MQTT Bridge

| Variable | Required | Default | Description |
|----------|----------|---------|-------------|
| `SUPABASE_URL` | Yes | — | Supabase project URL |
| `SUPABASE_SERVICE_ROLE_KEY` | Yes | — | Service role key |
| `MQTT_BROKER_URL` | No | `mqtt://localhost:1883` | Broker connection URL |
| `MQTT_USERNAME` | No | `nexloza_admin` | MQTT username |
| `MQTT_PASSWORD` | No | — | MQTT password |
| `AUTH_PORT` | No | `3100` | HTTP webhook port |
| `COMMAND_POLL_INTERVAL_MS` | No | `2000` | Command polling interval |

### Flutter App (dart-defines)

| Variable | Required | Default | Description |
|----------|----------|---------|-------------|
| `SUPABASE_URL` | Yes | `http://localhost:54321` | Supabase project URL |
| `SUPABASE_ANON_KEY` | Yes | — | Supabase anon/public key |
| `MQTT_HOST` | No | `localhost` | MQTT broker host |
| `MQTT_PORT` | No | `1883` | MQTT broker port |
| `BEDROCK_REGION` | No | `us-east-1` | AWS Bedrock region |

---

## 8. Health Checks and Monitoring

### Supabase

- **Dashboard**: https://supabase.com/dashboard/project/your-project-ref
- **REST health**: `GET https://xxxxx.supabase.co/rest/v1/` (returns 200)
- **Auth health**: `GET https://xxxxx.supabase.co/auth/v1/health`
- **Edge Function logs**: Supabase Dashboard > Edge Functions > Logs

### MQTT

- **NanoMQ API**: `GET http://host:8081/api/v4/brokers`
- **Bridge health**: `GET http://host:3100/health`
- **Bridge metrics**: `GET http://host:3100/metrics`
- **Bridge logs**: `docker logs nexloza-mqtt-bridge`

### Flutter App

- Analyzer: `flutter analyze` (should return 0 issues)
- Tests: `flutter test` (should pass all 1,226 tests)
- Build: `flutter build apk --release` (should succeed)

---

## 9. Production Checklist

| Step | Required | Status |
|------|----------|--------|
| Supabase project created | Yes | Done |
| Migrations pushed (29/29) | Yes | Done |
| Edge Functions deployed (16/16) | Yes | Done |
| Storage buckets created (3/3) | Yes | Done |
| `CORS_ALLOWED_ORIGIN` set | Yes | TODO |
| Email confirmations enabled | Yes | TODO |
| NanoMQ deployed with TLS | Yes | TODO |
| TLS certificates generated | Yes | TODO |
| MQTT bridge deployed | Yes | TODO |
| Android keystore generated | Yes (for Android) | TODO |
| `key.properties` configured | Yes (for Android) | TODO |
| AI provider key configured | Optional | TODO |
| Firebase credentials configured | Optional | TODO |
| Monitoring/alerting set up | Recommended | TODO |
