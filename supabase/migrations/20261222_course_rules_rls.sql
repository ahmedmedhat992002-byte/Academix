begin;

-- Academix RLS hardening (2026-12-22)
-- Live audit (project bgvqtfbtdjkblqtzwigh): public.course_rules was the only
-- public table with rowsecurity=false and no policies. It held only
-- authenticated:SELECT, so anon could not read it, but any signed-in user
-- bypassed RLS entirely and there was no admin-only write policy.
-- course_rules is the course catalog (code/credits/prerequisites) read by
-- registration validation triggers; the app does not query it directly.
-- Least privilege: signed-in users (student/advisor/admin) read the catalog,
-- only Admin writes, anon/public get nothing. No data is changed or deleted.

alter table public.course_rules enable row level security;

revoke all on public.course_rules from public, anon, authenticated;
grant select, insert, update, delete on public.course_rules to authenticated;

drop policy if exists course_rules_read_authenticated on public.course_rules;
create policy course_rules_read_authenticated on public.course_rules
  for select to authenticated
  using (true);

drop policy if exists course_rules_admin_write on public.course_rules;
create policy course_rules_admin_write on public.course_rules
  for all to authenticated
  using (public.is_admin())
  with check (public.is_admin());

-- Pin search_path on the role helpers (Security Advisor:
-- "Function Search Path Mutable" for is_staff / is_admin).
create or replace function public.is_staff()
returns boolean
language sql
stable
set search_path = ''
as $$
  select coalesce(
    (auth.jwt() -> 'app_metadata' ->> 'role') in ('Admin', 'Advisor', 'Adviser'),
    false
  );
$$;

create or replace function public.is_admin()
returns boolean
language sql
stable
set search_path = ''
as $$
  select coalesce(
    (auth.jwt() -> 'app_metadata' ->> 'role') = 'Admin',
    false
  );
$$;

-- Admin RPCs were executable by public/anon (they raise 'admin only'
-- internally, but anon should not reach them at all). Signed-in execution
-- stays, gated by the internal is_admin() check.
revoke all on function public.admin_register_first_year(uuid, text[])
  from public, anon;
grant execute on function public.admin_register_first_year(uuid, text[])
  to authenticated;

revoke all on function public.admin_override_registration(uuid, text[], text)
  from public, anon;
grant execute on function public.admin_override_registration(uuid, text[], text)
  to authenticated;

-- Trigger-only SECURITY DEFINER functions: nobody should call these via RPC.
-- Triggers still fire regardless of EXECUTE grants.
revoke all on function public.check_review_registration()
  from public, anon, authenticated;
revoke all on function public.clear_old_review()
  from public, anon, authenticated;
revoke all on function public.record_registration_event()
  from public, anon, authenticated;

notify pgrst, 'reload schema';

commit;
