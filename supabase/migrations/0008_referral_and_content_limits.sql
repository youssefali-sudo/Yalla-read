-- Concurrency-safe invite cap and bounded community content.
create or replace function public.claim_yalla_invite(invite_code_input text)
returns jsonb language plpgsql security definer set search_path=public
as $$
declare current_user_id uuid := auth.uid(); inviter uuid; credited integer;
begin
 if current_user_id is null then raise exception 'يجب تسجيل الدخول أولاً'; end if;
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

alter table public.channel_posts add constraint channel_posts_body_length
check (char_length(body) between 1 and 4000);
alter table public.messages add constraint messages_body_length
check (char_length(body) between 1 and 4000);
