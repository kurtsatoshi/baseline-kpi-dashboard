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
