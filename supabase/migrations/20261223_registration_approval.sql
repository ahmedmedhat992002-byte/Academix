-- Academix Registration Approval Rule (Ahmed's Rule)
-- 1. Year 1 ONLY: Advisor registers first-year student's courses, approved immediately.
--    First-year students cannot self-register; Admin does not register Year 1.
-- 2. Year 2 to Graduation: Student self-registers -> 'pending_adviser' (never auto-approved).
--    Advisor approves/rejects per course or bulk with optional rejection reason.
-- 3. Existing registrations remain approved; no data is lost.
-- Idempotent and safe to run multiple times.

begin;

-- ---------------------------------------------------------------------------
-- 1. Schema additions on student_reviews (idempotent)
-- ---------------------------------------------------------------------------
alter table public.student_reviews
  add column if not exists course_decisions jsonb not null default '{}'::jsonb;

alter table public.student_reviews
  add column if not exists rejection_reason text;

-- Backfill: ensure existing pre-migration registrations that have courses
-- but no review row remain approved so no existing student loses enrollment.
insert into public.student_reviews (owner, status)
select r.owner, 'approved'
  from public.student_records r
 where coalesce(cardinality(r.courses), 0) > 0
   and not exists (
     select 1 from public.student_reviews sr where sr.owner = r.owner
   )
on conflict (owner) do nothing;

-- ---------------------------------------------------------------------------
-- 2. Role & Year Helper Functions
-- ---------------------------------------------------------------------------
create or replace function public.is_advisor()
returns boolean
language sql
stable
as $$
  select coalesce(
    (auth.jwt() -> 'app_metadata' ->> 'role') in ('Advisor', 'Adviser'),
    false
  );
$$;

create or replace function public.is_first_year_level(level_text text)
returns boolean
language sql
immutable
as $$
  select coalesce(level_text, '') ~* '(^1$|year\s*1|freshman)';
$$;

-- ---------------------------------------------------------------------------
-- 3. Server-side validation triggers (enforce rule on academic_profiles)
-- ---------------------------------------------------------------------------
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
  is_first_year boolean := public.is_first_year_level(year_text);
  existing_codes jsonb;
begin
  registered := array(
    select jsonb_array_elements_text(coalesce(p->'currentTermCourseCodes', '[]'::jsonb))
  );

  -- Empty submission = draft / cancel pending registration.
  if coalesce(cardinality(registered), 0) = 0 then
    return new;
  end if;

  -- First-year students cannot self-register: only an Advisor (or service role)
  -- may populate Year-1 courses. Re-submitting the exact Advisor-registered
  -- course list unchanged (profile edits) is allowed.
  if is_first_year and auth.uid() is not null and not public.is_advisor() then
    select profile->'currentTermCourseCodes' into existing_codes
      from public.academic_profiles where owner = new.owner;
    if existing_codes is distinct from coalesce(p->'currentTermCourseCodes', '[]'::jsonb) then
      raise exception 'First-year students cannot self-register; your Advisor registers your courses.';
    end if;
  end if;

  select coalesce(sum(credits), 0), count(*)
    into hours, count_courses
    from public.course_rules
   where code = any(registered);

  if count_courses = 0 or count_courses <> cardinality(registered) then
    raise exception 'Select valid, distinct term courses';
  end if;

  -- Year 2+ credit load and prerequisite checks
  if not is_first_year then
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
  end if;

  return new;
end;
$$;

create or replace function public.check_review_registration()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  p jsonb;
  hrs integer;
  yr text;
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

  yr := coalesce(p->>'academicYear', '');
  if not public.is_first_year_level(yr) then
    select coalesce(sum(credits), 0) into hrs
      from public.course_rules
     where code in (select jsonb_array_elements_text(coalesce(p->'currentTermCourseCodes', '[]'::jsonb)));
    if (coalesce(p->>'currentSemesterNumber', '1') <> '3' and (hrs < 6 or hrs > 19)
        or coalesce(p->>'currentSemesterNumber', '1') = '3' and hrs > 9)
       and coalesce(auth.jwt()->'app_metadata'->>'program_director', 'false') <> 'true'
       and not public.is_advisor()
       and not public.is_admin() then
      raise exception 'Program director approval required';
    end if;
  end if;

  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- 4. Student self-submission RPC (enforces pending_adviser for Year 2+)
-- ---------------------------------------------------------------------------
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
  is_first_year boolean := public.is_first_year_level(yr);
  sanitized_payload jsonb := payload;
  pending_decisions jsonb := '{}'::jsonb;
  c text;
  existing_profile jsonb;
begin
  if is_first_year and coalesce(cardinality(submitted_courses), 0) > 0 then
    raise exception 'First-year students cannot self-register; your Advisor registers your courses.';
  end if;

  if is_first_year then
    -- Preserve the Advisor-registered Year-1 courses/status/decisions when
    -- the student submits an (empty-course) profile update.
    select profile into existing_profile
      from public.academic_profiles where owner = auth.uid();
    if existing_profile is not null
       and coalesce(jsonb_array_length(coalesce(existing_profile->'currentTermCourseCodes', '[]'::jsonb)), 0) > 0 then
      sanitized_payload := jsonb_set(sanitized_payload, '{currentTermCourseCodes}', existing_profile->'currentTermCourseCodes');
      sanitized_payload := jsonb_set(sanitized_payload, '{registrationStatus}', coalesce(existing_profile->'registrationStatus', '"approved"'::jsonb));
      sanitized_payload := jsonb_set(sanitized_payload, '{courseDecisions}', coalesce(existing_profile->'courseDecisions', '{}'::jsonb));
    else
      sanitized_payload := jsonb_set(sanitized_payload, '{registrationStatus}', '"draft"'::jsonb);
    end if;
  elsif coalesce(cardinality(submitted_courses), 0) > 0 then
    sanitized_payload := jsonb_set(sanitized_payload, '{registrationStatus}', '"pending_adviser"'::jsonb);
    foreach c in array submitted_courses loop
      pending_decisions := pending_decisions || jsonb_build_object(
        c, jsonb_build_object('status', 'pending_adviser')
      );
    end loop;
    sanitized_payload := jsonb_set(sanitized_payload, '{courseDecisions}', pending_decisions);
  else
    sanitized_payload := jsonb_set(sanitized_payload, '{registrationStatus}', '"draft"'::jsonb);
    sanitized_payload := jsonb_set(sanitized_payload, '{courseDecisions}', '{}'::jsonb);
  end if;

  insert into public.student_records(owner, id, name, email, major, level, gpa, courses, warning)
  values(
    auth.uid(),
    payload->>'studentId',
    payload->>'studentName',
    coalesce(auth.jwt()->>'email', ''),
    payload->>'majorDepartment',
    yr,
    grade_average,
    case when is_first_year then '{}'::text[] else submitted_courses end,
    grade_average > 0 and grade_average < 2
  )
  on conflict(owner) do update set
    id = excluded.id,
    name = excluded.name,
    email = excluded.email,
    major = excluded.major,
    level = excluded.level,
    gpa = excluded.gpa,
    courses = case
      when public.is_first_year_level(excluded.level) then public.student_records.courses
      else excluded.courses
    end,
    warning = excluded.warning;

  insert into public.academic_profiles(owner, profile)
  values(auth.uid(), sanitized_payload)
  on conflict(owner) do update set profile = excluded.profile;

  if not is_first_year and coalesce(cardinality(submitted_courses), 0) > 0 then
    insert into public.student_reviews(owner, status, course_decisions, rejection_reason)
    values(auth.uid(), 'pending_adviser', pending_decisions, null)
    on conflict(owner) do update
      set status = 'pending_adviser',
          course_decisions = pending_decisions,
          rejection_reason = null,
          revision_course = null,
          replacement_course = null,
          revision_reason = null;
  elsif not is_first_year then
    -- Empty Year-2+ submission cancels a still-pending registration.
    delete from public.student_reviews
     where owner = auth.uid() and status = 'pending_adviser';
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- 5. Advisor First-Year Registration RPC (approved immediately)
-- ---------------------------------------------------------------------------
create or replace function public.advisor_register_first_year(
  student uuid,
  courses text[]
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  yr text;
  valid_count integer;
  decisions jsonb := '{}'::jsonb;
  c text;
  rec record;
begin
  if not public.is_advisor() then
    raise exception 'advisor only';
  end if;
  if not public.can_review(student) then
    raise exception 'not authorized to manage this student';
  end if;
  if courses is null or coalesce(cardinality(courses), 0) = 0 then
    raise exception 'Select at least one course';
  end if;

  select * into rec from public.student_records where owner = student;
  if not found then
    raise exception 'student not found';
  end if;
  yr := rec.level;
  if not public.is_first_year_level(yr) then
    raise exception 'Advisor direct registration is only for first-year students';
  end if;

  select count(*) into valid_count from public.course_rules where code = any(courses);
  if valid_count <> cardinality(courses) then
    raise exception 'Select valid, distinct courses';
  end if;

  foreach c in array courses loop
    decisions := decisions || jsonb_build_object(
      c, jsonb_build_object('status', 'approved')
    );
  end loop;

  update public.student_records
     set courses = advisor_register_first_year.courses
   where owner = student;

  insert into public.academic_profiles (owner, profile)
  values (student, jsonb_build_object(
    'studentId', rec.id,
    'studentName', rec.name,
    'majorDepartment', rec.major,
    'academicYear', yr,
    'currentTermCourseCodes', to_jsonb(advisor_register_first_year.courses),
    'registrationStatus', 'approved',
    'courseDecisions', decisions
  ))
  on conflict (owner) do update
    set profile = jsonb_set(
          jsonb_set(
            jsonb_set(
              coalesce(public.academic_profiles.profile, '{}'::jsonb),
              '{currentTermCourseCodes}',
              to_jsonb(advisor_register_first_year.courses)
            ),
            '{registrationStatus}',
            '"approved"'::jsonb
          ),
          '{courseDecisions}',
          decisions
        );

  insert into public.student_reviews (owner, status, course_decisions, rejection_reason, revision_reason)
  values (student, 'approved', decisions, null, null)
  on conflict (owner) do update
    set status = 'approved',
        course_decisions = excluded.course_decisions,
        rejection_reason = null,
        revision_reason = null,
        revision_course = null,
        replacement_course = null;
end;
$$;

revoke all on function public.advisor_register_first_year(uuid, text[]) from public, anon;
grant execute on function public.advisor_register_first_year(uuid, text[]) to authenticated;

-- ---------------------------------------------------------------------------
-- 6. Advisor Approve / Reject RPC (per-course or bulk, optional reason)
-- ---------------------------------------------------------------------------
create or replace function public.advisor_decide_registration(
  student uuid,
  decision text,
  reason text default null,
  course_code text default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  yr text;
  rec_courses text[];
  decisions jsonb;
  clean_decision text := lower(trim(coalesce(decision, '')));
  clean_reason text := nullif(trim(coalesce(reason, '')), '');
  c text;
  any_pending boolean := false;
  any_approved boolean := false;
  overall_status text;
  c_status text;
begin
  if not public.is_advisor() then
    raise exception 'advisor only';
  end if;
  if not public.can_review(student) then
    raise exception 'not authorized to review this student';
  end if;
  if clean_decision not in ('approved', 'rejected') then
    raise exception 'decision must be approved or rejected';
  end if;

  select level, courses into yr, rec_courses
    from public.student_records
   where owner = student;
  if not found then
    raise exception 'student not found';
  end if;
  if public.is_first_year_level(yr) then
    raise exception 'First-year registrations are created by the Advisor directly';
  end if;

  select coalesce(course_decisions, '{}'::jsonb)
    into decisions
    from public.student_reviews
   where owner = student;
  decisions := coalesce(decisions, '{}'::jsonb);

  if course_code is not null and trim(course_code) <> '' then
    if not (trim(course_code) = any(rec_courses)) then
      raise exception 'Course % is not in student submission', course_code;
    end if;
    decisions := decisions || jsonb_build_object(
      trim(course_code),
      case
        when clean_decision = 'rejected' and clean_reason is not null then
          jsonb_build_object('status', clean_decision, 'reason', clean_reason)
        else
          jsonb_build_object('status', clean_decision)
      end
    );
  else
    foreach c in array rec_courses loop
      decisions := decisions || jsonb_build_object(
        c,
        case
          when clean_decision = 'rejected' and clean_reason is not null then
            jsonb_build_object('status', clean_decision, 'reason', clean_reason)
          else
            jsonb_build_object('status', clean_decision)
        end
      );
    end loop;
  end if;

  -- Compute overall status from course_decisions
  foreach c in array rec_courses loop
    c_status := coalesce(decisions->c->>'status', 'pending_adviser');
    if c_status = 'pending_adviser' then
      any_pending := true;
    elsif c_status = 'approved' then
      any_approved := true;
    end if;
  end loop;

  if any_pending then
    overall_status := 'pending_adviser';
  elsif any_approved then
    overall_status := 'approved';
  else
    overall_status := 'rejected';
  end if;

  update public.academic_profiles
     set profile = jsonb_set(
           jsonb_set(
             coalesce(profile, '{}'::jsonb),
             '{registrationStatus}',
             to_jsonb(overall_status)
           ),
           '{courseDecisions}',
           decisions
         )
   where owner = student;

  insert into public.student_reviews (owner, status, course_decisions, rejection_reason, revision_reason)
  values (student, overall_status, decisions, clean_reason, clean_reason)
  on conflict (owner) do update
    set status = excluded.status,
        course_decisions = excluded.course_decisions,
        rejection_reason = coalesce(excluded.rejection_reason, public.student_reviews.rejection_reason),
        revision_reason = coalesce(excluded.revision_reason, public.student_reviews.revision_reason);
end;
$$;

revoke all on function public.advisor_decide_registration(uuid, text, text, text) from public, anon;
grant execute on function public.advisor_decide_registration(uuid, text, text, text) to authenticated;

-- ---------------------------------------------------------------------------
-- 7. Restrict Admin from first-year registration (Ahmed's rule: Advisor only)
-- ---------------------------------------------------------------------------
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
  raise exception 'First-year registration is handled by the Academic Advisor, not Admin.';
end;
$$;

-- ---------------------------------------------------------------------------
-- 8. Tight RLS on student_reviews: only Advisors write reviews; students read own
-- ---------------------------------------------------------------------------
drop policy if exists staff_write_student_reviews on public.student_reviews;
create policy staff_write_student_reviews on public.student_reviews
  for all to authenticated
  using (public.is_advisor() and public.can_review(owner))
  with check (public.is_advisor() and public.can_review(owner));

drop policy if exists staff_read_student_reviews on public.student_reviews;
create policy staff_read_student_reviews on public.student_reviews
  for select to authenticated
  using (public.is_staff());

-- Students may only create/update their own review as pending_adviser with
-- every course decision pending (submit_profile is security invoker), and
-- may delete it only while it is still pending (cancel before decision).
drop policy if exists owner_submit_student_reviews_insert on public.student_reviews;
create policy owner_submit_student_reviews_insert on public.student_reviews
  for insert to authenticated
  with check (
    owner = auth.uid()
    and status = 'pending_adviser'
    and not exists (
      select 1 from jsonb_each(coalesce(course_decisions, '{}'::jsonb)) e
       where coalesce(e.value->>'status', '') <> 'pending_adviser'
    )
  );

drop policy if exists owner_submit_student_reviews_update on public.student_reviews;
create policy owner_submit_student_reviews_update on public.student_reviews
  for update to authenticated
  using (owner = auth.uid())
  with check (
    owner = auth.uid()
    and status = 'pending_adviser'
    and not exists (
      select 1 from jsonb_each(coalesce(course_decisions, '{}'::jsonb)) e
       where coalesce(e.value->>'status', '') <> 'pending_adviser'
    )
  );

drop policy if exists owner_cancel_student_reviews on public.student_reviews;
create policy owner_cancel_student_reviews on public.student_reviews
  for delete to authenticated
  using (owner = auth.uid() and status = 'pending_adviser');

notify pgrst, 'reload schema';
commit;
