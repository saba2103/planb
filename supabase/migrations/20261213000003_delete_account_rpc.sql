-- Self-service account deletion RPC (required by Apple App Store rules).
-- Deletes the caller's own `auth.users` record; foreign-key `ON DELETE CASCADE`
-- on `profiles`, `labels`, `task_series`, `tasks`, `todos`, and `dump_tasks`
-- removes all user rows atomically.

create or replace function public.delete_my_account(confirmation text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
begin
  if v_user_id is null then
    raise exception 'Authentication required to delete account.'
      using errcode = '42501';
  end if;

  if confirmation is distinct from 'DELETE' then
    raise exception 'Confirmation text must be DELETE.'
      using errcode = '22023';
  end if;

  delete from auth.users where id = v_user_id;
end;
$$;

revoke all on function public.delete_my_account(text) from public;
revoke all on function public.delete_my_account(text) from anon;
grant execute on function public.delete_my_account(text) to authenticated;
