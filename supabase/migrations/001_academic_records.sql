begin;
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
commit;
