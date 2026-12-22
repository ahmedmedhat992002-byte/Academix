-- Registration migrations from the application. No existing student records are modified.
begin;
do $setup$
begin
 if to_regclass('public.student_records') is null then
create table public.student_records (
  owner uuid primary key default auth.uid() references auth.users on delete cascade,
  id text not null unique, name text not null, email text not null,
  major text not null, level text not null, gpa double precision not null,
  courses text[] not null default '{}', warning boolean not null default false
);
create table public.student_reviews (
  owner uuid primary key references public.student_records on delete cascade,
  status text not null default 'Pending Approval', note text
);
create table public.academic_profiles (
  owner uuid primary key default auth.uid() references auth.users on delete cascade,
  profile jsonb not null
);
create table public.advisor_assignments (
  advisor uuid references auth.users on delete cascade,
  student uuid references auth.users on delete cascade,
  primary key (advisor, student)
);
alter table public.student_records enable row level security;
alter table public.student_reviews enable row level security;
alter table public.academic_profiles enable row level security;
alter table public.advisor_assignments enable row level security;
revoke all on public.student_records, public.student_reviews, public.academic_profiles, public.advisor_assignments from public, anon, authenticated;
grant select,insert,update on public.student_records, public.student_reviews, public.academic_profiles to authenticated;
grant select on public.advisor_assignments to authenticated;
create policy assigned on public.advisor_assignments for select to authenticated using (advisor=auth.uid());
create function public.can_review(target uuid) returns boolean language sql stable security invoker set search_path='' as $$
 select coalesce(auth.jwt()->'app_metadata'->>'role'='Admin',false) or
 (auth.jwt()->'app_metadata'->>'role'='Advisor' and exists(select 1 from public.advisor_assignments where advisor=auth.uid() and student=target))
$$;
create policy own_profile on public.academic_profiles for all to authenticated using(owner=auth.uid()) with check(owner=auth.uid());
create policy own_record on public.student_records for all to authenticated using(owner=auth.uid()) with check(owner=auth.uid());
create policy staff_read on public.student_records for select to authenticated using(public.can_review(owner));
create policy staff_review on public.student_reviews for all to authenticated using(public.can_review(owner)) with check(public.can_review(owner));
create policy read_own_review on public.student_reviews for select to authenticated using(owner=auth.uid());
create function public.clear_old_review() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if old.courses is distinct from new.courses or old.major is distinct from new.major or old.level is distinct from new.level then
 delete from public.student_reviews where owner=new.owner;
 end if;
 return new;
end $$;
create trigger reset_review after update on public.student_records for each row execute function public.clear_old_review();
create function public.submit_profile(payload jsonb, grade_average double precision) returns void language plpgsql security invoker set search_path='' as $$
begin
 insert into public.student_records(owner,id,name,email,major,level,gpa,courses,warning)
 values(auth.uid(),payload->>'studentId',payload->>'studentName',auth.jwt()->>'email',payload->>'majorDepartment',payload->>'academicYear',grade_average,array(select jsonb_array_elements_text(payload->'currentTermCourseCodes')),grade_average>0 and grade_average<2)
 on conflict(owner) do update set id=excluded.id,name=excluded.name,email=excluded.email,major=excluded.major,level=excluded.level,gpa=excluded.gpa,courses=excluded.courses,warning=excluded.warning;
 insert into public.academic_profiles(owner,profile) values(auth.uid(),payload) on conflict(owner) do update set profile=excluded.profile;
end $$;
create table public.attendance_totals (
 owner uuid primary key references auth.users on delete cascade,
 attended integer not null check(attended>=0), total integer not null check(total>=attended)
);
alter table public.attendance_totals enable row level security;
revoke all on public.attendance_totals from public,anon,authenticated;
grant select on public.attendance_totals to authenticated;
create policy read_attendance on public.attendance_totals for select to authenticated using(owner=auth.uid() or public.can_review(owner));
 end if;
end $setup$;
do $setup$
begin
 if to_regprocedure('public.submit_profile(jsonb,double precision)') is null then
create function public.submit_profile(payload jsonb, grade_average double precision) returns void language plpgsql security invoker set search_path='' as $$
begin
 insert into public.student_records(owner,id,name,email,major,level,gpa,courses,warning)
 values(auth.uid(),payload->>'studentId',payload->>'studentName',auth.jwt()->>'email',payload->>'majorDepartment',payload->>'academicYear',grade_average,array(select jsonb_array_elements_text(payload->'currentTermCourseCodes')),grade_average>0 and grade_average<2)
 on conflict(owner) do update set id=excluded.id,name=excluded.name,email=excluded.email,major=excluded.major,level=excluded.level,gpa=excluded.gpa,courses=excluded.courses,warning=excluded.warning;
 insert into public.academic_profiles(owner,profile) values(auth.uid(),payload) on conflict(owner) do update set profile=excluded.profile;
end $$;
 end if;
end $setup$;
do $setup$
begin
 if to_regclass('public.course_rules') is null then
create table public.course_rules(code text primary key,credits smallint not null, prerequisites text[] not null);
insert into public.course_rules values
('HUM101',3,array[]::text[]),
('HUM102',2,array[]::text[]),
('MIS101',3,array[]::text[]),
('MIS201',3,array['MIS101','HUM101','HUM102']::text[]),
('HUM103',2,array[]::text[]),
('HUM202',2,array[]::text[]),
('HUM104',2,array[]::text[]),
('HUM105',2,array[]::text[]),
('HUM203',2,array[]::text[]),
('BUS101',2,array[]::text[]),
('HUM301',2,array[]::text[]),
('HUM302',2,array[]::text[]),
('SCI101',2,array[]::text[]),
('SCI102',2,array[]::text[]),
('SCI201',2,array[]::text[]),
('SCI202',2,array[]::text[]),
('SCI301',2,array[]::text[]),
('SCI302',2,array[]::text[]),
('MGT101',3,array[]::text[]),
('HUM201',2,array['HUM101']::text[]),
('MGT102',3,array['MGT101']::text[]),
('ACC101',3,array[]::text[]),
('ACC102',3,array['ACC101']::text[]),
('ACC201',3,array['ACC102']::text[]),
('ACC404',3,array['ACC201']::text[]),
('MGT202',3,array['MGT101']::text[]),
('MKT201',3,array[]::text[]),
('MGT201',3,array['MGT101']::text[]),
('FIN201',3,array[]::text[]),
('BUS102',3,array[]::text[]),
('BUS201',3,array['BUS102']::text[]),
('ECN101',3,array[]::text[]),
('ECN102',3,array['ECN101']::text[]),
('ECN201',3,array['ECN102']::text[]),
('BUS401',3,array['BUS201']::text[]),
('MIS301',3,array['MIS201']::text[]),
('BUS202',3,array[]::text[]),
('BUS203',3,array[]::text[]),
('BUS301',3,array[]::text[]),
('BUS204',3,array['BUS201']::text[]),
('ECN301',3,array['ECN102']::text[]),
('MGT306',3,array['MGT101']::text[]),
('MKT301',3,array['MKT201']::text[]),
('ECM301',3,array['MIS201']::text[]),
('MIS304',3,array['MIS201']::text[]),
('MGT301',3,array['MGT101']::text[]),
('MGT302',3,array['MGT201','MGT202','MKT201','FIN201']::text[]),
('MGT405',3,array[]::text[]),
('FIN303',3,array['FIN201']::text[]),
('MGT406',3,array['MGT101']::text[]),
('MKT402',3,array['MKT201']::text[]),
('MGT303',3,array['MGT101']::text[]),
('MGT304',3,array['MGT101']::text[]),
('MGT401',3,array['MGT101']::text[]),
('MGT402',3,array['MGT101']::text[]),
('MGT403',3,array['MGT101']::text[]),
('MGT404',3,array[]::text[]),
('ECM302',3,array['MIS101']::text[]),
('ECM303',3,array['MIS201']::text[]),
('MIS102',3,array['MIS101']::text[]),
('MKT403',3,array['MKT201']::text[]),
('ECM305',2,array['ECM301']::text[]),
('ECM304',2,array['ECM301']::text[]),
('MIS103',3,array['MIS101']::text[]),
('ECM401',2,array['ECM301']::text[]),
('ACC304',3,array['ACC201']::text[]),
('MIS202',3,array['MIS101']::text[]),
('MKT305',3,array['MKT201']::text[]),
('ECM306',3,array['ECM301']::text[]),
('MIS104',3,array['MIS101']::text[]),
('FIN301',3,array['FIN201']::text[]),
('FIN302',3,array['FIN201']::text[]),
('FIN305',3,array['FIN201']::text[]),
('FIN306',3,array['FIN201']::text[]),
('FIN304',3,array['FIN201']::text[]),
('FIN401',3,array['FIN302']::text[]),
('FIN402',3,array['FIN201']::text[]),
('MKT307',3,array['MKT201']::text[]),
('FIN307',3,array['FIN201']::text[]),
('FIN308',3,array['FIN201']::text[]),
('FIN403',3,array['FIN302']::text[]),
('FIN404',3,array['FIN201']::text[]),
('MIS302',3,array['MIS101']::text[]),
('MIS303',3,array['MIS101']::text[]),
('MIS306',3,array['MIS302']::text[]),
('MIS307',3,array['MIS303']::text[]),
('MIS401',3,array['MIS301']::text[]),
('MIS402',3,array['MIS302']::text[]),
('MIS305',3,array['MIS302']::text[]),
('MIS308',3,array['MIS305']::text[]),
('MIS404',3,array['MIS101']::text[]),
('MIS403',3,array['MIS302']::text[]),
('MIS309',3,array['MIS301']::text[]),
('MKT302',3,array['MKT201']::text[]),
('MKT304',3,array['MKT201']::text[]),
('MKT401',3,array['MKT201']::text[]),
('MKT303',3,array['MKT201']::text[]),
('MKT306',3,array['MKT201']::text[]),
('MKT404',3,array['MKT201']::text[]),
('MKT309',3,array['MKT201']::text[]),
('MKT308',3,array['MKT201']::text[]),
('ACC301',3,array['ACC201']::text[]),
('ACC401',3,array['ACC301']::text[]),
('ACC302',3,array['ACC102']::text[]),
('ACC306',3,array['ACC302']::text[]),
('ACC303',3,array['ACC201']::text[]),
('ACC305',3,array['ACC301','ACC302']::text[]),
('ACC402',3,array['ACC305']::text[]),
('ACC405',3,array['ACC301']::text[]),
('ACC307',3,array['ACC303']::text[]),
('ACC309',3,array['ACC301']::text[]),
('ACC310',3,array['ACC301']::text[]),
('ACC403',3,array['ACC301']::text[]),
('ACC406',3,array['ACC401']::text[]),
('PRJ401',3,array['MIS301']::text[]),
('PRJ402',3,array['PRJ401']::text[]);
revoke all on public.course_rules from public,anon,authenticated;
grant select on public.course_rules to authenticated;
create function public.validate_registration() returns trigger language plpgsql set search_path='' as $$
declare p jsonb := new.profile; hours integer; count_courses integer; registered text[]; summer boolean; graduating boolean;
begin
 registered:=array(select jsonb_array_elements_text(p->'currentTermCourseCodes'));
 select sum(credits),count(*) into hours,count_courses from public.course_rules where code=any(registered);
 if count_courses=0 or count_courses<>cardinality(registered) then raise exception 'Select valid, distinct term courses'; end if;
 summer:=(p->>'currentSemesterNumber')::integer=3;
 graduating:=coalesce((p->>'isGraduating')::boolean,false);
 if hours>(case when summer and graduating then 11 when summer then 9 when graduating then 21 else 19 end) or (not summer and hours<6 and not graduating) then raise exception 'Invalid credit load'; end if;
 if exists(select 1 from public.course_rules c cross join lateral unnest(c.prerequisites) req where c.code=any(registered) and coalesce(p->'passedCoursesWithGrades'->>req,'F') not in ('A+','A','B+','B','C+','C','D+','D')) then raise exception 'Missing prerequisite'; end if;
 return new;
end $$;
create trigger validate_submission before insert or update on public.academic_profiles for each row execute function public.validate_registration();

create function public.check_review_registration() returns trigger language plpgsql security definer set search_path='' as $$
declare p jsonb; hrs integer;
begin
 if new.status not like 'Approved%' then return new; end if;
 select profile into p from public.academic_profiles where owner=new.owner;
 if p is null or not exists(select 1 from public.student_records r where r.owner=new.owner and to_jsonb(r.courses)=p->'currentTermCourseCodes') then raise exception 'Review requires a matching submitted profile'; end if;
 select sum(credits) into hrs from public.course_rules where code in(select jsonb_array_elements_text(p->'currentTermCourseCodes'));
 if (p->>'currentSemesterNumber' <> '3' and (hrs<6 or hrs>19) or p->>'currentSemesterNumber'='3' and hrs>9) and coalesce(auth.jwt()->'app_metadata'->>'program_director','false')<>'true' then raise exception 'Program director approval required'; end if;
 return new;
end $$;
create trigger validate_review before insert or update on public.student_reviews for each row execute function public.check_review_registration();
 end if;
end $setup$;
do $setup$
begin
 if to_regclass('public.course_attendance') is null then
alter table public.student_reviews
 add column revision_course text references public.course_rules(code),
 add column replacement_course text references public.course_rules(code),
 add column revision_reason text;

create function public.request_course_revision(student uuid, course text, replacement text, reason text)
returns void language plpgsql security definer set search_path='' as $$
declare enrolled text[];
begin
 if not coalesce(public.can_review(student),false) then raise exception 'Not assigned to this student'; end if;
 select courses into enrolled from public.student_records where owner=student for share;
 if enrolled is null or course is null or not(course=any(enrolled)) then raise exception 'Course registration has changed'; end if;
 if replacement=any(enrolled) then raise exception 'Replacement is already enrolled'; end if;
 if coalesce(length(trim(reason)),0) not between 1 and 1000 then raise exception 'Enter a revision reason'; end if;
 insert into public.student_reviews(owner,status,revision_course,replacement_course,revision_reason)
 values(student,'Revision Requested ⚠️',course,replacement,trim(reason))
 on conflict(owner) do update set status=excluded.status,revision_course=excluded.revision_course,
 replacement_course=excluded.replacement_course,revision_reason=excluded.revision_reason;
end $$;
revoke all on function public.request_course_revision(uuid,text,text,text) from public,anon;
grant execute on function public.request_course_revision(uuid,text,text,text) to authenticated;

-- Current-term snapshot supplied by the university. Replace rows at term rollover.
create table public.course_attendance (
 owner uuid not null references auth.users on delete cascade,
 course text not null references public.course_rules(code),
 held integer not null check(held>=0),
 attended integer not null check(attended between 0 and held),
 warning_at_absences integer check(warning_at_absences>0),
 primary key(owner,course)
);
alter table public.course_attendance enable row level security;
revoke all on public.course_attendance from public,anon,authenticated;
grant select on public.course_attendance to authenticated;
create policy read_course_attendance on public.course_attendance for select to authenticated
using(owner=auth.uid() or public.can_review(owner));
 end if;
end $setup$;
grant execute on function public.submit_profile(jsonb,double precision) to authenticated;
notify pgrst, 'reload schema';
commit;
