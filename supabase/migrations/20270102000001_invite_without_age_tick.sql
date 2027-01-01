-- The landing page no longer asks visitors to tick "I'm 18 or older"
-- (Saba, 2027-01-02). is_adult now means "ticked the old box": null = not asked.
-- The two-argument request_invite() stays as it was, so the page that is live
-- while this is applied keeps working. Remove it in a later migration.

alter table public.invite_requests alter column is_adult drop not null;

comment on column public.invite_requests.is_adult is
  'true = confirmed being 18 or older on the form used until 2 January 2027; null = not asked';

create function public.request_invite(p_email text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_email text := lower(btrim(p_email));
begin
  if v_email is null
     or char_length(v_email) > 254
     or v_email !~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$' then
    raise exception 'Enter a valid email address.' using errcode = '22023';
  end if;

  -- Stops a script from filling the table.
  if (select count(*) from public.invite_requests
      where created_at > now() - interval '1 hour') >= 1000 then
    raise exception 'Too many requests. Try again later.' using errcode = '54000';
  end if;

  -- A repeat looks the same as a first request, so nobody can test who is on the list.
  insert into public.invite_requests (email)
  values (v_email)
  on conflict (email) do nothing;
end;
$$;

revoke all on function public.request_invite(text) from public;
grant execute on function public.request_invite(text) to anon, authenticated;
