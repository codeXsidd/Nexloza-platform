-- RBAC, Usage & Billing (Phase 16)

create table if not exists public.role_assignments (
  id uuid default gen_random_uuid() primary key,
  organization_id uuid references public.organizations(id) on delete cascade not null,
  user_id uuid references auth.users(id) on delete cascade not null,
  role text not null,
  permissions text[] default '{}',
  assigned_by uuid references auth.users(id),
  created_at timestamptz default now() not null,
  updated_at timestamptz default now() not null,
  unique(organization_id, user_id)
);

create table if not exists public.usage_records (
  id uuid default gen_random_uuid() primary key,
  organization_id uuid references public.organizations(id) on delete cascade not null,
  metric text not null,
  value double precision default 0 not null,
  period text default 'daily' not null,
  period_start timestamptz not null,
  period_end timestamptz not null,
  created_at timestamptz default now() not null
);

create index idx_usage_org_metric on public.usage_records(organization_id, metric, period_start);

create table if not exists public.billing_info (
  organization_id uuid references public.organizations(id) on delete cascade primary key,
  plan text default 'free' not null,
  status text default 'active' not null,
  current_period_start timestamptz,
  current_period_end timestamptz,
  next_invoice_amount double precision
);

alter table public.role_assignments enable row level security;
alter table public.usage_records enable row level security;
alter table public.billing_info enable row level security;

create policy "Org members view roles" on public.role_assignments for select
  using (organization_id in (select organization_id from public.organization_members where user_id = auth.uid()));
create policy "Org admins manage roles" on public.role_assignments for all
  using (organization_id in (select organization_id from public.organization_members where user_id = auth.uid() and role in ('owner','admin')));

create policy "Org members view usage" on public.usage_records for select
  using (organization_id in (select organization_id from public.organization_members where user_id = auth.uid()));

create policy "Org members view billing" on public.billing_info for select
  using (organization_id in (select organization_id from public.organization_members where user_id = auth.uid()));
