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
  cat text not null default 'Other' check (char_length(cat) <= 30),
  loc text check (char_length(loc) <= 60),
  lat double precision check (lat between -90 and 90),
  lng double precision check (lng between -180 and 180),
  date date,
  "by" text check (char_length("by") <= 40),
  created timestamptz not null default now()
);

-- Upgrades for anyone who ran an older version of this script
alter table public.gems add column if not exists loc text check (char_length(loc) <= 60);
alter table public.gems add column if not exists lat double precision check (lat between -90 and 90);
alter table public.gems add column if not exists lng double precision check (lng between -180 and 180);
alter table public.gems alter column date drop not null;
alter table public.gems alter column date drop default;
alter table public.gems drop constraint if exists gems_cat_check;
alter table public.gems add constraint gems_cat_check check (char_length(cat) <= 30);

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
drop view if exists public.gems_view;
create view public.gems_view with (security_invoker = on) as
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

-- Best-gem vote: one vote per visitor, changeable. Only the totals are readable.
create table if not exists public.votes (
  voter text primary key check (char_length(voter) between 1 and 40),
  choice text not null check (choice in ('wife','doctor','person','chili','mate','other')),
  other text check (char_length(other) <= 80),
  updated timestamptz not null default now(),
  check (choice <> 'other' or char_length(btrim(other)) > 0)
);
alter table public.votes enable row level security;
revoke all on public.votes from anon, authenticated;

create or replace function public.cast_vote(p_voter text, p_choice text, p_other text)
returns boolean language plpgsql security definer set search_path = public as $$
begin
  insert into votes (voter, choice, other) values (p_voter, p_choice, case when p_choice = 'other' then btrim(p_other) end)
  on conflict (voter) do update set choice = excluded.choice, other = excluded.other, updated = now();
  return true;
end $$;
grant execute on function public.cast_vote(text, text, text) to anon, authenticated;

-- Totals only (runs as the owner, so individual votes stay private)
drop view if exists public.vote_tally;
create view public.vote_tally as
select choice, case when choice = 'other' then min(other) end as other, count(*)::int as n
from public.votes
group by choice, case when choice = 'other' then lower(other) end;
grant select on public.vote_tally to anon, authenticated;

-- The original 23 gems (only added if the vault is empty)
insert into public.gems (said, cat, loc, created)
select v.said, v.cat, v.loc, now() - make_interval(mins => 100 - v.n)
from (values
 (1,'She''s not my wife','Catchphrase','Group chat'),
 (2,'9 minute ma DAVIIIDDD... ave che','Gujlish','Scotland'),
 (3,'apde vishu ne chhuti nai muki kutra ni jem','Gujlish','London'),
 (4,'Fuck you Doctorr.. Sundarr','Roast','Scotland'),
 (5,'Su keh Honeywellyyy','Gujlish','Scotland'),
 (6,'ODA MAAP MA','Gujlish','Group chat'),
 (7,'BYE','Catchphrase','Group chat'),
 (8,'SU KEH PERSONNNN','Gujlish','Scotland'),
 (9,'You second grade','Roast','Group chat'),
 (10,'Chili cheese king','Catchphrase','Scotland'),
 (11,'Shut up ta','Roast','Group chat'),
 (12,'Stay away you','Roast','Group chat'),
 (13,'Show me your Tatto','Typo','Private'),
 (14,'Hoe are you mate','Typo','Group chat'),
 (15,'So navro','Gujlish','Unknown'),
 (16,'Tas farzh','Other','Group chat'),
 (17,'Su keh Pussy boy','Roast','Unknown'),
 (18,'doing labor until you','Other','Group chat'),
 (19,'Larping','Catchphrase','Unknown'),
 (20,'I have comment to make but I''ll pass','Catchphrase','Unknown'),
 (21,'Money works for me ya','Wisdom','Unknown'),
 (22,'Negative mind will never give you a positive life','Wisdom','Unknown'),
 (23,'Bhagwan ne paap lagse','Wisdom','Unknown')
) as v(n, said, cat, loc)
where not exists (select 1 from public.gems);

-- >>> CHANGE THIS PASSCODE <<<  (it unlocks the Delete buttons via the footer's "Admin" link)
insert into public.admin_secret (id, code_hash)
values (1, extensions.crypt('change-me-please', extensions.gen_salt('bf')))
on conflict (id) do update set code_hash = excluded.code_hash;
