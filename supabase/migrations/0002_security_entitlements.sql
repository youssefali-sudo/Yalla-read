-- Yalla Read production hardening and core entitlements
create extension if not exists pgcrypto;

-- Profile creation is tied to a real Supabase Auth account.
create or replace function public.handle_new_yalla_user()
returns trigger language plpgsql security definer set search_path = public
as $$
declare
  chosen_name text;
begin
  chosen_name := coalesce(nullif(trim(new.raw_user_meta_data->>'full_name'), ''),
                          nullif(trim(new.raw_user_meta_data->>'name'), ''),
                          split_part(coalesce(new.email, 'قارئ جديد'), '@', 1),
                          'قارئ جديد');
  insert into public.profiles(id, display_name)
  values(new.id, left(chosen_name, 80))
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_yalla_auth_user_created on auth.users;
create trigger on_yalla_auth_user_created
after insert on auth.users
for each row execute procedure public.handle_new_yalla_user();

-- Keep privileged profile fields server-controlled.
drop policy if exists "users update own profile" on public.profiles;
create policy "users update own safe profile" on public.profiles
for update using (auth.uid() = id)
with check (auth.uid() = id);
revoke update on public.profiles from authenticated;
grant update (username, display_name, avatar_url, bio) on public.profiles to authenticated;

-- Referral attribution: one claim per new account, no self-referrals, max 100 credited invites.
create or replace function public.claim_yalla_invite(invite_code_input text)
returns jsonb language plpgsql security definer set search_path = public
as $$
declare
  current_user_id uuid := auth.uid();
  inviter uuid;
  credited integer;
begin
  if current_user_id is null then
    raise exception 'يجب تسجيل الدخول أولاً';
  end if;
  select id into inviter from public.profiles
  where invite_code = upper(trim(invite_code_input));
  if inviter is null then
    return jsonb_build_object('ok', false, 'reason', 'invalid_code');
  end if;
  if inviter = current_user_id then
    return jsonb_build_object('ok', false, 'reason', 'self_invite');
  end if;
  if exists(select 1 from public.invite_attributions where invited_user_id = current_user_id) then
    return jsonb_build_object('ok', false, 'reason', 'already_claimed');
  end if;
  select count(*) into credited from public.invite_attributions where inviter_id = inviter;
  if credited >= 100 then
    return jsonb_build_object('ok', false, 'reason', 'invite_limit');
  end if;
  insert into public.invite_attributions(inviter_id, invited_user_id)
  values(inviter, current_user_id)
  on conflict (invited_user_id) do nothing;
  select count(*) into credited from public.invite_attributions where inviter_id = inviter;
  if credited >= 100 then
    update public.profiles set premium_unlocked = true where id = inviter;
  end if;
  return jsonb_build_object('ok', true, 'credited', true, 'invites', credited);
end;
$$;
revoke all on function public.claim_yalla_invite(text) from public;
grant execute on function public.claim_yalla_invite(text) to authenticated;

-- Publisher applications and monthly free publishing quota.
alter table public.publisher_profiles add column if not exists website text;
alter table public.publisher_profiles add column if not exists social_link text;
alter table public.books add column if not exists published_at timestamptz;
alter table public.books add column if not exists rejection_note text;

create or replace function public.enforce_yalla_book_quota()
returns trigger language plpgsql security definer set search_path = public
as $$
declare
  has_premium boolean;
  approved boolean;
  monthly_count integer;
begin
  if auth.uid() is null or auth.uid() <> new.publisher_id then
    raise exception 'غير مصرح بنشر هذا الكتاب';
  end if;
  select coalesce(p.premium_unlocked, false) into has_premium
  from public.profiles p where p.id = new.publisher_id;
  select coalesce(pp.is_approved, false) into approved
  from public.publisher_profiles pp where pp.user_id = new.publisher_id;
  if not coalesce(approved, false) then
    raise exception 'يجب اعتماد حساب الناشر قبل إضافة الكتب';
  end if;
  if not coalesce(has_premium, false) then
    select count(*) into monthly_count from public.books
    where publisher_id = new.publisher_id
      and created_at >= date_trunc('month', now())
      and created_at < date_trunc('month', now()) + interval '1 month'
      and status <> 'rejected';
    if monthly_count >= 3 then
      raise exception 'وصلت إلى الحد المجاني: 3 كتب شهرياً';
    end if;
  end if;
  return new;
end;
$$;
drop trigger if exists yalla_book_quota_before_insert on public.books;
create trigger yalla_book_quota_before_insert
before insert on public.books
for each row execute procedure public.enforce_yalla_book_quota();

-- Publisher ownership can be requested by any signed-in reader; approval is admin-only.
drop policy if exists "publisher profile own insert" on public.publisher_profiles;
drop policy if exists "publisher profile own update" on public.publisher_profiles;
create policy "reader applies as publisher" on public.publisher_profiles
for insert with check (auth.uid() = user_id and is_approved = false);
create policy "publisher edits own application" on public.publisher_profiles
for update using (auth.uid() = user_id and is_approved = false)
with check (auth.uid() = user_id and is_approved = false);

-- Channels and community are account-only. Membership is private to the current user.
drop policy if exists "public channels visible" on public.channels;
drop policy if exists "channel owner sees private" on public.channels;
create policy "signed in users view channels" on public.channels
for select to authenticated using (auth.uid() is not null);
drop policy if exists "members visible to signed in" on public.channel_members;
create policy "users see own memberships" on public.channel_members
for select to authenticated using (auth.uid() = user_id);
drop policy if exists "channel posts visible to members" on public.channel_posts;
create policy "members read channel posts" on public.channel_posts
for select to authenticated using (
  exists(select 1 from public.channel_members m
    where m.channel_id = public.channel_posts.channel_id and m.user_id = auth.uid())
  or exists(select 1 from public.channels c
    where c.id = public.channel_posts.channel_id and c.owner_id = auth.uid())
);
drop policy if exists "members create posts" on public.channel_posts;
create policy "members create channel posts" on public.channel_posts
for insert to authenticated with check (
  auth.uid() = author_id and (
    exists(select 1 from public.channel_members m
      where m.channel_id = public.channel_posts.channel_id and m.user_id = auth.uid())
    or exists(select 1 from public.channels c
      where c.id = public.channel_posts.channel_id and c.owner_id = auth.uid())
  )
);
drop policy if exists "users create channels" on public.channels;
create policy "signed in users create channels" on public.channels
for insert to authenticated with check (auth.uid() = owner_id);
drop policy if exists "owner edits channel" on public.channels;
create policy "owner edits channel" on public.channels
for update to authenticated using (auth.uid() = owner_id) with check (auth.uid() = owner_id);
drop policy if exists "users join public channels" on public.channel_members;
create policy "signed in users join channels" on public.channel_members
for insert to authenticated with check (auth.uid() = user_id);

-- Users may only send messages as themselves and read their own conversations.
drop policy if exists "sender creates message" on public.messages;
create policy "sender creates own message" on public.messages
for insert to authenticated with check (auth.uid() = sender_id and sender_id <> recipient_id);
drop policy if exists "recipient marks read" on public.messages;
create policy "recipient marks own messages read" on public.messages
for update to authenticated using (auth.uid() = recipient_id)
with check (auth.uid() = recipient_id);

-- Referral attribution rows are read-only to clients.
revoke insert, update, delete on public.invite_attributions from anon, authenticated;
grant select on public.invite_attributions to authenticated;

-- Public visitors can see only published book metadata. Files remain private.
drop policy if exists "publisher creates books" on public.books;
create policy "approved publishers submit books" on public.books
for insert to authenticated with check (
  auth.uid() = publisher_id and exists(
    select 1 from public.publisher_profiles pp
    where pp.user_id = auth.uid() and pp.is_approved = true
  )
);
drop policy if exists "publisher edits own pending books" on public.books;
create policy "publisher edits own pending books" on public.books
for update to authenticated using (auth.uid() = publisher_id and status = 'pending')
with check (auth.uid() = publisher_id and status = 'pending');

-- Book purchase requests are reviewed manually; no payment gateway is assumed.
create table if not exists public.book_purchase_requests (
  id uuid primary key default gen_random_uuid(),
  book_id uuid not null references public.books(id) on delete cascade,
  buyer_id uuid not null references public.profiles(id) on delete cascade,
  note text,
  status text not null default 'pending' check(status in ('pending','approved','rejected')),
  created_at timestamptz not null default now(),
  unique(book_id, buyer_id)
);
alter table public.book_purchase_requests enable row level security;
create policy "buyers view own purchase requests" on public.book_purchase_requests
for select to authenticated using (auth.uid() = buyer_id);
create policy "buyers request purchases" on public.book_purchase_requests
for insert to authenticated with check (auth.uid() = buyer_id);
