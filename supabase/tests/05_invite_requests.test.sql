begin;

select plan(21);

select has_table('public', 'invite_requests', 'invite_requests exists');
select is(
  (select relrowsecurity from pg_class where oid = 'public.invite_requests'::regclass),
  true, 'RLS is on'
);
select is(
  (select count(*)::int from pg_publication_tables
   where pubname = 'powersync' and tablename = 'invite_requests'),
  0, 'invite_requests is not synced to devices'
);

set local role anon;

select lives_ok($$ select public.request_invite('  First@Example.com ', true) $$, 'a visitor can ask for an invite');
select lives_ok($$ select public.request_invite('first@example.com', true) $$, 'a repeat looks like a first request');
select throws_ok($$ select public.request_invite('not-an-email', true) $$, '22023', null, 'rejects a bad email');
select throws_ok($$ select public.request_invite(null, true) $$, '22023', null, 'rejects a missing email');
select throws_ok($$ select public.request_invite('kid@example.com', false) $$, '22023', null, 'rejects under 18');
select throws_ok($$ select public.request_invite('kid@example.com', null) $$, '22023', null, 'rejects a missing age tick');

-- the form without the age tick
select lives_ok($$ select public.request_invite(' Second@Example.com ') $$, 'a visitor can ask with only an email');
select lives_ok($$ select public.request_invite('second@example.com') $$, 'a repeat looks like a first request without the tick too');
select lives_ok($$ select public.request_invite('first@example.com') $$, 'asking again on the new form is fine');
select throws_ok($$ select public.request_invite('not-an-email') $$, '22023', null, 'rejects a bad email without the tick');
select throws_ok($$ select public.request_invite(null::text) $$, '22023', null, 'rejects a missing email without the tick');

select throws_ok($$ select * from public.invite_requests $$, '42501', null, 'a visitor cannot read the list');
select throws_ok(
  $$ insert into public.invite_requests (email, is_adult) values ('x@example.com', true) $$,
  '42501', null, 'a visitor cannot write to the table directly'
);

set local role authenticated;
select throws_ok($$ select * from public.invite_requests $$, '42501', null, 'a signed-in user cannot read the list');

reset role;
select results_eq(
  $$ select email, is_adult from public.invite_requests order by email $$,
  $$ values ('first@example.com', true), ('second@example.com', null::boolean) $$,
  'one tidy row per person, and no age claim nobody made'
);

insert into public.invite_requests (email, is_adult)
select 'bulk' || n || '@example.com', true from generate_series(1, 1000) n;
set local role anon;
select throws_ok($$ select public.request_invite('late@example.com', true) $$, '54000', null, 'the hourly limit holds');
select throws_ok($$ select public.request_invite('late@example.com') $$, '54000', null, 'the hourly limit holds without the tick');
reset role;

select is(
  (select prosecdef from pg_proc where oid = 'public.request_invite(text)'::regprocedure),
  true, 'the new function runs with its own rights'
);

select * from finish();

rollback;
