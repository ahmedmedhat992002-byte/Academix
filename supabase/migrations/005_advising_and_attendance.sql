begin;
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
commit;

