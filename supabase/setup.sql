-- NaruGems database setup.
-- Paste this whole file into Supabase: SQL Editor > New query > Run.
-- BEFORE RUNNING: change the admin passcode on the last line.

create extension if not exists pgcrypto with schema extensions;

-- The gems
create table if not exists public.gems (
  id uuid primary key default gen_random_uuid(),
  said text not null check (char_length(btrim(said)) between 1 and 200),
  meant text check (char_length(meant) <= 200),
  ctx text check (char_length(ctx) <= 400),
  cat text not null default 'Other'
    check (cat in ('Mixed idiom','Wrong word','Mispronounced','Spoonerism','Made-up word','Other')),
  date date not null default current_date,
  "by" text check (char_length("by") <= 40),
  created timestamptz not null default now()
);

-- One laugh per visitor per gem
create table if not exists public.laughs (
  gem_id uuid not null references public.gems(id) on delete cascade,
  voter text not null check (char_length(voter) between 1 and 40),
  primary key (gem_id, voter)
);

-- Admin passcode (nobody can read this table from the website)
create table if not exists public.admin_secret (
  id int primary key default 1 check (id = 1),
  code_hash text not null
);

alter table public.gems enable row level security;
alter table public.laughs enable row level security;
alter table public.admin_secret enable row level security;

-- Anyone can read gems and add new ones. Nobody can edit or delete from the site
-- except through delete_gem() with the admin passcode.
drop policy if exists "read gems" on public.gems;
create policy "read gems" on public.gems for select to anon, authenticated using (true);
drop policy if exists "add gems" on public.gems;
create policy "add gems" on public.gems for insert to anon, authenticated with check (true);
drop policy if exists "read laughs" on public.laughs;
create policy "read laughs" on public.laughs for select to anon, authenticated using (true);

grant select, insert on public.gems to anon, authenticated;
grant select on public.laughs to anon, authenticated;
revoke all on public.admin_secret from anon, authenticated;

-- What the site reads: each gem with its laugh count and who laughed
create or replace view public.gems_view with (security_invoker = on) as
select g.*,
  (select count(*) from public.laughs l where l.gem_id = g.id)::int as laughs,
  coalesce((select array_agg(l.voter) from public.laughs l where l.gem_id = g.id), '{}') as voters
from public.gems g;
grant select on public.gems_view to anon, authenticated;

-- Laugh on / laugh off
create or replace function public.toggle_laugh(p_gem uuid, p_voter text)
returns boolean language plpgsql security definer set search_path = public as $$
begin
  if exists (select 1 from laughs where gem_id = p_gem and voter = p_voter) then
    delete from laughs where gem_id = p_gem and voter = p_voter;
    return false;
  end if;
  insert into laughs (gem_id, voter) values (p_gem, p_voter);
  return true;
end $$;

create or replace function public.check_admin(p_code text)
returns boolean language sql security definer set search_path = public, extensions as $$
  select exists (select 1 from admin_secret where code_hash = crypt(p_code, code_hash));
$$;

create or replace function public.delete_gem(p_id uuid, p_code text)
returns boolean language plpgsql security definer set search_path = public, extensions as $$
begin
  if not public.check_admin(p_code) then return false; end if;
  delete from gems where id = p_id;
  return true;
end $$;

grant execute on function public.toggle_laugh(uuid, text) to anon, authenticated;
grant execute on function public.check_admin(text) to anon, authenticated;
grant execute on function public.delete_gem(uuid, text) to anon, authenticated;

-- >>> CHANGE THIS PASSCODE <<<  (it unlocks the Delete buttons via the footer's "Admin" link)
insert into public.admin_secret (id, code_hash)
values (1, extensions.crypt('change-me-please', extensions.gen_salt('bf')))
on conflict (id) do update set code_hash = excluded.code_hash;
