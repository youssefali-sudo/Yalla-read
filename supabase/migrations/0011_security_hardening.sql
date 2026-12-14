-- Final RLS hardening for community roles, paid access, referrals and channel entitlements.

-- Channel visibility: authenticated users can see public channels and private channels they own or joined.
drop policy if exists "signed in users view channels" on public.channels;
create policy "members view available channels" on public.channels
for select to authenticated using (
 auth.uid() is not null and (
  is_public=true or owner_id=auth.uid() or exists(
   select 1 from public.channel_members m
   where m.channel_id=public.channels.id and m.user_id=auth.uid()
  )
 )
);

-- Only members can join public channels; channel owners can only claim their own owner role.
drop policy if exists "users join public channels" on public.channel_members;
create policy "safe channel membership" on public.channel_members
for insert to authenticated with check (
 auth.uid()=user_id and (
  (role='member' and exists(select 1 from public.channels c
    where c.id=public.channel_members.channel_id and c.is_public=true))
  or
  (role='owner' and exists(select 1 from public.channels c
    where c.id=public.channel_members.channel_id and c.owner_id=auth.uid()))
 )
);

-- The owner may create their owner membership; no one can self-assign moderator.
create or replace function public.enforce_premium_channel_background()
returns trigger language plpgsql security definer set search_path=public
as $$
declare premium boolean;
begin
 if (tg_op='INSERT' and (new.background_path is not null or new.premium_background))
    or (tg_op='UPDATE' and (
      new.background_path is distinct from old.background_path
      or new.premium_background is distinct from old.premium_background
    )) then
  select premium_unlocked into premium from public.profiles where id=auth.uid();
  if not coalesce(premium,false) and not public.yalla_is_admin() then
   raise exception 'خلفيات القنوات المخصصة ميزة Premium';
  end if;
 end if;
 return new;
end;
$$;
drop trigger if exists yalla_premium_channel_background on public.channels;
create trigger yalla_premium_channel_background
before insert or update on public.channels
for each row execute procedure public.enforce_premium_channel_background();

-- Purchase requests must originate from the buyer and always start pending for a published paid book.
create or replace function public.enforce_yalla_purchase_request()
returns trigger language plpgsql security definer set search_path=public
as $$
declare target_book public.books%rowtype;
begin
 if auth.uid() is null or new.buyer_id<>auth.uid() then raise exception 'غير مصرح'; end if;
 select * into target_book from public.books where id=new.book_id and status='published';
 if not found or target_book.is_free then raise exception 'هذا الكتاب غير متاح لطلبات الشراء'; end if;
 new.status := 'pending';
 return new;
end;
$$;
drop trigger if exists yalla_purchase_request_before_insert on public.book_purchase_requests;
create trigger yalla_purchase_request_before_insert
before insert on public.book_purchase_requests
for each row execute procedure public.enforce_yalla_purchase_request();

-- Referral credit is reserved for newly created profiles, not old accounts revisiting a referral link.
create or replace function public.claim_yalla_invite(invite_code_input text)
returns jsonb language plpgsql security definer set search_path=public
as $$
declare current_user_id uuid := auth.uid(); inviter uuid; credited integer; profile_created timestamptz;
begin
 if current_user_id is null then raise exception 'يجب تسجيل الدخول أولاً'; end if;
 select created_at into profile_created from public.profiles where id=current_user_id;
 if profile_created is null or profile_created < now()-interval '24 hours' then
  return jsonb_build_object('ok',false,'reason','not_a_new_signup');
 end if;
 select id into inviter from public.profiles where invite_code=upper(trim(invite_code_input));
 if inviter is null then return jsonb_build_object('ok',false,'reason','invalid_code'); end if;
 if inviter=current_user_id then return jsonb_build_object('ok',false,'reason','self_invite'); end if;
 perform pg_advisory_xact_lock(hashtext(inviter::text));
 if exists(select 1 from public.invite_attributions where invited_user_id=current_user_id) then
  return jsonb_build_object('ok',false,'reason','already_claimed');
 end if;
 select count(*) into credited from public.invite_attributions where inviter_id=inviter;
 if credited>=100 then return jsonb_build_object('ok',false,'reason','invite_limit'); end if;
 insert into public.invite_attributions(inviter_id,invited_user_id) values(inviter,current_user_id)
 on conflict(invited_user_id) do nothing;
 select count(*) into credited from public.invite_attributions where inviter_id=inviter;
 if credited>=100 then update public.profiles set premium_unlocked=true where id=inviter; end if;
 return jsonb_build_object('ok',true,'credited',true,'invites',credited);
end;
$$;
revoke all on function public.claim_yalla_invite(text) from public;
grant execute on function public.claim_yalla_invite(text) to authenticated;

-- Message recipients may only mark their own incoming message as read.
revoke update on public.messages from authenticated;
grant update (read_at) on public.messages to authenticated;
