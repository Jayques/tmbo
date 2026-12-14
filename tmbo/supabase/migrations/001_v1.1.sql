-- =====================================================================
--  TMBO v1.1 database update
--  Run ONCE in Supabase > SQL Editor > New query > Run, BEFORE the v1.1
--  app goes live. Safe to run again: it only ADDS things and never
--  changes or deletes existing data.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1) Add-ons: checklist and links live on the task or event itself
-- ---------------------------------------------------------------------
alter table public.tasks
  add column if not exists checklist      jsonb not null default '[]',  -- [{id, text, done}]
  add column if not exists checklist_days jsonb not null default '{}',  -- repeating tasks: {"2026-12-13": [item ids ticked that day]}
  add column if not exists links          jsonb not null default '[]';  -- [{id, url, label}]

alter table public.events
  add column if not exists checklist jsonb not null default '[]',      -- [{id, text, done}]
  add column if not exists links     jsonb not null default '[]',      -- [{id, url, label}]
  add column if not exists end_date  date,                             -- multi-day events: last day (null = one day)
  add column if not exists color     text;                             -- multi-day events: shade color on the calendar
do $$
begin
  if not exists (select 1 from pg_constraint where conname = 'events_end_after_start') then
    alter table public.events add constraint events_end_after_start check (end_date is null or end_date >= event_date);
  end if;
end $$;

-- 2) Home screen: quote color
alter table public.user_settings
  add column if not exists home_quote_color text not null default '#ffffff';

-- ---------------------------------------------------------------------
-- 3) Photos for tasks AND events (files live in the private "task-photos" bucket).
--    Each photo belongs to exactly one task or one event.
-- ---------------------------------------------------------------------
create table if not exists public.task_photos (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users(id) on delete cascade,
  task_id    uuid references public.tasks(id) on delete cascade,
  event_id   uuid references public.events(id) on delete cascade,
  path       text not null unique,                 -- <user id>/<task or event id>/<photo id>.jpg
  bytes      integer not null check (bytes > 0 and bytes <= 5242880),
  width      integer,
  height     integer,
  created_at timestamptz not null default now()
);
create index if not exists task_photos_user_idx on public.task_photos (user_id);
create index if not exists task_photos_task_idx on public.task_photos (task_id);
-- (for databases that ran an earlier copy of this file)
alter table public.task_photos add column if not exists event_id uuid references public.events(id) on delete cascade;
alter table public.task_photos alter column task_id drop not null;
create index if not exists task_photos_event_idx on public.task_photos (event_id);
do $$
begin
  if not exists (select 1 from pg_constraint where conname = 'task_photos_one_owner') then
    alter table public.task_photos add constraint task_photos_one_owner check ((task_id is null) <> (event_id is null));
  end if;
end $$;

alter table public.task_photos enable row level security;
drop policy if exists "own rows" on public.task_photos;
create policy "own rows" on public.task_photos for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
grant select, insert, update, delete on public.task_photos to authenticated;

-- ---------------------------------------------------------------------
-- 4) Storage used by the signed-in user (task photos + home photo).
--    Powers the 25 MB meter and the upload limit.
-- ---------------------------------------------------------------------
create or replace function public.storage_used()
returns bigint
language sql stable security definer set search_path = ''
as $$
  select coalesce(sum((o.metadata->>'size')::bigint), 0)
  from storage.objects o
  where o.bucket_id in ('task-photos', 'home-photos')
    and (storage.foldername(o.name))[1] = (select auth.uid())::text;
$$;
revoke all on function public.storage_used() from public, anon;
grant execute on function public.storage_used() to authenticated;

-- Private bucket: 5 MB per file max, photos only. Files are encrypted at rest by Supabase.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('task-photos', 'task-photos', false, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update
  set public = false, file_size_limit = excluded.file_size_limit, allowed_mime_types = excluded.allowed_mime_types;

-- Each user can only read/write files inside their own folder, and can't upload past 25 MB.
drop policy if exists "tmbo task photos read"   on storage.objects;
drop policy if exists "tmbo task photos upload" on storage.objects;
drop policy if exists "tmbo task photos change" on storage.objects;
drop policy if exists "tmbo task photos delete" on storage.objects;
create policy "tmbo task photos read" on storage.objects for select to authenticated
  using (bucket_id = 'task-photos' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "tmbo task photos upload" on storage.objects for insert to authenticated
  with check (bucket_id = 'task-photos'
              and (storage.foldername(name))[1] = (select auth.uid())::text
              and public.storage_used() < 26214400);   -- 25 MB
create policy "tmbo task photos change" on storage.objects for update to authenticated
  using (bucket_id = 'task-photos' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "tmbo task photos delete" on storage.objects for delete to authenticated
  using (bucket_id = 'task-photos' and (storage.foldername(name))[1] = (select auth.uid())::text);

-- ---------------------------------------------------------------------
-- 5) Feedback: anyone using TMBO (with or without an account) can send it.
--    Nobody can read it from the app; you read it in the Table Editor.
-- ---------------------------------------------------------------------
create table if not exists public.feedback (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid default auth.uid() references auth.users(id) on delete set null,  -- null = sent without an account
  rating      smallint check (rating between 1 and 5),
  kind        text not null default 'other' check (kind in ('idea', 'bug', 'other')),
  message     text not null check (char_length(message) between 3 and 2000),
  app_version text,
  device      text,
  created_at  timestamptz not null default now()
);
alter table public.feedback enable row level security;
drop policy if exists "anyone can send feedback" on public.feedback;
create policy "anyone can send feedback" on public.feedback for insert to anon, authenticated
  with check (user_id is null or user_id = (select auth.uid()));
grant insert on public.feedback to anon, authenticated;

-- ---------------------------------------------------------------------
-- 6) Lifetime activity stats for the Profile screen (one quick call)
-- ---------------------------------------------------------------------
create or replace function public.profile_stats()
returns json
language sql stable security invoker set search_path = ''
as $$
  with t as (select * from public.tasks where user_id = (select auth.uid())),
       c as (select * from public.task_completions where user_id = (select auth.uid()))
  select json_build_object(
    'tasks_created',   (select count(*) from t),
    'tasks_completed', (select count(*) from t where repeat = 'once' and done) + (select count(*) from c),
    'events_created',  (select count(*) from public.events where user_id = (select auth.uid())),
    'focus_minutes',   (select coalesce(sum(minutes), 0) from public.study_sessions where user_id = (select auth.uid())),
    'tiers', (select json_agg(json_build_object(
                'tier', g.tier,
                'created',   (select count(*) from t where repeat = 'once' and t.tier = g.tier),
                'completed', (select count(*) from t where repeat = 'once' and done and t.tier = g.tier)) order by g.tier)
              from generate_series(1, 4) as g(tier)),
    'active_days', (select coalesce(json_agg(d), '[]'::json) from (
                      select done_on as d from t where done and done_on is not null
                      union
                      select completed_on from c) days)
  );
$$;
grant execute on function public.profile_stats() to authenticated;

-- 7) Live sync for photos between devices
do $$
begin
  if not exists (select 1 from pg_publication_tables
                 where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'task_photos') then
    alter publication supabase_realtime add table public.task_photos;
  end if;
end $$;

-- Done! You should see "Success. No rows returned".
