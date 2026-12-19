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
