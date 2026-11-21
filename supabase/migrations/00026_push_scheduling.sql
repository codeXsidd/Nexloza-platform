-- Push Notifications & Scheduling (Phase 17)

create table if not exists public.push_notifications (
  id uuid default gen_random_uuid() primary key,
  project_id uuid references public.projects(id) on delete cascade not null,
  title text not null,
  body text,
  channel text default 'fcm' not null,
  priority text default 'normal' not null,
  target_device_tokens text[] default '{}',
  target_topic text,
  data jsonb default '{}'::jsonb,
  sent_at timestamptz,
  delivered_count int default 0,
  failed_count int default 0,
  created_at timestamptz default now() not null
);

create table if not exists public.device_tokens (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references auth.users(id) on delete cascade not null,
  token text not null unique,
  platform text not null,
  app_version text,
  created_at timestamptz default now() not null,
  last_used timestamptz default now() not null
);

create table if not exists public.scheduled_tasks (
  id uuid default gen_random_uuid() primary key,
  project_id uuid references public.projects(id) on delete cascade not null,
  name text not null,
  description text,
  frequency text default 'once' not null,
  cron_expression text,
  next_run_at timestamptz,
  last_run_at timestamptz,
  status text default 'active' not null,
  task_type text not null,
  task_config jsonb default '{}'::jsonb,
  created_at timestamptz default now() not null
);

create table if not exists public.schedule_executions (
  id uuid default gen_random_uuid() primary key,
  schedule_id uuid references public.scheduled_tasks(id) on delete cascade not null,
  executed_at timestamptz default now() not null,
  duration_ms int,
  success boolean default true,
  result jsonb,
  error_message text
);

alter table public.push_notifications enable row level security;
alter table public.device_tokens enable row level security;
alter table public.scheduled_tasks enable row level security;
alter table public.schedule_executions enable row level security;

create policy "Project members can view push" on public.push_notifications for select
  using (project_id in (select project_id from public.project_members where user_id = auth.uid()));
create policy "Admins can send push" on public.push_notifications for all
  using (project_id in (select project_id from public.project_members where user_id = auth.uid() and role in ('owner','admin')));
create policy "Users manage own tokens" on public.device_tokens for all using (user_id = auth.uid());
create policy "Project members can view schedules" on public.scheduled_tasks for select
  using (project_id in (select project_id from public.project_members where user_id = auth.uid()));
create policy "Admins can manage schedules" on public.scheduled_tasks for all
  using (project_id in (select project_id from public.project_members where user_id = auth.uid() and role in ('owner','admin')));
create policy "View schedule executions" on public.schedule_executions for select
  using (schedule_id in (select id from public.scheduled_tasks where project_id in (select project_id from public.project_members where user_id = auth.uid())));
