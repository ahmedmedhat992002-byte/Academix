begin;
create table public.course_notes (
 id uuid primary key default gen_random_uuid(), author uuid not null default auth.uid() references auth.users on delete cascade,
 title text not null check(length(title) between 1 and 180),
 course text not null check(length(course) between 1 and 20),
 content text not null check(length(content) between 8 and 5592408 and left(content,6)='JVBERi'),
 created_at timestamptz not null default now()
);
create table public.note_votes (
 note uuid references public.course_notes on delete cascade,
 voter uuid default auth.uid() references auth.users on delete cascade,
 primary key(note,voter)
);
alter table public.course_notes enable row level security;
alter table public.note_votes enable row level security;
revoke all on public.course_notes,public.note_votes from public,anon,authenticated;
grant select,insert(title,course,content) on public.course_notes to authenticated;
grant select,insert(note),delete on public.note_votes to authenticated;
create policy notes_read on public.course_notes for select to authenticated using(true);
create policy notes_add on public.course_notes for insert to authenticated with check(author=auth.uid());
create policy votes_read on public.note_votes for select to authenticated using(true);
create policy votes_add on public.note_votes for insert to authenticated with check(voter=auth.uid());
create policy votes_remove on public.note_votes for delete to authenticated using(voter=auth.uid());
commit;
