-- Yalla Read admin controls. Set a trusted user's Supabase Auth app_metadata.role to "admin"
-- in Supabase Dashboard > Authentication > Users before using /admin.
create or replace function public.yalla_is_admin()
returns boolean language sql stable security definer set search_path=public
as $$ select coalesce(auth.jwt()->'app_metadata'->>'role','')='admin' $$;

create or replace function public.yalla_admin_review_book(book_id_input uuid, decision text, note_input text default null)
returns void language plpgsql security definer set search_path=public
as $$
begin
 if not public.yalla_is_admin() then raise exception 'غير مصرح'; end if;
 if decision not in ('published','rejected') then raise exception 'قرار غير صالح'; end if;
 update public.books set status=decision,rejection_note=case when decision='rejected' then note_input else null end,
 published_at=case when decision='published' then now() else null end
 where id=book_id_input and status='pending';
 if not found then raise exception 'الكتاب غير موجود أو تمت مراجعته'; end if;
end;
$$;
revoke all on function public.yalla_admin_review_book(uuid,text,text) from public;
grant execute on function public.yalla_admin_review_book(uuid,text,text) to authenticated;

create or replace function public.yalla_admin_approve_publisher(publisher_id_input uuid, approve boolean)
returns void language plpgsql security definer set search_path=public
as $$
begin
 if not public.yalla_is_admin() then raise exception 'غير مصرح'; end if;
 update public.publisher_profiles set is_approved=approve where user_id=publisher_id_input;
end;
$$;
revoke all on function public.yalla_admin_approve_publisher(uuid,boolean) from public;
grant execute on function public.yalla_admin_approve_publisher(uuid,boolean) to authenticated;

create or replace function public.yalla_admin_verify_user(user_id_input uuid, verify boolean)
returns void language plpgsql security definer set search_path=public
as $$
begin
 if not public.yalla_is_admin() then raise exception 'غير مصرح'; end if;
 update public.profiles set verified=verify where id=user_id_input;
end;
$$;
revoke all on function public.yalla_admin_verify_user(uuid,boolean) from public;
grant execute on function public.yalla_admin_verify_user(uuid,boolean) to authenticated;

create policy "admins review publisher applications" on public.publisher_profiles
for update to authenticated using(public.yalla_is_admin())
with check(public.yalla_is_admin());
create policy "admins review book status" on public.books
for update to authenticated using(public.yalla_is_admin())
with check(public.yalla_is_admin());
create policy "admins verify readers" on public.profiles
for update to authenticated using(public.yalla_is_admin())
with check(public.yalla_is_admin());
create policy "admins review purchase requests" on public.book_purchase_requests
for update to authenticated using(public.yalla_is_admin())
with check(public.yalla_is_admin());

create or replace function public.enforce_premium_channel_background()
returns trigger language plpgsql security definer set search_path=public
as $$
declare premium boolean;
begin
 if new.background_path is distinct from old.background_path or new.premium_background is distinct from old.premium_background then
  select premium_unlocked into premium from public.profiles where id=auth.uid();
  if not coalesce(premium,false) and not public.yalla_is_admin() then
   raise exception 'خلفيات القنوات المخصصة ميزة Premium';
  end if;
 end if;
 return new;
end;
$$;
drop trigger if exists yalla_premium_channel_background on public.channels;
create trigger yalla_premium_channel_background before update on public.channels
for each row execute procedure public.enforce_premium_channel_background();
