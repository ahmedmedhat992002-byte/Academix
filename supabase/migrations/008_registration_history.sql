begin;
create table public.registration_events (
 id bigint generated always as identity primary key,
 owner uuid not null references public.student_records(owner) on delete cascade,
 kind text not null check(kind in ('Submitted','Resubmitted','Approved','Revision requested')),
 occurred_at timestamptz not null default clock_timestamp(),
 course text, reason text
);
create index registration_events_owner_id on public.registration_events(owner,id desc);
alter table public.registration_events enable row level security;
revoke all on public.registration_events from public,anon,authenticated;
grant select on public.registration_events to authenticated;
create policy registration_history_read on public.registration_events for select to authenticated
 using(owner=auth.uid() or public.can_review(owner));
create function public.record_registration_event() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if tg_table_name='student_records' then
   if tg_op='UPDATE' and old.courses is not distinct from new.courses and old.major is not distinct from new.major and old.level is not distinct from new.level then return new; end if;
   insert into public.registration_events(owner,kind) values(new.owner,case when tg_op='INSERT' then 'Submitted' else 'Resubmitted' end);
 elsif tg_op='INSERT' or new.status is distinct from old.status or new.revision_reason is distinct from old.revision_reason then
   if new.status like 'Approved%' or new.status like 'Revision%' then
     insert into public.registration_events(owner,kind,course,reason) values(new.owner,case when new.status like 'Approved%' then 'Approved' else 'Revision requested' end,new.revision_course,new.revision_reason);
   end if;
 end if;
 return new;
end $$;
revoke all on function public.record_registration_event() from public,anon,authenticated;
create trigger record_submission after insert or update on public.student_records for each row execute function public.record_registration_event();
create trigger record_review after insert or update on public.student_reviews for each row execute function public.record_registration_event();
notify pgrst,'reload schema';
commit;
