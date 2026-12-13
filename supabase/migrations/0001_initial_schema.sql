-- Yalla Read initial schema. Run in Supabase SQL Editor.
create extension if not exists pgcrypto;
create table if not exists public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 username text unique,
 display_name text not null default 'قارئ جديد',
 avatar_url text,
 bio text,
 verified boolean not null default false,
 premium_unlocked boolean not null default false,
 invite_code text unique not null default upper(substr(encode(gen_random_bytes(6),'hex'),1,10)),
 created_at timestamptz not null default now()
);
create table if not exists public.publisher_profiles (
 user_id uuid primary key references public.profiles(id) on delete cascade,
 display_name text not null,
 description text,
 is_approved boolean not null default false,
 created_at timestamptz not null default now()
);
create table if not exists public.books (
 id uuid primary key default gen_random_uuid(),
 publisher_id uuid not null references public.profiles(id),
 title text not null,
 author text,
 description text,
 category text,
 cover_path text,
 file_path text,
 price numeric(10,2) not null default 0 check(price >= 0),
 is_free boolean not null default true,
 status text not null default 'pending' check(status in ('pending','published','rejected')),
 created_at timestamptz not null default now()
);
create table if not exists public.channels (
 id uuid primary key default gen_random_uuid(),
 owner_id uuid not null references public.profiles(id),
 name text not null,
 description text,
 cover_path text,
 is_public boolean not null default true,
 created_at timestamptz not null default now()
);
create table if not exists public.channel_members (
 channel_id uuid references public.channels(id) on delete cascade,
 user_id uuid references public.profiles(id) on delete cascade,
 role text not null default 'member' check(role in ('owner','moderator','member')),
 created_at timestamptz not null default now(),
 primary key(channel_id,user_id)
);
create table if not exists public.channel_posts (
 id uuid primary key default gen_random_uuid(),
 channel_id uuid not null references public.channels(id) on delete cascade,
 author_id uuid not null references public.profiles(id),
 body text not null,
 created_at timestamptz not null default now()
);
create table if not exists public.messages (
 id uuid primary key default gen_random_uuid(),
 sender_id uuid not null references public.profiles(id),
 recipient_id uuid not null references public.profiles(id),
 body text not null,
 created_at timestamptz not null default now(),
 read_at timestamptz
);
create table if not exists public.invite_attributions (
 id uuid primary key default gen_random_uuid(),
 inviter_id uuid not null references public.profiles(id),
 invited_user_id uuid not null unique references public.profiles(id),
 created_at timestamptz not null default now(),
 check(inviter_id <> invited_user_id)
);
create index if not exists books_status_created_idx on public.books(status,created_at desc);
create index if not exists channel_posts_channel_created_idx on public.channel_posts(channel_id,created_at desc);
create index if not exists messages_pair_created_idx on public.messages(sender_id,recipient_id,created_at desc);
alter table public.profiles enable row level security;
alter table public.publisher_profiles enable row level security;
alter table public.books enable row level security;
alter table public.channels enable row level security;
alter table public.channel_members enable row level security;
alter table public.channel_posts enable row level security;
alter table public.messages enable row level security;
alter table public.invite_attributions enable row level security;
create policy "profiles are viewable" on public.profiles for select using (true);
create policy "users update own profile" on public.profiles for update using (auth.uid()=id) with check(auth.uid()=id);
create policy "users insert own profile" on public.profiles for insert with check(auth.uid()=id);
create policy "publisher profile view" on public.publisher_profiles for select using (true);
create policy "publisher profile own insert" on public.publisher_profiles for insert with check(auth.uid()=user_id);
create policy "publisher profile own update" on public.publisher_profiles for update using(auth.uid()=user_id) with check(auth.uid()=user_id);
create policy "published books public" on public.books for select using(status='published');
create policy "publisher sees own books" on public.books for select using(auth.uid()=publisher_id);
create policy "publisher creates books" on public.books for insert with check(auth.uid()=publisher_id);
create policy "publisher edits own pending books" on public.books for update using(auth.uid()=publisher_id and status='pending') with check(auth.uid()=publisher_id);
create policy "public channels visible" on public.channels for select using(is_public=true);
create policy "channel owner sees private" on public.channels for select using(auth.uid()=owner_id);
create policy "users create channels" on public.channels for insert with check(auth.uid()=owner_id);
create policy "owner edits channel" on public.channels for update using(auth.uid()=owner_id) with check(auth.uid()=owner_id);
create policy "members visible to signed in" on public.channel_members for select using(auth.uid() is not null);
create policy "users join public channels" on public.channel_members for insert with check(auth.uid()=user_id and exists(select 1 from public.channels c where c.id=channel_id and c.is_public=true));
create policy "channel posts visible to members" on public.channel_posts for select using(exists(select 1 from public.channel_members m where m.channel_id=channel_id and m.user_id=auth.uid()));
create policy "members create posts" on public.channel_posts for insert with check(auth.uid()=author_id and exists(select 1 from public.channel_members m where m.channel_id=channel_id and m.user_id=auth.uid()));
create policy "message participants read" on public.messages for select using(auth.uid()=sender_id or auth.uid()=recipient_id);
create policy "sender creates message" on public.messages for insert with check(auth.uid()=sender_id);
create policy "recipient marks read" on public.messages for update using(auth.uid()=recipient_id) with check(auth.uid()=recipient_id);
create policy "invitee or inviter sees attribution" on public.invite_attributions for select using(auth.uid()=inviter_id or auth.uid()=invited_user_id);
-- Attribution inserts should be performed by a trusted server-side function after OAuth signup.
