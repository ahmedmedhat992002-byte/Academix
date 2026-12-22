create or replace function public.redeem_google_staff_role(p_role text, p_code text)
returns boolean language plpgsql security definer set search_path = '' as $$
declare
  expected text := case p_role when 'Admin' then 'f4656650c987da744d066dcc3624fc2912f8624d5e0896449fc82f6faad8dd53' when 'Advisor' then 'ed818e20b291c445abaec461a8dce22cf8e9c0b7355406192637a4f117417b5e' end;
begin
  if expected is null or auth.uid() is null or p_code is null or
     pg_catalog.encode(pg_catalog.sha256(pg_catalog.convert_to(pg_catalog.upper(pg_catalog.btrim(p_code)), 'UTF8')), 'hex') <> expected then
    return false;
  end if;
  update auth.users u
     set raw_app_meta_data = coalesce(u.raw_app_meta_data, '{}'::jsonb) || pg_catalog.jsonb_build_object('role', p_role),
         updated_at = now()
   where u.id = auth.uid() and u.email_confirmed_at is not null
     and exists (select 1 from auth.identities i where i.user_id = u.id and i.provider = 'google' and lower(i.identity_data->>'email') = lower(u.email));
  return found;
end $$;
revoke all on function public.redeem_google_staff_role(text,text) from public, anon;
grant execute on function public.redeem_google_staff_role(text,text) to authenticated;
notify pgrst, 'reload schema';
