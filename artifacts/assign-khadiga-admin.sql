-- Grant the requested role only to the confirmed Google account.
do $$
declare
  account_id uuid;
begin
  select u.id into strict account_id
  from auth.users u
  where lower(u.email) = 'khadigaabdo1983@gmail.com'
    and u.email_confirmed_at is not null
    and exists (
      select 1 from auth.identities i
      where i.user_id = u.id and i.provider = 'google'
        and lower(i.identity_data->>'email') = lower(u.email)
    );

  update auth.users
  set raw_app_meta_data = coalesce(raw_app_meta_data, '{}'::jsonb)
                          || jsonb_build_object('role', 'Admin'),
      updated_at = now()
  where id = account_id;
end $$;

select email, raw_app_meta_data->>'role' as assigned_role
from auth.users
where lower(email) = 'khadigaabdo1983@gmail.com';
