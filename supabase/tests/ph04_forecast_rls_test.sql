begin;

create extension if not exists pgtap;

select plan(12);

-- ============================================================================
-- PH-04 Stage 1: Existing public.forecast_runs schema, FK, index & RLS checks
-- (Test-only pgTAP verification; zero new database migrations.)
-- ============================================================================

select ok(
  exists (
    select 1
    from pg_class c
    join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public'
      and c.relname = 'forecast_runs'
      and c.relrowsecurity = true
  ),
  'PH-04: row-level security is enabled on public.forecast_runs'
);

select ok(
  exists (
    select 1
    from pg_indexes
    where schemaname = 'public'
      and tablename = 'forecast_runs'
      and indexname = 'forecast_owner_period_date_idx'
  ),
  'PH-04: forecast_owner_period_date_idx exists on public.forecast_runs'
);

select ok(
  exists (
    select 1
    from pg_constraint
    where conrelid = 'public.forecast_runs'::regclass
      and conname = 'forecast_period_owner_fk'
  ),
  'PH-04: composite owner FK forecast_period_owner_fk exists on public.forecast_runs'
);

select ok(
  exists (
    select 1
    from pg_policies
    where schemaname = 'public'
      and tablename = 'forecast_runs'
      and policyname = 'forecast_owner_all'
  ),
  'PH-04: owner-scoped RLS policy forecast_owner_all exists on public.forecast_runs'
);

-- ============================================================================
-- Owner-scoped INSERT, SELECT, UPDATE, DELETE and cross-user isolation
-- Uses synthetic seed users/periods from supabase/seed.sql:
--   User 1: 10000000-0000-4000-8000-000000000001 / Period 30000000-0000-4000-8000-000000000001
--   User 2: 10000000-0000-4000-8000-000000000002 / Period 30000000-0000-4000-8000-000000000002
--   Admin : 10000000-0000-4000-8000-000000000003 (app_metadata.role = admin)
-- ============================================================================

set local role authenticated;
set local request.jwt.claims = '{"sub":"10000000-0000-4000-8000-000000000001","app_metadata":{"role":"user"}}';

select lives_ok(
  $$insert into public.forecast_runs(
      id, user_id, period_id, as_of_date, result, data_quality, algorithm_version
    )
    values (
      '81000000-0000-4000-8000-000000000001',
      '10000000-0000-4000-8000-000000000001',
      '30000000-0000-4000-8000-000000000001',
      '2026-11-12',
      '{"period_id":"30000000-0000-4000-8000-000000000001","as_of_date":"2026-11-12","algorithm_version":"SMA7_TREND_V1","data_quality":"MEDIUM"}'::jsonb,
      'MEDIUM',
      'SMA7_TREND_V1'
    )$$,
  'PH-04: authenticated owner can insert own forecast_runs row for own period'
);

select is(
  (
    select count(*)::int
    from public.forecast_runs
    where id = '81000000-0000-4000-8000-000000000001'
  ),
  1,
  'PH-04: authenticated owner can read own inserted forecast_runs row'
);

select throws_ok(
  $$insert into public.forecast_runs(
      id, user_id, period_id, as_of_date, result, data_quality, algorithm_version
    )
    values (
      '81000000-0000-4000-8000-000000000002',
      '10000000-0000-4000-8000-000000000002',
      '30000000-0000-4000-8000-000000000002',
      '2026-11-12',
      '{}'::jsonb,
      'INSUFFICIENT',
      'SMA7_TREND_V1'
    )$$,
  '42501',
  null,
  'PH-04: RLS rejects inserting a forecast_runs row under another user_id'
);

select throws_ok(
  $$insert into public.forecast_runs(
      id, user_id, period_id, as_of_date, result, data_quality, algorithm_version
    )
    values (
      '81000000-0000-4000-8000-000000000003',
      '10000000-0000-4000-8000-000000000001',
      '30000000-0000-4000-8000-000000000002',
      '2026-11-12',
      '{}'::jsonb,
      'INSUFFICIENT',
      'SMA7_TREND_V1'
    )$$,
  '23503',
  null,
  'PH-04: composite FK rejects inserting own user_id with another user period_id'
);

-- Switch to User 2: must not see, update, or delete User 1 forecast_runs
set local request.jwt.claims = '{"sub":"10000000-0000-4000-8000-000000000002","app_metadata":{"role":"user"}}';

select is(
  (
    select count(*)::int
    from public.forecast_runs
    where user_id = '10000000-0000-4000-8000-000000000001'
  ),
  0,
  'PH-04: User 2 cannot read User 1 forecast_runs rows'
);

with updated as (
  update public.forecast_runs
  set data_quality = 'LOW'
  where id = '81000000-0000-4000-8000-000000000001'
  returning id
)
select is(
  (select count(*)::int from updated),
  0,
  'PH-04: User 2 cannot update User 1 forecast_runs row'
);

with deleted as (
  delete from public.forecast_runs
  where id = '81000000-0000-4000-8000-000000000001'
  returning id
)
select is(
  (select count(*)::int from deleted),
  0,
  'PH-04: User 2 cannot delete User 1 forecast_runs row'
);

-- Switch to Admin: must not read personal User 1 forecast_runs rows under RLS
set local request.jwt.claims = '{"sub":"10000000-0000-4000-8000-000000000003","app_metadata":{"role":"admin"}}';

select is(
  (
    select count(*)::int
    from public.forecast_runs
    where user_id = '10000000-0000-4000-8000-000000000001'
  ),
  0,
  'PH-04: trusted admin cannot read User 1 personal forecast_runs rows under RLS'
);

select * from finish();

rollback;
