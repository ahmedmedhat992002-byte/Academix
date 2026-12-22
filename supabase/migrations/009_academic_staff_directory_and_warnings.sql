begin;

create function public.is_academic_staff() returns boolean
language sql stable security invoker set search_path = '' as $$
  select auth.uid() is not null and
         coalesce(auth.jwt() -> 'app_metadata' ->> 'role' in ('Admin', 'Advisor'), false)
$$;
revoke all on function public.is_academic_staff() from public, anon, authenticated;
grant execute on function public.is_academic_staff() to authenticated;

-- Broaden academic visibility without changing registration approval assignments.
create policy staff_directory_read on public.student_records for select to authenticated using (public.is_academic_staff());
create policy staff_profile_read on public.academic_profiles for select to authenticated using (public.is_academic_staff());
create policy staff_decision_read on public.student_reviews for select to authenticated using (public.is_academic_staff());
create policy staff_attendance_read on public.attendance_totals for select to authenticated using (public.is_academic_staff());
create policy staff_course_attendance_read on public.course_attendance for select to authenticated using (public.is_academic_staff());
create policy staff_history_read on public.registration_events for select to authenticated using (public.is_academic_staff());

create table public.course_assessments (
  id uuid primary key default gen_random_uuid(),
  owner uuid not null references public.student_records(owner) on delete cascade,
  course text not null references public.course_rules(code),
  title text not null check (length(btrim(title)) between 1 and 160),
  score numeric not null,
  max_score numeric not null check (max_score > 0 and max_score < 'Infinity'::numeric),
  check (score >= 0 and score <= max_score),
  recorded_by uuid references auth.users(id) on delete set null,
  recorded_at timestamptz not null default now(),
  is_current boolean not null default true
);
create unique index current_course_assessment on public.course_assessments(owner, course, title) where is_current;

-- A new attempt must not inherit assessment evidence from an earlier enrollment.
create function public.archive_course_assessments() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if tg_table_name = 'student_records' then
    update public.course_assessments set is_current = false
      where owner = new.owner and is_current and not (course = any(new.courses));
  else
    update public.course_assessments set is_current = false where owner = new.owner and is_current;
  end if;
  return new;
end $$;
revoke all on function public.archive_course_assessments() from public, anon, authenticated;
create trigger archive_dropped_courses after update of courses on public.student_records
  for each row when (old.courses is distinct from new.courses) execute function public.archive_course_assessments();
create trigger archive_prior_term after update of profile on public.academic_profiles for each row
  when ((old.profile->>'academicYear') is distinct from (new.profile->>'academicYear')
     or (old.profile->>'currentSemesterNumber') is distinct from (new.profile->>'currentSemesterNumber'))
  execute function public.archive_course_assessments();
create table public.course_warnings (
  id uuid primary key default gen_random_uuid(),
  owner uuid not null references public.student_records(owner) on delete cascade,
  course text not null references public.course_rules(code),
  message text not null check (length(btrim(message)) between 1 and 2000),
  evidence jsonb not null check (jsonb_typeof(evidence) = 'array' and jsonb_array_length(evidence) > 0),
  sent_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  -- The same retry with the same recorded grades returns the first warning.
  send_key bytea not null,
  unique (owner, course, sent_by, send_key)
);
create index course_warnings_inbox on public.course_warnings(owner, created_at desc);
alter table public.course_assessments enable row level security;
alter table public.course_warnings enable row level security;
revoke all on public.course_assessments, public.course_warnings from public, anon, authenticated;
grant select on public.course_assessments, public.course_warnings to authenticated;
create policy read_assessments on public.course_assessments for select to authenticated
  using (owner = auth.uid() or public.is_academic_staff());
create policy read_warnings on public.course_warnings for select to authenticated
  using (owner = auth.uid() or public.is_academic_staff());

create function public.save_course_assessment(p_owner uuid, p_course text, p_title text, p_score numeric, p_max_score numeric)
returns uuid language plpgsql security definer set search_path = '' as $$
declare result uuid;
begin
  if not public.is_academic_staff() then
    raise exception 'Staff access required' using errcode = '42501';
  end if;
  perform 1 from public.student_records where owner = p_owner and p_course = any(courses) for share;
  if not found then raise exception 'Student is not enrolled in this course'; end if;
  insert into public.course_assessments(owner, course, title, score, max_score, recorded_by)
    values (p_owner, p_course, btrim(p_title), p_score, p_max_score, auth.uid())
    on conflict (owner, course, title) where is_current do update
      set score = excluded.score, max_score = excluded.max_score,
          recorded_by = excluded.recorded_by, recorded_at = now()
    returning id into result;
  return result;
end $$;

create function public.send_course_warning(p_owner uuid, p_course text, p_message text, p_assessment_ids uuid[])
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  snapshot jsonb;
  has_lost_marks boolean;
  result uuid;
  fingerprint bytea;
begin
  if not public.is_academic_staff() then
    raise exception 'Staff access required' using errcode = '42501';
  end if;
  perform 1 from public.student_records where owner = p_owner and p_course = any(courses) for share;
  if not found then raise exception 'Student is not enrolled in this course'; end if;

  select jsonb_agg(jsonb_build_object('id', id, 'title', title, 'score', score, 'max_score', max_score) order by id),
         bool_or(score < max_score)
    into snapshot, has_lost_marks
    from public.course_assessments
    where owner = p_owner and course = p_course and is_current and id = any(p_assessment_ids);
  if snapshot is null or jsonb_array_length(snapshot) <> cardinality(p_assessment_ids) or not has_lost_marks then
    raise exception 'Select recorded assessments for this course showing lost marks';
  end if;

  fingerprint := sha256(convert_to(jsonb_build_array(btrim(p_message), snapshot)::text, 'UTF8'));
  insert into public.course_warnings(owner, course, message, evidence, sent_by, send_key)
    values(p_owner, p_course, btrim(p_message), snapshot, auth.uid(), fingerprint)
    on conflict(owner, course, sent_by, send_key) do update set send_key = excluded.send_key
    returning id into result;
  return result;
end $$;
revoke all on function public.save_course_assessment(uuid,text,text,numeric,numeric),
  public.send_course_warning(uuid,text,text,uuid[]) from public, anon, authenticated;
grant execute on function public.save_course_assessment(uuid,text,text,numeric,numeric),
  public.send_course_warning(uuid,text,text,uuid[]) to authenticated;
notify pgrst, 'reload schema';
commit;
