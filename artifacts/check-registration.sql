-- Run in the app project's Supabase SQL Editor; no student data is read.
select to_regclass('public.student_records') as student_records,
       to_regclass('public.academic_profiles') as academic_profiles,
       to_regclass('public.course_rules') as course_rules,
       to_regprocedure('public.submit_profile(jsonb,double precision)') as registration_rpc;
