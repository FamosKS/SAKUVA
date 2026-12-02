-- WS-6 (PH-05 Stage 4 — F5-03): Privacy-Hardened Admin Aggregate Analytics,
-- PostgreSQL-backed atomic rate limiting (G1-D1, G1-D2), dedicated immutable
-- analytics access auditing (G2-D1, G2-D2), and uniform n < 5 + complementary
-- cohort suppression (C-02, P5-D05 Hybrid, G2-D3).
--
-- Governance invariants:
--   * Forward-only local migration; historical migrations are never edited.
--   * Zero admin SELECT RLS policies added to personal financial/user tables.
--   * Zero quiz table queries or quiz metrics (M-06 preserved).
--   * Only ALLOWED (200) and RATE_LIMITED (429) outcomes in PostgreSQL audit log
--     (no unused DENIED database outcome per G2-D2).
--   * Rate limit: 20 requests per 60 seconds per (verified admin_id, endpoint).
--   * Uniform suppression for every cohort with n < 5, including n = 0 (G2-D3).

-- 1. Additive activity timestamp on learning_progress so LAST_7_DAYS / LAST_30_DAYS
--    accurately reflect both 'read' (completed_at is null) and 'completed' rows.
alter table public.learning_progress
  add column if not exists updated_at timestamptz not null default now();

update public.learning_progress
set updated_at = coalesce(completed_at, updated_at);

create or replace function public.touch_learning_progress_updated_at()
returns trigger
language plpgsql
security invoker
set search_path = pg_catalog, public
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists learning_progress_touch_updated_at on public.learning_progress;
create trigger learning_progress_touch_updated_at
  before update on public.learning_progress
  for each row execute function public.touch_learning_progress_updated_at();

-- 2. Internal atomic rate-limit state table (G1-D1, G1-D2).
--    Strictly private to SECURITY DEFINER analytics RPCs; zero direct access for
--    public, anon, or authenticated callers.
create table if not exists public.admin_analytics_rate_limits (
  admin_id uuid not null references auth.users(id),
  endpoint_key text not null check (endpoint_key in ('overview', 'learning')),
  window_start timestamptz not null,
  request_count integer not null check (request_count >= 1),
  updated_at timestamptz not null default now(),
  primary key (admin_id, endpoint_key, window_start)
);

alter table public.admin_analytics_rate_limits enable row level security;

revoke all on table public.admin_analytics_rate_limits from public, anon, authenticated;

-- 3. Dedicated immutable analytics access audit table (G2-D1, G2-D2).
--    Strictly separate from write-only admin_audit_logs; scalar-only columns
--    structurally prevent personal financial data from ever entering logs.
create table if not exists public.admin_analytics_access_logs (
  id uuid primary key default gen_random_uuid(),
  admin_id uuid not null references auth.users(id),
  endpoint text not null check (endpoint in ('overview', 'learning')),
  action text not null default 'READ_ANALYTICS' check (action = 'READ_ANALYTICS'),
  time_window text not null check (time_window in ('ALL_TIME', 'LAST_7_DAYS', 'LAST_30_DAYS')),
  outcome text not null check (outcome in ('ALLOWED', 'RATE_LIMITED')),
  http_status integer not null check (
    (outcome = 'ALLOWED' and http_status = 200)
    or (outcome = 'RATE_LIMITED' and http_status = 429)
  ),
  correlation_id uuid not null,
  created_at timestamptz not null default now()
);

create index if not exists admin_analytics_access_logs_admin_created_idx
  on public.admin_analytics_access_logs(admin_id, created_at desc);

create index if not exists admin_analytics_access_logs_endpoint_created_idx
  on public.admin_analytics_access_logs(endpoint, created_at desc);

alter table public.admin_analytics_access_logs enable row level security;

revoke all on table public.admin_analytics_access_logs from public, anon, authenticated;
grant select on table public.admin_analytics_access_logs to authenticated;

drop policy if exists admin_analytics_access_logs_admin_select on public.admin_analytics_access_logs;
create policy admin_analytics_access_logs_admin_select
  on public.admin_analytics_access_logs
  for select to authenticated
  using (public.is_trusted_admin());

create or replace function public.prevent_admin_analytics_audit_mutation()
returns trigger
language plpgsql
security invoker
set search_path = pg_catalog, public
as $$
begin
  raise exception 'admin_analytics_access_logs is immutable';
end;
$$;

drop trigger if exists prevent_admin_analytics_audit_mutation on public.admin_analytics_access_logs;
create trigger prevent_admin_analytics_audit_mutation
  before update or delete on public.admin_analytics_access_logs
  for each row execute function public.prevent_admin_analytics_audit_mutation();

-- 4. Private privacy-suppression helpers (revoked from public, anon, authenticated).
create or replace function public._admin_analytics_build_metric(
  p_metric text,
  p_value numeric,
  p_cohort_size integer,
  p_window text,
  p_force_complementary boolean default false
)
returns jsonb
language plpgsql
stable
set search_path = pg_catalog, public
as $$
declare
  v_cohort integer := greatest(0, coalesce(p_cohort_size, 0));
begin
  if p_force_complementary then
    return jsonb_build_object(
      'metric', p_metric,
      'value', null,
      'cohort_size', null,
      'suppressed', true,
      'suppression_reason', 'COMPLEMENTARY_SUPPRESSION',
      'window', p_window
    );
  end if;

  -- G2-D3: Uniform cohort suppression for every n < 5, including n = 0.
  if v_cohort < 5 then
    return jsonb_build_object(
      'metric', p_metric,
      'value', null,
      'cohort_size', null,
      'suppressed', true,
      'suppression_reason', 'COHORT_BELOW_THRESHOLD',
      'window', p_window
    );
  end if;

  return jsonb_build_object(
    'metric', p_metric,
    'value', p_value,
    'cohort_size', v_cohort,
    'suppressed', false,
    'suppression_reason', null,
    'window', p_window
  );
end;
$$;

revoke all on function public._admin_analytics_build_metric(text, numeric, integer, text, boolean)
  from public, anon, authenticated;

create or replace function public._admin_analytics_apply_partition(
  p_parent_metric text,
  p_parent_count integer,
  p_buckets jsonb,
  p_window text
)
returns jsonb
language plpgsql
stable
set search_path = pg_catalog, public
as $$
declare
  v_parent_count integer := greatest(0, coalesce(p_parent_count, 0));
  v_primary_suppressed integer := 0;
  v_visible_count integer := 0;
  v_victim_metric text := null;
  v_result jsonb := '[]'::jsonb;
  v_item record;
begin
  -- Emit parent metric first.
  v_result := v_result || jsonb_build_array(
    public._admin_analytics_build_metric(
      p_parent_metric,
      v_parent_count::numeric,
      v_parent_count,
      p_window,
      false
    )
  );

  select
    count(*) filter (where greatest(0, coalesce((elem ->> 'count')::integer, 0)) < 5),
    count(*) filter (where greatest(0, coalesce((elem ->> 'count')::integer, 0)) >= 5)
  into v_primary_suppressed, v_visible_count
  from jsonb_array_elements(coalesce(p_buckets, '[]'::jsonb)) as elem;

  -- C-02 Complementary Suppression: if parent total is visible (n >= 5) and
  -- exactly ONE child bucket is primary-suppressed (n < 5), suppress the
  -- smallest remaining visible child bucket so parent - sum(visible) cannot
  -- reconstruct the hidden bucket.
  if v_parent_count >= 5 and v_primary_suppressed = 1 and v_visible_count >= 1 then
    select elem ->> 'metric'
    into v_victim_metric
    from jsonb_array_elements(coalesce(p_buckets, '[]'::jsonb)) as elem
    where greatest(0, coalesce((elem ->> 'count')::integer, 0)) >= 5
    order by greatest(0, coalesce((elem ->> 'count')::integer, 0)) asc,
             (elem ->> 'metric') asc
    limit 1;
  end if;

  for v_item in
    select
      elem ->> 'metric' as metric,
      greatest(0, coalesce((elem ->> 'count')::integer, 0)) as bucket_count
    from jsonb_array_elements(coalesce(p_buckets, '[]'::jsonb)) with ordinality as t(elem, ord)
    order by ord asc
  loop
    v_result := v_result || jsonb_build_array(
      public._admin_analytics_build_metric(
        v_item.metric,
        v_item.bucket_count::numeric,
        v_item.bucket_count,
        p_window,
        (v_victim_metric is not null and v_item.metric = v_victim_metric)
      )
    );
  end loop;

  return v_result;
end;
$$;

revoke all on function public._admin_analytics_apply_partition(text, integer, jsonb, text)
  from public, anon, authenticated;

-- 5. Private atomic rate-limit + fail-closed audit guard helper.
create or replace function public._admin_analytics_rate_limit_and_audit(
  p_endpoint text,
  p_window text,
  p_correlation_id uuid default null
)
returns jsonb
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
declare
  v_admin_id uuid;
  v_now_utc timestamptz := now();
  v_window_start timestamptz;
  v_reset_at timestamptz;
  v_retry_after integer;
  v_limit constant integer := 20;
  v_request_count integer;
  v_allowed boolean;
  v_remaining integer;
  v_correlation_id uuid;
begin
  if not public.is_trusted_admin() or auth.uid() is null then
    raise exception 'trusted admin role required'
      using errcode = '42501';
  end if;

  v_admin_id := auth.uid();

  if p_endpoint is null or p_endpoint not in ('overview', 'learning') then
    raise exception 'invalid analytics endpoint'
      using errcode = '22023';
  end if;

  if p_window is null or p_window not in ('ALL_TIME', 'LAST_7_DAYS', 'LAST_30_DAYS') then
    raise exception 'invalid analytics time window'
      using errcode = '22023';
  end if;

  v_correlation_id := coalesce(p_correlation_id, gen_random_uuid());
  v_window_start := date_trunc('minute', v_now_utc);
  v_reset_at := v_window_start + interval '60 seconds';
  v_retry_after := greatest(1, ceil(extract(epoch from (v_reset_at - v_now_utc)))::integer);

  -- Bounded opportunistic cleanup of expired rate-limit buckets (>24h old).
  delete from public.admin_analytics_rate_limits
  where window_start < (v_window_start - interval '24 hours');

  -- Atomic per-(admin_id, endpoint, 60s window) increment serialized by PK row lock.
  insert into public.admin_analytics_rate_limits (
    admin_id,
    endpoint_key,
    window_start,
    request_count,
    updated_at
  )
  values (
    v_admin_id,
    p_endpoint,
    v_window_start,
    1,
    v_now_utc
  )
  on conflict (admin_id, endpoint_key, window_start)
  do update set
    request_count = public.admin_analytics_rate_limits.request_count + 1,
    updated_at = excluded.updated_at
  returning request_count into v_request_count;

  v_allowed := (v_request_count <= v_limit);
  v_remaining := greatest(0, v_limit - v_request_count);

  -- Fail-closed immutable analytics access audit write (G2-D1, G2-D2).
  -- Commits cleanly for both ALLOWED (200) and RATE_LIMITED (429); any failure
  -- aborts the transaction so zero analytics data can be returned unaudited.
  insert into public.admin_analytics_access_logs (
    admin_id,
    endpoint,
    action,
    time_window,
    outcome,
    http_status,
    correlation_id,
    created_at
  )
  values (
    v_admin_id,
    p_endpoint,
    'READ_ANALYTICS',
    p_window,
    case when v_allowed then 'ALLOWED' else 'RATE_LIMITED' end,
    case when v_allowed then 200 else 429 end,
    v_correlation_id,
    v_now_utc
  );

  return jsonb_build_object(
    'allowed', v_allowed,
    'limit', v_limit,
    'remaining', v_remaining,
    'retry_after_seconds', v_retry_after,
    'reset_epoch', extract(epoch from v_reset_at)::bigint,
    'correlation_id', v_correlation_id::text,
    'now_utc', v_now_utc
  );
end;
$$;

revoke all on function public._admin_analytics_rate_limit_and_audit(text, text, uuid)
  from public, anon, authenticated;

-- 6. Public SECURITY DEFINER RPC: GET /api/v1/admin/dashboard/overview
create or replace function public.admin_get_dashboard_overview(
  p_window text default 'LAST_30_DAYS',
  p_correlation_id uuid default null
)
returns jsonb
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
declare
  v_window text := coalesce(nullif(btrim(p_window), ''), 'LAST_30_DAYS');
  v_guard jsonb;
  v_now_utc timestamptz;
  v_today_wib date;
  v_start_date date := null;
  v_start_ts timestamptz := null;
  v_total_accounts integer := 0;
  v_active_users integer := 0;
  v_tracking_users integer := 0;
  v_budget_users integer := 0;
  v_insight_users integer := 0;
  v_forecast_users integer := 0;
  v_guidance_total integer := 0;
  v_guidance_completed integer := 0;
  v_guidance_read_only integer := 0;
  v_null_age_count integer := 0;
  v_omitted_age_buckets integer := 0;
  v_visible_age_buckets integer := 0;
  v_victim_age_group text := null;
  v_has_suppressed_buckets boolean := false;
  v_metrics jsonb := '[]'::jsonb;
  v_age_row record;
begin
  v_guard := public._admin_analytics_rate_limit_and_audit('overview', v_window, p_correlation_id);

  if not (v_guard ->> 'allowed')::boolean then
    return jsonb_build_object(
      'allowed', false,
      'rate_limit', jsonb_build_object(
        'limit', (v_guard ->> 'limit')::integer,
        'remaining', (v_guard ->> 'remaining')::integer,
        'retry_after_seconds', (v_guard ->> 'retry_after_seconds')::integer,
        'reset_epoch', (v_guard ->> 'reset_epoch')::bigint
      ),
      'correlation_id', v_guard ->> 'correlation_id',
      'data', '[]'::jsonb,
      'meta', jsonb_build_object(
        'has_suppressed_buckets', false,
        'window', v_window
      )
    );
  end if;

  v_now_utc := (v_guard ->> 'now_utc')::timestamptz;
  v_today_wib := (v_now_utc at time zone 'Asia/Jakarta')::date;

  if v_window = 'LAST_7_DAYS' then
    v_start_date := v_today_wib - 6;
    v_start_ts := (v_start_date::timestamp at time zone 'Asia/Jakarta');
  elsif v_window = 'LAST_30_DAYS' then
    v_start_date := v_today_wib - 29;
    v_start_ts := (v_start_date::timestamp at time zone 'Asia/Jakarta');
  end if;

  -- Fixed KPI 1: total_accounts
  select count(distinct p.id)::integer
  into v_total_accounts
  from public.profiles p
  where v_start_ts is null or p.created_at >= v_start_ts;

  -- Fixed KPI 2: active_users across core SAKUVA activity tables
  select count(distinct u.user_id)::integer
  into v_active_users
  from (
    select e.user_id
    from public.expense_transactions e
    where v_start_date is null or e.transaction_date >= v_start_date
    union
    select i.user_id
    from public.income_transactions i
    where v_start_date is null or i.transaction_date >= v_start_date
    union
    select ds.user_id
    from public.daily_expense_summaries ds
    where v_start_date is null or ds.tracking_date >= v_start_date
    union
    select dt.user_id
    from public.daily_tracking_status dt
    where v_start_date is null or dt.tracking_date >= v_start_date
    union
    select bi.user_id
    from public.behavior_insights bi
    where v_start_ts is null or bi.generated_at >= v_start_ts
    union
    select fr.user_id
    from public.forecast_runs fr
    where v_start_ts is null or fr.calculated_at >= v_start_ts
    union
    select lp.user_id
    from public.learning_progress lp
    where lp.completion_status in ('read', 'completed')
      and (v_start_ts is null or coalesce(lp.completed_at, lp.updated_at) >= v_start_ts)
  ) as u;

  -- Fixed KPI 3: feature_adoption_tracking (confirmed tracking statuses)
  select count(distinct dt.user_id)::integer
  into v_tracking_users
  from public.daily_tracking_status dt
  where dt.status in ('COMPLETE', 'NO_SPENDING', 'DAILY_SUMMARY')
    and (v_start_date is null or dt.tracking_date >= v_start_date);

  -- Fixed KPI 4: feature_adoption_budgets
  select count(distinct b.user_id)::integer
  into v_budget_users
  from public.budgets b
  join public.financial_periods fp on fp.id = b.period_id and fp.user_id = b.user_id
  where v_start_date is null
     or (fp.end_date >= v_start_date and fp.start_date <= v_today_wib);

  -- Fixed KPI 5: feature_adoption_insights
  select count(distinct bi.user_id)::integer
  into v_insight_users
  from public.behavior_insights bi
  where v_start_ts is null or bi.generated_at >= v_start_ts;

  -- Fixed KPI 6: feature_adoption_forecasts
  select count(distinct fr.user_id)::integer
  into v_forecast_users
  from public.forecast_runs fr
  where v_start_ts is null or fr.calculated_at >= v_start_ts;

  -- Mutually exclusive guidance adoption partition (read_only + completed = total)
  with learner_state as (
    select
      lp.user_id,
      bool_or(lp.completion_status = 'completed') as has_completed
    from public.learning_progress lp
    where lp.completion_status in ('read', 'completed')
      and (v_start_ts is null or coalesce(lp.completed_at, lp.updated_at) >= v_start_ts)
    group by lp.user_id
  )
  select
    count(*)::integer,
    count(*) filter (where has_completed)::integer,
    count(*) filter (where not has_completed)::integer
  into v_guidance_total, v_guidance_completed, v_guidance_read_only
  from learner_state;

  v_metrics := jsonb_build_array(
    public._admin_analytics_build_metric('total_accounts', v_total_accounts::numeric, v_total_accounts, v_window, false),
    public._admin_analytics_build_metric('active_users', v_active_users::numeric, v_active_users, v_window, false),
    public._admin_analytics_build_metric('feature_adoption_tracking', v_tracking_users::numeric, v_tracking_users, v_window, false),
    public._admin_analytics_build_metric('feature_adoption_budgets', v_budget_users::numeric, v_budget_users, v_window, false),
    public._admin_analytics_build_metric('feature_adoption_insights', v_insight_users::numeric, v_insight_users, v_window, false),
    public._admin_analytics_build_metric('feature_adoption_forecasts', v_forecast_users::numeric, v_forecast_users, v_window, false)
  );

  v_metrics := v_metrics || public._admin_analytics_apply_partition(
    'feature_adoption_guidance',
    v_guidance_total,
    jsonb_build_array(
      jsonb_build_object('metric', 'guidance_progress_completed', 'count', v_guidance_completed),
      jsonb_build_object('metric', 'guidance_progress_read_only', 'count', v_guidance_read_only)
    ),
    v_window
  );

  -- Dynamic Top-N single-dimension breakdown (P5-D05 Hybrid): account age_group.
  -- Buckets with < 5 distinct users are omitted and set meta.has_suppressed_buckets = true.
  select count(distinct p.id)::integer
  into v_null_age_count
  from public.profiles p
  where (v_start_ts is null or p.created_at >= v_start_ts)
    and nullif(btrim(coalesce(p.age_group, '')), '') is null;

  with age_buckets as (
    select
      lower(btrim(p.age_group)) as bucket_key,
      count(distinct p.id)::integer as bucket_count
    from public.profiles p
    where (v_start_ts is null or p.created_at >= v_start_ts)
      and nullif(btrim(coalesce(p.age_group, '')), '') is not null
    group by lower(btrim(p.age_group))
  )
  select
    count(*) filter (where bucket_count < 5)::integer,
    count(*) filter (where bucket_count >= 5)::integer
  into v_omitted_age_buckets, v_visible_age_buckets
  from age_buckets;

  if v_omitted_age_buckets > 0 then
    v_has_suppressed_buckets := true;
  end if;

  -- Complementary omission safeguard when total_accounts is visible, zero accounts
  -- lack age_group, and exactly 1 non-null age_group bucket was omitted.
  if v_total_accounts >= 5
     and v_null_age_count = 0
     and v_omitted_age_buckets = 1
     and v_visible_age_buckets >= 1 then
    select bucket_key
    into v_victim_age_group
    from (
      select
        lower(btrim(p.age_group)) as bucket_key,
        count(distinct p.id)::integer as bucket_count
      from public.profiles p
      where (v_start_ts is null or p.created_at >= v_start_ts)
        and nullif(btrim(coalesce(p.age_group, '')), '') is not null
      group by lower(btrim(p.age_group))
      having count(distinct p.id) >= 5
    ) vis
    order by vis.bucket_count asc, vis.bucket_key asc
    limit 1;
  end if;

  for v_age_row in
    select
      lower(btrim(p.age_group)) as bucket_key,
      count(distinct p.id)::integer as bucket_count
    from public.profiles p
    where (v_start_ts is null or p.created_at >= v_start_ts)
      and nullif(btrim(coalesce(p.age_group, '')), '') is not null
    group by lower(btrim(p.age_group))
    having count(distinct p.id) >= 5
    order by count(distinct p.id) desc, lower(btrim(p.age_group)) asc
    limit 10
  loop
    if v_victim_age_group is not null and v_age_row.bucket_key = v_victim_age_group then
      v_has_suppressed_buckets := true;
      continue;
    end if;
    v_metrics := v_metrics || jsonb_build_array(
      public._admin_analytics_build_metric(
        'account_age_group:' || v_age_row.bucket_key,
        v_age_row.bucket_count::numeric,
        v_age_row.bucket_count,
        v_window,
        false
      )
    );
  end loop;

  return jsonb_build_object(
    'allowed', true,
    'rate_limit', jsonb_build_object(
      'limit', (v_guard ->> 'limit')::integer,
      'remaining', (v_guard ->> 'remaining')::integer,
      'retry_after_seconds', (v_guard ->> 'retry_after_seconds')::integer,
      'reset_epoch', (v_guard ->> 'reset_epoch')::bigint
    ),
    'correlation_id', v_guard ->> 'correlation_id',
    'data', v_metrics,
    'meta', jsonb_build_object(
      'has_suppressed_buckets', v_has_suppressed_buckets,
      'window', v_window
    )
  );
end;
$$;

revoke all on function public.admin_get_dashboard_overview(text, uuid) from public, anon;
grant execute on function public.admin_get_dashboard_overview(text, uuid) to authenticated;

-- 7. Public SECURITY DEFINER RPC: GET /api/v1/admin/dashboard/learning
create or replace function public.admin_get_dashboard_learning(
  p_window text default 'LAST_30_DAYS',
  p_correlation_id uuid default null
)
returns jsonb
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
declare
  v_window text := coalesce(nullif(btrim(p_window), ''), 'LAST_30_DAYS');
  v_guard jsonb;
  v_now_utc timestamptz;
  v_today_wib date;
  v_start_date date := null;
  v_start_ts timestamptz := null;
  v_guidance_total integer := 0;
  v_guidance_completed integer := 0;
  v_guidance_read_only integer := 0;
  v_rule_budget_exceeded integer := 0;
  v_rule_high_pace integer := 0;
  v_rule_category_spike integer := 0;
  v_insight_total integer := 0;
  v_insight_active integer := 0;
  v_insight_resolved integer := 0;
  v_insight_dismissed integer := 0;
  v_tracking_total integer := 0;
  v_tracking_confirmed integer := 0;
  v_tracking_unconfirmed_only integer := 0;
  v_forecast_total integer := 0;
  v_forecast_high integer := 0;
  v_forecast_medium integer := 0;
  v_forecast_low integer := 0;
  v_forecast_insufficient integer := 0;
  v_omitted_module_buckets integer := 0;
  v_has_suppressed_buckets boolean := false;
  v_metrics jsonb := '[]'::jsonb;
  v_mod_row record;
begin
  v_guard := public._admin_analytics_rate_limit_and_audit('learning', v_window, p_correlation_id);

  if not (v_guard ->> 'allowed')::boolean then
    return jsonb_build_object(
      'allowed', false,
      'rate_limit', jsonb_build_object(
        'limit', (v_guard ->> 'limit')::integer,
        'remaining', (v_guard ->> 'remaining')::integer,
        'retry_after_seconds', (v_guard ->> 'retry_after_seconds')::integer,
        'reset_epoch', (v_guard ->> 'reset_epoch')::bigint
      ),
      'correlation_id', v_guard ->> 'correlation_id',
      'data', '[]'::jsonb,
      'meta', jsonb_build_object(
        'has_suppressed_buckets', false,
        'window', v_window
      )
    );
  end if;

  v_now_utc := (v_guard ->> 'now_utc')::timestamptz;
  v_today_wib := (v_now_utc at time zone 'Asia/Jakarta')::date;

  if v_window = 'LAST_7_DAYS' then
    v_start_date := v_today_wib - 6;
    v_start_ts := (v_start_date::timestamp at time zone 'Asia/Jakarta');
  elsif v_window = 'LAST_30_DAYS' then
    v_start_date := v_today_wib - 29;
    v_start_ts := (v_start_date::timestamp at time zone 'Asia/Jakarta');
  end if;

  -- Partition 1: Guidance learner progress ('read' vs 'completed' only; zero quiz metrics)
  with learner_state as (
    select
      lp.user_id,
      bool_or(lp.completion_status = 'completed') as has_completed
    from public.learning_progress lp
    where lp.completion_status in ('read', 'completed')
      and (v_start_ts is null or coalesce(lp.completed_at, lp.updated_at) >= v_start_ts)
    group by lp.user_id
  )
  select
    count(*)::integer,
    count(*) filter (where has_completed)::integer,
    count(*) filter (where not has_completed)::integer
  into v_guidance_total, v_guidance_completed, v_guidance_read_only
  from learner_state;

  v_metrics := v_metrics || public._admin_analytics_apply_partition(
    'guidance_learners_total',
    v_guidance_total,
    jsonb_build_array(
      jsonb_build_object('metric', 'guidance_learners_completed', 'count', v_guidance_completed),
      jsonb_build_object('metric', 'guidance_learners_read_only', 'count', v_guidance_read_only)
    ),
    v_window
  );

  -- Allowlisted single-dimension behavior insight rule distribution (distinct users per rule)
  select
    count(distinct bi.user_id) filter (where br.rule_key = 'BUDGET_EXCEEDED')::integer,
    count(distinct bi.user_id) filter (where br.rule_key = 'HIGH_SPENDING_PACE')::integer,
    count(distinct bi.user_id) filter (where br.rule_key = 'CATEGORY_SPENDING_SPIKE')::integer
  into v_rule_budget_exceeded, v_rule_high_pace, v_rule_category_spike
  from public.behavior_insights bi
  join public.behavior_rules br on br.id = bi.rule_id
  where v_start_ts is null or bi.generated_at >= v_start_ts;

  v_metrics := v_metrics || jsonb_build_array(
    public._admin_analytics_build_metric('insight_rule_budget_exceeded', v_rule_budget_exceeded::numeric, v_rule_budget_exceeded, v_window, false),
    public._admin_analytics_build_metric('insight_rule_high_spending_pace', v_rule_high_pace::numeric, v_rule_high_pace, v_window, false),
    public._admin_analytics_build_metric('insight_rule_category_spending_spike', v_rule_category_spike::numeric, v_rule_category_spike, v_window, false)
  );

  -- Partition 2: Behavior insight status distribution (mutually exclusive by each user's latest insight in window)
  with latest_insight as (
    select distinct on (bi.user_id)
      bi.user_id,
      upper(btrim(bi.status)) as latest_status
    from public.behavior_insights bi
    where v_start_ts is null or bi.generated_at >= v_start_ts
    order by bi.user_id, bi.generated_at desc, bi.id desc
  )
  select
    count(*)::integer,
    count(*) filter (where latest_status = 'ACTIVE')::integer,
    count(*) filter (where latest_status = 'RESOLVED')::integer,
    count(*) filter (where latest_status = 'DISMISSED')::integer
  into v_insight_total, v_insight_active, v_insight_resolved, v_insight_dismissed
  from latest_insight
  where latest_status in ('ACTIVE', 'RESOLVED', 'DISMISSED');

  v_metrics := v_metrics || public._admin_analytics_apply_partition(
    'insight_users_total',
    v_insight_total,
    jsonb_build_array(
      jsonb_build_object('metric', 'insight_status_active', 'count', v_insight_active),
      jsonb_build_object('metric', 'insight_status_resolved', 'count', v_insight_resolved),
      jsonb_build_object('metric', 'insight_status_dismissed', 'count', v_insight_dismissed)
    ),
    v_window
  );

  -- Partition 3: Tracking data quality distribution (mutually exclusive per user in window)
  with tracking_state as (
    select
      dt.user_id,
      bool_or(dt.status in ('COMPLETE', 'NO_SPENDING', 'DAILY_SUMMARY')) as has_confirmed
    from public.daily_tracking_status dt
    where v_start_date is null or dt.tracking_date >= v_start_date
    group by dt.user_id
  )
  select
    count(*)::integer,
    count(*) filter (where has_confirmed)::integer,
    count(*) filter (where not has_confirmed)::integer
  into v_tracking_total, v_tracking_confirmed, v_tracking_unconfirmed_only
  from tracking_state;

  v_metrics := v_metrics || public._admin_analytics_apply_partition(
    'tracking_users_total',
    v_tracking_total,
    jsonb_build_array(
      jsonb_build_object('metric', 'tracking_quality_confirmed', 'count', v_tracking_confirmed),
      jsonb_build_object('metric', 'tracking_quality_unconfirmed_only', 'count', v_tracking_unconfirmed_only)
    ),
    v_window
  );

  -- Partition 4: Forecast data quality distribution (mutually exclusive by each user's latest run in window)
  with latest_forecast as (
    select distinct on (fr.user_id)
      fr.user_id,
      upper(btrim(fr.data_quality)) as latest_quality
    from public.forecast_runs fr
    where v_start_ts is null or fr.calculated_at >= v_start_ts
    order by fr.user_id, fr.calculated_at desc, fr.id desc
  )
  select
    count(*)::integer,
    count(*) filter (where latest_quality = 'HIGH')::integer,
    count(*) filter (where latest_quality = 'MEDIUM')::integer,
    count(*) filter (where latest_quality = 'LOW')::integer,
    count(*) filter (where latest_quality = 'INSUFFICIENT')::integer
  into v_forecast_total, v_forecast_high, v_forecast_medium, v_forecast_low, v_forecast_insufficient
  from latest_forecast
  where latest_quality in ('HIGH', 'MEDIUM', 'LOW', 'INSUFFICIENT');

  v_metrics := v_metrics || public._admin_analytics_apply_partition(
    'forecast_users_total',
    v_forecast_total,
    jsonb_build_array(
      jsonb_build_object('metric', 'forecast_quality_high', 'count', v_forecast_high),
      jsonb_build_object('metric', 'forecast_quality_medium', 'count', v_forecast_medium),
      jsonb_build_object('metric', 'forecast_quality_low', 'count', v_forecast_low),
      jsonb_build_object('metric', 'forecast_quality_insufficient', 'count', v_forecast_insufficient)
    ),
    v_window
  );

  -- Dynamic Top-N breakdown (P5-D05 Hybrid): published guidance modules with >= 5 distinct learners.
  with module_buckets as (
    select
      m.id as module_id,
      count(distinct lp.user_id)::integer as learner_count
    from public.learning_progress lp
    join public.lessons l on l.id = lp.lesson_id
    join public.learning_modules m on m.id = l.module_id
    where m.is_published = true
      and lp.completion_status in ('read', 'completed')
      and (v_start_ts is null or coalesce(lp.completed_at, lp.updated_at) >= v_start_ts)
    group by m.id
  )
  select count(*) filter (where learner_count < 5)::integer
  into v_omitted_module_buckets
  from module_buckets;

  if v_omitted_module_buckets > 0 then
    v_has_suppressed_buckets := true;
  end if;

  for v_mod_row in
    select
      m.id as module_id,
      count(distinct lp.user_id)::integer as learner_count
    from public.learning_progress lp
    join public.lessons l on l.id = lp.lesson_id
    join public.learning_modules m on m.id = l.module_id
    where m.is_published = true
      and lp.completion_status in ('read', 'completed')
      and (v_start_ts is null or coalesce(lp.completed_at, lp.updated_at) >= v_start_ts)
    group by m.id
    having count(distinct lp.user_id) >= 5
    order by count(distinct lp.user_id) desc, m.id asc
    limit 10
  loop
    v_metrics := v_metrics || jsonb_build_array(
      public._admin_analytics_build_metric(
        'guidance_module_learners:' || v_mod_row.module_id::text,
        v_mod_row.learner_count::numeric,
        v_mod_row.learner_count,
        v_window,
        false
      )
    );
  end loop;

  return jsonb_build_object(
    'allowed', true,
    'rate_limit', jsonb_build_object(
      'limit', (v_guard ->> 'limit')::integer,
      'remaining', (v_guard ->> 'remaining')::integer,
      'retry_after_seconds', (v_guard ->> 'retry_after_seconds')::integer,
      'reset_epoch', (v_guard ->> 'reset_epoch')::bigint
    ),
    'correlation_id', v_guard ->> 'correlation_id',
    'data', v_metrics,
    'meta', jsonb_build_object(
      'has_suppressed_buckets', v_has_suppressed_buckets,
      'window', v_window
    )
  );
end;
$$;

revoke all on function public.admin_get_dashboard_learning(text, uuid) from public, anon;
grant execute on function public.admin_get_dashboard_learning(text, uuid) to authenticated;
