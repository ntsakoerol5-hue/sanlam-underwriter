-- SANLAM UNDERWRITER — independent prototype database foundation
-- Supabase / PostgreSQL. This schema is a starting point, not an insurer-approved system.
-- Apply only in a dedicated test project after review. Never use real customer data in the demo.

create extension if not exists pgcrypto;

create type public.staff_role as enum (
  'administrator', 'underwriter', 'claims_officer', 'finance_officer'
);
create type public.application_status as enum (
  'submitted', 'in_review', 'documents_required', 'referred', 'recommended',
  'declined', 'approved_by_authorised_insurer', 'withdrawn'
);
create type public.claim_status as enum (
  'received', 'documents_required', 'under_assessment', 'referred',
  'decision_pending_authorised_insurer', 'settled', 'repudiated_by_authorised_insurer'
);

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  role public.staff_role not null default 'underwriter',
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.applications (
  id uuid primary key default gen_random_uuid(),
  reference text not null unique,
  applicant_name text not null,
  product_name text not null,
  contact_number text,
  status public.application_status not null default 'submitted',
  assigned_to uuid references public.profiles(id),
  received_at timestamptz not null default now(),
  created_by uuid not null references public.profiles(id),
  updated_at timestamptz not null default now()
);

create table public.application_notes (
  id uuid primary key default gen_random_uuid(),
  application_id uuid not null references public.applications(id) on delete cascade,
  note text not null,
  is_internal boolean not null default true,
  created_by uuid not null references public.profiles(id),
  created_at timestamptz not null default now()
);

create table public.policies (
  id uuid primary key default gen_random_uuid(),
  reference text not null unique,
  member_name text not null,
  product_name text not null,
  status text not null check (status in ('pending_authorised_approval','active','lapsed','cancelled','closed')),
  effective_date date,
  created_by uuid not null references public.profiles(id),
  created_at timestamptz not null default now()
);

create table public.claims (
  id uuid primary key default gen_random_uuid(),
  reference text not null unique,
  policy_reference text not null,
  claimant_name text not null,
  claim_type text not null,
  status public.claim_status not null default 'received',
  assigned_to uuid references public.profiles(id),
  received_at timestamptz not null default now(),
  created_by uuid not null references public.profiles(id)
);

create table public.finance_entries (
  id uuid primary key default gen_random_uuid(),
  reference text not null unique,
  policy_reference text,
  entry_type text not null check (entry_type in ('premium','refund','adjustment')),
  amount numeric(12,2) not null check (amount >= 0),
  payment_method text,
  transaction_date date not null default current_date,
  reconciliation_status text not null default 'pending' check (reconciliation_status in ('pending','matched','exception')),
  created_by uuid not null references public.profiles(id),
  created_at timestamptz not null default now()
);

create table public.audit_log (
  id bigint generated always as identity primary key,
  actor_id uuid references public.profiles(id),
  action text not null,
  entity_type text not null,
  entity_id text,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

-- Role lookup is based on the authenticated user's server-side profile.
create or replace function public.current_staff_role()
returns public.staff_role
language sql stable security definer
set search_path = public
as $$
  select role from public.profiles
  where id = auth.uid() and active = true
$$;

create or replace function public.has_any_role(allowed public.staff_role[])
returns boolean
language sql stable security definer
set search_path = public
as $$
  select coalesce(public.current_staff_role() = any(allowed), false)
$$;

alter table public.profiles enable row level security;
alter table public.applications enable row level security;
alter table public.application_notes enable row level security;
alter table public.policies enable row level security;
alter table public.claims enable row level security;
alter table public.finance_entries enable row level security;
alter table public.audit_log enable row level security;

-- Staff can see their own profile; administrators can see all staff profiles.
create policy "profile self or administrator read" on public.profiles
for select to authenticated
using (id = auth.uid() or public.has_any_role(array['administrator']::public.staff_role[]));

-- Only administrators may provision/update staff roles. Users cannot elevate themselves.
create policy "administrator manages profiles" on public.profiles
for all to authenticated
using (public.has_any_role(array['administrator']::public.staff_role[]))
with check (public.has_any_role(array['administrator']::public.staff_role[]));

create policy "staff read applications" on public.applications
for select to authenticated
using (public.has_any_role(array['administrator','underwriter']::public.staff_role[]));
create policy "authorised roles create applications" on public.applications
for insert to authenticated
with check (public.has_any_role(array['administrator','underwriter']::public.staff_role[]) and created_by = auth.uid());
create policy "underwriting roles update applications" on public.applications
for update to authenticated
using (public.has_any_role(array['administrator','underwriter']::public.staff_role[]))
with check (public.has_any_role(array['administrator','underwriter']::public.staff_role[]));

create policy "staff read application notes" on public.application_notes
for select to authenticated
using (public.has_any_role(array['administrator','underwriter']::public.staff_role[]));
create policy "underwriting roles add notes" on public.application_notes
for insert to authenticated
with check (public.has_any_role(array['administrator','underwriter']::public.staff_role[]) and created_by = auth.uid());

create policy "staff read policies" on public.policies
for select to authenticated
using (public.has_any_role(array['administrator','underwriter','finance_officer','claims_officer']::public.staff_role[]));
create policy "administrator or underwriter create policy record" on public.policies
for insert to authenticated
with check (public.has_any_role(array['administrator','underwriter']::public.staff_role[]) and created_by = auth.uid());
create policy "administrator or underwriter update policy record" on public.policies
for update to authenticated
using (public.has_any_role(array['administrator','underwriter']::public.staff_role[]))
with check (public.has_any_role(array['administrator','underwriter']::public.staff_role[]));

create policy "claims roles read claims" on public.claims
for select to authenticated
using (public.has_any_role(array['administrator','claims_officer']::public.staff_role[]));
create policy "claims roles create claims" on public.claims
for insert to authenticated
with check (public.has_any_role(array['administrator','claims_officer']::public.staff_role[]) and created_by = auth.uid());
create policy "claims roles update claims" on public.claims
for update to authenticated
using (public.has_any_role(array['administrator','claims_officer']::public.staff_role[]))
with check (public.has_any_role(array['administrator','claims_officer']::public.staff_role[]));

create policy "finance roles read finance" on public.finance_entries
for select to authenticated
using (public.has_any_role(array['administrator','finance_officer']::public.staff_role[]));
create policy "finance roles create finance" on public.finance_entries
for insert to authenticated
with check (public.has_any_role(array['administrator','finance_officer']::public.staff_role[]) and created_by = auth.uid());
create policy "finance roles update finance" on public.finance_entries
for update to authenticated
using (public.has_any_role(array['administrator','finance_officer']::public.staff_role[]))
with check (public.has_any_role(array['administrator','finance_officer']::public.staff_role[]));

create policy "audit visible to administrators" on public.audit_log
for select to authenticated
using (public.has_any_role(array['administrator']::public.staff_role[]));
create policy "authenticated staff can append audit events" on public.audit_log
for insert to authenticated
with check (actor_id = auth.uid());

-- SQL privileges are required in addition to RLS policies.
-- These grants permit authenticated requests to reach the tables; RLS remains the row-level gate.
grant usage on schema public to authenticated;
grant select, insert, update, delete on public.profiles to authenticated;
grant select, insert, update, delete on public.applications to authenticated;
grant select, insert on public.application_notes to authenticated;
grant select, insert, update, delete on public.policies to authenticated;
grant select, insert, update, delete on public.claims to authenticated;
grant select, insert, update, delete on public.finance_entries to authenticated;
grant select, insert on public.audit_log to authenticated;
grant usage, select on all sequences in schema public to authenticated;

-- IMPORTANT: do not expose service-role keys in browser code.
-- Provision the first administrator manually from a trusted server-side process:
-- 1) Create the user in Supabase Auth.
-- 2) Insert/update their profile with role='administrator' using SQL Editor as project owner.
-- No public self-registration or client-side role assignment is provided here.
