-- Penalty Omar account and admin security
-- Run this once in Supabase Dashboard > SQL Editor.
create table if not exists public.player_profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  username text not null unique,
  role text not null default 'player' check (role in ('player', 'admin')),
  created_at timestamptz not null default now()
);

create or replace function public.penalty_omar_is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.player_profiles
    where user_id = auth.uid() and role = 'admin'
  );
$$;

create or replace function public.penalty_omar_create_profile()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  requested_username text;
begin
  requested_username := lower(trim(coalesce(new.raw_user_meta_data ->> 'username', '')));
  if requested_username !~ '^[a-z0-9_]{3,20}$' then
    raise exception 'Username must be 3-20 characters: letters, numbers, underscores.';
  end if;

  insert into public.player_profiles (user_id, username, role)
  values (new.id, requested_username, 'player');

  return new;
end;
$$;

drop trigger if exists penalty_omar_auth_user_created on auth.users;
create trigger penalty_omar_auth_user_created
  after insert on auth.users
  for each row execute procedure public.penalty_omar_create_profile();

-- Prevent players from changing their own role, even if they call the API directly.
create or replace function public.penalty_omar_protect_role()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if auth.uid() is not null and new.role is distinct from old.role then
    raise exception 'Only a trusted administrator can change account roles.';
  end if;
  if new.user_id is distinct from old.user_id then
    raise exception 'Account owner cannot be changed.';
  end if;
  return new;
end;
$$;

drop trigger if exists penalty_omar_role_guard on public.player_profiles;
create trigger penalty_omar_role_guard
  before update on public.player_profiles
  for each row execute procedure public.penalty_omar_protect_role();

alter table public.player_profiles enable row level security;
revoke all on public.player_profiles from anon;
grant select, update on public.player_profiles to authenticated;

drop policy if exists "Players can read their own profile; admins can read all" on public.player_profiles;
create policy "Players can read their own profile; admins can read all"
  on public.player_profiles for select to authenticated
  using (user_id = auth.uid() or public.penalty_omar_is_admin());

drop policy if exists "Players can update their own username" on public.player_profiles;
create policy "Players can update their own username"
  on public.player_profiles for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

-- After the owner creates their account, promote it from the SQL Editor:
-- update public.player_profiles set role = 'admin'
-- where username = 'elwanpenaltypros';
