-- Yalla Read storage, favorites, channel feed and controlled file access.
alter table public.channels add column if not exists background_path text;
alter table public.channels add column if not exists premium_background boolean not null default false;
alter table public.books add column if not exists file_mime text;
alter table public.books add column if not exists file_size bigint;

create table if not exists public.user_favorites (
 user_id uuid not null references public.profiles(id) on delete cascade,
 book_id uuid not null references public.books(id) on delete cascade,
 created_at timestamptz not null default now(),
 primary key(user_id,book_id)
);
alter table public.user_favorites enable row level security;
create policy "users manage own favorites" on public.user_favorites
for all to authenticated using(auth.uid()=user_id) with check(auth.uid()=user_id);

-- Users can only join public channels; owners are auto-members via ownership checks.
drop policy if exists "signed in users join channels" on public.channel_members;
create policy "users join public channels" on public.channel_members
for insert to authenticated with check (
 auth.uid()=user_id and exists(
  select 1 from public.channels c
  where c.id=public.channel_members.channel_id and c.is_public=true
 )
);

-- Force every new book to enter moderation as pending, never published by a client.
create or replace function public.enforce_yalla_book_quota()
returns trigger language plpgsql security definer set search_path = public
as $$
declare has_premium boolean; approved boolean; monthly_count integer;
begin
 if auth.uid() is null or auth.uid() <> new.publisher_id then
  raise exception 'غير مصرح بنشر هذا الكتاب';
 end if;
 select coalesce(p.premium_unlocked,false) into has_premium from public.profiles p where p.id=new.publisher_id;
 select coalesce(pp.is_approved,false) into approved from public.publisher_profiles pp where pp.user_id=new.publisher_id;
 if not coalesce(approved,false) then raise exception 'يجب اعتماد حساب الناشر قبل إضافة الكتب'; end if;
 if tg_op='INSERT' then
  new.status := 'pending';
  if not coalesce(has_premium,false) then
   select count(*) into monthly_count from public.books
   where publisher_id=new.publisher_id and created_at>=date_trunc('month',now())
    and created_at<date_trunc('month',now())+interval '1 month' and status<>'rejected';
   if monthly_count>=3 then raise exception 'وصلت إلى الحد المجاني: 3 كتب شهرياً'; end if;
  end if;
 end if;
 return new;
end;
$$;

-- Private book files and public cover artwork live in separate buckets.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values ('yalla-book-files','yalla-book-files',false,52428800,array['application/pdf','application/epub+zip'])
on conflict(id) do nothing;
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values ('yalla-book-covers','yalla-book-covers',true,5242880,array['image/jpeg','image/png','image/webp'])
on conflict(id) do nothing;

create policy "publishers upload own book files" on storage.objects
for insert to authenticated with check (
 bucket_id='yalla-book-files' and (storage.foldername(name))[1]=auth.uid()::text
);
create policy "read authorized book files" on storage.objects
for select to authenticated using (
 bucket_id='yalla-book-files' and (
  (storage.foldername(name))[1]=auth.uid()::text
  or exists(select 1 from public.books b
    where b.id::text=(storage.foldername(name))[2]
    and b.status='published' and b.is_free=true)
  or exists(select 1 from public.books b
    join public.book_purchase_requests r on r.book_id=b.id
    where b.id::text=(storage.foldername(name))[2]
    and r.buyer_id=auth.uid() and r.status='approved')
 )
);
create policy "publishers upload own covers" on storage.objects
for insert to authenticated with check (
 bucket_id='yalla-book-covers' and (storage.foldername(name))[1]=auth.uid()::text
);
create policy "public read book covers" on storage.objects
for select using(bucket_id='yalla-book-covers');
