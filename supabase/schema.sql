-- Islam Sales School portal (code login). Run in Supabase → SQL Editor → New query → Run.
-- Students type their portal code (no email or password). The coach logs in with email and password.
-- Needs: Authentication → Sign In / Providers → "Allow anonymous sign-ins" switched ON.

drop trigger if exists check_roster on auth.users;
drop function if exists public.check_roster();
drop table if exists public.progress cascade;
drop table if exists public.members cascade;
drop table if exists public.roster cascade;

create table public.roster (
  code text primary key,
  name text not null,
  dash text,
  created_at timestamptz default now()
);
create table if not exists public.admins (email text primary key);
create table public.members (
  user_id uuid primary key references auth.users on delete cascade,
  code text not null references public.roster on delete cascade on update cascade
);
create table public.progress (
  code text primary key references public.roster on delete cascade on update cascade,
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
create or replace function public.my_code() returns text language sql stable security definer set search_path = public as $$
  select code from members where user_id = auth.uid()
$$;

-- A student types their code: if it's on the roster, this device is linked to it.
create or replace function public.redeem_code(c text) returns json language plpgsql security definer set search_path = public as $$
declare r roster;
begin
  if auth.uid() is null then raise exception 'not_signed_in'; end if;
  select * into r from roster where code = upper(trim(c));
  if not found then return null; end if;
  insert into members (user_id, code) values (auth.uid(), r.code)
    on conflict (user_id) do update set code = excluded.code;
  return json_build_object('code', r.code, 'name', r.name, 'dash', r.dash);
end $$;

alter table public.roster enable row level security;
alter table public.admins enable row level security;
alter table public.members enable row level security;
alter table public.progress enable row level security;
alter table public.settings enable row level security;

create policy roster_read on public.roster for select using (code = public.my_code() or public.is_admin());
create policy roster_write on public.roster for all using (public.is_admin()) with check (public.is_admin());
drop policy if exists admins_read on public.admins;
create policy admins_read on public.admins for select using (lower(email) = public.my_email());
create policy members_read on public.members for select using (user_id = auth.uid() or public.is_admin());
create policy progress_read on public.progress for select using (code = public.my_code() or public.is_admin());
create policy progress_insert on public.progress for insert with check (code = public.my_code());
create policy progress_update on public.progress for update using (code = public.my_code()) with check (code = public.my_code());
drop policy if exists settings_read on public.settings;
create policy settings_read on public.settings for select using (auth.role() = 'authenticated');
drop policy if exists settings_write on public.settings;
create policy settings_write on public.settings for all using (public.is_admin()) with check (public.is_admin());

-- Only the coach can make an email account (students use codes, which need no email)
create or replace function public.only_coach_emails() returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.email is not null and new.email <> '' and not exists (select 1 from admins where lower(email) = lower(new.email)) then
    raise exception 'not_allowed';
  end if;
  return new;
end $$;
drop trigger if exists only_coach_emails on auth.users;
create trigger only_coach_emails before insert on auth.users for each row execute function public.only_coach_emails();

grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on public.roster, public.settings, public.progress to authenticated;
grant select on public.admins, public.members to authenticated;
grant execute on function public.is_admin(), public.my_email(), public.my_code(), public.redeem_code(text) to authenticated;

insert into public.admins (email) values ('cameronbenjelloun29@gmail.com') on conflict do nothing;
insert into public.settings (key, value) values ('discord', 'https://discord.gg/gxMjMVB') on conflict do nothing;

-- Students (same codes as the old portal)
insert into public.roster (code, name, dash) values
('ISS-2E6WSY','Abdelfatah','https://www.notion.so/38ab7d7aa38282bab3a6010d66235f94'),
('ISS-2W89QC','Abdelfatah','https://app.notion.com/p/Abdelfatah-Student-Dashboard-38ab7d7aa38282bab3a6010d66235f94'),
('ISS-642RMY','Elias','https://www.notion.so/a6fb7d7aa38283d7a50b0125f0582706'),
('ISS-654Q8F','Walid','https://www.notion.so/b06b7d7aa3828282a46f81f33f62ede1'),
('ISS-69AY7B','Jamal','https://www.notion.so/411b7d7aa38281909e8bd0b7ae820a79'),
('ISS-6X2HMV','Ahmad','https://www.notion.so/e64b7d7aa3828384b9f9017c92021d36'),
('ISS-8DW6PT','Abu Bakr','https://www.notion.so/4a3b7d7aa38282dea75981a117885859'),
('ISS-9GVS8S','Umar','https://www.notion.so/95fb7d7aa38282968c5581a0543286a3'),
('ISS-AP26E6','Omar','https://www.notion.so/296b7d7aa382833baca58119f0c9e6c0'),
('ISS-BS4BNA','Mohammed Sahil','https://www.notion.so/1d9b7d7aa382828c885f819ed713433b'),
('ISS-CE8736','Abdullah','https://app.notion.com/p/Abdullah-Student-Dashboard-4e3b7d7aa382830ca69f01cda9f42b51'),
('ISS-DHPCEE','Saeed','https://app.notion.com/p/442b7d7aa38281e7a3b7dc8b429189a2'),
('ISS-ECE9J6','Emre','https://app.notion.com/p/Emre-Student-Dashboard-925b7d7aa382834fb6da817bdf6ba952'),
('ISS-EMFNZ5','Danyal','https://www.notion.so/04cb7d7aa38283db855681e320983c3e'),
('ISS-F7G3SC','Abdullah','https://www.notion.so/4e3b7d7aa382830ca69f01cda9f42b51'),
('ISS-LJTA9H','Hammad','https://www.notion.so/f4fb7d7aa3828394b5fb01632acc4659'),
('ISS-N2ABLY','Emre','https://www.notion.so/925b7d7aa382834fb6da817bdf6ba952'),
('ISS-S7927H','Sakariye','https://www.notion.so/803b7d7aa38282f6a33901e6650c2344'),
('ISS-TVMGPY','Isse','https://www.notion.so/fe0b7d7aa38283e78ade81416fec321c'),
('ISS-UCJXFK','Shreya','https://www.notion.so/7beb7d7aa38283df97ae012db956a4c9'),
('ISS-UWFNZ4','Shummon','https://www.notion.so/b35b7d7aa3828249b94581ef11fd04ba'),
('ISS-VEM3NE','Eisa','https://www.notion.so/ce0b7d7aa382834faa6601d1644ce9ae'),
('ISS-VP4K6N','Abdulrahman','https://www.notion.so/fceb7d7aa3828300859b0167aa3f7578'),
('ISS-XQ6BZ2','Jemimah','https://www.notion.so/9f2b7d7aa382838cbde0014599dec00a')
on conflict (code) do nothing;
