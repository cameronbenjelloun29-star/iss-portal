-- Islam Sales School portal: run this once in Supabase → SQL Editor → New query → Run.

create table if not exists public.roster (
  email text primary key,
  name text not null,
  dash text,
  created_at timestamptz default now()
);
create table if not exists public.admins (email text primary key);
create table if not exists public.progress (
  user_id uuid primary key references auth.users on delete cascade,
  email text,
  items jsonb not null default '{}'::jsonb,
  updated_at timestamptz default now()
);
create table if not exists public.settings (key text primary key, value text);

create or replace function public.my_email() returns text language sql stable as $$
  select lower(coalesce(auth.jwt() ->> 'email', ''))
$$;
create or replace function public.is_admin() returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from admins where lower(email) = public.my_email())
$$;

alter table public.roster enable row level security;
alter table public.admins enable row level security;
alter table public.progress enable row level security;
alter table public.settings enable row level security;

-- roster: a student sees their own row; the coach sees and edits everyone
drop policy if exists roster_read on public.roster;
create policy roster_read on public.roster for select using (lower(email) = public.my_email() or public.is_admin());
drop policy if exists roster_write on public.roster;
create policy roster_write on public.roster for all using (public.is_admin()) with check (public.is_admin());

-- admins: you can only check whether you yourself are an admin
drop policy if exists admins_read on public.admins;
create policy admins_read on public.admins for select using (lower(email) = public.my_email());

-- progress: students read and write only their own; the coach can read all
drop policy if exists progress_read on public.progress;
create policy progress_read on public.progress for select using (user_id = auth.uid() or public.is_admin());
drop policy if exists progress_insert on public.progress;
create policy progress_insert on public.progress for insert with check (user_id = auth.uid());
drop policy if exists progress_update on public.progress;
create policy progress_update on public.progress for update using (user_id = auth.uid()) with check (user_id = auth.uid());

-- settings (Discord link, module videos): any logged-in student reads, only the coach writes
drop policy if exists settings_read on public.settings;
create policy settings_read on public.settings for select using (auth.role() = 'authenticated');
drop policy if exists settings_write on public.settings;
create policy settings_write on public.settings for all using (public.is_admin()) with check (public.is_admin());

-- Only emails on the roster (or the coach) can create an account
create or replace function public.check_roster() returns trigger language plpgsql security definer set search_path = public as $$
begin
  if not exists (select 1 from roster where lower(email) = lower(new.email))
     and not exists (select 1 from admins where lower(email) = lower(new.email)) then
    raise exception 'not_on_roster';
  end if;
  return new;
end $$;
drop trigger if exists check_roster on auth.users;
create trigger check_roster before insert on auth.users for each row execute function public.check_roster();

-- Starting data
insert into public.admins (email) values ('cameronbenjelloun29@gmail.com') on conflict do nothing;
insert into public.settings (key, value) values ('discord', 'https://discord.gg/gxMjMVB') on conflict do nothing;

-- Let the website (logged-in users) use these tables; the policies above still decide what each person can see.
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on public.roster, public.settings, public.progress to authenticated;
grant select on public.admins to authenticated;
grant execute on function public.is_admin(), public.my_email() to authenticated;
