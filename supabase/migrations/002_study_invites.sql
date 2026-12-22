begin;
create table public.study_invites (
 id uuid primary key default gen_random_uuid(),
 sender uuid not null references auth.users on delete cascade,
 recipient uuid not null references auth.users on delete cascade,
 sender_email text not null, recipient_email text not null,
 state text not null default 'pending' check (state in ('pending','accepted','declined')),
 unique(sender,recipient), check(sender<>recipient)
);
alter table public.study_invites enable row level security;
revoke all on public.study_invites from public,anon,authenticated;
grant select,delete,update(state) on public.study_invites to authenticated;
create policy participants on public.study_invites for select to authenticated using(auth.uid() in(sender,recipient));
create policy reply on public.study_invites for update to authenticated using(auth.uid()=recipient and state='pending') with check(auth.uid()=recipient and state in ('accepted','declined'));
create policy cancel on public.study_invites for delete to authenticated using(auth.uid()=sender);
create function public.invite_classmate(address text) returns void language plpgsql security definer set search_path='' as $$
declare target auth.users;
begin
 select * into target from auth.users where lower(email)=lower(trim(address)) and email_confirmed_at is not null;
 if target.id is null or auth.uid() is null then raise exception 'Account unavailable'; end if;
 insert into public.study_invites(sender,recipient,sender_email,recipient_email) values(auth.uid(),target.id,auth.jwt()->>'email',target.email) on conflict(sender,recipient) do nothing;
end $$;
revoke all on function public.invite_classmate(text) from public,anon;
grant execute on function public.invite_classmate(text) to authenticated;
commit;
