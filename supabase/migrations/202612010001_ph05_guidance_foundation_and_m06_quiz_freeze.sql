-- M-06 (PH-05 Stage 1A): Contextual guidance database foundation,
-- learning_progress strict status enforcement (C-05), concurrency-safe
-- behavior_rules update RPC (C-03; P5-D06 numeric bounds remain NOT FINAL),
-- and non-destructive quiz-object privilege revocation / freeze (P5-D01 Option B).
--
-- Governance invariants:
--   * Forward-only migration; historical migrations 202611190001-202611290001
--     are never edited.
--   * Zero destructive DROP DDL (no M-07). Quiz tables, view, function,
--     quiz_questions_admin_audit trigger, shared non-quiz audit infrastructure,
--     and historical admin_audit_logs records are strictly preserved.

-- 1. Lessons allowlisted internal navigation target (P5-D04 Option A).
alter table public.lessons
  add column if not exists action_target text not null default 'NONE';

alter table public.lessons
  drop constraint if exists lessons_action_target_check;

alter table public.lessons
  add constraint lessons_action_target_check
  check (
    action_target in (
      'BUDGETS',
      'TRACKING',
      'TRANSACTIONS',
      'FORECAST',
      'INSIGHTS',
      'NONE'
    )
  );

-- 2. Normalized contextual guidance mapping table (P5-D04 Option A).
create table if not exists public.guidance_context_mappings (
  id uuid primary key default gen_random_uuid(),
  lesson_id uuid not null references public.lessons(id) on delete cascade,
  context_type text not null,
  context_key text not null,
  created_at timestamptz not null default now(),
  constraint guidance_context_mappings_type_key_check check (
    (
      context_type = 'BEHAVIOR_RULE'
      and context_key in (
        'BUDGET_EXCEEDED',
        'HIGH_SPENDING_PACE',
        'CATEGORY_SPENDING_SPIKE'
      )
    )
    or (
      context_type = 'FORECAST_QUALITY'
      and context_key in (
        'INSUFFICIENT',
        'LOW',
        'OVER_BUDGET_PROJECTION'
      )
    )
  ),
  constraint guidance_context_mappings_lesson_context_unique
    unique (lesson_id, context_type, context_key)
);

create index if not exists guidance_context_mappings_context_idx
  on public.guidance_context_mappings(context_type, context_key);

create index if not exists guidance_context_mappings_lesson_idx
  on public.guidance_context_mappings(lesson_id);

alter table public.guidance_context_mappings enable row level security;

revoke all on table public.guidance_context_mappings from public, anon;
grant select, insert, update, delete on table public.guidance_context_mappings to authenticated;

drop policy if exists guidance_context_mappings_published_read on public.guidance_context_mappings;
create policy guidance_context_mappings_published_read
  on public.guidance_context_mappings
  for select to authenticated
  using (
    exists (
      select 1
      from public.lessons l
      join public.learning_modules m on m.id = l.module_id
      where l.id = lesson_id
        and m.is_published
    )
  );

drop policy if exists guidance_context_mappings_admin_all on public.guidance_context_mappings;
create policy guidance_context_mappings_admin_all
  on public.guidance_context_mappings
  for all to authenticated
  using (public.is_trusted_admin())
  with check (public.is_trusted_admin());

drop trigger if exists guidance_context_mappings_admin_audit on public.guidance_context_mappings;
create trigger guidance_context_mappings_admin_audit
  after insert or update or delete on public.guidance_context_mappings
  for each row execute function public.write_admin_audit_from_trigger();

-- 3. Strict MVP learning progress statuses: 'read' or 'completed' only (C-05).
--    Claims of 'applied' status are strictly prohibited at the database layer.
alter table public.learning_progress
  drop constraint if exists learning_progress_completion_status_check;

alter table public.learning_progress
  add constraint learning_progress_completion_status_check
  check (completion_status in ('read', 'completed'));

-- 4. Concurrency-safe, caller-scoped (SECURITY INVOKER) behavior_rules update RPC (C-03).
--    * Enforces trusted app_metadata.role = 'admin' and RLS.
--    * Uses row-level FOR UPDATE lock + optimistic expected_version (ERRCODE 40001 on mismatch).
--    * Locks structural CATEGORY_SPENDING_SPIKE invariants (window_days=7,
--      min_confirmed_days=5, min_current_spending_days>=2) and mathematical
--      non-degeneracy guards verified in behavior_engine.py.
--    * Deliberately does NOT encode operational numeric min/max bounds while
--      P5-D06 remains NOT FINAL.
--    * Atomically increments TEXT version ('1' -> '2') only on actual changes and
--      fires existing behavior_rules_admin_audit trigger into admin_audit_logs.
create or replace function public.admin_update_behavior_rule(
  p_rule_key text,
  p_expected_version integer,
  p_parameters jsonb default null,
  p_is_active boolean default null
)
returns public.behavior_rules
language plpgsql
security invoker
set search_path = pg_catalog, public
as $$
declare
  v_rule_key text;
  v_rule public.behavior_rules%rowtype;
  v_updated public.behavior_rules%rowtype;
  v_current_version integer;
  v_next_parameters jsonb;
  v_next_is_active boolean;
  v_key text;
  v_val jsonb;
  v_num numeric;
  v_allowed_keys text[];
begin
  if not public.is_trusted_admin() or auth.uid() is null then
    raise exception 'trusted admin role required'
      using errcode = '42501';
  end if;

  v_rule_key := nullif(btrim(coalesce(p_rule_key, '')), '');
  if v_rule_key is null then
    raise exception 'rule_key is required'
      using errcode = '22023';
  end if;

  if p_expected_version is null or p_expected_version < 1 then
    raise exception 'expected_version must be an integer >= 1'
      using errcode = '22023';
  end if;

  if p_parameters is null and p_is_active is null then
    raise exception 'at least one of parameters or is_active is required'
      using errcode = '22023';
  end if;

  if p_parameters is not null and jsonb_typeof(p_parameters) <> 'object' then
    raise exception 'parameters must be a JSON object'
      using errcode = '22023';
  end if;

  -- Acquire row-level lock to prevent lost updates under concurrent admin edits.
  select br.*
  into v_rule
  from public.behavior_rules br
  where br.rule_key = v_rule_key
  for update;

  if not found then
    raise exception 'behavior rule not found'
      using errcode = 'P0002';
  end if;

  if v_rule.version !~ '^[1-9][0-9]*$' then
    raise exception 'stored behavior rule version is invalid'
      using errcode = '22023';
  end if;

  v_current_version := v_rule.version::integer;
  if v_current_version <> p_expected_version then
    raise exception 'behavior_rule_version_conflict'
      using errcode = '40001';
  end if;

  v_next_parameters := coalesce(p_parameters, v_rule.parameters);
  v_next_is_active := coalesce(p_is_active, v_rule.is_active);

  if p_parameters is not null then
    if v_rule_key = 'BUDGET_EXCEEDED' then
      v_allowed_keys := array['threshold', 'severity'];
    elsif v_rule_key = 'HIGH_SPENDING_PACE' then
      v_allowed_keys := array['threshold_gap', 'minimum_elapsed_ratio', 'severity'];
    elsif v_rule_key = 'CATEGORY_SPENDING_SPIKE' then
      v_allowed_keys := array[
        'increase_threshold',
        'min_previous_daily_average',
        'min_current_spending_days',
        'window_days',
        'min_confirmed_days',
        'severity'
      ];
    else
      raise exception 'unsupported behavior rule_key'
        using errcode = '22023';
    end if;

    -- Reject unknown keys.
    for v_key in select key from jsonb_object_keys(v_next_parameters) as key
    loop
      if not (v_key = any(v_allowed_keys)) then
        raise exception 'unknown behavior rule parameter key: %', v_key
          using errcode = '22023';
      end if;
    end loop;

    -- Validate mathematical non-degeneracy and locked structural invariants.
    if v_rule_key = 'BUDGET_EXCEEDED' then
      v_val := v_next_parameters -> 'threshold';
      if v_val is null or jsonb_typeof(v_val) <> 'number' then
        raise exception 'threshold must be a finite number > 0'
          using errcode = '22023';
      end if;
      v_num := (v_val #>> '{}')::numeric;
      if v_num <= 0 then
        raise exception 'threshold must be > 0'
          using errcode = '22023';
      end if;
      if v_next_parameters ? 'severity'
         and (
           jsonb_typeof(v_next_parameters -> 'severity') <> 'string'
           or (v_next_parameters ->> 'severity') <> (v_rule.parameters ->> 'severity')
         ) then
        raise exception 'severity cannot be modified'
          using errcode = '22023';
      end if;
    elsif v_rule_key = 'HIGH_SPENDING_PACE' then
      v_val := v_next_parameters -> 'threshold_gap';
      if v_val is null or jsonb_typeof(v_val) <> 'number' then
        raise exception 'threshold_gap must be a number in (0, 1)'
          using errcode = '22023';
      end if;
      v_num := (v_val #>> '{}')::numeric;
      if v_num <= 0 or v_num >= 1 then
        raise exception 'threshold_gap must satisfy 0 < threshold_gap < 1'
          using errcode = '22023';
      end if;

      v_val := v_next_parameters -> 'minimum_elapsed_ratio';
      if v_val is null or jsonb_typeof(v_val) <> 'number' then
        raise exception 'minimum_elapsed_ratio must be a number in [0, 1)'
          using errcode = '22023';
      end if;
      v_num := (v_val #>> '{}')::numeric;
      if v_num < 0 or v_num >= 1 then
        raise exception 'minimum_elapsed_ratio must satisfy 0 <= minimum_elapsed_ratio < 1'
          using errcode = '22023';
      end if;

      if v_next_parameters ? 'severity'
         and (
           jsonb_typeof(v_next_parameters -> 'severity') <> 'string'
           or (v_next_parameters ->> 'severity') <> (v_rule.parameters ->> 'severity')
         ) then
        raise exception 'severity cannot be modified'
          using errcode = '22023';
      end if;
    elsif v_rule_key = 'CATEGORY_SPENDING_SPIKE' then
      v_val := v_next_parameters -> 'increase_threshold';
      if v_val is null or jsonb_typeof(v_val) <> 'number' then
        raise exception 'increase_threshold must be a number > 0'
          using errcode = '22023';
      end if;
      v_num := (v_val #>> '{}')::numeric;
      if v_num <= 0 then
        raise exception 'increase_threshold must be > 0'
          using errcode = '22023';
      end if;

      v_val := v_next_parameters -> 'min_previous_daily_average';
      if v_val is null or jsonb_typeof(v_val) <> 'number' then
        raise exception 'min_previous_daily_average must be an integer >= 0'
          using errcode = '22023';
      end if;
      v_num := (v_val #>> '{}')::numeric;
      if v_num < 0 or v_num <> trunc(v_num) then
        raise exception 'min_previous_daily_average must be an integer >= 0'
          using errcode = '22023';
      end if;

      -- Locked structural invariants (C-03 & AGENTS.md section 6).
      v_val := v_next_parameters -> 'window_days';
      if v_val is null or jsonb_typeof(v_val) <> 'number' or (v_val #>> '{}')::numeric <> 7 then
        raise exception 'locked structural parameter window_days must remain 7'
          using errcode = '22023';
      end if;

      v_val := v_next_parameters -> 'min_confirmed_days';
      if v_val is null or jsonb_typeof(v_val) <> 'number' or (v_val #>> '{}')::numeric <> 5 then
        raise exception 'locked structural parameter min_confirmed_days must remain 5'
          using errcode = '22023';
      end if;

      v_val := v_next_parameters -> 'min_current_spending_days';
      if v_val is null or jsonb_typeof(v_val) <> 'number' then
        raise exception 'min_current_spending_days must be an integer >= 2'
          using errcode = '22023';
      end if;
      v_num := (v_val #>> '{}')::numeric;
      if v_num < 2 or v_num <> trunc(v_num) then
        raise exception 'locked structural floor min_current_spending_days must be an integer >= 2'
          using errcode = '22023';
      end if;

      if v_next_parameters ? 'severity'
         and (
           jsonb_typeof(v_next_parameters -> 'severity') <> 'string'
           or (v_next_parameters ->> 'severity') <> (v_rule.parameters ->> 'severity')
         ) then
        raise exception 'severity cannot be modified'
          using errcode = '22023';
      end if;
    end if;
  end if;

  -- Idempotent no-op: do not bump version or emit spurious audit row when unchanged.
  if v_next_parameters is not distinct from v_rule.parameters
     and v_next_is_active is not distinct from v_rule.is_active then
    return v_rule;
  end if;

  update public.behavior_rules
  set parameters = v_next_parameters,
      is_active = v_next_is_active,
      version = (v_current_version + 1)::text
  where id = v_rule.id
    and version = v_rule.version
  returning *
  into v_updated;

  if not found then
    raise exception 'behavior_rule_version_conflict'
      using errcode = '40001';
  end if;

  return v_updated;
end;
$$;

revoke all on function public.admin_update_behavior_rule(text, integer, jsonb, boolean) from public, anon;
grant execute on function public.admin_update_behavior_rule(text, integer, jsonb, boolean) to authenticated;

-- 5. Non-destructive M-06 quiz-object privilege revocation / freeze (P5-D01 Option B).
--    Retains quiz_questions, quiz_attempts, quiz_questions_public, submit_quiz_lesson,
--    quiz_questions_admin_audit trigger, shared non-quiz audit infrastructure, and
--    all historical admin_audit_logs records until separately authorized M-07 after
--    C-01 remote verification reaches VERIFIED_PASS.
revoke all on table public.quiz_questions_public from public, anon, authenticated;
revoke all on function public.submit_quiz_lesson(uuid, jsonb) from public, anon, authenticated;
revoke all on table public.quiz_attempts from public, anon, authenticated;
revoke all on table public.quiz_questions from public, anon, authenticated;
