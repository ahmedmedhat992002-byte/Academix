-- Academix staff server access.
-- Run once in Supabase Dashboard > SQL Editor.
-- Lets a user who enters the Admin/Adviser access code in the app claim
-- that role server-side (stored in app_metadata, not user-editable),
-- then RLS allows staff to see/manage student records.

create or replace function public.claim_staff_role(code text, role text)
returns void
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  normalized text := upper(trim(claim_staff_role.code));
  canonical_role text;
begin
  if auth.uid() is null then
    raise exception 'not authenticated';
  end if;
  if claim_staff_role.role = 'Admin' then
    if normalized not in ('112233', 'EELU-ADM-2026', 'ADM2026') then
      raise exception 'invalid admin code';
    end if;
    canonical_role := 'Admin';
  elsif claim_staff_role.role in ('Advisor', 'Adviser') then
    if normalized not in ('445566', 'EELU-ADV-2026', 'ADV2026') then
      raise exception 'invalid adviser code';
    end if;
    canonical_role := 'Advisor';
  else
    raise exception 'invalid role';
  end if;
  update auth.users as u
     set raw_app_meta_data =
           coalesce(u.raw_app_meta_data, '{}'::jsonb)
           || jsonb_build_object('role', canonical_role)
   where u.id = auth.uid();
  if not found then
    raise exception 'user not found';
  end if;
end;
$$;

revoke all on function public.claim_staff_role(text, text) from public, anon;
grant execute on function public.claim_staff_role(text, text)
  to authenticated, service_role;

create or replace function public.is_staff()
returns boolean
language sql
stable
as $$
  select coalesce(
    (auth.jwt() -> 'app_metadata' ->> 'role') in ('Admin', 'Advisor'),
    false
  );
$$;

create or replace function public.is_admin()
returns boolean
language sql
stable
as $$
  select coalesce(
    (auth.jwt() -> 'app_metadata' ->> 'role') = 'Admin',
    false
  );
$$;

-- Staff can read all student records and related rows.
drop policy if exists staff_read_student_records on public.student_records;
create policy staff_read_student_records on public.student_records
  for select to authenticated using (public.is_staff());

drop policy if exists staff_update_student_records on public.student_records;
create policy staff_update_student_records on public.student_records
  for update to authenticated
  using (public.is_admin()) with check (public.is_admin());

drop policy if exists staff_read_student_reviews on public.student_reviews;
create policy staff_read_student_reviews on public.student_reviews
  for select to authenticated using (public.is_staff());

drop policy if exists staff_write_student_reviews on public.student_reviews;
create policy staff_write_student_reviews on public.student_reviews
  for all to authenticated
  using (public.can_review(owner)) with check (public.can_review(owner));

drop policy if exists staff_read_course_attendance on public.course_attendance;
create policy staff_read_course_attendance on public.course_attendance
  for select to authenticated using (public.is_staff());

-- Admin first-year registration / override RPCs used by the app.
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
begin
  if not public.is_admin() then
    raise exception 'admin only';
  end if;
  if reason is null or trim(reason) = '' then
    raise exception 'reason required';
  end if;
  update public.student_records
     set courses = admin_override_registration.courses
   where owner = student;
  if not found then
    raise exception 'student not found';
  end if;
  insert into public.student_reviews (owner, status, note)
  values (student, 'admin_registered', 'Admin override: ' || reason)
  on conflict (owner) do update
    set status = excluded.status, note = excluded.note;
end;
$$;

create or replace function public.request_course_revision(
  student uuid,
  course text,
  replacement text,
  reason text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  enrolled text[];
begin
  if not coalesce(public.can_review(student), false) then
    raise exception 'Not assigned to this student';
  end if;
  select courses into enrolled
    from public.student_records
   where owner = student
   for share;
  if enrolled is null or course is null or not (course = any(enrolled)) then
    raise exception 'Course registration has changed';
  end if;
  if replacement is not null and replacement = any(enrolled) then
    raise exception 'Replacement is already enrolled';
  end if;
  if coalesce(length(trim(reason)), 0) not between 1 and 1000 then
    raise exception 'Enter a revision reason';
  end if;
  insert into public.student_reviews
    (owner, status, revision_reason, revision_course, replacement_course)
  values (student, 'revision_requested', trim(reason), course, replacement)
  on conflict (owner) do update
    set status = excluded.status,
        revision_reason = excluded.revision_reason,
        revision_course = excluded.revision_course,
        replacement_course = excluded.replacement_course;
end;
$$;
