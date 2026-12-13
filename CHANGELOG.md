# Changelog

All notable changes to TMBO. Versions follow x.y.z: fixes bump z, new features bump y, big or breaking changes bump x.

## v1.1.0 (December 2026)

**New**
- Tasks and events can now have a **checklist**, **photos** and **links**, all at once. Tasks carry them over to the next day; checklists on repeating tasks reset each day. Past events offer to remove their photos to free up space.
- **Photos** are stored privately in your account (encrypted at rest), viewable on all your devices, with a **25 MB per-person storage meter**. Completing a task with photos offers to remove them to free up space.
- **Profile** (your initial, top right): email, password reset, lifetime activity stats (tasks, completion by tier, events, focus time, streaks), photo storage, and the current version with its change list.
- **Share TMBO** with family and friends: share sheet, copy link or QR code.
- **Feedback** form in Profile, plus a one-time prompt after 7 days. Feedback is saved in Supabase and pushed to the developer's phone.
- **Multi-day events**: a start and end date (the end defaults to the start). Multi-day events get a color, chosen or picked at random, that shades every day they span on the calendar, and show "Day 2 of 3" while they're happening.
- **Quote color** for the Home screen quote (8 presets + custom).
- **Home "+" menu**: add a To-Do task, a Calendar event, or start a Study session.
- **What's new** message the first time you open a new version, and a banner when a newer version is available.
- **Install help**: one-tap install on Android, step-by-step guide on iPhone, and "open in your browser" help for links opened inside other apps.
- **Home Screen shortcuts** (Add task, Add event, Study, Today) and iPhone launch screens.
- **Show-password eye icon** on every password field.

**Changed**
- New events start on the date you're viewing in the Calendar, and **Event** is the first and default type.
- Account settings moved from Settings into Profile.

**Fixed**
- TMBO no longer gets stuck on the loading screen in embedded previews that block service workers or URL changes.

**Database** (run `supabase/migrations/001_v1.1.sql` before deploying): adds `tasks.checklist`, `tasks.checklist_days`, `tasks.links`, `events.checklist`, `events.links`, `events.end_date`, `events.color`, `user_settings.home_quote_color`, the `task_photos` and `feedback` tables, the private `task-photos` bucket, and the `storage_used()` and `profile_stats()` functions.

## v1.0.0 (September 2026)

First release: priority-tier to-do list with carry-over and repeating tasks, customizable Home screen with quotes and Today's Top 3, calendar with event countdowns and prep reminders, study timer, optional accounts with sync, push reminders, and app lock (PIN, pattern or password).
