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
