begin;

-- 1. Allow first-year students to save their academic_profiles with empty courses
--    (Admin registers first-year courses), while keeping full checks for Year 2+.
create or replace function public.validate_registration()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  p jsonb := new.profile;
  hours integer;
  count_courses integer;
  registered text[];
  summer boolean;
  graduating boolean;
  year_text text := coalesce(p->>'academicYear', '');
begin
  if public.is_admin() then
    return new;
  end if;
  registered := array(select jsonb_array_elements_text(coalesce(p->'currentTermCourseCodes', '[]'::jsonb)));
  if (year_text ~* '(^1$|year\s*1|freshman)') and coalesce(cardinality(registered), 0) = 0 then
    return new;
  end if;
  select coalesce(sum(credits), 0), count(*)
    into hours, count_courses
    from public.course_rules
   where code = any(registered);
  if count_courses = 0 or count_courses <> cardinality(registered) then
    raise exception 'Select valid, distinct term courses';
  end if;
  summer := coalesce((p->>'currentSemesterNumber')::integer, 1) = 3;
  graduating := coalesce((p->>'isGraduating')::boolean, false);
  if hours > (case when summer and graduating then 11 when summer then 9 when graduating then 21 else 19 end)
     or (not summer and hours < 6 and not graduating) then
    raise exception 'Invalid credit load';
  end if;
  if exists(
    select 1
      from public.course_rules c
      cross join lateral unnest(c.prerequisites) req
     where c.code = any(registered)
       and coalesce(p->'passedCoursesWithGrades'->>req, 'F') not in ('A+','A','B+','B','C+','C','D+','D')
  ) then
    raise exception 'Missing prerequisite';
  end if;
  return new;
end;
$$;

-- 2. Make review approval check & registration history trigger case-insensitive
--    so canonical lowercase statuses ('approved', 'revision_requested') work identically.
create or replace function public.check_review_registration()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  p jsonb;
  hrs integer;
begin
  if lower(coalesce(new.status, '')) not like 'approved%' then
    return new;
  end if;
  select profile into p from public.academic_profiles where owner = new.owner;
  if p is null or not exists(
    select 1 from public.student_records r
     where r.owner = new.owner
       and to_jsonb(r.courses) = coalesce(p->'currentTermCourseCodes', '[]'::jsonb)
  ) then
    raise exception 'Review requires a matching submitted profile';
  end if;
  select coalesce(sum(credits), 0) into hrs
    from public.course_rules
   where code in (select jsonb_array_elements_text(coalesce(p->'currentTermCourseCodes', '[]'::jsonb)));
  if (coalesce(p->>'currentSemesterNumber', '1') <> '3' and (hrs < 6 or hrs > 19)
      or coalesce(p->>'currentSemesterNumber', '1') = '3' and hrs > 9)
     and coalesce(auth.jwt()->'app_metadata'->>'program_director', 'false') <> 'true'
     and not public.is_admin() then
    raise exception 'Program director approval required';
  end if;
  return new;
end;
$$;

create or replace function public.record_registration_event()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_table_name = 'student_records' then
    if tg_op = 'UPDATE'
       and old.courses is not distinct from new.courses
       and old.major is not distinct from new.major
       and old.level is not distinct from new.level then
      return new;
    end if;
    insert into public.registration_events(owner, kind)
    values (new.owner, case when tg_op = 'INSERT' then 'Submitted' else 'Resubmitted' end);
  elsif tg_op = 'INSERT'
     or new.status is distinct from old.status
     or new.revision_reason is distinct from old.revision_reason then
    if lower(coalesce(new.status, '')) like 'approved%'
       or lower(coalesce(new.status, '')) like 'revision%' then
      insert into public.registration_events(owner, kind, course, reason)
      values (
        new.owner,
        case when lower(new.status) like 'approved%' then 'Approved' else 'Revision requested' end,
        new.revision_course,
        new.revision_reason
      );
    end if;
  end if;
  return new;
end;
$$;

-- 3. Sync academic_profiles when Admin registers/overrides a student's courses
create or replace function public.admin_register_first_year(
  student uuid,
  courses text[]
)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_admin() then
    raise exception 'admin only';
  end if;
  update public.student_records
     set courses = admin_register_first_year.courses
   where owner = student;
  if not found then
    raise exception 'student not found';
  end if;
  update public.academic_profiles
     set profile = jsonb_set(
           jsonb_set(profile, '{currentTermCourseCodes}', to_jsonb(admin_register_first_year.courses)),
           '{registrationStatus}',
           '"admin_registered"'::jsonb
         )
   where owner = student;
  insert into public.student_reviews (owner, status)
  values (student, 'admin_registered')
  on conflict (owner) do update set status = excluded.status;
end;
$$;

create or replace function public.admin_override_registration(
  student uuid,
  courses text[],
  reason text
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  yr text;
  next_status text;
begin
  if not public.is_admin() then
    raise exception 'admin only';
  end if;
  if reason is null or trim(reason) = '' then
    raise exception 'reason required';
  end if;
  select level into yr from public.student_records where owner = student;
  if not found then
    raise exception 'student not found';
  end if;
  next_status := case when coalesce(yr, '') ~* '(^1$|year\s*1|freshman)' then 'admin_registered' else 'approved' end;
  update public.student_records
     set courses = admin_override_registration.courses
   where owner = student;
  update public.academic_profiles
     set profile = jsonb_set(
           jsonb_set(profile, '{currentTermCourseCodes}', to_jsonb(admin_override_registration.courses)),
           '{registrationStatus}',
           to_jsonb(next_status)
         )
   where owner = student;
  insert into public.student_reviews (owner, status, note)
  values (student, next_status, 'Admin override: ' || trim(reason))
  on conflict (owner) do update
    set status = excluded.status, note = excluded.note;
end;
$$;

-- 4. Admin adviser assignment + advisor directory + attendance import RPCs
create or replace function public.list_advisors()
returns table(id uuid, email text, full_name text)
language plpgsql
security definer
set search_path = public, auth
as $$
begin
  if not public.is_staff() then
    raise exception 'staff only';
  end if;
  return query
    select u.id,
           u.email::text,
           coalesce(u.raw_user_meta_data->>'full_name', split_part(u.email::text, '@', 1))::text
      from auth.users u
     where u.raw_app_meta_data->>'role' = 'Advisor'
     order by 3, 2;
end;
$$;
revoke all on function public.list_advisors() from public, anon;
grant execute on function public.list_advisors() to authenticated;

create or replace function public.admin_assign_adviser(
  p_student uuid,
  p_advisor uuid,
  p_advisor_name text default ''
)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_admin() then
    raise exception 'admin only';
  end if;
  delete from public.advisor_assignments where student = p_student;
  if p_advisor is not null then
    insert into public.advisor_assignments(advisor, student)
    values (p_advisor, p_student)
    on conflict (advisor, student) do nothing;
  end if;
  update public.academic_profiles
     set profile = jsonb_set(profile, '{academicAdvisor}', to_jsonb(coalesce(trim(p_advisor_name), '')))
   where owner = p_student;
end;
$$;
revoke all on function public.admin_assign_adviser(uuid, uuid, text) from public, anon;
grant execute on function public.admin_assign_adviser(uuid, uuid, text) to authenticated;

-- Allow Admin to read advisor_assignments for displaying assigned advisor
drop policy if exists admin_read_assignments on public.advisor_assignments;
create policy admin_read_assignments on public.advisor_assignments
  for select to authenticated using (public.is_admin());

create or replace function public.admin_upsert_course_attendance(
  p_student_id text,
  p_course text,
  p_held integer,
  p_attended integer,
  p_warning_at_absences integer default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  target_owner uuid;
  total_held integer;
  total_att integer;
begin
  if not public.is_admin() then
    raise exception 'admin only';
  end if;
  select owner into target_owner
    from public.student_records
   where id = p_student_id or owner::text = p_student_id
   limit 1;
  if target_owner is null then
    raise exception 'Student not found: %', p_student_id;
  end if;
  insert into public.course_attendance(owner, course, held, attended, warning_at_absences)
  values (target_owner, p_course, p_held, p_attended, p_warning_at_absences)
  on conflict (owner, course) do update
    set held = excluded.held,
        attended = excluded.attended,
        warning_at_absences = excluded.warning_at_absences;

  select coalesce(sum(held), 0), coalesce(sum(attended), 0)
    into total_held, total_att
    from public.course_attendance
   where owner = target_owner;

  insert into public.attendance_totals(owner, attended, total)
  values (target_owner, total_att, total_held)
  on conflict (owner) do update
    set attended = excluded.attended,
        total = excluded.total;
end;
$$;
revoke all on function public.admin_upsert_course_attendance(text, text, integer, integer, integer) from public, anon;
grant execute on function public.admin_upsert_course_attendance(text, text, integer, integer, integer) to authenticated;

-- 5. Server-backed Academic Petitions (Student <-> Advisor / Admin)
create table if not exists public.academic_petitions (
  id text primary key,
  owner uuid not null default auth.uid() references auth.users on delete cascade,
  student_id text not null,
  student_name text not null,
  type text not null,
  course_code text not null,
  reason text not null check (length(btrim(reason)) between 1 and 4000),
  status text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
  advisor_feedback text,
  reviewer_role text,
  submitted_at timestamptz not null default now(),
  reviewed_at timestamptz
);
create index if not exists academic_petitions_owner_idx on public.academic_petitions(owner, submitted_at desc);
alter table public.academic_petitions enable row level security;
revoke all on public.academic_petitions from public, anon, authenticated;
grant select, insert, update on public.academic_petitions to authenticated;

drop policy if exists petitions_select on public.academic_petitions;
create policy petitions_select on public.academic_petitions
  for select to authenticated
  using (owner = auth.uid() or public.is_staff());

drop policy if exists petitions_insert on public.academic_petitions;
create policy petitions_insert on public.academic_petitions
  for insert to authenticated
  with check (owner = auth.uid() and status = 'pending');

drop policy if exists petitions_review on public.academic_petitions;
create policy petitions_review on public.academic_petitions
  for update to authenticated
  using (public.is_staff())
  with check (public.is_staff() and status in ('pending', 'approved', 'rejected'));

-- 6. Server-backed Notifications (Admin / Advisor <-> Student)
create table if not exists public.academic_notifications (
  id text primary key,
  recipient uuid references auth.users on delete cascade,
  target_role text not null default 'all' check (target_role in ('all', 'student', 'staff')),
  title_ar text not null,
  title_en text not null,
  message_ar text not null,
  message_en text not null,
  type text not null default 'general',
  created_by uuid default auth.uid() references auth.users on delete set null,
  created_at timestamptz not null default now()
);
create index if not exists academic_notifications_created_idx on public.academic_notifications(created_at desc);
alter table public.academic_notifications enable row level security;
revoke all on public.academic_notifications from public, anon, authenticated;
grant select, insert on public.academic_notifications to authenticated;

drop policy if exists notifications_read on public.academic_notifications;
create policy notifications_read on public.academic_notifications
  for select to authenticated
  using (
    recipient = auth.uid()
    or (
      recipient is null and (
        target_role = 'all'
        or (target_role = 'staff' and public.is_staff())
        or (target_role = 'student' and not public.is_staff())
      )
    )
  );

drop policy if exists notifications_write on public.academic_notifications;
create policy notifications_write on public.academic_notifications
  for insert to authenticated
  with check (
    public.is_staff()
    or (recipient is null and target_role = 'staff')
    or recipient = auth.uid()
  );

create table if not exists public.notification_reads (
  notification_id text not null references public.academic_notifications(id) on delete cascade,
  reader uuid not null default auth.uid() references auth.users on delete cascade,
  read_at timestamptz not null default now(),
  primary key (notification_id, reader)
);
alter table public.notification_reads enable row level security;
revoke all on public.notification_reads from public, anon, authenticated;
grant select, insert on public.notification_reads to authenticated;

drop policy if exists notification_reads_own on public.notification_reads;
create policy notification_reads_own on public.notification_reads
  for all to authenticated
  using (reader = auth.uid())
  with check (reader = auth.uid());

-- 7. Semester Timetables & College Settings (Calendar, Section Statuses, Admin Plan/Exam Overrides)
create table if not exists public.semester_timetables (
  id text primary key,
  course_code text not null,
  day_name_ar text not null,
  day_name_en text not null,
  day_index smallint not null check (day_index between 0 and 6),
  start_time text not null,
  end_time text not null,
  is_online boolean not null default false,
  hall_or_link text not null,
  instructor text not null,
  section text not null default '',
  semester text not null,
  is_lab boolean not null default false,
  updated_at timestamptz not null default now()
);
alter table public.semester_timetables enable row level security;
revoke all on public.semester_timetables from public, anon, authenticated;
grant select, insert, update, delete on public.semester_timetables to authenticated;

drop policy if exists timetables_read on public.semester_timetables;
create policy timetables_read on public.semester_timetables
  for select to authenticated using (true);

drop policy if exists timetables_staff_write on public.semester_timetables;
create policy timetables_staff_write on public.semester_timetables
  for all to authenticated
  using (public.is_staff())
  with check (public.is_staff());

create table if not exists public.college_settings (
  key text primary key,
  value jsonb not null,
  updated_by uuid default auth.uid() references auth.users on delete set null,
  updated_at timestamptz not null default now()
);
alter table public.college_settings enable row level security;
revoke all on public.college_settings from public, anon, authenticated;
grant select, insert, update, delete on public.college_settings to authenticated;

drop policy if exists college_settings_read on public.college_settings;
create policy college_settings_read on public.college_settings
  for select to authenticated using (true);

drop policy if exists college_settings_write on public.college_settings;
create policy college_settings_write on public.college_settings
  for all to authenticated
  using (
    public.is_admin()
    or (public.is_staff() and key = 'timetable_publish_meta')
  )
  with check (
    public.is_admin()
    or (public.is_staff() and key = 'timetable_publish_meta')
  );

-- 8. Sync public.course_rules with the complete 147-course Academix catalog
insert into public.course_rules (code, credits, prerequisites) values
  ('MTH101', 3, array[]::text[]),
  ('MKT101', 3, array[]::text[]),
  ('HU113', 2, array[]::text[]),
  ('FIN101', 3, array[]::text[]),
  ('HU112', 2, array[]::text[]),
  ('HU211', 2, array[]::text[]),
  ('BIS201', 3, array[]::text[]),
  ('HU201', 2, array[]::text[]),
  ('HU101', 2, array[]::text[]),
  ('HU111', 2, array[]::text[]),
  ('SCH201', 3, array['MGT101']::text[]),
  ('MTH201', 3, array['MTH101']::text[]),
  ('HU212', 2, array[]::text[]),
  ('ACC311', 3, array[]::text[]),
  ('ACC312', 3, array['ACC102']::text[]),
  ('ACC313', 3, array['ACC102']::text[]),
  ('ACC411', 3, array['ACC102']::text[]),
  ('ACC412', 3, array['ACC401']::text[]),
  ('MGT311', 3, array['MGT101']::text[]),
  ('MGT305', 3, array['MGT101']::text[]),
  ('MGT307', 3, array['MGT101']::text[]),
  ('MGT312', 3, array['MGT101']::text[]),
  ('MGT313', 3, array['MGT101']::text[]),
  ('BIS303', 3, array[]::text[]),
  ('BIS304', 3, array['BIS201']::text[]),
  ('BIS305', 3, array['BIS201']::text[]),
  ('BIS401', 3, array['BIS201']::text[]),
  ('BIS405', 3, array[]::text[]),
  ('FIN311', 3, array['FIN101']::text[]),
  ('PC401', 1, array[]::text[]),
  ('PC402', 2, array['PC401']::text[]),
  ('ACC404', 3, array['ACC102']::text[]),
  ('BUS201', 3, array[]::text[]),
  ('BUS202', 2, array[]::text[]),
  ('MGT302', 3, array['FIN101', 'MGT202']::text[]),
  ('FIN303', 3, array['FIN101']::text[]),
  ('MGT404', 3, array['MGT301']::text[]),
  ('FIN301', 3, array[]::text[]),
  ('FIN302', 3, array['ECN201']::text[]),
  ('FIN304', 3, array['FIN101']::text[]),
  ('FIN401', 3, array['FIN101', 'ACC102']::text[]),
  ('ACC301', 3, array['ACC102']::text[]),
  ('ACC401', 3, array['ACC102']::text[]),
  ('ACC306', 3, array['ACC102']::text[]),
  ('ACC303', 3, array['ACC102']::text[]),
  ('ACC305', 3, array['ACC301']::text[]),
  ('ACC402', 3, array['ACC304']::text[]),
  ('ACC304', 3, array['ACC102']::text[]),
  ('ACC405', 3, array['ACC306']::text[]),
  ('ACC307', 3, array['ACC302']::text[]),
  ('ACC403', 3, array['ACC304']::text[])
on conflict (code) do update
  set credits = excluded.credits,
      prerequisites = excluded.prerequisites;


-- 9. Advisor course visibility & review permissions (20261222_advisor_course_visibility)
create or replace function public.is_staff()
returns boolean
language sql
stable
as $$
  select coalesce(
    (auth.jwt() -> 'app_metadata' ->> 'role') in ('Admin', 'Advisor', 'Adviser'),
    false
  );
$$;

create or replace function public.can_review(target uuid)
returns boolean
language sql
stable
security invoker
set search_path = ''
as $$
  select coalesce((auth.jwt() -> 'app_metadata' ->> 'role') = 'Admin', false)
    or (
      (auth.jwt() -> 'app_metadata' ->> 'role') in ('Advisor', 'Adviser')
      and (
        exists(select 1 from public.advisor_assignments where advisor = auth.uid() and student = target)
        or not exists(select 1 from public.advisor_assignments where student = target)
      )
    );
$$;

drop policy if exists staff_read_academic_profiles on public.academic_profiles;
create policy staff_read_academic_profiles on public.academic_profiles
  for select to authenticated using (public.is_staff());

drop policy if exists staff_read_advisor_assignments on public.advisor_assignments;
create policy staff_read_advisor_assignments on public.advisor_assignments
  for select to authenticated using (public.is_staff());

drop policy if exists staff_write_student_reviews on public.student_reviews;
create policy staff_write_student_reviews on public.student_reviews
  for all to authenticated
  using (public.can_review(owner))
  with check (public.can_review(owner));

create or replace function public.submit_profile(payload jsonb, grade_average double precision)
returns void
language plpgsql
security invoker
set search_path = ''
as $$
declare
  submitted_courses text[] := array(
    select jsonb_array_elements_text(coalesce(payload->'currentTermCourseCodes', '[]'::jsonb))
  );
  yr text := coalesce(payload->>'academicYear', '');
begin
  insert into public.student_records(owner, id, name, email, major, level, gpa, courses, warning)
  values(
    auth.uid(),
    payload->>'studentId',
    payload->>'studentName',
    coalesce(auth.jwt()->>'email', ''),
    payload->>'majorDepartment',
    yr,
    grade_average,
    submitted_courses,
    grade_average > 0 and grade_average < 2
  )
  on conflict(owner) do update set
    id = excluded.id,
    name = excluded.name,
    email = excluded.email,
    major = excluded.major,
    level = excluded.level,
    gpa = excluded.gpa,
    courses = excluded.courses,
    warning = excluded.warning;

  insert into public.academic_profiles(owner, profile)
  values(auth.uid(), payload)
  on conflict(owner) do update set profile = excluded.profile;

  if not (yr ~* '(^1$|year\s*1|freshman)') and coalesce(cardinality(submitted_courses), 0) > 0 then
    insert into public.student_reviews(owner, status)
    values(auth.uid(), 'pending_adviser')
    on conflict(owner) do update
      set status = 'pending_adviser',
          revision_course = null,
          replacement_course = null,
          revision_reason = null;
  end if;
end;
$$;

-- Non-destructive backfill: sync empty student_records.courses from academic_profiles
update public.student_records r
   set courses = array(
     select jsonb_array_elements_text(coalesce(p.profile->'currentTermCourseCodes', '[]'::jsonb))
   )
  from public.academic_profiles p
 where p.owner = r.owner
   and coalesce(cardinality(r.courses), 0) = 0
   and jsonb_array_length(coalesce(p.profile->'currentTermCourseCodes', '[]'::jsonb)) > 0;

-- Non-destructive backfill: ensure Year 2+ students with submitted courses have a review row
insert into public.student_reviews (owner, status)
select r.owner, 'pending_adviser'
  from public.student_records r
 where coalesce(cardinality(r.courses), 0) > 0
   and not (coalesce(r.level, '') ~* '(^1$|year\s*1|freshman)')
on conflict (owner) do nothing;

notify pgrst, 'reload schema';
commit;