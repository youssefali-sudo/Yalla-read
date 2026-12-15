-- Yalla Read phase 2: presence and account activity.
-- Run after 0011_security_hardening.sql.
create table if not exists public.user_presence (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  last_seen_at timestamptz not null default now(),
  is_online boolean not null default true,
  updated_at timestamptz not null default now()
);
alter table public.user_presence enable row level security;
drop policy if exists "presence visible to authenticated" on public.user_presence;
create policy "presence visible to authenticated"
on public.user_presence for select to authenticated using (true);
drop policy if exists "users insert own presence" on public.user_presence;
create policy "users insert own presence"
on public.user_presence for insert to authenticated with check (auth.uid()=user_id);
drop policy if exists "users update own presence" on public.user_presence;
create policy "users update own presence"
on public.user_presence for update to authenticated
using (auth.uid()=user_id) with check (auth.uid()=user_id);

create or replace function public.yalla_update_presence(online_now boolean default true)
returns void language plpgsql security definer set search_path=public
as $$
begin
 if auth.uid() is null then raise exception 'يجب تسجيل الدخول'; end if;
 insert into public.user_presence(user_id,last_seen_at,is_online,updated_at)
 values(auth.uid(),now(),online_now,now())
 on conflict(user_id) do update set
  last_seen_at=now(), is_online=online_now, updated_at=now();
end;
$$;
revoke all on function public.yalla_update_presence(boolean) from public;
grant execute on function public.yalla_update_presence(boolean) to authenticated;
create index if not exists user_presence_online_idx
on public.user_presence(is_online,last_seen_at desc);

-- Online state expires automatically from the UI's perspective after 2 minutes
-- without a heartbeat; the database does not pretend stale sessions are online.
