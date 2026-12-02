-- WS-5 (PH-05 Stage 3): Enforce approved P5-D06 operational behavior rule bounds,
-- cross-parameter invariants, permanent BUDGET_EXCEEDED activation, and immutable
-- field locks in PostgreSQL without weakening existing auth, RLS, or audit triggers.

-- 1. Table-level defense-in-depth constraint preventing BUDGET_EXCEEDED deactivation
--    even outside the RPC.
alter table public.behavior_rules
  drop constraint if exists behavior_rules_budget_exceeded_active_check;

alter table public.behavior_rules
  add constraint behavior_rules_budget_exceeded_active_check
  check (rule_key <> 'BUDGET_EXCEEDED' or is_active = true);

-- 2. Update concurrency-safe, caller-scoped (SECURITY INVOKER) behavior_rules RPC
--    with approved P5-D06 bounds, cross-parameter guard, activation policy, and
--    immutable field enforcement.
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
  v_gap numeric;
  v_min_elapsed numeric;
  v_allowed_keys text[];
  v_key_count integer;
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

  v_next_is_active := coalesce(p_is_active, v_rule.is_active);
  if v_rule_key = 'BUDGET_EXCEEDED' and v_next_is_active is distinct from true then
    raise exception 'BUDGET_EXCEEDED cannot be deactivated'
      using errcode = '22023';
  end if;

  v_next_parameters := v_rule.parameters;

  if p_parameters is not null then
    select count(*) into v_key_count from jsonb_object_keys(p_parameters);
    if v_key_count = 0 then
      raise exception 'parameters must specify at least one parameter'
        using errcode = '22023';
    end if;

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

    -- Reject unknown JSON keys before merging.
    for v_key in select key from jsonb_object_keys(p_parameters) as key
    loop
      if not (v_key = any(v_allowed_keys)) then
        raise exception 'unknown behavior rule parameter key: %', v_key
          using errcode = '22023';
      end if;
    end loop;

    -- Enforce immutable severity across all rules.
    if p_parameters ? 'severity'
       and (
         jsonb_typeof(p_parameters -> 'severity') <> 'string'
         or (p_parameters ->> 'severity') <> (v_rule.parameters ->> 'severity')
       ) then
      raise exception 'severity cannot be modified'
        using errcode = '22023';
    end if;

    -- Merge caller-supplied keys over stored parameters so omitted immutable fields
    -- remain intact while explicit invalid/null overrides fail closed below.
    v_next_parameters := v_rule.parameters || p_parameters;

    if v_rule_key = 'BUDGET_EXCEEDED' then
      v_val := v_next_parameters -> 'threshold';
      if v_val is null or jsonb_typeof(v_val) <> 'number' then
        raise exception 'threshold must be a finite number > 0'
          using errcode = '22023';
      end if;
      v_num := (v_val #>> '{}')::numeric;
      if v_num = 'NaN'::numeric or v_num = 'Infinity'::numeric or v_num = '-Infinity'::numeric then
        raise exception 'threshold must be a finite number > 0'
          using errcode = '22023';
      end if;
      if v_num < 1.00 or v_num > 1.25 then
        raise exception 'threshold must be between 1.00 and 1.25'
          using errcode = '22023';
      end if;

    elsif v_rule_key = 'HIGH_SPENDING_PACE' then
      v_val := v_next_parameters -> 'threshold_gap';
      if v_val is null or jsonb_typeof(v_val) <> 'number' then
        raise exception 'threshold_gap must be a finite number between 0.10 and 0.45'
          using errcode = '22023';
      end if;
      v_gap := (v_val #>> '{}')::numeric;
      if v_gap = 'NaN'::numeric or v_gap = 'Infinity'::numeric or v_gap = '-Infinity'::numeric then
        raise exception 'threshold_gap must be a finite number between 0.10 and 0.45'
          using errcode = '22023';
      end if;

      v_val := v_next_parameters -> 'minimum_elapsed_ratio';
      if v_val is null or jsonb_typeof(v_val) <> 'number' then
        raise exception 'minimum_elapsed_ratio must be a finite number between 0.15 and 0.45'
          using errcode = '22023';
      end if;
      v_min_elapsed := (v_val #>> '{}')::numeric;
      if v_min_elapsed = 'NaN'::numeric or v_min_elapsed = 'Infinity'::numeric or v_min_elapsed = '-Infinity'::numeric then
        raise exception 'minimum_elapsed_ratio must be a finite number between 0.15 and 0.45'
          using errcode = '22023';
      end if;

      -- Cross-parameter invariant checked before individual upper bounds so
      -- combined-sum violations report the exact cross-parameter guard.
      if (v_gap + v_min_elapsed) > 0.90 then
        raise exception 'threshold_gap + minimum_elapsed_ratio must be <= 0.90'
          using errcode = '22023';
      end if;

      if v_gap < 0.10 or v_gap > 0.45 then
        raise exception 'threshold_gap must be between 0.10 and 0.45'
          using errcode = '22023';
      end if;

      if v_min_elapsed < 0.15 or v_min_elapsed > 0.45 then
        raise exception 'minimum_elapsed_ratio must be between 0.15 and 0.45'
          using errcode = '22023';
      end if;

    elsif v_rule_key = 'CATEGORY_SPENDING_SPIKE' then
      v_val := v_next_parameters -> 'increase_threshold';
      if v_val is null or jsonb_typeof(v_val) <> 'number' then
        raise exception 'increase_threshold must be a finite number between 0.15 and 1.50'
          using errcode = '22023';
      end if;
      v_num := (v_val #>> '{}')::numeric;
      if v_num = 'NaN'::numeric or v_num = 'Infinity'::numeric or v_num = '-Infinity'::numeric
         or v_num < 0.15 or v_num > 1.50 then
        raise exception 'increase_threshold must be between 0.15 and 1.50'
          using errcode = '22023';
      end if;

      v_val := v_next_parameters -> 'min_previous_daily_average';
      if v_val is null or jsonb_typeof(v_val) <> 'number' then
        raise exception 'min_previous_daily_average must be an integer between 5000 and 100000'
          using errcode = '22023';
      end if;
      v_num := (v_val #>> '{}')::numeric;
      if v_num = 'NaN'::numeric or v_num = 'Infinity'::numeric or v_num = '-Infinity'::numeric
         or v_num <> trunc(v_num)
         or (v_val #>> '{}') !~ '^[0-9]+$'
         or v_num < 5000 or v_num > 100000 then
        raise exception 'min_previous_daily_average must be an integer between 5000 and 100000'
          using errcode = '22023';
      end if;

      -- Locked structural invariants (C-03 & P5-D06).
      v_val := v_next_parameters -> 'window_days';
      if v_val is null or jsonb_typeof(v_val) <> 'number'
         or (v_val #>> '{}') !~ '^[0-9]+$'
         or (v_val #>> '{}')::numeric <> 7 then
        raise exception 'locked structural parameter window_days must remain 7'
          using errcode = '22023';
      end if;

      v_val := v_next_parameters -> 'min_confirmed_days';
      if v_val is null or jsonb_typeof(v_val) <> 'number'
         or (v_val #>> '{}') !~ '^[0-9]+$'
         or (v_val #>> '{}')::numeric <> 5 then
        raise exception 'locked structural parameter min_confirmed_days must remain 5'
          using errcode = '22023';
      end if;

      v_val := v_next_parameters -> 'min_current_spending_days';
      if v_val is null or jsonb_typeof(v_val) <> 'number' then
        raise exception 'locked structural floor min_current_spending_days must be an integer >= 2'
          using errcode = '22023';
      end if;
      v_num := (v_val #>> '{}')::numeric;
      if v_num = 'NaN'::numeric or v_num = 'Infinity'::numeric or v_num = '-Infinity'::numeric
         or v_num <> trunc(v_num)
         or (v_val #>> '{}') !~ '^[0-9]+$'
         or v_num < 2 then
        raise exception 'locked structural floor min_current_spending_days must be an integer >= 2'
          using errcode = '22023';
      end if;
      if v_num > 5 then
        raise exception 'min_current_spending_days must be an integer between 2 and 5'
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
