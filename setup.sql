-- Run once in Supabase: SQL Editor > New query > paste > Run.

create table if not exists public.clinics (
  id text primary key,
  name text not null,
  associate text,
  created_at timestamptz not null default now()
);

create table if not exists public.monthly_stats (
  clinic_id text not null references public.clinics(id) on delete cascade,
  month date not null,               -- first day of the month
  np int not null default 0,         -- new patient exams
  rof int not null default 0,        -- reports of findings given
  conv_upfront int not null default 0,
  conv_monthly int not null default 0,
  payg int not null default 0,       -- pay as you go starts (NOT a conversion)
  plan_completed int not null default 0,
  plan_cancelled int not null default 0,
  payg_completed int not null default 0,
  payg_dropped int not null default 0,
  cer_offered int not null default 0,
  cer_signed int not null default 0,
  eoy_offered int not null default 0,
  eoy_signed int not null default 0,
  rc_offered int not null default 0,
  rc_signed int not null default 0,
  notes text,
  updated_by text,
  updated_at timestamptz not null default now(),
  primary key (clinic_id, month)
);

-- Only signed-in users (you and Abdul) can read or change anything.
alter table public.clinics enable row level security;
alter table public.monthly_stats enable row level security;

drop policy if exists "signed in can read clinics" on public.clinics;
drop policy if exists "signed in can add clinics" on public.clinics;
drop policy if exists "signed in can read stats" on public.monthly_stats;
drop policy if exists "signed in can write stats" on public.monthly_stats;
drop policy if exists "signed in can update stats" on public.monthly_stats;

create policy "signed in can read clinics" on public.clinics for select to authenticated using (true);
create policy "signed in can add clinics" on public.clinics for insert to authenticated with check (true);
create policy "signed in can read stats" on public.monthly_stats for select to authenticated using (true);
create policy "signed in can write stats" on public.monthly_stats for insert to authenticated with check (true);
create policy "signed in can update stats" on public.monthly_stats for update to authenticated using (true) with check (true);

insert into public.clinics (id, name, associate) values ('wagga', 'Wagga', 'Abdul')
on conflict (id) do nothing;
-- Weekly entry table (the site reads and writes this one).
create table if not exists public.weekly_stats (
  clinic_id text not null references public.clinics(id) on delete cascade,
  week_ending date not null,          -- the Friday the week ends on
  np int not null default 0,
  rof int not null default 0,
  conv_upfront int not null default 0,
  conv_monthly int not null default 0,
  payg int not null default 0,
  plan_completed int not null default 0,
  plan_cancelled int not null default 0,
  payg_completed int not null default 0,
  payg_dropped int not null default 0,
  cer_offered int not null default 0,
  cer_signed int not null default 0,
  eoy_offered int not null default 0,
  eoy_signed int not null default 0,
  rc_offered int not null default 0,
  rc_signed int not null default 0,
  notes text,
  updated_by text,
  updated_at timestamptz not null default now(),
  primary key (clinic_id, week_ending)
);

alter table public.weekly_stats enable row level security;
drop policy if exists "signed in can read weekly" on public.weekly_stats;
drop policy if exists "signed in can add weekly" on public.weekly_stats;
drop policy if exists "signed in can update weekly" on public.weekly_stats;
create policy "signed in can read weekly" on public.weekly_stats for select to authenticated using (true);
create policy "signed in can add weekly" on public.weekly_stats for insert to authenticated with check (true);
create policy "signed in can update weekly" on public.weekly_stats for update to authenticated using (true) with check (true);
-- Chiropractors under each clinic. Each chiropractor enters their own weeks; a clinic adds them all up.
create table if not exists public.practitioners (
  id text primary key,
  clinic_id text not null references public.clinics(id) on delete cascade,
  name text not null,
  created_at timestamptz not null default now()
);
alter table public.practitioners enable row level security;
drop policy if exists "signed in can read practitioners" on public.practitioners;
drop policy if exists "signed in can add practitioners" on public.practitioners;
create policy "signed in can read practitioners" on public.practitioners for select to authenticated using (true);
create policy "signed in can add practitioners" on public.practitioners for insert to authenticated with check (true);
insert into public.practitioners (id, clinic_id, name) values ('abdul', 'wagga', 'Abdul') on conflict (id) do nothing;

-- Weekly rows now belong to a chiropractor. Existing Wagga rows are Abdul's.
alter table public.weekly_stats add column if not exists practitioner_id text references public.practitioners(id) on delete cascade;
update public.weekly_stats set practitioner_id = 'abdul' where practitioner_id is null and clinic_id = 'wagga';
alter table public.weekly_stats alter column practitioner_id set not null;
alter table public.weekly_stats drop constraint if exists weekly_stats_pkey;
alter table public.weekly_stats add primary key (practitioner_id, week_ending);
-- Training scripts tab. Anyone signed in can read, add, edit and delete.
create table if not exists public.training_docs (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  category text,
  body text,
  updated_by text,
  updated_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);
alter table public.training_docs enable row level security;
drop policy if exists "signed in read training" on public.training_docs;
drop policy if exists "signed in add training" on public.training_docs;
drop policy if exists "signed in edit training" on public.training_docs;
drop policy if exists "signed in delete training" on public.training_docs;
create policy "signed in read training" on public.training_docs for select to authenticated using (true);
create policy "signed in add training" on public.training_docs for insert to authenticated with check (true);
create policy "signed in edit training" on public.training_docs for update to authenticated using (true) with check (true);
create policy "signed in delete training" on public.training_docs for delete to authenticated using (true);
-- Split drop-outs by how the patient was paying (monthly plan vs paid up front).
alter table public.weekly_stats add column if not exists drop_monthly int not null default 0;
alter table public.weekly_stats add column if not exists drop_upfront int not null default 0;

-- Patient list: one row per patient after their report of findings.
-- Records whether they converted (up front / monthly / PAYG / no), whether they
-- finished or dropped off (and why), and whether they re-committed at their re-exam.
-- Patient names are only visible to emails on the staff list (public.staff).
create table if not exists public.staff (
  email text primary key,
  created_at timestamptz not null default now()
);
alter table public.staff enable row level security; -- no policies: only readable via is_staff()

create or replace function public.is_staff() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.staff where lower(email) = lower(auth.jwt() ->> 'email'));
$$;
revoke all on function public.is_staff() from public;
revoke all on function public.is_staff() from anon;
grant execute on function public.is_staff() to authenticated;

create table if not exists public.patients (
  id uuid primary key default gen_random_uuid(),
  clinic_id text not null references public.clinics(id) on delete cascade,
  practitioner_id text not null references public.practitioners(id) on delete cascade,
  name text not null,
  rof_week date not null,
  outcome text not null check (outcome in ('upfront','monthly','payg','no')),
  status text not null default 'active' check (status in ('active','finished','dropped')),
  end_week date,
  drop_visit int,
  drop_reason text,
  recommit text check (recommit in ('yes','no')),
  recommit_week date,
  notes text,
  action text,
  updated_by text,
  updated_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);
create index if not exists patients_prac_idx on public.patients (practitioner_id, rof_week);
alter table public.patients enable row level security;
drop policy if exists "staff read patients" on public.patients;
drop policy if exists "staff add patients" on public.patients;
drop policy if exists "staff edit patients" on public.patients;
drop policy if exists "staff delete patients" on public.patients;
create policy "staff read patients" on public.patients for select to authenticated using (public.is_staff());
create policy "staff add patients" on public.patients for insert to authenticated with check (public.is_staff());
create policy "staff edit patients" on public.patients for update to authenticated using (public.is_staff()) with check (public.is_staff());
create policy "staff delete patients" on public.patients for delete to authenticated using (public.is_staff());
-- Add staff logins with: insert into public.staff (email) values ('name@example.com');
