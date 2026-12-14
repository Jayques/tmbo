-- =====================================================================
--  TMBO: announce a new version to everyone with notifications on.
--  Run in Supabase > SQL Editor AFTER the new version is live on Netlify
--  (and after you've checked it on your own phone).
--
--  Before running, edit:
--    YOUR-PROJECT-REF  -> the part before .supabase.co in your Project URL
--    YOUR-CRON-SECRET  -> your CRON_SECRET
--    version / changes -> must match APP_VERSION and RELEASE_NOTES in js/config.js
--
--  Safe to run twice: each person is notified once per version.
--  Don't commit the edited copy (with your secret) to GitHub.
-- =====================================================================
select net.http_post(
  url     := 'https://YOUR-PROJECT-REF.supabase.co/functions/v1/announce-release',
  headers := jsonb_build_object('Content-Type', 'application/json', 'x-cron-secret', 'YOUR-CRON-SECRET'),
  body    := jsonb_build_object(
    'version', '1.1.0',
    'changes', jsonb_build_array(
      'Tasks and events can now have a checklist, photos and links (tasks carry them over to the next day)',
      'Photos are stored privately in your account, with a 25 MB storage meter',
      'New Profile: your email, password reset, activity stats and photo storage',
      'Choose a color for the quote on your Home screen',
      'Share TMBO with family and friends from your Profile',
      'Send feedback to the developer from your Profile',
      'The + button on Home lets you add a task, an event, or start studying',
      'New events use the date you’re viewing in the Calendar, and Event is now the default type',
      'Multi-day events: pick a start and end date, and the event is shaded in its own color across the calendar',
      'Show-password eye icon on every password field',
      'Easier install: one tap on Android, step-by-step help on iPhone',
      'Home Screen shortcuts and an iPhone launch screen'
    )
  )
);

-- Wait a few seconds, then check the result, e.g. {"version":"1.1.0","users":3,"sent":4,"failed":0}:
-- select status_code, content from net._http_response order by created desc limit 1;
