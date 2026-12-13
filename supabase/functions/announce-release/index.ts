// =====================================================================
//  TMBO: announce-release (Supabase Edge Function)
//  Sends "A new version of TMBO is available" with the full list of
//  changes to every device that turned on notifications.
//  Run it with supabase/announce-release.sql AFTER the new version is live.
//  Each person is notified once per version, even if you run it twice.
//  Uses the existing secrets: VAPID_PUBLIC_KEY, VAPID_PRIVATE_KEY,
//  VAPID_SUBJECT, CRON_SECRET
// =====================================================================
import webpush from 'npm:web-push@3.6.7';
import { createClient } from 'npm:@supabase/supabase-js@2';

const SERVICE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? Deno.env.get('SERVICE_KEY')!;
const CRON_SECRET = Deno.env.get('CRON_SECRET') ?? '';
webpush.setVapidDetails(
  Deno.env.get('VAPID_SUBJECT') ?? 'mailto:admin@example.com',
  Deno.env.get('VAPID_PUBLIC_KEY')!,
  Deno.env.get('VAPID_PRIVATE_KEY')!,
);
const db = createClient(Deno.env.get('SUPABASE_URL')!, SERVICE_KEY, { auth: { persistSession: false } });

Deno.serve(async (req) => {
  if (!CRON_SECRET || req.headers.get('x-cron-secret') !== CRON_SECRET) return new Response('Unauthorized', { status: 401 });
  // deno-lint-ignore no-explicit-any
  let input: any = {};
  try { input = await req.json(); } catch { /* empty body */ }
  const version = String(input.version ?? '').trim();
  if (!/^\d+\.\d+\.\d+$/.test(version)) return new Response('Send a version like {"version":"1.1.0"}', { status: 400 });
  const changes: string[] = (Array.isArray(input.changes) ? input.changes : []).map((c: unknown) => String(c).trim()).filter(Boolean);

  const title = input.title || `A new version of TMBO is available (v${version})`;
  const body = (input.body || 'Close and reopen TMBO to update.') +
    (changes.length ? `\n\nWhat’s new:\n${changes.map((c) => `• ${c}`).join('\n')}` : '');

  // deno-lint-ignore no-explicit-any
  const subs: any[] = [];
  for (let from = 0; ; from += 1000) {
    const { data, error } = await db.from('push_subscriptions').select('*').range(from, from + 999);
    if (error) return new Response(`error: ${error.message}`, { status: 500 });
    subs.push(...data);
    if (data.length < 1000) break;
  }
  const users = [...new Set(subs.map((s) => s.user_id))];
  if (!users.length) return Response.json({ version, users: 0, sent: 0, failed: 0 });

  // Claim "release:<version>:<user>" so nobody is notified twice for the same version
  const { data: claimed, error: claimErr } = await db.from('sent_reminders')
    .upsert(users.map((u) => ({ key: `release:${version}:${u}`, user_id: u })), { onConflict: 'key', ignoreDuplicates: true })
    .select('user_id');
  if (claimErr) return new Response(`error: ${claimErr.message}`, { status: 500 });
  const fresh = new Set((claimed ?? []).map((c) => c.user_id));

  let sent = 0, failed = 0;
  for (const s of subs.filter((s) => fresh.has(s.user_id))) {
    try {
      await webpush.sendNotification(
        { endpoint: s.endpoint, keys: { p256dh: s.p256dh, auth: s.auth } },
        JSON.stringify({ title, body, url: '/', tag: `release-${version}` }),
        { TTL: 7 * 24 * 3600 },
      );
      sent++;
    } catch (e) {
      failed++;
      // deno-lint-ignore no-explicit-any
      const code = (e as any)?.statusCode;
      if (code === 404 || code === 410) await db.from('push_subscriptions').delete().eq('id', s.id);
    }
  }
  return Response.json({ version, users: fresh.size, sent, failed, alreadyNotified: users.length - fresh.size });
});
