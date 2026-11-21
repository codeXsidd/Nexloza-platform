# NexIoza Troubleshooting

## Common Issues

### App won't start / blank screen

**Cause**: Supabase URL or anon key not configured.

**Fix**: Pass dart-defines when running:
```bash
flutter run \
  --dart-define=SUPABASE_URL=http://localhost:54321 \
  --dart-define=SUPABASE_ANON_KEY=your-anon-key
```

### MQTT devices can't connect

**Cause**: NanoMQ rejects connections from unknown users.

**Fix**:
1. Ensure the mqtt-bridge service is running: `curl http://localhost:3100/health`
2. Enable the HTTP auth webhook in `infra/nanomq/config/nanomq.conf`
3. Verify device credentials exist in `device_credentials` table

### AI assistant returns "not configured"

**Cause**: Missing API keys for the selected provider.

**Fix**:
- For Grok: Set `XAI_API_KEY` in Supabase Edge Function secrets
- For Bedrock: Set `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, and `BEDROCK_REGION`

### Docker Compose port conflicts

**Default ports used:**
| Port | Service |
|------|---------|
| 54321 | Supabase Auth |
| 54322 | PostgreSQL |
| 54323 | PostgREST |
| 54324 | Realtime |
| 54325 | Storage |
| 54326 | Studio |
| 54328 | Inbucket |
| 1883 | MQTT TCP |
| 8083 | MQTT WebSocket |
| 3100 | MQTT Bridge |

Override any port via environment variables in `.env`.

### Flutter analyze shows issues

Run `dart format .` in the `app/` directory first, then `flutter analyze`.

### Tests fail on first run

Ensure `flutter pub get` has been run. Some tests require the sqflite FFI setup:
```bash
cd app
flutter pub get
flutter test
```

## Logs

- **Flutter**: `flutter logs`
- **NanoMQ**: `docker logs nexloza-nanomq`
- **MQTT Bridge**: `docker logs nexloza-mqtt-bridge`
- **Supabase**: `docker logs nexloza-auth` / `nexloza-rest` / `nexloza-realtime`
- **PostgreSQL**: `docker logs nexloza-postgres`
