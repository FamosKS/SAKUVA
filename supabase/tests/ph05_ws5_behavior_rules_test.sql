-- WS-5 (PH-05 Stage 3) pgTAP verification: P5-D06 behavior rule bounds,
-- cross-parameter invariants, activation policy, immutable fields, spoofing,
-- optimistic concurrency, and immutable audit triggers.

begin;

select plan(37);

-- Ensure synthetic test accounts exist inside this transaction only.
insert into auth.users(id, email, raw_app_meta_data, raw_user_meta_data)
values
  (
    '99999999-0000-4000-8000-000000000001',
    'ws5.pgtap.admin@example.invalid',
    '{"role": "admin"}'::jsonb,
    '{}'::jsonb
  ),
  (
    '99999999-0000-4000-8000-000000000002',
    'ws5.pgtap.spoof@example.invalid',
    '{"role": "user"}'::jsonb,
    '{"role": "admin"}'::jsonb
  )
on conflict (id) do nothing;

-- 1. Verify table CHECK constraint exists and prevents direct BUDGET_EXCEEDED deactivation.
select ok(
  exists (
    select 1
    from pg_constraint
    where conrelid = 'public.behavior_rules'::regclass
      and conname = 'behavior_rules_budget_exceeded_active_check'
  ),
  'behavior_rules has table-level CHECK constraint keeping BUDGET_EXCEEDED active'
);

-- Authenticate as trusted admin for RPC checks.
set local role authenticated;
set local request.jwt.claims = '{"sub":"99999999-0000-4000-8000-000000000001","app_metadata":{"role":"admin"}}';

-- Capture current versions (supports non-reset local DB state).
create temp table ws5_versions on commit drop as
select rule_key, version::integer as ver
from public.behavior_rules
where rule_key in ('BUDGET_EXCEEDED', 'HIGH_SPENDING_PACE', 'CATEGORY_SPENDING_SPIKE');

-- 2. Direct UPDATE deactivation on BUDGET_EXCEEDED fails table CHECK constraint (23514).
select throws_ok(
  $$update public.behavior_rules set is_active = false where rule_key = 'BUDGET_EXCEEDED'$$,
  '23514',
  null,
  'direct SQL update cannot deactivate BUDGET_EXCEEDED'
);

-- 3. BUDGET_EXCEEDED activation policy via RPC (is_active = false rejected 22023).
select throws_ok(
  format(
    $$select public.admin_update_behavior_rule('BUDGET_EXCEEDED', %s, null, false)$$,
    (select ver from ws5_versions where rule_key = 'BUDGET_EXCEEDED')
  ),
  '22023',
  'BUDGET_EXCEEDED cannot be deactivated',
  'RPC rejects BUDGET_EXCEEDED deactivation'
);

-- 4-5. BUDGET_EXCEEDED out-of-range below 1.00 and above 1.25 rejected.
select throws_ok(
  format(
    $$select public.admin_update_behavior_rule('BUDGET_EXCEEDED', %s, '{"threshold": 0.99}'::jsonb, true)$$,
    (select ver from ws5_versions where rule_key = 'BUDGET_EXCEEDED')
  ),
  '22023',
  'threshold must be between 1.00 and 1.25',
  'BUDGET_EXCEEDED rejects threshold 0.99 (< 1.00)'
);

select throws_ok(
  format(
    $$select public.admin_update_behavior_rule('BUDGET_EXCEEDED', %s, '{"threshold": 1.26}'::jsonb, true)$$,
    (select ver from ws5_versions where rule_key = 'BUDGET_EXCEEDED')
  ),
  '22023',
  'threshold must be between 1.00 and 1.25',
  'BUDGET_EXCEEDED rejects threshold 1.26 (> 1.25)'
);

-- 6. BUDGET_EXCEEDED severity mutation rejected.
select throws_ok(
  format(
    $$select public.admin_update_behavior_rule('BUDGET_EXCEEDED', %s, '{"threshold": 1.05, "severity": "WARNING"}'::jsonb, true)$$,
    (select ver from ws5_versions where rule_key = 'BUDGET_EXCEEDED')
  ),
  '22023',
  'severity cannot be modified',
  'BUDGET_EXCEEDED rejects severity modification'
);

-- 7. BUDGET_EXCEEDED boolean spoofing rejected.
select throws_ok(
  format(
    $$select public.admin_update_behavior_rule('BUDGET_EXCEEDED', %s, '{"threshold": true}'::jsonb, true)$$,
    (select ver from ws5_versions where rule_key = 'BUDGET_EXCEEDED')
  ),
  '22023',
  'threshold must be a finite number > 0',
  'BUDGET_EXCEEDED rejects boolean masquerading as number'
);

-- 8. BUDGET_EXCEEDED unknown key rejected.
select throws_ok(
  format(
    $$select public.admin_update_behavior_rule('BUDGET_EXCEEDED', %s, '{"threshold": 1.10, "extra_key": 1}'::jsonb, true)$$,
    (select ver from ws5_versions where rule_key = 'BUDGET_EXCEEDED')
  ),
  '22023',
  'unknown behavior rule parameter key: extra_key',
  'BUDGET_EXCEEDED rejects unknown JSON key'
);

-- 9-10. BUDGET_EXCEEDED upper boundary 1.25 succeeds, bumps version +1, writes audit, and preserves severity CRITICAL.
select is(
  (select (public.admin_update_behavior_rule(
    'BUDGET_EXCEEDED',
    (select ver from ws5_versions where rule_key = 'BUDGET_EXCEEDED'),
    '{"threshold": 1.25}'::jsonb,
    true
  )).version::integer),
  (select ver + 1 from ws5_versions where rule_key = 'BUDGET_EXCEEDED'),
  'BUDGET_EXCEEDED accepts upper bound 1.25 and increments version by 1'
);

select is(
  (select parameters ->> 'severity' from public.behavior_rules where rule_key = 'BUDGET_EXCEEDED'),
  'CRITICAL',
  'BUDGET_EXCEEDED preserves immutable severity CRITICAL when omitted in partial update'
);

-- 11. Stale expected_version fails with P0001 conflict (mapped to HTTP 409 without PostgREST retry).
select throws_ok(
  format(
    $$select public.admin_update_behavior_rule('BUDGET_EXCEEDED', %s, '{"threshold": 1.10}'::jsonb, true)$$,
    (select ver from ws5_versions where rule_key = 'BUDGET_EXCEEDED')
  ),
  'P0001',
  'behavior_rule_version_conflict',
  'stale expected_version fails with P0001 conflict'
);

-- 12. BUDGET_EXCEEDED lower boundary 1.00 succeeds at ver + 1 -> ver + 2.
select is(
  (select (public.admin_update_behavior_rule(
    'BUDGET_EXCEEDED',
    (select ver + 1 from ws5_versions where rule_key = 'BUDGET_EXCEEDED'),
    '{"threshold": 1.00, "severity": "CRITICAL"}'::jsonb,
    true
  )).version::integer),
  (select ver + 2 from ws5_versions where rule_key = 'BUDGET_EXCEEDED'),
  'BUDGET_EXCEEDED accepts lower bound 1.00 and increments version again'
);

-- 13. Audit log recorded both updates for trusted admin.
select is(
  (select count(*)::integer
   from public.admin_audit_logs
   where admin_id = '99999999-0000-4000-8000-000000000001'
     and resource_type = 'behavior_rules'
     and action = 'UPDATE'),
  2,
  'immutable admin_audit_logs captured both BUDGET_EXCEEDED updates'
);

-- 14-18. HIGH_SPENDING_PACE bounds and cross-parameter invariant.
select throws_ok(
  format(
    $$select public.admin_update_behavior_rule('HIGH_SPENDING_PACE', %s, '{"threshold_gap": 0.09, "minimum_elapsed_ratio": 0.20}'::jsonb, true)$$,
    (select ver from ws5_versions where rule_key = 'HIGH_SPENDING_PACE')
  ),
  '22023',
  'threshold_gap must be between 0.10 and 0.45',
  'HIGH_SPENDING_PACE rejects threshold_gap 0.09 (< 0.10)'
);

select throws_ok(
  format(
    $$select public.admin_update_behavior_rule('HIGH_SPENDING_PACE', %s, '{"threshold_gap": 0.46, "minimum_elapsed_ratio": 0.20}'::jsonb, true)$$,
    (select ver from ws5_versions where rule_key = 'HIGH_SPENDING_PACE')
  ),
  '22023',
  'threshold_gap must be between 0.10 and 0.45',
  'HIGH_SPENDING_PACE rejects threshold_gap 0.46 (> 0.45)'
);

select throws_ok(
  format(
    $$select public.admin_update_behavior_rule('HIGH_SPENDING_PACE', %s, '{"threshold_gap": 0.20, "minimum_elapsed_ratio": 0.14}'::jsonb, true)$$,
    (select ver from ws5_versions where rule_key = 'HIGH_SPENDING_PACE')
  ),
  '22023',
  'minimum_elapsed_ratio must be between 0.15 and 0.45',
  'HIGH_SPENDING_PACE rejects minimum_elapsed_ratio 0.14 (< 0.15 Day-1 noise floor)'
);

select throws_ok(
  format(
    $$select public.admin_update_behavior_rule('HIGH_SPENDING_PACE', %s, '{"threshold_gap": 0.20, "minimum_elapsed_ratio": 0.46}'::jsonb, true)$$,
    (select ver from ws5_versions where rule_key = 'HIGH_SPENDING_PACE')
  ),
  '22023',
  'minimum_elapsed_ratio must be between 0.15 and 0.45',
  'HIGH_SPENDING_PACE rejects minimum_elapsed_ratio 0.46 (> 0.45)'
);

select throws_ok(
  format(
    $$select public.admin_update_behavior_rule('HIGH_SPENDING_PACE', %s, '{"threshold_gap": 0.46, "minimum_elapsed_ratio": 0.45}'::jsonb, true)$$,
    (select ver from ws5_versions where rule_key = 'HIGH_SPENDING_PACE')
  ),
  '22023',
  'threshold_gap + minimum_elapsed_ratio must be <= 0.90',
  'HIGH_SPENDING_PACE rejects cross-parameter sum > 0.90'
);

-- 19. HIGH_SPENDING_PACE severity immutable.
select throws_ok(
  format(
    $$select public.admin_update_behavior_rule('HIGH_SPENDING_PACE', %s, '{"threshold_gap": 0.20, "severity": "CRITICAL"}'::jsonb, true)$$,
    (select ver from ws5_versions where rule_key = 'HIGH_SPENDING_PACE')
  ),
  '22023',
  'severity cannot be modified',
  'HIGH_SPENDING_PACE rejects severity modification'
);

-- 20-21. HIGH_SPENDING_PACE valid corner (0.45, 0.45) + deactivation toggle succeeds; min corner (0.10, 0.15) + re-enable succeeds.
select is(
  (select (public.admin_update_behavior_rule(
    'HIGH_SPENDING_PACE',
    (select ver from ws5_versions where rule_key = 'HIGH_SPENDING_PACE'),
    '{"threshold_gap": 0.45, "minimum_elapsed_ratio": 0.45}'::jsonb,
    false
  )).is_active),
  false,
  'HIGH_SPENDING_PACE accepts max corner (0.45, 0.45) sum=0.90 and allows deactivation'
);

select is(
  (select (public.admin_update_behavior_rule(
    'HIGH_SPENDING_PACE',
    (select ver + 1 from ws5_versions where rule_key = 'HIGH_SPENDING_PACE'),
    '{"threshold_gap": 0.10, "minimum_elapsed_ratio": 0.15}'::jsonb,
    true
  )).is_active),
  true,
  'HIGH_SPENDING_PACE accepts min corner (0.10, 0.15) and allows re-activation'
);

-- 22-30. CATEGORY_SPENDING_SPIKE bounds, integer Rupiah, locked invariants, and severity.
select throws_ok(
  format(
    $$select public.admin_update_behavior_rule('CATEGORY_SPENDING_SPIKE', %s, '{"increase_threshold": 0.14}'::jsonb, true)$$,
    (select ver from ws5_versions where rule_key = 'CATEGORY_SPENDING_SPIKE')
  ),
  '22023',
  'increase_threshold must be between 0.15 and 1.50',
  'CATEGORY_SPENDING_SPIKE rejects increase_threshold 0.14 (< 0.15)'
);

select throws_ok(
  format(
    $$select public.admin_update_behavior_rule('CATEGORY_SPENDING_SPIKE', %s, '{"increase_threshold": 1.51}'::jsonb, true)$$,
    (select ver from ws5_versions where rule_key = 'CATEGORY_SPENDING_SPIKE')
  ),
  '22023',
  'increase_threshold must be between 0.15 and 1.50',
  'CATEGORY_SPENDING_SPIKE rejects increase_threshold 1.51 (> 1.50)'
);

select throws_ok(
  format(
    $$select public.admin_update_behavior_rule('CATEGORY_SPENDING_SPIKE', %s, '{"min_previous_daily_average": 4999}'::jsonb, true)$$,
    (select ver from ws5_versions where rule_key = 'CATEGORY_SPENDING_SPIKE')
  ),
  '22023',
  'min_previous_daily_average must be an integer between 5000 and 100000',
  'CATEGORY_SPENDING_SPIKE rejects min_previous_daily_average 4999 (< 5000)'
);

select throws_ok(
  format(
    $$select public.admin_update_behavior_rule('CATEGORY_SPENDING_SPIKE', %s, '{"min_previous_daily_average": 100001}'::jsonb, true)$$,
    (select ver from ws5_versions where rule_key = 'CATEGORY_SPENDING_SPIKE')
  ),
  '22023',
  'min_previous_daily_average must be an integer between 5000 and 100000',
  'CATEGORY_SPENDING_SPIKE rejects min_previous_daily_average 100001 (> 100000)'
);

select throws_ok(
  format(
    $$select public.admin_update_behavior_rule('CATEGORY_SPENDING_SPIKE', %s, '{"min_previous_daily_average": 10000.5}'::jsonb, true)$$,
    (select ver from ws5_versions where rule_key = 'CATEGORY_SPENDING_SPIKE')
  ),
  '22023',
  'min_previous_daily_average must be an integer between 5000 and 100000',
  'CATEGORY_SPENDING_SPIKE rejects fractional Rupiah 10000.5'
);

select throws_ok(
  format(
    $$select public.admin_update_behavior_rule('CATEGORY_SPENDING_SPIKE', %s, '{"min_current_spending_days": 1}'::jsonb, true)$$,
    (select ver from ws5_versions where rule_key = 'CATEGORY_SPENDING_SPIKE')
  ),
  '22023',
  'locked structural floor min_current_spending_days must be an integer >= 2',
  'CATEGORY_SPENDING_SPIKE rejects min_current_spending_days 1 (< 2)'
);

select throws_ok(
  format(
    $$select public.admin_update_behavior_rule('CATEGORY_SPENDING_SPIKE', %s, '{"min_current_spending_days": 6}'::jsonb, true)$$,
    (select ver from ws5_versions where rule_key = 'CATEGORY_SPENDING_SPIKE')
  ),
  '22023',
  'min_current_spending_days must be an integer between 2 and 5',
  'CATEGORY_SPENDING_SPIKE rejects min_current_spending_days 6 (> 5)'
);

select throws_ok(
  format(
    $$select public.admin_update_behavior_rule('CATEGORY_SPENDING_SPIKE', %s, '{"window_days": 14}'::jsonb, true)$$,
    (select ver from ws5_versions where rule_key = 'CATEGORY_SPENDING_SPIKE')
  ),
  '22023',
  'locked structural parameter window_days must remain 7',
  'CATEGORY_SPENDING_SPIKE rejects window_days mutation'
);

select throws_ok(
  format(
    $$select public.admin_update_behavior_rule('CATEGORY_SPENDING_SPIKE', %s, '{"min_confirmed_days": 4}'::jsonb, true)$$,
    (select ver from ws5_versions where rule_key = 'CATEGORY_SPENDING_SPIKE')
  ),
  '22023',
  'locked structural parameter min_confirmed_days must remain 5',
  'CATEGORY_SPENDING_SPIKE rejects min_confirmed_days mutation'
);

-- 31. CATEGORY_SPENDING_SPIKE severity immutable.
select throws_ok(
  format(
    $$select public.admin_update_behavior_rule('CATEGORY_SPENDING_SPIKE', %s, '{"severity": "CRITICAL"}'::jsonb, true)$$,
    (select ver from ws5_versions where rule_key = 'CATEGORY_SPENDING_SPIKE')
  ),
  '22023',
  'severity cannot be modified',
  'CATEGORY_SPENDING_SPIKE rejects severity modification'
);

-- 32-33. CATEGORY_SPENDING_SPIKE valid lower and upper boundaries + activation toggle.
select is(
  (select (public.admin_update_behavior_rule(
    'CATEGORY_SPENDING_SPIKE',
    (select ver from ws5_versions where rule_key = 'CATEGORY_SPENDING_SPIKE'),
    '{"increase_threshold": 0.15, "min_previous_daily_average": 5000, "min_current_spending_days": 2}'::jsonb,
    false
  )).is_active),
  false,
  'CATEGORY_SPENDING_SPIKE accepts lower boundaries (0.15, 5000, 2) and allows deactivation'
);

select is(
  (select (public.admin_update_behavior_rule(
    'CATEGORY_SPENDING_SPIKE',
    (select ver + 1 from ws5_versions where rule_key = 'CATEGORY_SPENDING_SPIKE'),
    '{"increase_threshold": 1.50, "min_previous_daily_average": 100000, "min_current_spending_days": 5}'::jsonb,
    true
  )).is_active),
  true,
  'CATEGORY_SPENDING_SPIKE accepts upper boundaries (1.50, 100000, 5) and allows re-activation'
);

-- 34. Confirm window_days=7 and min_confirmed_days=5 remained locked in stored parameters.
select is(
  (select (parameters ->> 'window_days') || ':' || (parameters ->> 'min_confirmed_days')
   from public.behavior_rules
   where rule_key = 'CATEGORY_SPENDING_SPIKE'),
  '7:5',
  'CATEGORY_SPENDING_SPIKE preserved locked window_days=7 and min_confirmed_days=5'
);

-- 35. Idempotent no-op does not increment version.
select is(
  (select (public.admin_update_behavior_rule(
    'CATEGORY_SPENDING_SPIKE',
    (select ver + 2 from ws5_versions where rule_key = 'CATEGORY_SPENDING_SPIKE'),
    '{"increase_threshold": 1.50, "min_previous_daily_average": 100000, "min_current_spending_days": 5}'::jsonb,
    true
  )).version::integer),
  (select ver + 2 from ws5_versions where rule_key = 'CATEGORY_SPENDING_SPIKE'),
  'idempotent no-op update preserves version without spurious bump'
);

-- 36-37. Spoofed user_metadata admin rejected by RPC with 42501 and cannot alter audit logs.
set local request.jwt.claims = '{"sub":"99999999-0000-4000-8000-000000000002","app_metadata":{"role":"user"},"user_metadata":{"role":"admin"}}';

select throws_ok(
  $$select public.admin_update_behavior_rule('HIGH_SPENDING_PACE', 1, null, false)$$,
  '42501',
  'trusted admin role required',
  'spoofed user_metadata admin is rejected by admin_update_behavior_rule'
);

select throws_ok(
  $$delete from public.admin_audit_logs where admin_id = '99999999-0000-4000-8000-000000000001'$$,
  '42501',
  null,
  'non-admin cannot delete immutable admin_audit_logs'
);

select * from finish();

rollback;
