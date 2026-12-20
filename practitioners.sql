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
