begin;

select plan(14);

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
select throws_ok($$ select * from public.invite_requests $$, '42501', null, 'a visitor cannot read the list');
select throws_ok(
  $$ insert into public.invite_requests (email, is_adult) values ('x@example.com', true) $$,
  '42501', null, 'a visitor cannot write to the table directly'
);

set local role authenticated;
select throws_ok($$ select * from public.invite_requests $$, '42501', null, 'a signed-in user cannot read the list');

reset role;
select results_eq(
  $$ select email from public.invite_requests $$,
  $$ values ('first@example.com') $$,
  'one tidy row is stored'
);

insert into public.invite_requests (email, is_adult)
select 'bulk' || n || '@example.com', true from generate_series(1, 1000) n;
set local role anon;
select throws_ok($$ select public.request_invite('late@example.com', true) $$, '54000', null, 'the hourly limit holds');
reset role;

select * from finish();

rollback;
