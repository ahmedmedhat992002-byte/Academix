-- Academix Publishing & Announcements System
-- Role permissions enforced in RLS:
--   * Admin: full CRUD on all posts, any audience (all / advisors / students), any status (draft / published / hidden).
--   * Advisor: create/edit/hide/delete ONLY own posts with audience = 'students';
--              read published posts targeted at 'all' or 'advisors' (plus own drafts/hidden).
--   * Student: read ONLY published posts targeted at 'students' or 'all'.
--   * Anon: no access.
-- Idempotent and safe to run multiple times.

begin;

create table if not exists public.announcements (
  id text primary key,
  author_id uuid not null default auth.uid() references auth.users on delete cascade,
  author_role text not null check (author_role in ('Admin', 'Advisor')),
  author_name text not null default '',
  title text not null check (length(btrim(title)) between 1 and 200),
  body text not null check (length(btrim(body)) between 1 and 4000),
  category text not null default 'general' check (category in ('registration', 'exams', 'decision', 'advising', 'general')),
  audience text not null default 'all' check (audience in ('all', 'advisors', 'students')),
  status text not null default 'published' check (status in ('draft', 'published', 'hidden')),
  link_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists announcements_created_idx
  on public.announcements(created_at desc);

create index if not exists announcements_audience_status_idx
  on public.announcements(audience, status, created_at desc);

alter table public.announcements enable row level security;

revoke all on public.announcements from public, anon, authenticated;
grant select, insert, update, delete on public.announcements to authenticated;

drop policy if exists announcements_select on public.announcements;
create policy announcements_select on public.announcements
  for select to authenticated
  using (
    public.is_admin()
    or author_id = auth.uid()
    or (
      status = 'published'
      and (
        (
          coalesce(auth.jwt() -> 'app_metadata' ->> 'role', '') in ('Advisor', 'Adviser')
          and audience in ('all', 'advisors')
        )
        or (
          coalesce(auth.jwt() -> 'app_metadata' ->> 'role', 'Student') not in ('Admin', 'Advisor', 'Adviser')
          and audience in ('all', 'students')
        )
      )
    )
  );

drop policy if exists announcements_insert on public.announcements;
create policy announcements_insert on public.announcements
  for insert to authenticated
  with check (
    (
      public.is_admin()
      and author_role = 'Admin'
      and audience in ('all', 'advisors', 'students')
    )
    or (
      coalesce(auth.jwt() -> 'app_metadata' ->> 'role', '') in ('Advisor', 'Adviser')
      and author_id = auth.uid()
      and author_role = 'Advisor'
      and audience = 'students'
    )
  );

drop policy if exists announcements_update on public.announcements;
create policy announcements_update on public.announcements
  for update to authenticated
  using (
    public.is_admin()
    or (
      coalesce(auth.jwt() -> 'app_metadata' ->> 'role', '') in ('Advisor', 'Adviser')
      and author_id = auth.uid()
      and author_role = 'Advisor'
    )
  )
  with check (
    public.is_admin()
    or (
      coalesce(auth.jwt() -> 'app_metadata' ->> 'role', '') in ('Advisor', 'Adviser')
      and author_id = auth.uid()
      and author_role = 'Advisor'
      and audience = 'students'
    )
  );

drop policy if exists announcements_delete on public.announcements;
create policy announcements_delete on public.announcements
  for delete to authenticated
  using (
    public.is_admin()
    or (
      coalesce(auth.jwt() -> 'app_metadata' ->> 'role', '') in ('Advisor', 'Adviser')
      and author_id = auth.uid()
      and author_role = 'Advisor'
    )
  );

notify pgrst, 'reload schema';
commit;
