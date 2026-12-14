-- =====================================================================
--  TMBO: push a notification to YOUR phone whenever someone sends feedback.
--  BEFORE running: deploy the notify-feedback Edge Function, then replace:
--    YOUR-PROJECT-REF  -> the part before .supabase.co in your Project URL
--    YOUR-CRON-SECRET  -> your CRON_SECRET (same one the reminders use)
--  Run in Supabase > SQL Editor. Don't commit the edited copy to GitHub.
-- =====================================================================
create or replace function public.tmbo_feedback_alert()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  perform net.http_post(
    url     := 'https://YOUR-PROJECT-REF.supabase.co/functions/v1/notify-feedback',
    headers := jsonb_build_object('Content-Type', 'application/json', 'x-cron-secret', 'YOUR-CRON-SECRET'),
    body    := jsonb_build_object('record', to_jsonb(new))
  );
  return new;
end $$;

drop trigger if exists tmbo_feedback_alert on public.feedback;
create trigger tmbo_feedback_alert after insert on public.feedback
  for each row execute function public.tmbo_feedback_alert();

-- Test it: insert a row and you should get a push within a few seconds.
-- insert into public.feedback (kind, message, app_version, device) values ('other', 'Test from SQL Editor', '1.1.0', 'SQL');
