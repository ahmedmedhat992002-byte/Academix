-- Academix Content & Permissions Matrix
-- Implements server-side RLS for all official & advising content types:
--   1. official_exam_schedules: Admin CRUD; Advisor & Student read published only.
--   2. academic_calendar_events: Admin CRUD; Advisor & Student read published only.
--   3. semester_timetables: Admin CRUD all; Advisor CRUD own advising rows only;
--      Student reads published only.
--   4. advisor_office_hours: Admin CRUD all; Advisor CRUD own office hours only;
--      Student reads published only.
--   5. Anon has zero access across all tables.
-- Idempotent and safe to run multiple times; seeds official_exam_schedules
-- from the built-in Fall 2026/2027 official schedule without overwriting edits.

begin;

-- ---------------------------------------------------------------------------
-- 1. Official Exam Schedules (Admin-owned, published visible to all)
-- ---------------------------------------------------------------------------
create table if not exists public.official_exam_schedules (
  id text primary key,
  course_name text not null,
  exam_date date not null,
  session smallint not null check (session in (1, 3)),
  status text not null default 'published' check (status in ('draft', 'published', 'hidden')),
  updated_by uuid default auth.uid() references auth.users on delete set null,
  updated_at timestamptz not null default now()
);

create index if not exists official_exam_schedules_date_idx
  on public.official_exam_schedules(exam_date, session);

alter table public.official_exam_schedules enable row level security;
revoke all on public.official_exam_schedules from public, anon, authenticated;
grant select, insert, update, delete on public.official_exam_schedules to authenticated;

drop policy if exists official_exams_select on public.official_exam_schedules;
create policy official_exams_select on public.official_exam_schedules
  for select to authenticated
  using (public.is_admin() or status = 'published');

drop policy if exists official_exams_admin_write on public.official_exam_schedules;
create policy official_exams_admin_write on public.official_exam_schedules
  for all to authenticated
  using (public.is_admin())
  with check (public.is_admin());

-- Idempotent seed of the 60 official Fall 2026/2027 exam entries
insert into public.official_exam_schedules (id, course_name, exam_date, session, status) values
  ('exam_01', 'Principles of Management', '2027-01-02', 1, 'published'),
  ('exam_02', 'Financial Reporting', '2027-01-02', 3, 'published'),
  ('exam_03', 'Consumer Behavior', '2027-01-02', 3, 'published'),
  ('exam_04', 'Principles of Investment (Old & New)', '2027-01-02', 3, 'published'),
  ('exam_05', 'Advanced Financial Accounting', '2027-01-02', 3, 'published'),
  ('exam_06', 'English Language 2', '2027-01-03', 1, 'published'),
  ('exam_07', 'Introduction to Business Informatics', '2027-01-03', 1, 'published'),
  ('exam_08', 'Knowledge Management', '2027-01-03', 3, 'published'),
  ('exam_09', 'Marketing Research', '2027-01-03', 3, 'published'),
  ('exam_10', 'Cost Accounting 1 (Old & New)', '2027-01-04', 3, 'published'),
  ('exam_11', 'Enterprise Systems and Applications', '2027-01-04', 3, 'published'),
  ('exam_12', 'Marketing Communications', '2027-01-04', 3, 'published'),
  ('exam_13', 'Money and Banking', '2027-01-05', 1, 'published'),
  ('exam_14', 'Financial Markets and Institutions', '2027-01-05', 3, 'published'),
  ('exam_15', 'Financial Statement Analysis', '2027-01-05', 3, 'published'),
  ('exam_16', 'Business Mathematics', '2027-01-06', 1, 'published'),
  ('exam_17', 'Quantitative Methods for Business', '2027-01-06', 1, 'published'),
  ('exam_18', 'Business Law', '2027-01-06', 1, 'published'),
  ('exam_19', 'Introduction to Behavioral Sciences', '2027-01-09', 1, 'published'),
  ('exam_20', 'Human Resource Management (Old & New)', '2027-01-09', 1, 'published'),
  ('exam_21', 'Feasibility Study', '2027-01-09', 3, 'published'),
  ('exam_22', 'Project Feasibility Study', '2027-01-09', 3, 'published'),
  ('exam_23', 'Microeconomics', '2027-01-10', 1, 'published'),
  ('exam_24', 'Strategic Management', '2027-01-10', 3, 'published'),
  ('exam_25', 'Management Information Systems 1', '2027-01-10', 3, 'published'),
  ('exam_26', 'Project Management', '2027-01-10', 3, 'published'),
  ('exam_27', 'Business Environment and Ethics', '2027-01-11', 1, 'published'),
  ('exam_28', 'Materials Management', '2027-01-11', 3, 'published'),
  ('exam_29', 'Entrepreneurial Organizations', '2027-01-12', 3, 'published'),
  ('exam_30', 'Managerial Accounting 1', '2027-01-12', 3, 'published'),
  ('exam_31', 'Principles of Finance', '2027-01-13', 1, 'published'),
  ('exam_32', 'Marketing Management', '2027-01-13', 3, 'published'),
  ('exam_33', 'Integrated Marketing Communications', '2027-01-13', 3, 'published'),
  ('exam_34', 'Financial Management', '2027-01-13', 3, 'published'),
  ('exam_35', 'Principles of Accounting 1', '2027-01-14', 1, 'published'),
  ('exam_36', 'Principles of Accounting', '2027-01-14', 1, 'published'),
  ('exam_37', 'Contemporary Management Issues', '2027-01-14', 3, 'published'),
  ('exam_38', 'Quality Management', '2027-01-14', 3, 'published'),
  ('exam_39', 'Introduction to Information Technology', '2027-01-16', 1, 'published'),
  ('exam_40', 'Computer Science 1', '2027-01-16', 1, 'published'),
  ('exam_41', 'Database Management Systems', '2027-01-16', 3, 'published'),
  ('exam_42', 'Auditing', '2027-01-16', 3, 'published'),
  ('exam_43', 'Macroeconomics', '2027-01-17', 1, 'published'),
  ('exam_44', 'International Marketing', '2027-01-17', 3, 'published'),
  ('exam_45', 'Accounting Information Systems', '2027-01-17', 3, 'published'),
  ('exam_46', 'Principles of Marketing', '2027-01-18', 1, 'published'),
  ('exam_47', 'Marketing Principles', '2027-01-18', 1, 'published'),
  ('exam_48', 'Supply Chain Management', '2027-01-18', 3, 'published'),
  ('exam_49', 'Digital Marketing', '2027-01-18', 3, 'published'),
  ('exam_50', 'Tax Accounting', '2027-01-19', 3, 'published'),
  ('exam_51', 'Accounting for Financial Institutions', '2027-01-19', 3, 'published'),
  ('exam_52', 'Business Communication', '2027-01-20', 1, 'published'),
  ('exam_53', 'E-Commerce', '2027-01-20', 3, 'published'),
  ('exam_54', 'Operations Research', '2027-01-20', 3, 'published'),
  ('exam_55', 'Organizational Behavior', '2027-01-21', 1, 'published'),
  ('exam_56', 'Risk Management', '2027-01-21', 3, 'published'),
  ('exam_57', 'Entrepreneurship and Innovation Management', '2027-01-21', 3, 'published'),
  ('exam_58', 'Human Resources Development', '2027-01-21', 3, 'published')
on conflict (id) do nothing;

-- ---------------------------------------------------------------------------
-- 2. Academic Calendar Events (Admin-owned, published visible to all)
-- ---------------------------------------------------------------------------
create table if not exists public.academic_calendar_events (
  key text primary key,
  title_ar text not null default '',
  title_en text not null default '',
  category_ar text not null default '',
  category_en text not null default '',
  event_date date not null,
  status text not null default 'published' check (status in ('draft', 'published', 'hidden')),
  updated_by uuid default auth.uid() references auth.users on delete set null,
  updated_at timestamptz not null default now()
);

alter table public.academic_calendar_events enable row level security;
revoke all on public.academic_calendar_events from public, anon, authenticated;
grant select, insert, update, delete on public.academic_calendar_events to authenticated;

drop policy if exists academic_calendar_select on public.academic_calendar_events;
create policy academic_calendar_select on public.academic_calendar_events
  for select to authenticated
  using (public.is_admin() or status = 'published');

drop policy if exists academic_calendar_admin_write on public.academic_calendar_events;
create policy academic_calendar_admin_write on public.academic_calendar_events
  for all to authenticated
  using (public.is_admin())
  with check (public.is_admin());

-- ---------------------------------------------------------------------------
-- 3. Semester Timetables (Owner-scoped draft/published + Advisor own-only)
-- ---------------------------------------------------------------------------
alter table public.semester_timetables
  add column if not exists author_id uuid default auth.uid() references auth.users on delete set null;

alter table public.semester_timetables
  add column if not exists author_role text not null default 'Admin' check (author_role in ('Admin', 'Advisor'));

alter table public.semester_timetables
  add column if not exists status text not null default 'published' check (status in ('draft', 'published', 'hidden'));

drop policy if exists timetables_read on public.semester_timetables;
create policy timetables_read on public.semester_timetables
  for select to authenticated
  using (
    public.is_admin()
    or author_id = auth.uid()
    or status = 'published'
  );

drop policy if exists timetables_staff_write on public.semester_timetables;
drop policy if exists timetables_admin_write on public.semester_timetables;
create policy timetables_admin_write on public.semester_timetables
  for all to authenticated
  using (public.is_admin())
  with check (public.is_admin());

drop policy if exists timetables_advisor_write on public.semester_timetables;
create policy timetables_advisor_write on public.semester_timetables
  for all to authenticated
  using (
    coalesce(auth.jwt() -> 'app_metadata' ->> 'role', '') in ('Advisor', 'Adviser')
    and author_id = auth.uid()
    and author_role = 'Advisor'
  )
  with check (
    coalesce(auth.jwt() -> 'app_metadata' ->> 'role', '') in ('Advisor', 'Adviser')
    and author_id = auth.uid()
    and author_role = 'Advisor'
  );

-- ---------------------------------------------------------------------------
-- 4. Advisor Office Hours & Advising Sessions (Advisor-owned, Student read)
-- ---------------------------------------------------------------------------
create table if not exists public.advisor_office_hours (
  id text primary key,
  advisor_id uuid not null default auth.uid() references auth.users on delete cascade,
  advisor_name text not null default '',
  title text not null check (length(btrim(title)) between 1 and 200),
  day_name text not null,
  time_range text not null,
  location_or_link text not null default '',
  status text not null default 'published' check (status in ('draft', 'published', 'hidden')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.advisor_office_hours enable row level security;
revoke all on public.advisor_office_hours from public, anon, authenticated;
grant select, insert, update, delete on public.advisor_office_hours to authenticated;

drop policy if exists office_hours_select on public.advisor_office_hours;
create policy office_hours_select on public.advisor_office_hours
  for select to authenticated
  using (
    public.is_admin()
    or advisor_id = auth.uid()
    or status = 'published'
  );

drop policy if exists office_hours_write on public.advisor_office_hours;
create policy office_hours_write on public.advisor_office_hours
  for all to authenticated
  using (
    public.is_admin()
    or (
      coalesce(auth.jwt() -> 'app_metadata' ->> 'role', '') in ('Advisor', 'Adviser')
      and advisor_id = auth.uid()
    )
  )
  with check (
    public.is_admin()
    or (
      coalesce(auth.jwt() -> 'app_metadata' ->> 'role', '') in ('Advisor', 'Adviser')
      and advisor_id = auth.uid()
    )
  );

notify pgrst, 'reload schema';
commit;
