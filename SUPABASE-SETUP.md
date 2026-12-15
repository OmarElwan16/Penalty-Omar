# Penalty Omar — Supabase setup

The game is hosted on GitHub Pages. Supabase supplies authentication and the protected player profile table.

## 1. Create the database objects
1. Open your Supabase project.
2. Open **SQL Editor** and create a new query.
3. Paste the complete contents of `supabase/schema.sql` and run it.

## 2. Choose the sign-in method
The game uses usernames with an internal address in the format `username@players.penaltyomar.com`. In Supabase Authentication → Providers → Email, turn **Confirm email** off. These accounts do not have email-based password recovery; players should keep their password safe.

## 3. Send the public project settings
In Project Settings → API (or API Keys), copy:
- Project URL
- Publishable key (or legacy anon/public key)

These are intended for browser use. Never share or put the `service_role` / secret key in the game or GitHub.

## 4. Create the owner account
1. Open the game's Admin panel and create your own account using the temporary username `omarowner` and a password you choose. Never share the password.
2. In Supabase SQL Editor, run this promotion query:
```sql
do $
declare owner_id uuid;
begin
  select id into owner_id
  from auth.users
  where email = 'omarowner@players.penaltyomar.com';

  if owner_id is null then
    raise exception 'Owner account not found. Create the omarowner account in the game first.';
  end if;

  update auth.users
  set email = 'elwanpenaltypros@players.penaltyomar.com',
      email_confirmed_at = coalesce(email_confirmed_at, now())
  where id = owner_id;

  update public.player_profiles
  set username = 'elwanpenaltypros', role = 'admin'
  where user_id = owner_id;
end $;
```
The owner username `elwanpenaltypros` is reserved so another player cannot claim it. The query also changes the internal sign-in address to match the new username. After it succeeds, sign out and sign back in using `elwanpenaltypros` to refresh admin permissions. This SQL promotion must be run from the trusted Supabase SQL Editor.

## Security notes
- New profiles are always created with the `player` role.
- Row-level security prevents users from reading other players' profiles or changing their role.
- The admin role is assigned only by the trusted project owner in SQL Editor.
- Do not expose service-role keys or database passwords in client-side code.
