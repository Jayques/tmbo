// =====================================================================
//  !! BEFORE UPLOADING: paste your real SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY
//  !! and VAPID_PUBLIC_KEY below (copy them from js/config.js on GitHub or
//  !! your live site). Everything else in this file is ready for v1.1.
// =====================================================================
//  TMBO configuration
//  Paste your own values below (see SETUP.md, Steps 3 and 6).
//  These values are SAFE to commit to GitHub: the publishable key only
//  works together with the Row Level Security rules in supabase/schema.sql.
//  NEVER put your secret / service_role key or VAPID private key here.
// =====================================================================

// Supabase > Project Settings > API Keys (or Data API) > Project URL
export const SUPABASE_URL = 'https://zfhupshmsajmcqyqzuul.supabase.co';

// Supabase > Project Settings > API Keys > Publishable key (sb_publishable_...)
// Older projects: use the "anon public" key instead.
export const SUPABASE_PUBLISHABLE_KEY = 'sb_publishable_AmXaPCVMyGklQNtlbfGTTQ__xMpehR5';

// From tools/generate-vapid-keys.html (the PUBLIC key only). Leave as-is to skip push notifications.
export const VAPID_PUBLIC_KEY = 'BNeppV-6-A8_S330-RKleU7ey7njqF5HirOHBQEkWwe0GaCVTOIJ0YLZv8rU8IDe24rnZ4ohBqOjZMIWXFlmte0';

// Your TMBO web address, used by "Share TMBO" (leave '' to use the address it's opened from)
export const APP_URL = 'https://tmbo.netlify.app';

// Change with every release. Shown in Profile > About.
export const APP_VERSION = '1.1.0';

// Every change in this release, one per line. Shown in "What's new" the first
// time someone opens this version, and in the "new version available" banner.
export const RELEASE_NOTES = [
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
  'Home Screen shortcuts and an iPhone launch screen',
];
