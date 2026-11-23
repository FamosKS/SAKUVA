begin;

create extension if not exists pgtap;

select plan(17);

set local role authenticated;
set local request.jwt.claims = '{"sub":"10000000-0000-4000-8000-000000000001"}';

select is(
  (select count(*)::integer
   from public.expense_transactions
   where user_id = '10000000-0000-4000-8000-000000000001'),
  1,
  'user A can read own expense'
);

select is(
  (select count(*)::integer
   from public.expense_transactions
   where user_id = '10000000-0000-4000-8000-000000000002'),
  0,
  'user A cannot read user B expense'
);

select is(
  (select count(*)::integer from public.quiz_questions_public),
  3,
  'authenticated user can read answer-redacted quiz view'
);

select throws_ok(
  $$select correct_option from public.quiz_questions limit 1$$,
  '42501',
  null,
  'authenticated user cannot read quiz answer from base table'
);

select is(
  (select (public.submit_quiz_lesson(
    'a0000000-0000-4000-8000-000000000001',
    '[{"question_id":"b0000000-0000-4000-8000-000000000001","selected_option":0},{"question_id":"b0000000-0000-4000-8000-000000000002","selected_option":0},{"question_id":"b0000000-0000-4000-8000-000000000003","selected_option":1}]'::jsonb
  )->'score')::integer),
  3,
  'authenticated user can submit a valid quiz'
);

select throws_ok(
  $$select public.submit_quiz_lesson(
    'a0000000-0000-4000-8000-000000000001',
    '[{"question_id":"b0000000-0000-4000-8000-000000000001"},{"question_id":"b0000000-0000-4000-8000-000000000002","selected_option":0},{"question_id":"b0000000-0000-4000-8000-000000000003","selected_option":1}]'::jsonb
  )$$,
  'P0001',
  'selected_option out of range',
  'quiz submission rejects a missing answer index'
);

select throws_ok(
  $$insert into public.daily_tracking_status(
    user_id, period_id, tracking_date, status, confirmed_at
  ) values (
    '10000000-0000-4000-8000-000000000002',
    '30000000-0000-4000-8000-000000000001',
    '2026-10-30',
    'DAILY_SUMMARY',
    now()
  )$$,
  'P0001',
  'daily_summary_requires_summary_record',
  'direct tracking write cannot create an orphan daily summary status'
);

select throws_ok(
  $$select public.create_daily_summary(
    '30000000-0000-4000-8000-000000000001',
    '2026-10-28',
    2500,
    'conflicting summary'
  )$$,
  'P0001',
  'daily_summary_and_detail_conflict',
  'summary creation is rejected while expense detail exists'
);

select throws_ok(
  $$insert into public.expense_transactions(
    user_id, period_id, category_id, amount, transaction_date, entry_mode
  ) values (
    '10000000-0000-4000-8000-000000000002',
    '30000000-0000-4000-8000-000000000001',
    '20000000-0000-4000-8000-000000000001',
    1000,
    '2026-10-29',
    'QUICK_ADD'
  )$$,
  null,
  null,
  'cross-user or invalid financial write is rejected'
);

select public.create_daily_summary(
  '30000000-0000-4000-8000-000000000001',
  '2026-11-03',
  2500,
  'synthetic summary'
);

select throws_ok(
  $$insert into public.expense_transactions(
    user_id, period_id, category_id, amount, transaction_date, entry_mode
  ) values (
    '10000000-0000-4000-8000-000000000001',
    '30000000-0000-4000-8000-000000000001',
    '20000000-0000-4000-8000-000000000001',
    1000,
    '2026-11-03',
    'QUICK_ADD'
  )$$,
  null,
  null,
  'detail write is rejected while daily summary exists'
);

set local role anon;
set local request.jwt.claims = '{}';

select is(
  has_function_privilege(
    'anon',
    'public.create_daily_summary(uuid, date, bigint, text)',
    'execute'
  ),
  false,
  'anonymous role cannot execute daily summary function'
);

select throws_ok(
  $$select public.tracking_advisory_lock(
    '10000000-0000-4000-8000-000000000001',
    '2026-11-04'
  )$$,
  '42501',
  null,
  'anonymous role cannot execute tracking lock helper'
);

set local role authenticated;
set local request.jwt.claims = '{"sub":"10000000-0000-4000-8000-000000000003","app_metadata":{"role":"admin"}}';

select is(
  (select count(*)::integer from public.expense_transactions),
  0,
  'trusted admin cannot read individual expenses'
);

select throws_ok(
  $$insert into public.admin_audit_logs(
    admin_id, action, resource_type, resource_id
  ) values (
    '10000000-0000-4000-8000-000000000003',
    'INSERT',
    'manual',
    '90000000-0000-4000-8000-000000000001'
  )$$,
  '42501',
  null,
  'trusted admin cannot directly insert audit logs'
);

select throws_ok(
  $$delete from public.admin_audit_logs$$,
  '42501',
  null,
  'trusted admin cannot directly delete audit logs'
);

select throws_ok(
  $$update public.admin_audit_logs set action = 'UPDATE'$$,
  '42501',
  null,
  'trusted admin cannot directly update audit logs'
);

insert into public.learning_modules(
  id, title, description, is_published
)
values (
  '90000000-0000-4000-8000-000000000099',
  'Atomic audit test',
  'Synthetic test content',
  false
);

select is(
  (select count(*)::integer
   from public.admin_audit_logs
   where resource_id = '90000000-0000-4000-8000-000000000099'),
  1,
  'authorized admin mutation creates an audit record atomically'
);

select * from finish();

rollback;
