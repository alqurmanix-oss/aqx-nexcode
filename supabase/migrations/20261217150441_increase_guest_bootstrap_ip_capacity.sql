create or replace function private.nexcode_community_consume_rate_limit(
  p_actor_key text, p_action text, p_limit integer, p_window_seconds integer
) returns boolean
language plpgsql security definer set search_path = ''
as $function$
declare v_count integer; v_expected_limit integer; v_expected_window integer;
begin
  if p_actor_key is null or p_actor_key !~ '^[a-f0-9]{64}$' then return false; end if;
  case p_action
    when 'daily_claim' then v_expected_limit:=3; v_expected_window:=60;
    when 'gift_claim' then v_expected_limit:=3; v_expected_window:=60;
    when 'notifications_read' then v_expected_limit:=10; v_expected_window:=60;
    when 'idea_create' then v_expected_limit:=5; v_expected_window:=3600;
    when 'idea_vote' then v_expected_limit:=60; v_expected_window:=60;
    when 'poll_vote' then v_expected_limit:=5; v_expected_window:=3600;
    when 'experience_create' then v_expected_limit:=3; v_expected_window:=86400;
    when 'review_vote' then v_expected_limit:=40; v_expected_window:=60;
    when 'review_reply' then v_expected_limit:=8; v_expected_window:=60;
    when 'create_room' then v_expected_limit:=3; v_expected_window:=3600;
    when 'message_vote' then v_expected_limit:=50; v_expected_window:=60;
    when 'message_reply' then v_expected_limit:=8; v_expected_window:=60;
    when 'send_message' then v_expected_limit:=12; v_expected_window:=60;
    when 'guest_bootstrap' then v_expected_limit:=100; v_expected_window:=3600;
    when 'ip_daily_claim' then v_expected_limit:=30; v_expected_window:=60;
    when 'ip_gift_claim' then v_expected_limit:=30; v_expected_window:=60;
    when 'ip_notifications_read' then v_expected_limit:=100; v_expected_window:=60;
    when 'ip_idea_create' then v_expected_limit:=50; v_expected_window:=3600;
    when 'ip_idea_vote' then v_expected_limit:=600; v_expected_window:=60;
    when 'ip_poll_vote' then v_expected_limit:=50; v_expected_window:=3600;
    when 'ip_experience_create' then v_expected_limit:=30; v_expected_window:=86400;
    when 'ip_review_vote' then v_expected_limit:=400; v_expected_window:=60;
    when 'ip_review_reply' then v_expected_limit:=80; v_expected_window:=60;
    when 'ip_create_room' then v_expected_limit:=30; v_expected_window:=3600;
    when 'ip_message_vote' then v_expected_limit:=500; v_expected_window:=60;
    when 'ip_message_reply' then v_expected_limit:=80; v_expected_window:=60;
    when 'ip_send_message' then v_expected_limit:=120; v_expected_window:=60;
    when 'ip_review_submit' then v_expected_limit:=10; v_expected_window:=600;
    else return false;
  end case;
  if p_limit is distinct from v_expected_limit or p_window_seconds is distinct from v_expected_window then return false; end if;
  insert into private.nexcode_community_rate_limits(actor_key,action,window_started_at,request_count)
  values(p_actor_key,p_action,now(),1)
  on conflict(actor_key,action) do update
  set request_count=case when private.nexcode_community_rate_limits.window_started_at < now()-make_interval(secs=>p_window_seconds)
    then 1 else private.nexcode_community_rate_limits.request_count+1 end,
      window_started_at=case when private.nexcode_community_rate_limits.window_started_at < now()-make_interval(secs=>p_window_seconds)
    then now() else private.nexcode_community_rate_limits.window_started_at end
  returning request_count into v_count;
  return v_count<=v_expected_limit;
end;
$function$;
