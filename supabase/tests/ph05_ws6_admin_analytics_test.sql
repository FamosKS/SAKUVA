-- WS-6 (PH-05 Stage 4 — F5-03) pgTAP verification:
--   * Uniform cohort suppression for every n < 5 including n = 0 (G2-D3)
--   * Complementary suppression against parent-minus-visible subtraction (C-02)
--   * Dynamic top-N omission + coarse meta.has_suppressed_buckets (P5-D05 Hybrid)
--   * Zero quiz metrics and zero admin SELECT RLS on personal financial tables
--   * Atomic PostgreSQL rate limiting: 20 req / 60s per (admin_id, endpoint) (G1-D1, G1-D2)
--   * Dedicated immutable admin_analytics_access_logs with ONLY ALLOWED / RATE_LIMITED (G2-D1, G2-D2)

begin;

select plan(38);

-- 1-4. Schema, privilege, RLS, and immutability trigger verification.
select has_table('public', 'admin_analytics_rate_limits', 'admin_analytics_rate_limits table exists');
select has_table('public', 'admin_analytics_access_logs', 'admin_analytics_access_logs table exists');

select ok(
  not has_table_privilege('authenticated', 'public.admin_analytics_rate_limits', 'SELECT')
  and not has_table_privilege('authenticated', 'public.admin_analytics_rate_limits', 'INSERT')
  and not has_table_privilege('anon', 'public.admin_analytics_rate_limits', 'SELECT'),
  'admin_analytics_rate_limits has zero direct privileges for anon/authenticated'
);

select ok(
  has_table_privilege('authenticated', 'public.admin_analytics_access_logs', 'SELECT')
  and not has_table_privilege('authenticated', 'public.admin_analytics_access_logs', 'INSERT')
  and not has_table_privilege('authenticated', 'public.admin_analytics_access_logs', 'UPDATE')
  and not has_table_privilege('authenticated', 'public.admin_analytics_access_logs', 'DELETE')
  and not has_table_privilege('anon', 'public.admin_analytics_access_logs', 'SELECT'),
  'admin_analytics_access_logs is SELECT-only for authenticated and revoked for anon'
);

-- 5. Verify G2-D2: outcome CHECK strictly allows ONLY ALLOWED and RATE_LIMITED (no DENIED).
select ok(
  exists (
    select 1
    from pg_constraint c
    where c.conrelid = 'public.admin_analytics_access_logs'::regclass
      and pg_get_constraintdef(c.oid) ilike '%ALLOWED%'
      and pg_get_constraintdef(c.oid) ilike '%RATE_LIMITED%'
      and pg_get_constraintdef(c.oid) not ilike '%DENIED%'
  ),
  'admin_analytics_access_logs outcome CHECK permits only ALLOWED and RATE_LIMITED (no DENIED)'
);

-- 6. Verify ZERO admin SELECT RLS policies were added on personal financial tables.
select is(
  (
    select count(*)::integer
    from pg_policies
    where schemaname = 'public'
      and tablename in (
        'profiles', 'consent_records', 'financial_periods', 'categories',
        'income_transactions', 'expense_transactions', 'daily_expense_summaries',
        'daily_tracking_status', 'transaction_templates', 'budgets',
        'behavior_insights', 'forecast_runs', 'learning_progress'
      )
      and (qual ilike '%is_trusted_admin%' or with_check ilike '%is_trusted_admin%')
  ),
  0,
  'zero admin RLS policies exist on any personal financial or learner table'
);

-- 7. Verify private helper functions cannot be called by authenticated or anon.
select ok(
  not has_function_privilege('authenticated', 'public._admin_analytics_rate_limit_and_audit(text, text, uuid)', 'EXECUTE')
  and not has_function_privilege('anon', 'public.admin_get_dashboard_overview(text, uuid)', 'EXECUTE')
  and not has_function_privilege('anon', 'public.admin_get_dashboard_learning(text, uuid)', 'EXECUTE'),
  'internal analytics helper revoked from authenticated and public RPCs revoked from anon'
);

-- Seed synthetic accounts inside this rolled-back transaction:
--   2 admins, 1 spoofed user_metadata admin, and 6 learners (for n=0, 1, 4, 5, 6 checks).
insert into auth.users(id, email, raw_app_meta_data, raw_user_meta_data)
values
  ('88888888-0000-4000-8000-000000000001', 'ws6.admin1@example.invalid', '{"role":"admin"}'::jsonb, '{}'::jsonb),
  ('88888888-0000-4000-8000-000000000002', 'ws6.admin2@example.invalid', '{"role":"admin"}'::jsonb, '{}'::jsonb),
  ('88888888-0000-4000-8000-000000000003', 'ws6.spoof@example.invalid', '{"role":"user"}'::jsonb, '{"role":"admin"}'::jsonb),
  ('88888888-0000-4000-8000-000000000011', 'ws6.learner1@example.invalid', '{"role":"user"}'::jsonb, '{}'::jsonb),
  ('88888888-0000-4000-8000-000000000012', 'ws6.learner2@example.invalid', '{"role":"user"}'::jsonb, '{}'::jsonb),
  ('88888888-0000-4000-8000-000000000013', 'ws6.learner3@example.invalid', '{"role":"user"}'::jsonb, '{}'::jsonb),
  ('88888888-0000-4000-8000-000000000014', 'ws6.learner4@example.invalid', '{"role":"user"}'::jsonb, '{}'::jsonb),
  ('88888888-0000-4000-8000-000000000015', 'ws6.learner5@example.invalid', '{"role":"user"}'::jsonb, '{}'::jsonb),
  ('88888888-0000-4000-8000-000000000016', 'ws6.learner6@example.invalid', '{"role":"user"}'::jsonb, '{}'::jsonb)
on conflict (id) do nothing;

-- Clear personal tables inside this rolled-back test transaction so cohort counts are deterministic.
delete from public.learning_progress;
delete from public.forecast_runs;
delete from public.behavior_insights;
delete from public.daily_tracking_status;
delete from public.daily_expense_summaries;
delete from public.expense_transactions;
delete from public.income_transactions;
delete from public.budgets;
delete from public.financial_periods;
delete from public.profiles;

-- Insert published modules + lessons as trusted admin (satisfies admin audit trigger).
set local role authenticated;
set local request.jwt.claims = '{"sub":"88888888-0000-4000-8000-000000000001","app_metadata":{"role":"admin"}}';

insert into public.learning_modules(id, title, description, is_published)
values
  ('88888888-1111-4000-8000-000000000001', 'WS6 Modul Utama', 'Publik', true),
  ('88888888-1111-4000-8000-000000000002', 'WS6 Modul Kecil', 'Publik kecil', true)
on conflict (id) do nothing;

insert into public.lessons(id, module_id, title, content, sequence_number, action_target)
values
  ('88888888-2222-4000-8000-000000000001', '88888888-1111-4000-8000-000000000001', 'Panduan 1', 'Isi', 1, 'BUDGETS'),
  ('88888888-2222-4000-8000-000000000002', '88888888-1111-4000-8000-000000000002', 'Panduan 2', 'Isi', 1, 'TRACKING')
on conflict (id) do nothing;

-- 8-9. Non-admin / spoofed user_metadata admin is rejected with 42501 and cannot read access logs.
set local role authenticated;
set local request.jwt.claims = '{"sub":"88888888-0000-4000-8000-000000000003","app_metadata":{"role":"user"},"user_metadata":{"role":"admin"}}';

select throws_ok(
  $$select public.admin_get_dashboard_overview('LAST_30_DAYS')$$,
  '42501',
  'trusted admin role required',
  'spoofed user_metadata admin is rejected on admin_get_dashboard_overview'
);

select throws_ok(
  $$select public.admin_get_dashboard_learning('LAST_30_DAYS')$$,
  '42501',
  'trusted admin role required',
  'spoofed user_metadata admin is rejected on admin_get_dashboard_learning'
);

-- 10-12. Uniform n = 0 suppression (G2-D3) & invalid window validation as trusted admin 1.
set local request.jwt.claims = '{"sub":"88888888-0000-4000-8000-000000000001","app_metadata":{"role":"admin"}}';

select throws_ok(
  $$select public.admin_get_dashboard_overview('LAST_90_DAYS')$$,
  '22023',
  'invalid analytics time window',
  'invalid reporting window fails closed with 22023'
);

with res as (
  select public.admin_get_dashboard_overview('LAST_30_DAYS', '88888888-aaaa-4000-8000-000000000001'::uuid) as body
),
total_acc as (
  select elem
  from res, jsonb_array_elements(res.body -> 'data') as elem
  where elem ->> 'metric' = 'total_accounts'
)
select ok(
  (select (elem ->> 'suppressed')::boolean
      and (elem -> 'value') = 'null'::jsonb
      and (elem -> 'cohort_size') = 'null'::jsonb
      and (elem ->> 'suppression_reason') = 'COHORT_BELOW_THRESHOLD'
   from total_acc),
  'n = 0 cohort is uniformly suppressed as COHORT_BELOW_THRESHOLD with null value and null cohort_size (G2-D3)'
);

-- Verify access log recorded ALLOWED (200) for that call.
select is(
  (
    select count(*)::integer
    from public.admin_analytics_access_logs
    where correlation_id = '88888888-aaaa-4000-8000-000000000001'::uuid
      and endpoint = 'overview'
      and time_window = 'LAST_30_DAYS'
      and outcome = 'ALLOWED'
      and http_status = 200
  ),
  1,
  'ALLOWED (200) analytics read atomically recorded in admin_analytics_access_logs'
);

-- Seed 4 profiles (n = 4 < 5): still suppressed!
reset role;
insert into public.profiles(id, display_name, age_group)
values
  ('88888888-0000-4000-8000-000000000011', 'L1', '17-20'),
  ('88888888-0000-4000-8000-000000000012', 'L2', '17-20'),
  ('88888888-0000-4000-8000-000000000013', 'L3', '17-20'),
  ('88888888-0000-4000-8000-000000000014', 'L4', '17-20');

set local role authenticated;
set local request.jwt.claims = '{"sub":"88888888-0000-4000-8000-000000000001","app_metadata":{"role":"admin"}}';

-- 13. n = 4 remains suppressed and dynamic age_group bucket (<5) is omitted with has_suppressed_buckets = true.
with res as (
  select public.admin_get_dashboard_overview('LAST_30_DAYS') as body
),
total_acc as (
  select elem
  from res, jsonb_array_elements(res.body -> 'data') as elem
  where elem ->> 'metric' = 'total_accounts'
),
age_buckets as (
  select count(*)::integer as cnt
  from res, jsonb_array_elements(res.body -> 'data') as elem
  where elem ->> 'metric' like 'account_age_group:%'
)
select ok(
  (select (elem ->> 'suppressed')::boolean and (elem ->> 'suppression_reason') = 'COHORT_BELOW_THRESHOLD' from total_acc)
  and (select cnt = 0 from age_buckets)
  and (select (body -> 'meta' ->> 'has_suppressed_buckets')::boolean from res),
  'n = 4 remains suppressed and omits dynamic age_group bucket while flagging meta.has_suppressed_buckets = true'
);

-- Now add learners 5 and 6 (total = 6 >= 5):
--   * profiles: 5 in '17-20', 1 in '21-24' -> tests complementary omission on dynamic age_group!
--   * learning_progress: 5 completed + 1 read-only = 6 total -> tests COMPLEMENTARY_SUPPRESSION!
--   * module 1 has 5 learners (visible dynamic bucket), module 2 has 1 learner (omitted -> has_suppressed_buckets = true)!
--   * forecast_runs: 5 HIGH + 1 LOW (0 MEDIUM, 0 INSUFFICIENT) -> 3 suppressed (<5) so HIGH remains visible (no single-cell subtraction leak).
--   * daily_tracking_status: 5 COMPLETE + 1 INCOMPLETE -> 2-bucket partition (5 vs 1) triggers COMPLEMENTARY_SUPPRESSION on tracking_quality_confirmed!
reset role;
insert into public.profiles(id, display_name, age_group)
values
  ('88888888-0000-4000-8000-000000000015', 'L5', '17-20'),
  ('88888888-0000-4000-8000-000000000016', 'L6', '21-24');

-- Create 1 period per learner for tracking & forecasts.
insert into public.financial_periods(id, user_id, name, start_date, end_date, opening_balance)
values
  ('88888888-3333-4000-8000-000000000011', '88888888-0000-4000-8000-000000000011', 'P1', current_date - 10, current_date + 20, 500000),
  ('88888888-3333-4000-8000-000000000012', '88888888-0000-4000-8000-000000000012', 'P2', current_date - 10, current_date + 20, 500000),
  ('88888888-3333-4000-8000-000000000013', '88888888-0000-4000-8000-000000000013', 'P3', current_date - 10, current_date + 20, 500000),
  ('88888888-3333-4000-8000-000000000014', '88888888-0000-4000-8000-000000000014', 'P4', current_date - 10, current_date + 20, 500000),
  ('88888888-3333-4000-8000-000000000015', '88888888-0000-4000-8000-000000000015', 'P5', current_date - 10, current_date + 20, 500000),
  ('88888888-3333-4000-8000-000000000016', '88888888-0000-4000-8000-000000000016', 'P6', current_date - 10, current_date + 20, 500000);

insert into public.learning_progress(user_id, lesson_id, completion_status, completed_at)
values
  ('88888888-0000-4000-8000-000000000011', '88888888-2222-4000-8000-000000000001', 'completed', now()),
  ('88888888-0000-4000-8000-000000000012', '88888888-2222-4000-8000-000000000001', 'completed', now()),
  ('88888888-0000-4000-8000-000000000013', '88888888-2222-4000-8000-000000000001', 'completed', now()),
  ('88888888-0000-4000-8000-000000000014', '88888888-2222-4000-8000-000000000001', 'completed', now()),
  ('88888888-0000-4000-8000-000000000015', '88888888-2222-4000-8000-000000000001', 'completed', now()),
  ('88888888-0000-4000-8000-000000000016', '88888888-2222-4000-8000-000000000002', 'read', null);

insert into public.daily_expense_summaries(user_id, period_id, tracking_date, total_amount, note)
values
  ('88888888-0000-4000-8000-000000000014', '88888888-3333-4000-8000-000000000014', current_date, 25000, 'Ringkasan sintetis');

insert into public.daily_tracking_status(user_id, period_id, tracking_date, status, confirmed_at)
values
  ('88888888-0000-4000-8000-000000000011', '88888888-3333-4000-8000-000000000011', current_date, 'COMPLETE', now()),
  ('88888888-0000-4000-8000-000000000012', '88888888-3333-4000-8000-000000000012', current_date, 'COMPLETE', now()),
  ('88888888-0000-4000-8000-000000000013', '88888888-3333-4000-8000-000000000013', current_date, 'NO_SPENDING', now()),
  ('88888888-0000-4000-8000-000000000014', '88888888-3333-4000-8000-000000000014', current_date, 'DAILY_SUMMARY', now()),
  ('88888888-0000-4000-8000-000000000015', '88888888-3333-4000-8000-000000000015', current_date, 'COMPLETE', now()),
  ('88888888-0000-4000-8000-000000000016', '88888888-3333-4000-8000-000000000016', current_date, 'INCOMPLETE', null);

insert into public.forecast_runs(user_id, period_id, as_of_date, result, data_quality, algorithm_version)
values
  ('88888888-0000-4000-8000-000000000011', '88888888-3333-4000-8000-000000000011', current_date, '{}'::jsonb, 'HIGH', 'sma7-v1'),
  ('88888888-0000-4000-8000-000000000012', '88888888-3333-4000-8000-000000000012', current_date, '{}'::jsonb, 'HIGH', 'sma7-v1'),
  ('88888888-0000-4000-8000-000000000013', '88888888-3333-4000-8000-000000000013', current_date, '{}'::jsonb, 'HIGH', 'sma7-v1'),
  ('88888888-0000-4000-8000-000000000014', '88888888-3333-4000-8000-000000000014', current_date, '{}'::jsonb, 'HIGH', 'sma7-v1'),
  ('88888888-0000-4000-8000-000000000015', '88888888-3333-4000-8000-000000000015', current_date, '{}'::jsonb, 'HIGH', 'sma7-v1'),
  ('88888888-0000-4000-8000-000000000016', '88888888-3333-4000-8000-000000000016', current_date, '{}'::jsonb, 'LOW', 'sma7-v1');

set local role authenticated;
set local request.jwt.claims = '{"sub":"88888888-0000-4000-8000-000000000001","app_metadata":{"role":"admin"}}';

create temp table ws6_overview_snap on commit drop as
select public.admin_get_dashboard_overview('LAST_30_DAYS') as body;

-- 14. total_accounts = 6 is visible with suppressed = false.
select ok(
  exists (
    select 1
    from ws6_overview_snap s, jsonb_array_elements(s.body -> 'data') e
    where e ->> 'metric' = 'total_accounts'
      and (e ->> 'value')::integer = 6
      and (e ->> 'cohort_size')::integer = 6
      and (e ->> 'suppressed')::boolean = false
      and (e -> 'suppression_reason') = 'null'::jsonb
  ),
  'overview exposes total_accounts = 6 when cohort_size >= 5'
);

-- 15. feature_adoption_tracking = 5 is visible (exact boundary n = 5).
select ok(
  exists (
    select 1
    from ws6_overview_snap s, jsonb_array_elements(s.body -> 'data') e
    where e ->> 'metric' = 'feature_adoption_tracking'
      and (e ->> 'value')::integer = 5
      and (e ->> 'cohort_size')::integer = 5
      and (e ->> 'suppressed')::boolean = false
  ),
  'overview exposes feature_adoption_tracking = 5 at exact threshold boundary n = 5'
);

-- 16-18. Overview guidance partition (total=6, completed=5, read_only=1):
--   total is visible (6), read_only is COHORT_BELOW_THRESHOLD, completed is COMPLEMENTARY_SUPPRESSION!
select ok(
  exists (
    select 1
    from ws6_overview_snap s, jsonb_array_elements(s.body -> 'data') e
    where e ->> 'metric' = 'feature_adoption_guidance'
      and (e ->> 'value')::integer = 6
      and (e ->> 'suppressed')::boolean = false
  ),
  'overview exposes parent feature_adoption_guidance = 6'
);

select ok(
  exists (
    select 1
    from ws6_overview_snap s, jsonb_array_elements(s.body -> 'data') e
    where e ->> 'metric' = 'guidance_progress_read_only'
      and (e ->> 'suppressed')::boolean = true
      and (e -> 'value') = 'null'::jsonb
      and (e ->> 'suppression_reason') = 'COHORT_BELOW_THRESHOLD'
  ),
  'overview primary-suppresses guidance_progress_read_only (n = 1)'
);

select ok(
  exists (
    select 1
    from ws6_overview_snap s, jsonb_array_elements(s.body -> 'data') e
    where e ->> 'metric' = 'guidance_progress_completed'
      and (e ->> 'suppressed')::boolean = true
      and (e -> 'value') = 'null'::jsonb
      and (e -> 'cohort_size') = 'null'::jsonb
      and (e ->> 'suppression_reason') = 'COMPLEMENTARY_SUPPRESSION'
  ),
  'overview applies COMPLEMENTARY_SUPPRESSION to guidance_progress_completed (n = 5) to block 6 - 5 = 1 subtraction'
);

-- 19. Complementary dynamic omission safeguard on age_group (5 in 17-20, 1 in 21-24, 0 null):
--     both buckets omitted so 6 - 5 = 1 cannot reconstruct 21-24, and meta.has_suppressed_buckets = true!
select ok(
  (
    select count(*)::integer = 0
    from ws6_overview_snap s, jsonb_array_elements(s.body -> 'data') e
    where e ->> 'metric' like 'account_age_group:%'
  )
  and (select (body -> 'meta' ->> 'has_suppressed_buckets')::boolean from ws6_overview_snap),
  'overview omits complementary dynamic age_group bucket when total - visible would reconstruct omitted n = 1 bucket'
);

-- 20-26. Learning analytics RPC verification.
create temp table ws6_learning_snap on commit drop as
select public.admin_get_dashboard_learning('LAST_30_DAYS', '88888888-bbbb-4000-8000-000000000001'::uuid) as body;

-- 20. Zero quiz metrics anywhere in learning analytics.
select is(
  (
    select count(*)::integer
    from ws6_learning_snap s, jsonb_array_elements(s.body -> 'data') e
    where (e ->> 'metric') ilike '%quiz%'
  ),
  0,
  'learning analytics returns zero quiz metrics (M-06)'
);

-- 21. Learning guidance partition enforces COMPLEMENTARY_SUPPRESSION on completed (n=5) when read_only=1.
select ok(
  exists (
    select 1
    from ws6_learning_snap s, jsonb_array_elements(s.body -> 'data') e
    where e ->> 'metric' = 'guidance_learners_completed'
      and (e ->> 'suppressed')::boolean = true
      and (e ->> 'suppression_reason') = 'COMPLEMENTARY_SUPPRESSION'
  ),
  'learning analytics enforces COMPLEMENTARY_SUPPRESSION on guidance_learners_completed'
);

-- 22. Tracking quality partition (total=6, confirmed=5, unconfirmed_only=1) enforces COMPLEMENTARY_SUPPRESSION.
select ok(
  exists (
    select 1
    from ws6_learning_snap s, jsonb_array_elements(s.body -> 'data') e
    where e ->> 'metric' = 'tracking_quality_confirmed'
      and (e ->> 'suppressed')::boolean = true
      and (e ->> 'suppression_reason') = 'COMPLEMENTARY_SUPPRESSION'
  ),
  'learning analytics enforces COMPLEMENTARY_SUPPRESSION on tracking_quality_confirmed'
);

-- 23. Forecast quality partition (total=6, HIGH=5, MEDIUM=0, LOW=1, INSUFFICIENT=0 -> 3 primary-suppressed buckets):
--     HIGH remains visible because >= 2 buckets are suppressed (cannot isolate any single hidden cell).
select ok(
  exists (
    select 1
    from ws6_learning_snap s, jsonb_array_elements(s.body -> 'data') e
    where e ->> 'metric' = 'forecast_quality_high'
      and (e ->> 'value')::integer = 5
      and (e ->> 'suppressed')::boolean = false
  ),
  'learning analytics keeps forecast_quality_high = 5 visible when multiple sibling buckets are suppressed'
);

-- 24. Dynamic module top-N: module 1 (5 learners) visible, module 2 (1 learner) omitted + has_suppressed_buckets = true.
select ok(
  exists (
    select 1
    from ws6_learning_snap s, jsonb_array_elements(s.body -> 'data') e
    where e ->> 'metric' = 'guidance_module_learners:88888888-1111-4000-8000-000000000001'
      and (e ->> 'value')::integer = 5
      and (e ->> 'suppressed')::boolean = false
  )
  and not exists (
    select 1
    from ws6_learning_snap s, jsonb_array_elements(s.body -> 'data') e
    where e ->> 'metric' = 'guidance_module_learners:88888888-1111-4000-8000-000000000002'
  )
  and (select (body -> 'meta' ->> 'has_suppressed_buckets')::boolean from ws6_learning_snap),
  'learning analytics shows published module with n = 5 learners and omits n = 1 module with has_suppressed_buckets = true'
);

-- 25. No row ever leaks cohort_size in 1..4 across both endpoints.
select is(
  (
    select count(*)::integer
    from (
      select e from ws6_overview_snap s, jsonb_array_elements(s.body -> 'data') e
      union all
      select e from ws6_learning_snap s, jsonb_array_elements(s.body -> 'data') e
    ) all_metrics
    where (e -> 'cohort_size') <> 'null'::jsonb
      and (e ->> 'cohort_size')::integer < 5
  ),
  0,
  'zero returned metrics ever expose cohort_size < 5'
);

-- 26. Learning call wrote ALLOWED audit row.
select is(
  (
    select count(*)::integer
    from public.admin_analytics_access_logs
    where correlation_id = '88888888-bbbb-4000-8000-000000000001'::uuid
      and endpoint = 'learning'
      and outcome = 'ALLOWED'
      and http_status = 200
  ),
  1,
  'learning analytics ALLOWED read recorded in admin_analytics_access_logs'
);

-- 27-32. Rate limiting boundary verification (G1-D1, G1-D2):
--   Admin 1 already made 3 overview calls above; make 17 more -> 20th succeeds (remaining = 0),
--   21st returns allowed = false, data = [], remaining = 0, retry_after_seconds >= 1,
--   AND atomically writes RATE_LIMITED (429) audit row!
--   Meanwhile Admin 1 learning endpoint and Admin 2 overview endpoint remain unaffected!
do $$
declare
  i integer;
  v_resp jsonb;
begin
  for i in 1..16 loop
    v_resp := public.admin_get_dashboard_overview('ALL_TIME');
    if not (v_resp ->> 'allowed')::boolean then
      raise exception 'unexpected early rate limit at call %', i + 3;
    end if;
  end loop;
end $$;

create temp table ws6_rl_20 on commit drop as
select public.admin_get_dashboard_overview('ALL_TIME', '88888888-cccc-4000-8000-000000000020'::uuid) as body;

create temp table ws6_rl_21 on commit drop as
select public.admin_get_dashboard_overview('ALL_TIME', '88888888-cccc-4000-8000-000000000021'::uuid) as body;

-- 27. 20th request is allowed with remaining = 0.
select ok(
  (select (body ->> 'allowed')::boolean
      and (body -> 'rate_limit' ->> 'limit')::integer = 20
      and (body -> 'rate_limit' ->> 'remaining')::integer = 0
   from ws6_rl_20),
  '20th overview request within 60s window is ALLOWED with remaining = 0'
);

-- 28. 21st request is rate-limited (allowed = false, empty data, retry_after_seconds >= 1).
select ok(
  (select not (body ->> 'allowed')::boolean
      and (body -> 'rate_limit' ->> 'remaining')::integer = 0
      and (body -> 'rate_limit' ->> 'retry_after_seconds')::integer >= 1
      and jsonb_array_length(body -> 'data') = 0
   from ws6_rl_21),
  '21st overview request within 60s window is RATE_LIMITED with empty data and retry_after_seconds >= 1'
);

-- 29. 21st request atomically committed a RATE_LIMITED (429) audit row.
select is(
  (
    select count(*)::integer
    from public.admin_analytics_access_logs
    where correlation_id = '88888888-cccc-4000-8000-000000000021'::uuid
      and endpoint = 'overview'
      and outcome = 'RATE_LIMITED'
      and http_status = 429
  ),
  1,
  'RATE_LIMITED (429) request atomically persisted in admin_analytics_access_logs'
);

-- 30. Admin 1 learning endpoint has an independent bucket and is still ALLOWED.
select ok(
  (select (public.admin_get_dashboard_learning('ALL_TIME') ->> 'allowed')::boolean),
  'rate limit is scoped per endpoint so learning remains ALLOWED when overview is throttled'
);

-- 31. Admin 2 overview endpoint has an independent bucket and is still ALLOWED.
set local request.jwt.claims = '{"sub":"88888888-0000-4000-8000-000000000002","app_metadata":{"role":"admin"}}';
select ok(
  (select (public.admin_get_dashboard_overview('ALL_TIME') ->> 'allowed')::boolean),
  'rate limit is scoped per verified admin_id so Admin 2 remains ALLOWED when Admin 1 is throttled'
);

-- 32. Window rollover resets allowance for Admin 1 when prior bucket ages > 60s.
reset role;
update public.admin_analytics_rate_limits
set window_start = window_start - interval '2 minutes'
where admin_id = '88888888-0000-4000-8000-000000000001'
  and endpoint_key = 'overview';

set local role authenticated;
set local request.jwt.claims = '{"sub":"88888888-0000-4000-8000-000000000001","app_metadata":{"role":"admin"}}';
select ok(
  (select (public.admin_get_dashboard_overview('ALL_TIME') ->> 'allowed')::boolean),
  'rate limit resets cleanly in the next 60s window'
);

-- 33-36. Immutability & access isolation on admin_analytics_access_logs.
-- 33. Authenticated admin cannot directly INSERT into admin_analytics_access_logs.
select throws_ok(
  $$insert into public.admin_analytics_access_logs(admin_id, endpoint, time_window, outcome, http_status, correlation_id)
    values ('88888888-0000-4000-8000-000000000001', 'overview', 'ALL_TIME', 'ALLOWED', 200, gen_random_uuid())$$,
  '42501',
  null,
  'authenticated admin cannot directly INSERT into admin_analytics_access_logs'
);

-- 34. Non-admin sees 0 rows in admin_analytics_access_logs via RLS.
set local request.jwt.claims = '{"sub":"88888888-0000-4000-8000-000000000003","app_metadata":{"role":"user"},"user_metadata":{"role":"admin"}}';
select is(
  (select count(*)::integer from public.admin_analytics_access_logs),
  0,
  'non-admin / spoofed admin reads 0 rows from admin_analytics_access_logs'
);

-- 35-36. Even superuser/owner cannot UPDATE or DELETE admin_analytics_access_logs (trigger immutability).
reset role;
select throws_ok(
  $$update public.admin_analytics_access_logs
    set outcome = 'ALLOWED'
    where correlation_id = '88888888-cccc-4000-8000-000000000021'::uuid$$,
  'P0001',
  'admin_analytics_access_logs is immutable',
  'BEFORE UPDATE trigger blocks mutation of admin_analytics_access_logs'
);

select throws_ok(
  $$delete from public.admin_analytics_access_logs
    where correlation_id = '88888888-cccc-4000-8000-000000000021'::uuid$$,
  'P0001',
  'admin_analytics_access_logs is immutable',
  'BEFORE DELETE trigger blocks deletion of admin_analytics_access_logs'
);

-- 37-38. Direct DB check rejects invalid DENIED outcome even for owner.
select throws_ok(
  $$insert into public.admin_analytics_access_logs(admin_id, endpoint, time_window, outcome, http_status, correlation_id)
    values ('88888888-0000-4000-8000-000000000001', 'overview', 'ALL_TIME', 'DENIED', 403, gen_random_uuid())$$,
  '23514',
  null,
  'CHECK constraint rejects unused DENIED outcome in admin_analytics_access_logs (G2-D2)'
);

-- Verify admin still cannot SELECT any rows from personal financial tables directly.
set local role authenticated;
set local request.jwt.claims = '{"sub":"88888888-0000-4000-8000-000000000001","app_metadata":{"role":"admin"}}';
select is(
  (select count(*)::integer from public.profiles),
  0,
  'trusted admin direct SELECT on personal profiles table returns 0 rows'
);

select * from finish();
rollback;
