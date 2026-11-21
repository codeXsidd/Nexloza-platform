# NexIoza Supabase Setup

## Local Development (Docker Compose)

The `docker-compose.yml` includes all Supabase components:

| Service | Port | Purpose |
|---------|------|---------|
| postgres | 54322 | PostgreSQL database |
| auth | 54321 | GoTrue authentication |
| rest | 54323 | PostgREST API |
| realtime | 54324 | Supabase Realtime |
| storage | 54325 | File storage API |
| studio | 54326 | Dashboard UI |
| meta | 54327 | pg-meta |
| inbucket | 54328 | Email testing UI |

```bash
docker compose up -d
```

## Database Migrations

25 migration files in `backend/supabase/migrations/` (00001–00028, gap at 21–23):

| Migration | Tables Created |
|-----------|---------------|
| 00001 | profiles |
| 00002 | organizations, organization_members |
| 00003 | projects, project_members |
| 00004 | devices, device_credentials, device_groups, device_group_members |
| 00005 | sensor_definitions, actuator_definitions |
| 00006 | telemetry, device_commands, command_results |
| 00007 | dashboards, dashboard_widgets |
| 00008 | automations, automation_triggers, automation_conditions, automation_actions, automation_executions |
| 00009 | scenes, scene_actions |
| 00010 | notifications, notification_preferences |
| 00011 | integrations, integration_events |
| 00012 | ai_conversations, ai_messages |
| 00013 | audit_logs |
| 00014 | firmware_versions, ota_deployments |
| 00015 | validation fixes, triggers, helper functions |
| 00016 | invitations |
| 00017 | dashboard_phase6 updates |
| 00018 | virtual_devices, device_twin_state |
| 00019 | rule_versions, rule_events |
| 00020 | alarms, alarm_configurations, alarm_activity, escalation_policies, escalation_stages, escalation_tasks, notification_outbox |
| 00024 | data_pipelines, provisioning_requests, provisioning_templates |
| 00025 | role_assignments, usage_records, billing_info |
| 00026 | push_notifications, device_tokens, scheduled_tasks, schedule_executions |
| 00027 | api_endpoints, api_usage_logs |
| 00028 | user_sessions, gdpr_requests |

**Total: 56 tables, 148 RLS policies, 65+ indexes, 14 database functions, 19 triggers.**

Apply via Supabase CLI:
```bash
cd backend/supabase
supabase db push
```

Or manually in order:
```bash
for f in backend/supabase/migrations/*.sql; do
  psql -h localhost -p 54322 -U postgres -d postgres -f "$f"
done
```

## Edge Functions

7 Edge Functions in `backend/supabase/functions/`:

| Function | Auth | Purpose |
|----------|------|---------|
| device-auth | API key/secret | Validate device credentials, return MQTT topics |
| telemetry-ingest | API key/secret | Batch telemetry ingestion with rate limiting |
| device-command | JWT | Create pending device commands |
| ai-assistant | JWT | AI chat with Grok/Bedrock and project context |
| automation-engine | JWT | Graph-based rule engine execution |
| alarm-processor | JWT | Alarm escalation and notification processing |
| webhook-handler | Service role | HMAC-signed webhook processing |

Deploy:
```bash
supabase functions deploy device-auth
supabase functions deploy telemetry-ingest
# ... repeat for each function
```

## Required Environment Secrets

Set these in your Supabase project settings or via CLI:

```bash
supabase secrets set SUPABASE_URL=your-url
supabase secrets set SUPABASE_ANON_KEY=your-anon-key
supabase secrets set SUPABASE_SERVICE_ROLE_KEY=your-service-role-key

# Optional — AI
supabase secrets set XAI_API_KEY=your-grok-key
supabase secrets set AWS_ACCESS_KEY_ID=your-aws-key
supabase secrets set AWS_SECRET_ACCESS_KEY=your-aws-secret
```

## Storage Buckets

Create 3 storage buckets in Supabase Studio or via SQL:

```sql
INSERT INTO storage.buckets (id, name, public) VALUES
  ('avatars', 'avatars', true),
  ('project-images', 'project-images', true),
  ('firmware', 'firmware', false);
```

## Production Deployment

For Supabase Cloud:
1. Create project at [supabase.com](https://supabase.com)
2. Link: `supabase link --project-ref your-project-ref`
3. Push migrations: `supabase db push`
4. Deploy functions: `supabase functions deploy`
5. Configure secrets via dashboard or CLI
6. Update `.env` with production URLs and keys
