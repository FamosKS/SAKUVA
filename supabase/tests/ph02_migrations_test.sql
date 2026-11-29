begin;

create extension if not exists pgtap;

select plan(20);

-- ============================================================================
-- M-01: Financial period non-overlap exclusion constraint
-- ============================================================================

select ok(
  exists (
    select 1
    from pg_extension e
    join pg_namespace n on n.oid = e.extnamespace
    where e.extname = 'btree_gist'
      and n.nspname = 'extensions'
  ),
  'M-01: btree_gist is installed in the extensions schema'
);

select ok(
  exists (
    select 1
    from pg_constraint
    where conrelid = 'public.financial_periods'::regclass
      and conname = 'financial_periods_no_overlap'
      and contype = 'x'
  ),
  'M-01: financial_periods_no_overlap exclusion constraint exists'
);

set local role authenticated;
set local request.jwt.claims = '{"sub":"10000000-0000-4000-8000-000000000001"}';

-- Seed has User 1 period 2026-10-28..2026-11-30
select throws_ok(
  $$insert into public.financial_periods(user_id, name, start_date, end_date, opening_balance)
    values ('10000000-0000-4000-8000-000000000001', 'Overlap mid', '2026-11-15', '2026-12-15', 0)$$,
  '23P01',
  null,
  'M-01: overlapping financial period for same user is rejected with 23P01'
);

select throws_ok(
  $$insert into public.financial_periods(user_id, name, start_date, end_date, opening_balance)
    values ('10000000-0000-4000-8000-000000000001', 'Touch boundary', '2026-11-30', '2026-12-31', 0)$$,
  '23P01',
  null,
  'M-01: touching end_date = start_date period for same user is rejected with 23P01'
);

select lives_ok(
  $$insert into public.financial_periods(id, user_id, name, start_date, end_date, opening_balance)
    values ('30000000-0000-4000-8000-000000000011', '10000000-0000-4000-8000-000000000001', 'Adjacent Dec', '2026-12-01', '2026-12-31', 0)$$,
  'M-01: adjacent next-day financial period for same user is allowed'
);

select throws_ok(
  $$update public.financial_periods
    set start_date = '2026-11-29'
    where id = '30000000-0000-4000-8000-000000000011'$$,
  '23P01',
  null,
  'M-01: updating a period to overlap an existing period is rejected with 23P01'
);

set local request.jwt.claims = '{"sub":"10000000-0000-4000-8000-000000000002"}';

select lives_ok(
  $$insert into public.financial_periods(id, user_id, name, start_date, end_date, opening_balance)
    values ('30000000-0000-4000-8000-000000000022', '10000000-0000-4000-8000-000000000002', 'User B same dates', '2026-10-28', '2026-11-30', 100000)$$,
  'M-01: different user can create a period with identical dates'
);

-- ============================================================================
-- M-03: Daily Tracking hardening & state transitions (P11-D04 Option A)
-- ============================================================================

set local request.jwt.claims = '{"sub":"10000000-0000-4000-8000-000000000001"}';

-- 1. Partial expense under INCOMPLETE is allowed (seed has expense on 2026-10-28)
select lives_ok(
  $$select public.transition_daily_tracking_status(
    '30000000-0000-4000-8000-000000000001',
    '2026-10-28',
    'INCOMPLETE'::public.tracking_status
  )$$,
  'M-03: partial-expense date can transition to INCOMPLETE (P11-D04 Option A)'
);

-- 2. Partial expense under UNKNOWN is allowed
select lives_ok(
  $$select public.transition_daily_tracking_status(
    '30000000-0000-4000-8000-000000000001',
    '2026-10-28',
    'UNKNOWN'::public.tracking_status
  )$$,
  'M-03: partial-expense date can transition to UNKNOWN without deleting expenses'
);

-- 3. Partial-expense date still cannot transition to NO_SPENDING
select throws_ok(
  $$select public.transition_daily_tracking_status(
    '30000000-0000-4000-8000-000000000001',
    '2026-10-28',
    'NO_SPENDING'::public.tracking_status
  )$$,
  'P0001',
  'tracking_status_has_financial_detail',
  'M-03: date with existing expense cannot transition to NO_SPENDING'
);

-- 4. NO_SPENDING blocks direct expense insert
select lives_ok(
  $$select public.transition_daily_tracking_status(
    '30000000-0000-4000-8000-000000000001',
    '2026-11-05',
    'NO_SPENDING'::public.tracking_status
  )$$,
  'M-03: empty date can transition to NO_SPENDING'
);

select throws_ok(
  $$insert into public.expense_transactions(
    user_id, period_id, category_id, amount, transaction_date, entry_mode
  ) values (
    '10000000-0000-4000-8000-000000000001',
    '30000000-0000-4000-8000-000000000001',
    '20000000-0000-4000-8000-000000000001',
    15000,
    '2026-11-05',
    'QUICK_ADD'
  )$$,
  'P0001',
  'no_spending_and_detail_conflict',
  'M-03: direct expense insert onto NO_SPENDING date is rejected'
);

-- 5. UPDATE moving an expense onto a NO_SPENDING date is rejected (dual-date lock path)
select throws_ok(
  $$update public.expense_transactions
    set transaction_date = '2026-11-05'
    where id = '50000000-0000-4000-8000-000000000001'$$,
  'P0001',
  'no_spending_and_detail_conflict',
  'M-03: moving an expense onto a NO_SPENDING date is rejected'
);

-- 6. create_daily_summary succeeds from 0-expense NO_SPENDING -> DAILY_SUMMARY
select is(
  (select (public.create_daily_summary(
    '30000000-0000-4000-8000-000000000001',
    '2026-11-05',
    25000,
    'Switched from no spending'
  )).total_amount),
  25000::bigint,
  'M-03: create_daily_summary transitions 0-expense NO_SPENDING to DAILY_SUMMARY atomically'
);

-- 7. Moving an expense onto a DAILY_SUMMARY date is rejected
select throws_ok(
  $$update public.expense_transactions
    set transaction_date = '2026-11-05'
    where id = '50000000-0000-4000-8000-000000000001'$$,
  'P0001',
  'daily_summary_and_detail_conflict',
  'M-03: moving an expense onto a DAILY_SUMMARY date is rejected'
);

-- 8. Direct DELETE on daily_expense_summaries leaving orphan DAILY_SUMMARY fails on deferred check
select throws_ok(
  $$delete from public.daily_expense_summaries
    where user_id = '10000000-0000-4000-8000-000000000001'
      and tracking_date = '2026-11-05';
    set constraints all immediate$$,
  'P0001',
  'daily_summary_requires_summary_record',
  'M-03: direct summary delete leaving orphan DAILY_SUMMARY is rejected'
);

-- 9. Atomic transition DAILY_SUMMARY -> COMPLETE deletes summary and passes deferred constraint
select lives_ok(
  $$select public.transition_daily_tracking_status(
    '30000000-0000-4000-8000-000000000001',
    '2026-11-05',
    'COMPLETE'::public.tracking_status
  );
  set constraints all immediate$$,
  'M-03: transition_daily_tracking_status DAILY_SUMMARY -> COMPLETE succeeds atomically'
);

-- 10. create_daily_summary succeeds from 0-expense COMPLETE -> DAILY_SUMMARY
select is(
  (select (public.create_daily_summary(
    '30000000-0000-4000-8000-000000000001',
    '2026-11-05',
    30000,
    'Switched from 0-expense complete'
  )).total_amount),
  30000::bigint,
  'M-03: create_daily_summary transitions 0-expense COMPLETE to DAILY_SUMMARY atomically'
);

-- ============================================================================
-- M-04: Default system categories (P11-D07 Option A)
-- ============================================================================

select is(
  (select count(*)::integer
   from public.categories
   where user_id is null
     and id::text like '21000000-0000-4000-8000-%'
     and is_active),
  8,
  'M-04: all 8 active default system categories exist with user_id IS NULL'
);

update public.categories
set name = 'Tampered'
where id = '21000000-0000-4000-8000-000000000001';

select is(
  (select name
   from public.categories
   where id = '21000000-0000-4000-8000-000000000001'),
  'Makanan & Minuman',
  'M-04: authenticated user cannot mutate default system categories under RLS'
);

select * from finish();

rollback;
