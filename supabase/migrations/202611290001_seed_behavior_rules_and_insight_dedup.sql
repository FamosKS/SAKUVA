-- M-05: Seed default active behavior rules (F3-02 Ritme Saku), enforce
-- database-level active-insight fingerprint deduplication, and provide an
-- atomic, advisory-locked, RLS-invoker RPC for period insight synchronization.

-- 1. Idempotent system seed of the three MVP behavior rules.
--    Temporarily disable behavior_rules_admin_audit strictly inside this
--    migration transaction (migrations run before auth.users exists), then
--    re-enable it immediately so all runtime writes remain audited.
alter table public.behavior_rules disable trigger behavior_rules_admin_audit;

insert into public.behavior_rules(id, rule_key, parameters, version, is_active)
values
  (
    'c1000000-0000-4000-8000-000000000001',
    'BUDGET_EXCEEDED',
    '{"threshold": 1.0, "severity": "CRITICAL"}'::jsonb,
    '1',
    true
  ),
  (
    'c1000000-0000-4000-8000-000000000002',
    'HIGH_SPENDING_PACE',
    '{"threshold_gap": 0.20, "minimum_elapsed_ratio": 0.20, "severity": "WARNING"}'::jsonb,
    '1',
    true
  ),
  (
    'c1000000-0000-4000-8000-000000000003',
    'CATEGORY_SPENDING_SPIKE',
    '{"increase_threshold": 0.30, "min_previous_daily_average": 10000, "min_current_spending_days": 2, "window_days": 7, "min_confirmed_days": 5, "severity": "WARNING"}'::jsonb,
    '1',
    true
  )
on conflict (rule_key) do nothing;

alter table public.behavior_rules enable trigger behavior_rules_admin_audit;

-- 2. Partial unique index preventing duplicate ACTIVE insights for the same
--    owner and fingerprint even outside the RPC.
create unique index if not exists behavior_insights_owner_active_fingerprint_uidx
  on public.behavior_insights(user_id, fingerprint)
  where status = 'ACTIVE';

-- 3. Atomic, caller-scoped (SECURITY INVOKER) RPC for synchronizing a period's
--    behavior insights without PostgREST partial-index ON CONFLICT limitations
--    or read-before-write TOCTOU races.
create or replace function public.sync_period_behavior_insights(
  p_period_id uuid,
  p_insights jsonb
)
returns setof public.behavior_insights
language plpgsql
security invoker
set search_path = pg_catalog, public
as $$
declare
  v_user_id uuid;
  v_item jsonb;
  v_rule_id uuid;
  v_severity text;
  v_fingerprint text;
  v_metric_snapshot jsonb;
  v_triggered_fingerprints text[] := array[]::text[];
  v_existing record;
begin
  v_user_id := auth.uid();
  if v_user_id is null then
    raise exception 'authentication required';
  end if;

  if not exists (
    select 1
    from public.financial_periods fp
    where fp.id = p_period_id
      and fp.user_id = v_user_id
  ) then
    raise exception 'period ownership mismatch';
  end if;

  if p_insights is null or jsonb_typeof(p_insights) <> 'array' then
    raise exception 'invalid behavior insights payload';
  end if;

  -- Serialize concurrent analysis runs for the same (user, period).
  perform pg_advisory_xact_lock(
    hashtextextended('behavior_insights:' || v_user_id::text || ':' || p_period_id::text, 0)
  );

  -- Validate payload items and collect triggered fingerprints.
  for v_item in select value from jsonb_array_elements(p_insights)
  loop
    if jsonb_typeof(v_item) <> 'object'
       or nullif(btrim(coalesce(v_item->>'rule_id', '')), '') is null
       or nullif(btrim(coalesce(v_item->>'severity', '')), '') is null
       or nullif(btrim(coalesce(v_item->>'fingerprint', '')), '') is null
       or v_item->'metric_snapshot' is null
       or jsonb_typeof(v_item->'metric_snapshot') <> 'object' then
      raise exception 'invalid behavior insights payload';
    end if;

    v_fingerprint := btrim(v_item->>'fingerprint');
    if not (v_fingerprint = any(v_triggered_fingerprints)) then
      v_triggered_fingerprints := array_append(v_triggered_fingerprints, v_fingerprint);
    end if;
  end loop;

  -- Transition previously ACTIVE insights whose condition cleared to RESOLVED.
  -- DISMISSED and RESOLVED rows are never altered by this step.
  update public.behavior_insights bi
  set status = 'RESOLVED'
  where bi.user_id = v_user_id
    and bi.period_id = p_period_id
    and bi.status = 'ACTIVE'
    and not (bi.fingerprint = any(v_triggered_fingerprints));

  -- Upsert/transition each triggered insight according to P3-D04 lifecycle:
  --   ACTIVE    -> update snapshot in place
  --   DISMISSED -> preserve DISMISSED (do not reactivate or duplicate)
  --   RESOLVED  -> reactivate to ACTIVE with latest snapshot
  --   (none)    -> insert new ACTIVE row
  for v_item in select value from jsonb_array_elements(p_insights)
  loop
    v_rule_id := (btrim(v_item->>'rule_id'))::uuid;
    v_severity := btrim(v_item->>'severity');
    v_fingerprint := btrim(v_item->>'fingerprint');
    v_metric_snapshot := v_item->'metric_snapshot';

    select bi.id, bi.status
    into v_existing
    from public.behavior_insights bi
    where bi.user_id = v_user_id
      and bi.period_id = p_period_id
      and bi.fingerprint = v_fingerprint
    order by
      case bi.status
        when 'ACTIVE' then 1
        when 'DISMISSED' then 2
        when 'RESOLVED' then 3
        else 4
      end,
      bi.generated_at desc,
      bi.id desc
    limit 1;

    if not found then
      insert into public.behavior_insights(
        user_id,
        rule_id,
        period_id,
        severity,
        status,
        metric_snapshot,
        fingerprint,
        generated_at
      )
      values (
        v_user_id,
        v_rule_id,
        p_period_id,
        v_severity,
        'ACTIVE',
        v_metric_snapshot,
        v_fingerprint,
        now()
      );
    elsif v_existing.status = 'ACTIVE' then
      update public.behavior_insights
      set rule_id = v_rule_id,
          severity = v_severity,
          metric_snapshot = v_metric_snapshot,
          generated_at = now()
      where id = v_existing.id;
    elsif v_existing.status = 'RESOLVED' then
      update public.behavior_insights
      set rule_id = v_rule_id,
          severity = v_severity,
          status = 'ACTIVE',
          metric_snapshot = v_metric_snapshot,
          generated_at = now()
      where id = v_existing.id;
    elsif v_existing.status = 'DISMISSED' then
      -- Explicitly preserve DISMISSED per P3-D04.
      null;
    end if;
  end loop;

  return query
  select bi.*
  from public.behavior_insights bi
  where bi.user_id = v_user_id
    and bi.period_id = p_period_id
    and bi.status = 'ACTIVE'
  order by bi.generated_at desc, bi.id desc;
end;
$$;

revoke execute on function public.sync_period_behavior_insights(uuid, jsonb) from anon, public;
grant execute on function public.sync_period_behavior_insights(uuid, jsonb) to authenticated;
