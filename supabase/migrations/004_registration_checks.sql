begin;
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
commit;
