-- Phase 19: Security & GDPR

create table if not exists public.user_sessions (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references auth.users(id) on delete cascade not null,
  ip_address text,
  user_agent text,
  device_info text,
  status text default 'active' not null,
  created_at timestamptz default now() not null,
  last_active_at timestamptz default now() not null,
  expires_at timestamptz
);

create table if not exists public.gdpr_requests (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references auth.users(id) on delete cascade not null,
  action text not null,
  status text default 'pending' not null,
  requested_at timestamptz default now() not null,
  completed_at timestamptz
);

alter table public.user_sessions enable row level security;
alter table public.gdpr_requests enable row level security;

create policy "Users see own sessions" on public.user_sessions for select
  using (user_id = auth.uid());
create policy "Users manage own sessions" on public.user_sessions for all
  using (user_id = auth.uid());
create policy "Users see own GDPR requests" on public.gdpr_requests for select
  using (user_id = auth.uid());
create policy "Users create own GDPR requests" on public.gdpr_requests for insert
  with check (user_id = auth.uid());
