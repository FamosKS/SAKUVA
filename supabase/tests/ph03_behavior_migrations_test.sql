begin;

create extension if not exists pgtap;

select plan(17);

-- ============================================================================
-- M-05: Seeded behavior rules, trigger integrity, and idempotency
-- ============================================================================

select is(
  (
    select count(*)::int
    from public.behavior_rules
    where rule_key in ('BUDGET_EXCEEDED', 'HIGH_SPENDING_PACE', 'CATEGORY_SPENDING_SPIKE')
      and is_active = true
      and version = '1'
  ),
  3,
  'M-05: all 3 default MVP behavior rules are seeded as active version 1'
);

select ok(
  exists (
    select 1
    from pg_trigger
    where tgrelid = 'public.behavior_rules'::regclass
      and tgname = 'behavior_rules_admin_audit'
      and tgenabled = 'O'
  ),
  'M-05: behavior_rules_admin_audit trigger remains enabled after migration seed'
);

select ok(
  exists (
    select 1
    from pg_indexes
    where schemaname = 'public'
      and tablename = 'behavior_insights'
      and indexname = 'behavior_insights_owner_active_fingerprint_uidx'
  ),
  'M-05: partial unique active fingerprint index exists on behavior_insights'
);

-- Admin customizes HIGH_SPENDING_PACE; idempotent re-seed must preserve customization.
set local role authenticated;
set local request.jwt.claims = '{"sub":"10000000-0000-4000-8000-000000000003","app_metadata":{"role":"admin"}}';

select lives_ok(
  $$update public.behavior_rules
    set parameters = '{"threshold_gap": 0.25, "minimum_elapsed_ratio": 0.20, "severity": "WARNING"}'::jsonb,
        version = '2'
    where rule_key = 'HIGH_SPENDING_PACE'$$,
  'M-05: trusted admin can customize behavior rule parameters with audit trigger active'
);

reset role;
reset request.jwt.claims;

alter table public.behavior_rules disable trigger behavior_rules_admin_audit;
insert into public.behavior_rules(id, rule_key, parameters, version, is_active)
values (
  'c1000000-0000-4000-8000-000000000002',
  'HIGH_SPENDING_PACE',
  '{"threshold_gap": 0.20, "minimum_elapsed_ratio": 0.20, "severity": "WARNING"}'::jsonb,
  '1',
  true
)
on conflict (rule_key) do nothing;
alter table public.behavior_rules enable trigger behavior_rules_admin_audit;

select is(
  (
    select parameters->>'threshold_gap'
    from public.behavior_rules
    where rule_key = 'HIGH_SPENDING_PACE'
  ),
  '0.25',
  'M-05: idempotent re-seed preserves existing admin-customized rule parameters'
);

-- ============================================================================
-- M-05: RLS boundaries for authenticated users and trusted admin
-- ============================================================================

set local role authenticated;
set local request.jwt.claims = '{"sub":"10000000-0000-4000-8000-000000000001"}';

select is(
  (select count(*)::int from public.behavior_rules where is_active = true),
  3,
  'M-05: authenticated user can read all 3 active behavior rules'
);

select throws_ok(
  $$insert into public.behavior_rules(rule_key, parameters, version, is_active)
    values ('UNAUTHORIZED_RULE', '{}'::jsonb, '1', true)$$,
  '42501',
  null,
  'M-05: normal authenticated user cannot insert into behavior_rules'
);

with updated as (
  update public.behavior_rules
  set is_active = false
  where rule_key = 'BUDGET_EXCEEDED'
  returning id
)
select is(
  (select count(*)::int from updated),
  0,
  'M-05: normal authenticated user cannot update behavior_rules (0 rows affected)'
);

-- ============================================================================
-- M-05: Atomic sync_period_behavior_insights lifecycle & deduplication
-- ============================================================================

select is(
  (
    select count(*)::int
    from public.sync_period_behavior_insights(
      '30000000-0000-4000-8000-000000000001',
      jsonb_build_array(
        jsonb_build_object(
          'rule_id', 'c1000000-0000-4000-8000-000000000002',
          'severity', 'WARNING',
          'fingerprint', '10000000-0000-4000-8000-000000000001:30000000-0000-4000-8000-000000000001:HIGH_SPENDING_PACE:TOTAL',
          'metric_snapshot', jsonb_build_object(
            'rule_key', 'HIGH_SPENDING_PACE',
            'rule_version', 2,
            'pace_gap', 0.25,
            'recommendation', 'Evaluasi laju pengeluaranmu.'
          )
        )
      )
    )
  ),
  1,
  'M-05: sync_period_behavior_insights inserts initial ACTIVE insight'
);

-- Direct duplicate ACTIVE insert with same (user_id, fingerprint) is rejected with 23505.
select throws_ok(
  $$insert into public.behavior_insights(
      user_id, rule_id, period_id, severity, status, metric_snapshot, fingerprint
    )
    values (
      '10000000-0000-4000-8000-000000000001',
      'c1000000-0000-4000-8000-000000000002',
      '30000000-0000-4000-8000-000000000001',
      'WARNING',
      'ACTIVE',
      '{"rule_key":"HIGH_SPENDING_PACE"}'::jsonb,
      '10000000-0000-4000-8000-000000000001:30000000-0000-4000-8000-000000000001:HIGH_SPENDING_PACE:TOTAL'
    )$$,
  '23505',
  null,
  'M-05: partial unique index blocks duplicate ACTIVE insight for same user and fingerprint'
);

-- Re-syncing updates existing ACTIVE row in place without creating duplicates.
select is(
  (
    select (metric_snapshot->>'pace_gap')
    from public.sync_period_behavior_insights(
      '30000000-0000-4000-8000-000000000001',
      jsonb_build_array(
        jsonb_build_object(
          'rule_id', 'c1000000-0000-4000-8000-000000000002',
          'severity', 'WARNING',
          'fingerprint', '10000000-0000-4000-8000-000000000001:30000000-0000-4000-8000-000000000001:HIGH_SPENDING_PACE:TOTAL',
          'metric_snapshot', jsonb_build_object(
            'rule_key', 'HIGH_SPENDING_PACE',
            'rule_version', 2,
            'pace_gap', 0.31,
            'recommendation', 'Evaluasi laju pengeluaranmu.'
          )
        )
      )
    )
  ),
  '0.31',
  'M-05: re-sync updates ACTIVE insight snapshot in place'
);

-- Clearing condition auto-transitions ACTIVE -> RESOLVED and returns 0 ACTIVE rows.
select is(
  (
    select count(*)::int
    from public.sync_period_behavior_insights(
      '30000000-0000-4000-8000-000000000001',
      '[]'::jsonb
    )
  ),
  0,
  'M-05: clearing condition auto-resolves ACTIVE insight and returns 0 ACTIVE rows'
);

-- Recurrence transitions RESOLVED -> ACTIVE cleanly.
select is(
  (
    select status
    from public.sync_period_behavior_insights(
      '30000000-0000-4000-8000-000000000001',
      jsonb_build_array(
        jsonb_build_object(
          'rule_id', 'c1000000-0000-4000-8000-000000000002',
          'severity', 'WARNING',
          'fingerprint', '10000000-0000-4000-8000-000000000001:30000000-0000-4000-8000-000000000001:HIGH_SPENDING_PACE:TOTAL',
          'metric_snapshot', jsonb_build_object('rule_key', 'HIGH_SPENDING_PACE', 'pace_gap', 0.35)
        )
      )
    )
  ),
  'ACTIVE',
  'M-05: recurring condition transitions RESOLVED insight back to ACTIVE'
);

-- Dismissing insight preserves DISMISSED on subsequent sync.
update public.behavior_insights
set status = 'DISMISSED'
where user_id = '10000000-0000-4000-8000-000000000001'
  and period_id = '30000000-0000-4000-8000-000000000001';

select is(
  (
    select count(*)::int
    from public.sync_period_behavior_insights(
      '30000000-0000-4000-8000-000000000001',
      jsonb_build_array(
        jsonb_build_object(
          'rule_id', 'c1000000-0000-4000-8000-000000000002',
          'severity', 'WARNING',
          'fingerprint', '10000000-0000-4000-8000-000000000001:30000000-0000-4000-8000-000000000001:HIGH_SPENDING_PACE:TOTAL',
          'metric_snapshot', jsonb_build_object('rule_key', 'HIGH_SPENDING_PACE', 'pace_gap', 0.40)
        )
      )
    )
  ),
  0,
  'M-05: DISMISSED insight is preserved on re-sync (not reactivated or duplicated)'
);

-- ============================================================================
-- M-05: Cross-user isolation & Admin denial on personal insights
-- ============================================================================

set local request.jwt.claims = '{"sub":"10000000-0000-4000-8000-000000000002"}';

select is(
  (select count(*)::int from public.behavior_insights),
  0,
  'M-05: User B cannot read User A personal insights (RLS isolation)'
);

select throws_ok(
  $$select * from public.sync_period_behavior_insights(
      '30000000-0000-4000-8000-000000000001',
      '[]'::jsonb
    )$$,
  'P0001',
  'period ownership mismatch',
  'M-05: User B cannot sync insights for User A period'
);

set local request.jwt.claims = '{"sub":"10000000-0000-4000-8000-000000000003","app_metadata":{"role":"admin"}}';

select is(
  (select count(*)::int from public.behavior_insights),
  0,
  'M-05: trusted admin cannot read personal user behavior_insights'
);

select * from finish();

rollback;
