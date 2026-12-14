# Penalty Omar — Supabase setup

The game is hosted on GitHub Pages. Supabase supplies authentication and the protected player profile table.

## 1. Create the database objects
1. Open your Supabase project.
2. Open **SQL Editor** and create a new query.
3. Paste the complete contents of `supabase/schema.sql` and run it.

## 2. Choose the sign-in method
For username-and-password-only accounts, the game can use a generated internal email address. That requires turning **Confirm email** off in Supabase Authentication settings. This means players will not have email-based password recovery. If you want password recovery, use real email addresses instead.

## 3. Send the public project settings
In Project Settings → API (or API Keys), copy:
- Project URL
- Publishable key (or legacy anon/public key)

These are intended for browser use. Never share or put the `service_role` / secret key in the game or GitHub.

## 4. Create the owner account
Once the sign-in UI is connected and the owner account is created, run this in SQL Editor, replacing the email with the owner login's actual internal email:
```sql
update public.player_profiles
set username = 'elwanpenaltypros', role = 'admin'
where user_id = (select id from auth.users where email = 'YOUR_OWNER_LOGIN_EMAIL');
```
The owner username is reserved so another player cannot claim it. This SQL promotion must be run from the trusted Supabase SQL Editor.

## Security notes
- New profiles are always created with the `player` role.
- Row-level security prevents users from reading other players' profiles or changing their role.
- The admin role is assigned only by the trusted project owner in SQL Editor.
- Do not expose service-role keys or database passwords in client-side code.
