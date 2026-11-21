-- API Gateway & Usage Logging

create table if not exists public.api_endpoints (
  id uuid default gen_random_uuid() primary key,
  path text not null,
  method text not null,
  description text,
  version text default 'v1' not null,
  status text default 'active' not null,
  requires_auth boolean default true,
  rate_limit int,
  created_at timestamptz default now() not null
);

create table if not exists public.api_usage_logs (
  id uuid default gen_random_uuid() primary key,
  api_key_id uuid not null,
  endpoint text not null,
  method text not null,
  status_code int not null,
  response_time_ms int,
  ip_address inet,
  created_at timestamptz default now() not null
);

create index idx_api_usage_key_time on public.api_usage_logs(api_key_id, created_at);

alter table public.api_endpoints enable row level security;
alter table public.api_usage_logs enable row level security;

create policy "Anyone can view endpoints"
  on public.api_endpoints for select using (true);

create policy "View own API usage"
  on public.api_usage_logs for select
  using (api_key_id in (select id from public.ai_api_keys where created_by = auth.uid()));
