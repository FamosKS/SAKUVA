-- PH-05 Stage 1A pgTAP tests:
--   * guidance_context_mappings schema, constraints, RLS, and admin audit trigger
--   * lessons.action_target CHECK allowlist
--   * learning_progress strict 'read' / 'completed' CHECK (C-05)
--   * admin_update_behavior_rule concurrency & structural-invariant RPC (C-03)
--   * M-06 non-destructive quiz revoke/freeze preserving tables, views, functions,
--     quiz_questions_admin_audit trigger, shared audit infrastructure, and history

begin;

create extension if not exists pgtap;

select plan(36);

-- ---------------------------------------------------------------------------
-- 1. Structural & non-destructive preservation assertions (P5-D01 Option B)
-- ---------------------------------------------------------------------------
select has_table('public', 'guidance_context_mappings', 'guidance_context_mappings table exists');
select has_column('public', 'lessons', 'action_target', 'lessons.action_target column exists');
select has_function(
  'public',
  'admin_update_behavior_rule',
  array['text', 'integer', 'jsonb', 'boolean'],
  'admin_update_behavior_rule RPC exists'
);

select has_trigger(
  'public',
  'guidance_context_mappings',
  'guidance_context_mappings_admin_audit',
  'guidance_context_mappings audit trigger exists'
);

-- M-06 must NOT drop quiz objects or triggers (M-07 is excluded).
select has_table('public', 'quiz_questions', 'M-06 preserves quiz_questions table');
select has_table('public', 'quiz_attempts', 'M-06 preserves quiz_attempts table');
select has_view('public', 'quiz_questions_public', 'M-06 preserves quiz_questions_public view');
select has_function('public', 'submit_quiz_lesson', array['uuid', 'jsonb'], 'M-06 preserves submit_quiz_lesson function');

select is(
  (select t.tgenabled::text
   from pg_trigger t
   where t.tgrelid = 'public.quiz_questions'::regclass
     and t.tgname = 'quiz_questions_admin_audit'
     and not t.tgisinternal),
  'O',
  'M-06 preserves quiz_questions_admin_audit trigger in enabled state'
);

-- Shared non-quiz audit infrastructure and historical audit rows remain intact.
select is(
  (select count(*)::integer
   from pg_trigger t
   where t.tgname in (
     'learning_modules_admin_audit',
     'lessons_admin_audit',
     'behavior_rules_admin_audit',
     'prevent_admin_audit_mutation'
   )
   and not t.tgisinternal
   and t.tgenabled = 'O'),
  4,
  'shared non-quiz audit triggers and immutability trigger remain enabled'
);

select cmp_ok(
  (select count(*)::integer from public.admin_audit_logs),
  '>=',
  5,
  'historical seeded admin_audit_logs rows remain intact'
);

-- ---------------------------------------------------------------------------
-- 2. M-06 privilege revocation assertions for anon & authenticated
-- ---------------------------------------------------------------------------
select is(
  has_table_privilege('anon', 'public.quiz_questions_public', 'SELECT')
  or has_table_privilege('authenticated', 'public.quiz_questions_public', 'SELECT')
  or has_table_privilege('anon', 'public.quiz_questions', 'SELECT')
  or has_table_privilege('authenticated', 'public.quiz_questions', 'SELECT')
  or has_table_privilege('anon', 'public.quiz_attempts', 'SELECT')
  or has_table_privilege('authenticated', 'public.quiz_attempts', 'SELECT')
  or has_table_privilege('authenticated', 'public.quiz_attempts', 'INSERT')
  or has_function_privilege('anon', 'public.submit_quiz_lesson(uuid, jsonb)', 'EXECUTE')
  or has_function_privilege('authenticated', 'public.submit_quiz_lesson(uuid, jsonb)', 'EXECUTE'),
  false,
  'M-06 revokes all anon and authenticated privileges across all quiz surfaces'
);

select is(
  has_table_privilege('anon', 'public.guidance_context_mappings', 'SELECT')
  or has_function_privilege('anon', 'public.admin_update_behavior_rule(text, integer, jsonb, boolean)', 'EXECUTE'),
  false,
  'anon has zero privileges on guidance_context_mappings and admin_update_behavior_rule'
);

-- ---------------------------------------------------------------------------
-- 3. Trusted admin: guidance_context_mappings, lessons.action_target, audit
-- ---------------------------------------------------------------------------
set local role authenticated;
set local request.jwt.claims = '{"sub":"10000000-0000-4000-8000-000000000003","app_metadata":{"role":"admin"}}';

select throws_ok(
  $$select count(*)::integer from public.quiz_questions_public$$,
  '42501',
  null,
  'even trusted admin JWT cannot read frozen quiz_questions_public after M-06'
);

select is(
  (select action_target from public.lessons where id = 'a0000000-0000-4000-8000-000000000001'),
  'NONE',
  'existing seeded lesson defaults action_target to NONE'
);

update public.lessons
set action_target = 'BUDGETS'
where id = 'a0000000-0000-4000-8000-000000000001';

select is(
  (select action_target from public.lessons where id = 'a0000000-0000-4000-8000-000000000001'),
  'BUDGETS',
  'trusted admin can set allowlisted lessons.action_target'
);

select throws_ok(
  $$update public.lessons
    set action_target = 'https://external.invalid'
    where id = 'a0000000-0000-4000-8000-000000000001'$$,
  '23514',
  null,
  'lessons.action_target CHECK rejects non-allowlisted target'
);

insert into public.guidance_context_mappings(id, lesson_id, context_type, context_key)
values (
  'd1000000-0000-4000-8000-000000000001',
  'a0000000-0000-4000-8000-000000000001',
  'BEHAVIOR_RULE',
  'BUDGET_EXCEEDED'
);

insert into public.guidance_context_mappings(id, lesson_id, context_type, context_key)
values (
  'd1000000-0000-4000-8000-000000000002',
  'a0000000-0000-4000-8000-000000000001',
  'FORECAST_QUALITY',
  'INSUFFICIENT'
);

select is(
  (select count(*)::integer
   from public.admin_audit_logs
   where resource_type = 'guidance_context_mappings'
     and resource_id in (
       'd1000000-0000-4000-8000-000000000001',
       'd1000000-0000-4000-8000-000000000002'
     )),
  2,
  'admin mutations on guidance_context_mappings write immutable admin_audit_logs rows'
);

select throws_ok(
  $$insert into public.guidance_context_mappings(lesson_id, context_type, context_key)
    values ('a0000000-0000-4000-8000-000000000001', 'BEHAVIOR_RULE', 'BUDGET_EXCEEDED')$$,
  '23505',
  null,
  'duplicate (lesson_id, context_type, context_key) mapping is rejected'
);

select throws_ok(
  $$insert into public.guidance_context_mappings(lesson_id, context_type, context_key)
    values ('a0000000-0000-4000-8000-000000000001', 'BEHAVIOR_RULE', 'INVALID_KEY')$$,
  '23514',
  null,
  'guidance_context_mappings CHECK rejects non-allowlisted context_key'
);

-- Create an unpublished module + lesson + mapping to verify visibility isolation.
insert into public.learning_modules(id, title, description, is_published)
values ('90000000-0000-4000-8000-000000000002', 'Draft module', 'Unpublished', false);

insert into public.lessons(id, module_id, title, content, sequence_number, action_target)
values (
  'a0000000-0000-4000-8000-000000000002',
  '90000000-0000-4000-8000-000000000002',
  'Draft guide',
  'Unpublished content',
  1,
  'TRACKING'
);

insert into public.guidance_context_mappings(id, lesson_id, context_type, context_key)
values (
  'd1000000-0000-4000-8000-000000000003',
  'a0000000-0000-4000-8000-000000000002',
  'FORECAST_QUALITY',
  'LOW'
);

-- ---------------------------------------------------------------------------
-- 4. Trusted admin: admin_update_behavior_rule concurrency & invariants (C-03)
-- ---------------------------------------------------------------------------
select throws_ok(
  $$select public.admin_update_behavior_rule('UNKNOWN_RULE', 1, '{"threshold": 1.0}'::jsonb, true)$$,
  'P0002',
  'behavior rule not found',
  'admin_update_behavior_rule rejects unknown rule_key'
);

select throws_ok(
  $$select public.admin_update_behavior_rule('BUDGET_EXCEEDED', 99, '{"threshold": 1.1, "severity": "CRITICAL"}'::jsonb, true)$$,
  'P0001',
  'behavior_rule_version_conflict',
  'admin_update_behavior_rule rejects stale expected_version with P0001 conflict'
);

select throws_ok(
  $$select public.admin_update_behavior_rule(
    'CATEGORY_SPENDING_SPIKE',
    1,
    '{"increase_threshold": 0.30, "min_previous_daily_average": 10000, "min_current_spending_days": 2, "window_days": 14, "min_confirmed_days": 5, "severity": "WARNING"}'::jsonb,
    true
  )$$,
  '22023',
  'locked structural parameter window_days must remain 7',
  'admin_update_behavior_rule locks CATEGORY_SPENDING_SPIKE window_days=7'
);

select throws_ok(
  $$select public.admin_update_behavior_rule(
    'CATEGORY_SPENDING_SPIKE',
    1,
    '{"increase_threshold": 0.30, "min_previous_daily_average": 10000, "min_current_spending_days": 2, "window_days": 7, "min_confirmed_days": 3, "severity": "WARNING"}'::jsonb,
    true
  )$$,
  '22023',
  'locked structural parameter min_confirmed_days must remain 5',
  'admin_update_behavior_rule locks CATEGORY_SPENDING_SPIKE min_confirmed_days=5'
);

select throws_ok(
  $$select public.admin_update_behavior_rule(
    'CATEGORY_SPENDING_SPIKE',
    1,
    '{"increase_threshold": 0.30, "min_previous_daily_average": 10000, "min_current_spending_days": 1, "window_days": 7, "min_confirmed_days": 5, "severity": "WARNING"}'::jsonb,
    true
  )$$,
  '22023',
  'locked structural floor min_current_spending_days must be an integer >= 2',
  'admin_update_behavior_rule enforces single-outlier floor min_current_spending_days>=2'
);

select throws_ok(
  $$select public.admin_update_behavior_rule(
    'BUDGET_EXCEEDED',
    1,
    '{"threshold": true, "severity": "CRITICAL"}'::jsonb,
    true
  )$$,
  '22023',
  'threshold must be a finite number > 0',
  'admin_update_behavior_rule rejects boolean masquerading as number'
);

select throws_ok(
  $$select public.admin_update_behavior_rule(
    'BUDGET_EXCEEDED',
    1,
    '{"threshold": 1.0, "severity": "CRITICAL", "unknown_flag": 1}'::jsonb,
    true
  )$$,
  '22023',
  'unknown behavior rule parameter key: unknown_flag',
  'admin_update_behavior_rule rejects unknown parameter keys'
);

-- Valid atomic update bumps version '1' -> '2' and writes admin_audit_logs.
select is(
  (select (public.admin_update_behavior_rule(
    'BUDGET_EXCEEDED',
    1,
    '{"threshold": 1.05, "severity": "CRITICAL"}'::jsonb,
    true
  )).version),
  '2',
  'valid admin_update_behavior_rule increments TEXT version atomically from 1 to 2'
);

select is(
  (select count(*)::integer
   from public.admin_audit_logs
   where admin_id = '10000000-0000-4000-8000-000000000003'
     and resource_type = 'behavior_rules'
     and action = 'UPDATE'
     and resource_id = 'c1000000-0000-4000-8000-000000000001'),
  1,
  'admin_update_behavior_rule writes atomic immutable audit record via behavior_rules_admin_audit'
);

-- Replaying the old expected_version=1 now fails with P0001 conflict.
select throws_ok(
  $$select public.admin_update_behavior_rule(
    'BUDGET_EXCEEDED',
    1,
    '{"threshold": 1.2, "severity": "CRITICAL"}'::jsonb,
    true
  )$$,
  'P0001',
  'behavior_rule_version_conflict',
  'concurrent/stale expected_version=1 fails with P0001 after version bumped to 2'
);

-- Identical no-op update with expected_version=2 does not bump version to 3.
select is(
  (select (public.admin_update_behavior_rule(
    'BUDGET_EXCEEDED',
    2,
    '{"threshold": 1.05, "severity": "CRITICAL"}'::jsonb,
    true
  )).version),
  '2',
  'idempotent no-op admin_update_behavior_rule preserves version without spurious bump'
);

-- ---------------------------------------------------------------------------
-- 5. Standard user & spoofed user_metadata admin: RLS, C-05 progress, denials
-- ---------------------------------------------------------------------------
set local role authenticated;
set local request.jwt.claims = '{"sub":"10000000-0000-4000-8000-000000000001","user_metadata":{"role":"admin"}}';

-- User sees only the 2 mappings belonging to published modules (not the draft mapping).
select is(
  (select count(*)::integer from public.guidance_context_mappings),
  2,
  'standard user sees published guidance_context_mappings and never unpublished drafts'
);

select throws_ok(
  $$insert into public.guidance_context_mappings(lesson_id, context_type, context_key)
    values ('a0000000-0000-4000-8000-000000000001', 'FORECAST_QUALITY', 'LOW')$$,
  '42501',
  null,
  'non-admin with spoofed user_metadata role cannot mutate guidance_context_mappings'
);

select throws_ok(
  $$select public.admin_update_behavior_rule('BUDGET_EXCEEDED', 2, '{"threshold": 1.0, "severity": "CRITICAL"}'::jsonb, true)$$,
  '42501',
  'trusted admin role required',
  'non-admin with spoofed user_metadata role cannot execute admin_update_behavior_rule'
);

-- C-05 strict learning_progress statuses ('read' and 'completed' only; 'applied' rejected).
insert into public.learning_progress(user_id, lesson_id, completion_status)
values ('10000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000001', 'read');

update public.learning_progress
set completion_status = 'completed', completed_at = now()
where user_id = '10000000-0000-4000-8000-000000000001'
  and lesson_id = 'a0000000-0000-4000-8000-000000000001';

select is(
  (select completion_status
   from public.learning_progress
   where user_id = '10000000-0000-4000-8000-000000000001'
     and lesson_id = 'a0000000-0000-4000-8000-000000000001'),
  'completed',
  'learning_progress accepts read -> completed lifecycle for owner'
);

select throws_ok(
  $$update public.learning_progress
    set completion_status = 'applied'
    where user_id = '10000000-0000-4000-8000-000000000001'
      and lesson_id = 'a0000000-0000-4000-8000-000000000001'$$,
  '23514',
  null,
  'C-05 CHECK constraint rejects prohibited applied status in learning_progress'
);

select * from finish();

rollback;
