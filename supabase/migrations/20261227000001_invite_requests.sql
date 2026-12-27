-- Invite requests from the marketing site (site/). Not app data: there is no
-- user yet, so no user_id, and the table stays out of the PowerSync publication.
-- The public key can only call request_invite(); it can't read or write the table.

create table public.invite_requests (
  id uuid primary key default gen_random_uuid(),
  email text not null unique
    check (char_length(email) <= 254 and email = lower(email)),
  is_adult boolean not null check (is_adult),
  created_at timestamptz not null default now()
);

create index invite_requests_created_at_idx on public.invite_requests (created_at);

alter table public.invite_requests enable row level security;
-- No policies on purpose: only the dashboard and service role can read it.
revoke all on table public.invite_requests from public, anon, authenticated;

create or replace function public.request_invite(p_email text, p_is_adult boolean)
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

  if p_is_adult is not true then
    raise exception 'Invites are for people aged 18 and over.' using errcode = '22023';
  end if;

  -- Stops a script from filling the table.
  if (select count(*) from public.invite_requests
      where created_at > now() - interval '1 hour') >= 1000 then
    raise exception 'Too many requests. Try again later.' using errcode = '54000';
  end if;

  -- A repeat looks the same as a first request, so nobody can test who is on the list.
  insert into public.invite_requests (email, is_adult)
  values (v_email, true)
  on conflict (email) do nothing;
end;
$$;

revoke all on function public.request_invite(text, boolean) from public;
grant execute on function public.request_invite(text, boolean) to anon, authenticated;
