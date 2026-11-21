-- Phase 13: Fleet Management, Geolocation & Analytics
-- Migration: 00023_fleet_analytics_geospatial.sql
-- NOTE: device_groups and device_group_members already exist from 00004_devices.sql

-- ============================================================
-- 1. ALTER device_groups — add metadata & color columns
-- ============================================================
alter table public.device_groups
  add column if not exists metadata jsonb not null default '{}',
  add column if not exists color text;

-- ============================================================
-- 2. Device Locations (GPS tracking history)
-- ============================================================
create table if not exists public.device_locations (
  id          uuid primary key default gen_random_uuid(),
  device_id   uuid not null references public.devices(id) on delete cascade,
  latitude    double precision not null,
  longitude   double precision not null,
  altitude    double precision,
  accuracy    double precision,
  label       text,
  source      text not null default 'manual',
  recorded_at timestamptz not null default now(),
  created_at  timestamptz not null default now()
);

alter table public.device_locations enable row level security;

create policy "Users can manage device locations in their projects"
  on public.device_locations for all
  using (
    device_id in (
      select d.id from public.devices d
      join public.project_members pm on pm.project_id = d.project_id
      where pm.user_id = auth.uid()
    )
  );

create index idx_device_locations_device on public.device_locations(device_id);
create index idx_device_locations_coords on public.device_locations(latitude, longitude);
create index idx_device_locations_recorded on public.device_locations(device_id, recorded_at desc);

-- ============================================================
-- 3. Geofence Zones
-- ============================================================
create table if not exists public.geofence_zones (
  id               uuid primary key default gen_random_uuid(),
  project_id       uuid not null references public.projects(id) on delete cascade,
  name             text not null,
  center_latitude  double precision not null,
  center_longitude double precision not null,
  radius_meters    double precision not null,
  is_active        boolean not null default true,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now()
);

alter table public.geofence_zones enable row level security;

create policy "Users can manage geofence zones in their projects"
  on public.geofence_zones for all
  using (
    project_id in (
      select pm.project_id from public.project_members pm
      where pm.user_id = auth.uid()
    )
  );

create index idx_geofence_zones_project on public.geofence_zones(project_id);

-- ============================================================
-- 4. Telemetry Aggregations (pre-computed roll-ups)
-- ============================================================
create table if not exists public.telemetry_aggregations (
  id           uuid primary key default gen_random_uuid(),
  device_id    uuid not null references public.devices(id) on delete cascade,
  sensor_key   text not null,
  bucket       text not null,
  bucket_start timestamptz not null,
  min_value    double precision,
  max_value    double precision,
  avg_value    double precision,
  sum_value    double precision,
  count        bigint not null default 0,
  created_at   timestamptz not null default now()
);

alter table public.telemetry_aggregations enable row level security;

create policy "Users can read aggregations for their project devices"
  on public.telemetry_aggregations for select
  using (
    device_id in (
      select d.id from public.devices d
      join public.project_members pm on pm.project_id = d.project_id
      where pm.user_id = auth.uid()
    )
  );

create unique index idx_telemetry_agg_unique
  on public.telemetry_aggregations(device_id, sensor_key, bucket, bucket_start);
create index idx_telemetry_agg_lookup
  on public.telemetry_aggregations(device_id, sensor_key, bucket, bucket_start desc);

-- ============================================================
-- 5. Data Exports (audit trail)
-- ============================================================
create table if not exists public.data_exports (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references auth.users(id),
  project_id   uuid not null references public.projects(id) on delete cascade,
  export_type  text not null,
  filters      jsonb not null default '{}',
  status       text not null default 'pending',
  file_url     text,
  row_count    bigint,
  error        text,
  started_at   timestamptz,
  completed_at timestamptz,
  created_at   timestamptz not null default now()
);

alter table public.data_exports enable row level security;

create policy "Users can manage their own exports"
  on public.data_exports for all
  using (user_id = auth.uid());

create index idx_data_exports_user on public.data_exports(user_id, created_at desc);

-- ============================================================
-- 6. Updated_at triggers for new tables
-- ============================================================
create trigger set_geofence_zones_updated_at
  before update on public.geofence_zones
  for each row execute function public.update_updated_at_column();
