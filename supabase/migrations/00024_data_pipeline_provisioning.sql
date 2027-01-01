-- Data Pipeline & Device Provisioning (Phase 15)

create table if not exists public.data_pipelines (
  id uuid default gen_random_uuid() primary key,
  project_id uuid references public.projects(id) on delete cascade not null,
  name text not null,
  description text,
  stages jsonb default '[]'::jsonb not null,
  status text default 'draft' not null,
  created_at timestamptz default now() not null,
  updated_at timestamptz default now() not null
);

create table if not exists public.provisioning_requests (
  id uuid default gen_random_uuid() primary key,
  project_id uuid references public.projects(id) on delete cascade not null,
  device_name text not null,
  device_type text not null,
  method text default 'manual' not null,
  status text default 'pending' not null,
  config jsonb default '{}'::jsonb,
  requested_by uuid references auth.users(id),
  approved_by uuid references auth.users(id),
  created_at timestamptz default now() not null,
  updated_at timestamptz default now() not null
);

create table if not exists public.provisioning_templates (
  id uuid default gen_random_uuid() primary key,
  project_id uuid references public.projects(id) on delete cascade not null,
  name text not null,
  device_type text not null,
  auto_approve boolean default false,
  config jsonb default '{}'::jsonb,
  created_at timestamptz default now() not null
);

alter table public.data_pipelines enable row level security;
alter table public.provisioning_requests enable row level security;
alter table public.provisioning_templates enable row level security;

create policy "Project members can view pipelines" on public.data_pipelines for select
  using (project_id in (select project_id from public.project_members where user_id = auth.uid()));
create policy "Admins can manage pipelines" on public.data_pipelines for all
  using (project_id in (select project_id from public.project_members where user_id = auth.uid() and role in ('owner','admin')));

create policy "Project members can view provisioning" on public.provisioning_requests for select
  using (project_id in (select project_id from public.project_members where user_id = auth.uid()));
create policy "Admins can manage provisioning" on public.provisioning_requests for all
  using (project_id in (select project_id from public.project_members where user_id = auth.uid() and role in ('owner','admin')));

create policy "Project members can view templates" on public.provisioning_templates for select
  using (project_id in (select project_id from public.project_members where user_id = auth.uid()));
create policy "Admins can manage templates" on public.provisioning_templates for all
  using (project_id in (select project_id from public.project_members where user_id = auth.uid() and role in ('owner','admin')));
