// =====================================================================
//  TMBO: notify-feedback (Supabase Edge Function)
//  Called by the database (supabase/feedback-alert.sql) each time someone
//  sends feedback. Pushes it to every device where YOU (the developer)
//  turned on TMBO notifications.
//
//  Secrets (Supabase > Edge Functions > Secrets):
//    ADMIN_USER_ID   your TMBO user id (Authentication > Users > your row)
//    + the existing VAPID_PUBLIC_KEY, VAPID_PRIVATE_KEY, VAPID_SUBJECT, CRON_SECRET
// =====================================================================
import webpush from 'npm:web-push@3.6.7';
import { createClient } from 'npm:@supabase/supabase-js@2';

const SERVICE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? Deno.env.get('SERVICE_KEY')!;
const CRON_SECRET = Deno.env.get('CRON_SECRET') ?? '';
const ADMIN_USER_ID = Deno.env.get('ADMIN_USER_ID') ?? '';
webpush.setVapidDetails(
  Deno.env.get('VAPID_SUBJECT') ?? 'mailto:admin@example.com',
  Deno.env.get('VAPID_PUBLIC_KEY')!,
  Deno.env.get('VAPID_PRIVATE_KEY')!,
);
const db = createClient(Deno.env.get('SUPABASE_URL')!, SERVICE_KEY, { auth: { persistSession: false } });

Deno.serve(async (req) => {
  if (!CRON_SECRET || req.headers.get('x-cron-secret') !== CRON_SECRET) return new Response('Unauthorized', { status: 401 });
  if (!ADMIN_USER_ID) return new Response('Set the ADMIN_USER_ID secret', { status: 500 });
  // deno-lint-ignore no-explicit-any
  let r: any = {};
  try { r = (await req.json()).record ?? {}; } catch { /* empty body */ }

  const stars = r.rating ? ' ' + '★'.repeat(r.rating) : '';
  const kind = String(r.kind ?? 'other'); const label = kind[0].toUpperCase() + kind.slice(1);
  const msg = String(r.message ?? '').replace(/\s+/g, ' ').slice(0, 140);
  const payload = JSON.stringify({
    title: `New TMBO feedback${stars}`,
    body: `${label}: ${msg}${String(r.message ?? '').length > 140 ? '…' : ''}\n${r.user_id ? 'From an account' : 'From a guest'} · v${r.app_version ?? '?'} · ${r.device ?? ''}`,
    url: '/', tag: `feedback-${r.id ?? Date.now()}`,
  });

  const { data: subs, error } = await db.from('push_subscriptions').select('*').eq('user_id', ADMIN_USER_ID);
  if (error) return new Response(`error: ${error.message}`, { status: 500 });
  let sent = 0;
  for (const s of subs ?? []) {
    try {
      await webpush.sendNotification({ endpoint: s.endpoint, keys: { p256dh: s.p256dh, auth: s.auth } }, payload, { TTL: 86400 });
      sent++;
    } catch (e) {
      // deno-lint-ignore no-explicit-any
      const code = (e as any)?.statusCode;
      if (code === 404 || code === 410) await db.from('push_subscriptions').delete().eq('id', s.id);
    }
  }
  return Response.json({ sent, devices: subs?.length ?? 0 });
});
