-- Split drop-outs by how the patient was paying (monthly plan vs paid up front).
alter table public.weekly_stats add column if not exists drop_monthly int not null default 0;
alter table public.weekly_stats add column if not exists drop_upfront int not null default 0;
