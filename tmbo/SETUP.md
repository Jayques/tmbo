# TMBO Setup Guide

This guide takes you from the downloaded files to TMBO running on your iPhone, with accounts, syncing and push notifications. Everything here uses free plans.

**Time:** about 45–60 minutes.
**You'll need:**

- A GitHub account.
- A Supabase account (signing in with GitHub is fine).
- A Netlify account (sign up with GitHub too).
- An iPhone on iOS 16.4 or newer, if you want push notifications.

> Supabase occasionally renames buttons in its dashboard. If something below doesn't match exactly, look for the closest name in the same area. The meaning of each step stays the same.

---

## Part 1: Set up Supabase (database + accounts)

### Step 1: Create the project

1. Go to **supabase.com/dashboard** and click **New project**.
2. Fill in the form:
   - **Name:** `tmbo`
   - **Database password:** click **Generate a password** and save it in your password manager. (TMBO doesn't use it, but you may need it later.)
   - **Region:** East US (North Virginia)
3. Click **Create new project** and wait about 2 minutes.

### Step 2: Create the database tables

1. In the left sidebar, open **SQL Editor** and click **New query**.
2. Open `supabase/schema.sql` from the TMBO folder, copy **everything**, and paste it in.
3. Click **Run**. You should see **"Success. No rows returned."**
   Then do the same for each file in `supabase/migrations/` in number order (for example `001_v1.1.sql`). These bring the database up to the latest version.
4. Check your work: open **Table Editor**. You should see these tables: `tasks`, `task_completions`, `events`, `user_settings`, `custom_quotes`, `study_sessions`, `push_subscriptions` and `sent_reminders`. Under **Storage**, you should see a bucket named `home-photos`.

### Step 3: Turn on email login

1. Go to **Authentication → Sign In / Providers** (on some dashboards it's **Authentication → Providers**) and make sure **Email** is enabled.
2. Choose how sign-up should work:
   - **Easiest:** turn **Confirm email** OFF. New accounts work right away. This is good for personal use and testing.
   - **More secure:** leave it ON. New users click a link in their email, then come back to TMBO and sign in.

   On iPhone, the confirmation link opens in Safari, not the TMBO app. That's fine: after confirming, open TMBO from the Home Screen and sign in there.

### Step 4: Copy your keys into the app

1. Go to **Project Settings (gear icon) → API Keys**. Some dashboards call this **Data API**.
2. Copy the **Project URL**, which looks like `https://abcd1234.supabase.co`.
3. Copy the **Publishable key**, which starts with `sb_publishable_`. If you only see an **anon / public** key, use that instead.
4. Open `js/config.js` in a text editor and paste them in:

```js
export const SUPABASE_URL = 'https://abcd1234.supabase.co';
export const SUPABASE_PUBLISHABLE_KEY = 'sb_publishable_xxxxxxxxxxxxxxxx';
```

✅ These two values are safe to put on GitHub. The database rules from Step 2 keep everyone's data private.
❌ Never paste the **secret** or **service_role** key into any app file.

Leave `VAPID_PUBLIC_KEY` as it is for now. You'll fill it in during Part 4.

---

## Part 2: Put the code on GitHub

1. Go to **github.com/new**.
   - **Repository name:** `tmbo`
   - **Visibility:** Public (good for your portfolio) or Private (both work with Netlify).
   - Leave "Add a README" **unchecked**, because TMBO already has one.
   - Click **Create repository**.
2. On the next page, click **"uploading an existing file"**.
3. Open the unzipped `tmbo` folder, select **everything inside it** (not the folder itself), and drag it into the browser. Folders like `js`, `css` and `icons` upload with their contents.
4. For the commit message, type `Initial commit` and click **Commit changes**.
5. Check the repo page. You should see `index.html`, `README.md`, `SETUP.md`, `sw.js`, `manifest.webmanifest`, `netlify.toml` and the folders `css`, `docs`, `icons`, `js`, `supabase` and `tools`.

> **Prefer the command line?** Run these inside the tmbo folder:
>
> ```
> git init && git add . && git commit -m "Initial commit"
> git branch -M main
> git remote add origin https://github.com/YOUR-USERNAME/tmbo.git
> git push -u origin main
> ```

---

## Part 3: Put it online with Netlify

1. Go to **app.netlify.com** and click **Add new site → Import an existing project → GitHub**.
2. Authorize Netlify if asked, then pick the **tmbo** repo.
3. Build settings: Netlify reads them from `netlify.toml`. Leave **Build command** empty and set **Publish directory** to `.`.
4. Click **Deploy**. After about 30 seconds you'll get a URL like `https://random-name-123.netlify.app`.
5. Give it a nicer name: go to **Site configuration → Change site name** and enter something like `tmbo-jay`. The URL becomes `https://tmbo-jay.netlify.app`.

### Step 5: Tell Supabase your site's address

1. Back in Supabase, go to **Authentication → URL Configuration**.
2. Set **Site URL** to your Netlify URL, for example `https://tmbo-jay.netlify.app`.
3. Under **Redirect URLs**, click **Add URL** and add `https://tmbo-jay.netlify.app/**`.
4. Click **Save**.

This makes confirmation and password-reset emails link back to your site.

### Step 6: Test it

1. Open your Netlify URL on your laptop.
2. Tap **Create an account** and sign up.
3. Add a task.
4. In Supabase, go to **Table Editor → tasks**. Your task should be there. 🎉
5. Open the site in a second browser (or a private window), sign in with the same account, and check the box on that task. The first window updates within a few seconds.

---

## Part 4: Push notifications (reminders when TMBO is closed)

Without this part, reminders still work, but only while TMBO is open. These steps let the server send reminders to your phone at any time.

### Step 7: Make your notification keys

1. Open `https://YOUR-SITE.netlify.app/tools/generate-vapid-keys.html` and click **Generate keys**.
2. Copy all three values into a note for the next few minutes:
   - **Public key**
   - **Private key** (keep this secret)
   - **CRON_SECRET** (a random password the app uses to call itself)
3. On GitHub, open `js/config.js`, click the ✏️ pencil icon, and paste the **public** key:

   ```js
   export const VAPID_PUBLIC_KEY = 'BExxxxxxxx...';
   ```

   Click **Commit changes**. Netlify redeploys automatically in about 30 seconds.

### Step 8: Add the reminder function to Supabase

1. In Supabase, open **Edge Functions** and click **Deploy a new function → Via Editor**.
2. Name it exactly `send-reminders`.
3. Delete the sample code, then paste everything from `supabase/functions/send-reminders/index.ts`.
4. Click **Deploy function**.
5. Open the function's **Details** or **Settings** and turn **OFF** "Verify JWT" (it may be called "Enforce JWT verification"). Click **Save**.

   This is safe because the function checks your `CRON_SECRET` instead.

### Step 9: Add the secrets

1. Go to **Edge Functions → Secrets** (or **Project Settings → Edge Functions**).
2. Add these four secrets:

| Name | Value |
|---|---|
| `VAPID_PUBLIC_KEY` | your public key |
| `VAPID_PRIVATE_KEY` | your private key |
| `VAPID_SUBJECT` | `mailto:` followed by your email, e.g. `mailto:you@example.com` |
| `CRON_SECRET` | the cron secret from Step 7 |

> Supabase provides `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY` to functions automatically, so you don't add those. If the function logs an error about a missing key, add a secret named `SERVICE_KEY` containing your project's **secret** key from Project Settings → API Keys.

### Step 10: Run the reminder check every 5 minutes

1. Go to **Database → Extensions**. Search for **pg_cron** and turn it on, then search for **pg_net** and turn it on.
2. Open `supabase/cron.sql` in a text editor and replace the two placeholders:
   - `YOUR-PROJECT-REF` is the part of your Project URL before `.supabase.co`. For `https://abcd1234.supabase.co`, it's `abcd1234`.
   - `YOUR-CRON-SECRET` is the same cron secret you saved in Step 9.
3. In the **SQL Editor**, paste the edited file and click **Run**.
4. Check your work: run `select * from cron.job;` and you should see `tmbo-send-reminders`.

### Step 10b: Feedback alerts and release announcements (v1.1+)

1. Deploy two more Edge Functions the same way as Step 8, with **Verify JWT turned OFF**: `notify-feedback` and `announce-release` (code in `supabase/functions/`).
2. Add one more secret: `ADMIN_USER_ID` = your own user id (Authentication → Users → your row → copy the UID).
3. Open `supabase/feedback-alert.sql`, replace `YOUR-PROJECT-REF` and `YOUR-CRON-SECRET`, and run it in the SQL Editor. New feedback now pushes to your phone.
4. For each new version, run `supabase/announce-release.sql` (edited the same way) after the new version is live.

### Step 11: Test a real notification

1. On your iPhone, open your site in **Safari**, tap **Share**, then tap **Add to Home Screen**.
2. Open **TMBO from the Home Screen**, not Safari, and sign in.
3. Go to **Settings → Notifications**, turn on **Reminders**, and tap **Allow** when iOS asks. The **This device** line should say it gets reminders even when TMBO is closed.
4. Add a task for today with **Remind me** set to 6–8 minutes from now.
5. Close TMBO completely and wait. The notification should arrive within 5 minutes of the reminder time.

**If it doesn't arrive,** check these in the SQL Editor:

```sql
select * from cron.job_run_details order by start_time desc limit 5;      -- is the job running?
select status_code, content from net._http_response order by created desc limit 5;  -- what did the function answer?
```

- A `401` means the `CRON_SECRET` in `cron.sql` doesn't match the secret.
- `{"sent":0,...}` means nothing was due yet. Check that the task's reminder time has passed and that the task isn't already checked off.
- You can also look at **Edge Functions → send-reminders → Logs**.

---

## Part 5: Making changes later

- **Edit on GitHub:** open a file, click ✏️, and commit. Netlify redeploys in about 30 seconds.
- **After changing app files,** open `sw.js` and bump the version in `const CACHE = 'tmbo-v1.0.0'` (for example to `tmbo-v1.0.1`). Otherwise phones may keep showing the old version for a while. Update `APP_VERSION` in `js/config.js` to match.
- **Changes to the database** go in the Supabase SQL Editor.

---

## Troubleshooting

| Problem | What to do |
|---|---|
| The welcome screen says "Accounts aren't set up" | `js/config.js` still has the placeholder URL or key. Paste your real values (Step 4) and redeploy. |
| "Can't reach the server" when signing up | Check the Project URL in `config.js` (it must start with `https://` and end in `.supabase.co`). The Supabase project may also be paused; see below. |
| "That email and password don't match" right after signing up | If **Confirm email** is on, click the link in your email first. |
| The confirmation email opened Safari instead of TMBO | That's expected on iPhone. Open TMBO from the Home Screen and sign in. |
| Nothing loads after a week of not using it | Free Supabase projects pause after about 7 days without activity. Open the dashboard and click **Restore project**. |
| `permission denied for table …` in the browser console | Run `supabase/schema.sql` again. It's safe to re-run. |
| Photo won't upload | Check that the `home-photos` bucket exists under **Storage** (created by `schema.sql`). |
| The iPhone never asks about notifications | TMBO must be opened from the Home Screen (not Safari), on iOS 16.4 or newer. |
| The notification setting says "blocked" | Go to iPhone **Settings → Notifications → TMBO → Allow Notifications**. |
| Reminders arrive at the wrong time | TMBO saves your phone's timezone each time you open it while signed in. Open TMBO once after traveling. |
| The Edge Function fails to deploy with an import error | Change `npm:web-push@3.6.7` at the top of `index.ts` to `npm:web-push` and deploy again. |
| I changed files but the phone shows the old version | Bump `CACHE` in `sw.js`, redeploy, then close and reopen TMBO twice. |

---

## What's safe to share

| File / value | Public? |
|---|---|
| Project URL and publishable key (`js/config.js`) | ✅ Safe, protected by Row Level Security |
| VAPID **public** key (`js/config.js`) | ✅ Safe |
| VAPID **private** key | ❌ Only in Supabase secrets |
| `CRON_SECRET` | ❌ Only in Supabase secrets and your edited `cron.sql` (**don't commit the edited copy**) |
| Secret / service_role key | ❌ Never in the app or on GitHub |
