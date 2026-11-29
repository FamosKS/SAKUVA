-- M-03: Daily Tracking hardening (P11-D04 Option A)
-- 1. Fix create_daily_summary ordering for 0-expense NO_SPENDING/COMPLETE -> DAILY_SUMMARY.
-- 2. Acquire dual-date tracking_advisory_lock in deterministic ascending order on UPDATE date changes.
-- 3. Prevent direct expense INSERT/UPDATE on NO_SPENDING dates.
-- 4. Prevent orphan DAILY_SUMMARY status after direct DELETE/date-UPDATE on daily_expense_summaries.
-- 5. Allow partial expense_transactions under INCOMPLETE/UNKNOWN while preserving anti-double-counting.

create or replace function public.create_daily_summary(
  p_period_id uuid,
  p_tracking_date date,
  p_total_amount bigint,
  p_note text
)
returns public.daily_expense_summaries
language plpgsql
security invoker
set search_path = pg_catalog, public
as $$
declare
  v_user_id uuid;
  v_period_user_id uuid;
  v_row public.daily_expense_summaries%rowtype;
begin
  v_user_id := auth.uid();
  if v_user_id is null then
    raise exception 'authentication required';
  end if;

  select user_id into v_period_user_id
  from public.financial_periods
  where id = p_period_id;

  if v_period_user_id is null or v_period_user_id <> v_user_id then
    raise exception 'period ownership mismatch';
  end if;

  perform public.tracking_advisory_lock(v_user_id, p_tracking_date);

  perform 1
  from public.daily_tracking_status
  where user_id = v_user_id
    and tracking_date = p_tracking_date
  for update;

  if exists (
    select 1
    from public.expense_transactions
    where user_id = v_user_id
      and transaction_date = p_tracking_date
  ) then
    raise exception 'daily_summary_and_detail_conflict';
  end if;

  -- Clear 0-expense COMPLETE/NO_SPENDING status atomically inside the lock
  -- before inserting the daily summary so summary_detail_conflict_trigger
  -- allows this RPC transition while continuing to block direct summary writes.
  update public.daily_tracking_status
  set status = 'UNKNOWN',
      confirmed_at = null
  where user_id = v_user_id
    and tracking_date = p_tracking_date
    and status in ('COMPLETE', 'NO_SPENDING');

  insert into public.daily_expense_summaries(
    user_id, period_id, tracking_date, total_amount, note
  )
  values (
    v_user_id, p_period_id, p_tracking_date, p_total_amount, p_note
  )
  on conflict (user_id, tracking_date)
  do update set
    period_id = excluded.period_id,
    total_amount = excluded.total_amount,
    note = excluded.note
  returning * into v_row;

  update public.daily_tracking_status
  set period_id = p_period_id,
      status = 'DAILY_SUMMARY',
      confirmed_at = now()
  where user_id = v_user_id
    and tracking_date = p_tracking_date;

  if not found then
    insert into public.daily_tracking_status(
      user_id, period_id, tracking_date, status, confirmed_at
    )
    values (
      v_user_id, p_period_id, p_tracking_date, 'DAILY_SUMMARY', now()
    );
  end if;

  return v_row;
end;
$$;

create or replace function public.prevent_expense_summary_conflict()
returns trigger
language plpgsql
security invoker
set search_path = pg_catalog, public
as $$
declare
  v_user_id uuid;
  v_first_date date;
  v_second_date date;
begin
  v_user_id := coalesce(new.user_id, old.user_id);

  if tg_op = 'UPDATE' and old.transaction_date is distinct from new.transaction_date then
    v_first_date := least(old.transaction_date, new.transaction_date);
    v_second_date := greatest(old.transaction_date, new.transaction_date);
    perform public.tracking_advisory_lock(v_user_id, v_first_date);
    perform public.tracking_advisory_lock(v_user_id, v_second_date);
  else
    perform public.tracking_advisory_lock(
      v_user_id,
      coalesce(new.transaction_date, old.transaction_date)
    );
  end if;

  if tg_op = 'DELETE' then
    return old;
  end if;

  if exists (
    select 1
    from public.daily_expense_summaries
    where user_id = v_user_id
      and tracking_date = new.transaction_date
  ) then
    raise exception 'daily_summary_and_detail_conflict';
  end if;

  if exists (
    select 1
    from public.daily_tracking_status
    where user_id = v_user_id
      and tracking_date = new.transaction_date
      and status = 'DAILY_SUMMARY'
  ) then
    raise exception 'daily_summary_and_detail_conflict';
  end if;

  if exists (
    select 1
    from public.daily_tracking_status
    where user_id = v_user_id
      and tracking_date = new.transaction_date
      and status = 'NO_SPENDING'
  ) then
    raise exception 'no_spending_and_detail_conflict';
  end if;

  return new;
end;
$$;

create or replace function public.prevent_summary_detail_conflict()
returns trigger
language plpgsql
security invoker
set search_path = pg_catalog, public
as $$
declare
  v_user_id uuid;
  v_first_date date;
  v_second_date date;
begin
  v_user_id := coalesce(new.user_id, old.user_id);

  if tg_op = 'UPDATE' and old.tracking_date is distinct from new.tracking_date then
    v_first_date := least(old.tracking_date, new.tracking_date);
    v_second_date := greatest(old.tracking_date, new.tracking_date);
    perform public.tracking_advisory_lock(v_user_id, v_first_date);
    perform public.tracking_advisory_lock(v_user_id, v_second_date);
  else
    perform public.tracking_advisory_lock(
      v_user_id,
      coalesce(new.tracking_date, old.tracking_date)
    );
  end if;

  if tg_op = 'DELETE' then
    return old;
  end if;

  if exists (
    select 1
    from public.expense_transactions
    where user_id = v_user_id
      and transaction_date = new.tracking_date
  ) then
    raise exception 'daily_summary_and_detail_conflict';
  end if;

  if exists (
    select 1
    from public.daily_tracking_status
    where user_id = v_user_id
      and tracking_date = new.tracking_date
      and status in ('COMPLETE', 'NO_SPENDING')
  ) then
    raise exception 'daily_summary_and_detail_conflict';
  end if;

  return new;
end;
$$;

create or replace function public.prevent_tracking_status_conflict()
returns trigger
language plpgsql
security invoker
set search_path = pg_catalog, public
as $$
declare
  v_user_id uuid;
  v_first_date date;
  v_second_date date;
begin
  v_user_id := coalesce(new.user_id, old.user_id);

  if tg_op = 'UPDATE' and old.tracking_date is distinct from new.tracking_date then
    v_first_date := least(old.tracking_date, new.tracking_date);
    v_second_date := greatest(old.tracking_date, new.tracking_date);
    perform public.tracking_advisory_lock(v_user_id, v_first_date);
    perform public.tracking_advisory_lock(v_user_id, v_second_date);
  else
    perform public.tracking_advisory_lock(
      v_user_id,
      coalesce(new.tracking_date, old.tracking_date)
    );
  end if;

  if new.status = 'DAILY_SUMMARY' then
    if not exists (
      select 1
      from public.daily_expense_summaries
      where user_id = new.user_id
        and tracking_date = new.tracking_date
    ) then
      raise exception 'daily_summary_requires_summary_record';
    end if;

    if exists (
      select 1
      from public.expense_transactions
      where user_id = new.user_id
        and transaction_date = new.tracking_date
    ) then
      raise exception 'daily_summary_and_detail_conflict';
    end if;
  elsif new.status = 'COMPLETE' then
    if exists (
      select 1
      from public.daily_expense_summaries
      where user_id = new.user_id
        and tracking_date = new.tracking_date
    ) then
      raise exception 'daily_summary_and_detail_conflict';
    end if;
  elsif new.status = 'NO_SPENDING' then
    if exists (
      select 1
      from public.daily_expense_summaries
      where user_id = new.user_id
        and tracking_date = new.tracking_date
    ) or exists (
      select 1
      from public.expense_transactions
      where user_id = new.user_id
        and transaction_date = new.tracking_date
    ) then
      raise exception 'tracking_status_has_financial_detail';
    end if;
  elsif new.status in ('INCOMPLETE', 'UNKNOWN') then
    -- P11-D04 Option A: partial expense_transactions are permitted under
    -- INCOMPLETE/UNKNOWN (excluded from SMA-7 confirmed days), while
    -- daily_expense_summaries remain forbidden.
    if exists (
      select 1
      from public.daily_expense_summaries
      where user_id = new.user_id
        and tracking_date = new.tracking_date
    ) then
      raise exception 'daily_summary_and_detail_conflict';
    end if;
  end if;

  return new;
end;
$$;

create or replace function public.prevent_orphan_daily_summary_status()
returns trigger
language plpgsql
security invoker
set search_path = pg_catalog, public
as $$
begin
  perform public.tracking_advisory_lock(old.user_id, old.tracking_date);

  if exists (
    select 1
    from public.daily_tracking_status
    where user_id = old.user_id
      and tracking_date = old.tracking_date
      and status = 'DAILY_SUMMARY'
  ) and not exists (
    select 1
    from public.daily_expense_summaries
    where user_id = old.user_id
      and tracking_date = old.tracking_date
  ) then
    raise exception 'daily_summary_requires_summary_record';
  end if;

  return null;
end;
$$;

drop trigger if exists prevent_orphan_daily_summary_status_trigger
  on public.daily_expense_summaries;

create constraint trigger prevent_orphan_daily_summary_status_trigger
after delete or update of tracking_date on public.daily_expense_summaries
deferrable initially deferred
for each row execute function public.prevent_orphan_daily_summary_status();
