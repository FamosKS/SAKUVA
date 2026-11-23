create or replace view public.quiz_questions_public
with (security_barrier = true) as
select q.id, q.lesson_id, q.question, q.options
from public.quiz_questions q
join public.lessons l on l.id = q.lesson_id
join public.learning_modules m on m.id = l.module_id
where m.is_published;

revoke all on table public.quiz_questions from anon, authenticated;
grant select on table public.quiz_questions to postgres;
grant select on public.quiz_questions_public to anon, authenticated;

create or replace function public.tracking_advisory_lock(p_user_id uuid, p_tracking_date date)
returns void
language sql
volatile
set search_path = pg_catalog, public
as $$
  select pg_advisory_xact_lock(hashtextextended(p_user_id::text || ':' || p_tracking_date::text, 0));
$$;

create or replace function public.transition_daily_tracking_status(
  p_period_id uuid,
  p_tracking_date date,
  p_status public.tracking_status
)
returns public.daily_tracking_status
language plpgsql
security invoker
set search_path = pg_catalog, public
as $$
declare
  v_user_id uuid;
  v_period_user_id uuid;
  v_row public.daily_tracking_status%rowtype;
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

  select * into v_row
  from public.daily_tracking_status
  where user_id = v_user_id and tracking_date = p_tracking_date
  for update;

  if p_status = 'DAILY_SUMMARY' then
    if exists (
      select 1
      from public.expense_transactions
      where user_id = v_user_id
        and transaction_date = p_tracking_date
    ) then
      raise exception 'detail_to_summary_requires_separate_archival_approval';
    end if;
  elsif p_status in ('COMPLETE', 'NO_SPENDING') then
    delete from public.daily_expense_summaries
    where user_id = v_user_id
      and tracking_date = p_tracking_date;
  elsif p_status in ('INCOMPLETE', 'UNKNOWN') then
    delete from public.daily_expense_summaries
    where user_id = v_user_id
      and tracking_date = p_tracking_date;
  end if;

  insert into public.daily_tracking_status(
    user_id, period_id, tracking_date, status, confirmed_at
  )
  values (
    v_user_id,
    p_period_id,
    p_tracking_date,
    p_status,
    case
      when p_status in ('INCOMPLETE', 'UNKNOWN') then null
      else now()
    end
  )
  on conflict (user_id, tracking_date)
  do update set
    period_id = excluded.period_id,
    status = excluded.status,
    confirmed_at = excluded.confirmed_at
  returning * into v_row;

  return v_row;
end;
$$;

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
  v_row public.daily_expense_summaries%rowtype;
begin
  v_user_id := auth.uid();
  if v_user_id is null then
    raise exception 'authentication required';
  end if;

  perform public.tracking_advisory_lock(v_user_id, p_tracking_date);

  if exists (
    select 1
    from public.expense_transactions
    where user_id = v_user_id
      and transaction_date = p_tracking_date
  ) then
    raise exception 'daily_summary_and_detail_conflict';
  end if;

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
  set status = 'DAILY_SUMMARY', confirmed_at = now()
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
  v_date date;
begin
  v_user_id := coalesce(auth.uid(), coalesce(new.user_id, old.user_id));
  v_date := coalesce(new.transaction_date, old.transaction_date);
  perform public.tracking_advisory_lock(v_user_id, v_date);

  if tg_op = 'DELETE' then
    return old;
  end if;

  if exists (
    select 1
    from public.daily_expense_summaries
    where user_id = v_user_id
      and tracking_date = v_date
  ) then
    raise exception 'daily_summary_and_detail_conflict';
  end if;

  if exists (
    select 1
    from public.daily_tracking_status
    where user_id = v_user_id
      and tracking_date = v_date
      and status = 'DAILY_SUMMARY'
  ) then
    raise exception 'daily_summary_and_detail_conflict';
  end if;

  return new;
end;
$$;

create trigger expense_summary_conflict_trigger
before insert or update or delete on public.expense_transactions
for each row execute function public.prevent_expense_summary_conflict();

create or replace function public.prevent_summary_detail_conflict()
returns trigger
language plpgsql
security invoker
set search_path = pg_catalog, public
as $$
declare
  v_user_id uuid;
  v_date date;
begin
  v_user_id := coalesce(auth.uid(), coalesce(new.user_id, old.user_id));
  v_date := coalesce(new.tracking_date, old.tracking_date);
  perform public.tracking_advisory_lock(v_user_id, v_date);

  if tg_op = 'DELETE' then
    return old;
  end if;

  if exists (
    select 1
    from public.expense_transactions
    where user_id = v_user_id
      and transaction_date = v_date
  ) then
    raise exception 'daily_summary_and_detail_conflict';
  end if;

  if exists (
    select 1
    from public.daily_tracking_status
    where user_id = v_user_id
      and tracking_date = v_date
      and status in ('COMPLETE', 'NO_SPENDING')
  ) then
    raise exception 'daily_summary_and_detail_conflict';
  end if;

  return new;
end;
$$;

create trigger summary_detail_conflict_trigger
before insert or update or delete on public.daily_expense_summaries
for each row execute function public.prevent_summary_detail_conflict();

create or replace function public.validate_category_owner()
returns trigger
language plpgsql
security invoker
set search_path = pg_catalog, public
as $$
declare
  v_category_user_id uuid;
begin
  if tg_table_name = 'budgets' and new.category_id is null then
    return new;
  end if;

  select user_id
  into v_category_user_id
  from public.categories
  where id = new.category_id;

  if not found then
    raise exception 'category not found';
  end if;

  if v_category_user_id is not null
     and v_category_user_id <> new.user_id then
    raise exception 'category ownership mismatch';
  end if;

  return new;
end;
$$;

create trigger income_category_owner_trigger
before insert or update on public.income_transactions
for each row execute function public.validate_category_owner();

create trigger expense_category_owner_trigger
before insert or update on public.expense_transactions
for each row execute function public.validate_category_owner();

create trigger template_category_owner_trigger
before insert or update on public.transaction_templates
for each row execute function public.validate_category_owner();

create trigger budget_category_owner_trigger
before insert or update on public.budgets
for each row execute function public.validate_category_owner();

create or replace function public.submit_quiz_lesson(
  p_lesson_id uuid,
  p_answers jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
declare
  v_user_id uuid;
  v_answer jsonb;
  v_question_id uuid;
  v_selected integer;
  v_correct integer;
  v_explanation text;
  v_is_correct boolean;
  v_score integer := 0;
  v_evaluations jsonb := '[]'::jsonb;
begin
  v_user_id := auth.uid();
  if v_user_id is null then
    raise exception 'authentication required';
  end if;

  if p_answers is null
     or jsonb_typeof(p_answers) <> 'array'
     or jsonb_array_length(p_answers) < 3
     or jsonb_array_length(p_answers) > 5 then
    raise exception 'invalid quiz answer list';
  end if;

  if not exists (
    select 1
    from public.lessons l
    join public.learning_modules m on m.id = l.module_id
    where l.id = p_lesson_id
      and m.is_published
  ) then
    raise exception 'lesson unavailable';
  end if;

  for v_answer in select value from jsonb_array_elements(p_answers)
  loop
    v_question_id := (v_answer->>'question_id')::uuid;
    v_selected := (v_answer->>'selected_option')::integer;

    select q.correct_option, q.explanation
    into v_correct, v_explanation
    from public.quiz_questions q
    where q.id = v_question_id
      and q.lesson_id = p_lesson_id;

    if not found then
      raise exception 'quiz question does not belong to lesson';
    end if;

    if v_selected < 0
       or v_selected >= jsonb_array_length(
         (select options from public.quiz_questions where id = v_question_id)
       ) then
      raise exception 'selected_option out of range';
    end if;

    v_is_correct := v_selected = v_correct;
    if v_is_correct then
      v_score := v_score + 1;
    end if;

    v_evaluations := v_evaluations || jsonb_build_object(
      'question_id', v_question_id,
      'is_correct', v_is_correct,
      'correct_option', v_correct,
      'explanation', v_explanation
    );
  end loop;

  insert into public.quiz_attempts(
    user_id, lesson_id, score, completed_at
  )
  values (v_user_id, p_lesson_id, v_score, now());

  return jsonb_build_object(
    'lesson_id', p_lesson_id,
    'score', v_score,
    'completed_at', now(),
    'evaluations', v_evaluations
  );
end;
$$;

revoke all on function public.submit_quiz_lesson(uuid, jsonb) from public;
grant execute on function public.submit_quiz_lesson(uuid, jsonb) to authenticated;

create or replace view public.quiz_questions_public
with (security_barrier = true) as
select q.id, q.lesson_id, q.question, q.options
from public.quiz_questions q
join public.lessons l on l.id = q.lesson_id
join public.learning_modules m on m.id = l.module_id
where m.is_published;

revoke all on table public.quiz_questions from anon, authenticated;
grant select on table public.quiz_questions to postgres;

create or replace function public.prevent_admin_audit_mutation()
returns trigger
language plpgsql
security invoker
set search_path = pg_catalog, public
as $$
begin
  raise exception 'admin_audit_logs is immutable';
end;
$$;

create trigger prevent_admin_audit_mutation
before update or delete on public.admin_audit_logs
for each row execute function public.prevent_admin_audit_mutation();

revoke insert, update, delete on table public.admin_audit_logs
from anon, authenticated;

create or replace function public.write_admin_audit_from_trigger()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
declare
  v_admin_id uuid;
  v_resource_id uuid;
begin
  if coalesce((auth.jwt() -> 'app_metadata' ->> 'role') = 'admin', false) is false then
    raise exception 'trusted admin role required';
  end if;

  v_admin_id := auth.uid();
  if v_admin_id is null then
    raise exception 'authenticated admin required';
  end if;

  if tg_op = 'DELETE' then
    v_resource_id := old.id;
  else
    v_resource_id := new.id;
  end if;

  insert into public.admin_audit_logs(
    admin_id, action, resource_type, resource_id, created_at
  )
  values (
    v_admin_id,
    tg_op,
    tg_table_name,
    v_resource_id,
    now()
  );

  if tg_op = 'DELETE' then
    return old;
  end if;
  return new;
end;
$$;

create trigger learning_modules_admin_audit
after insert or update or delete on public.learning_modules
for each row execute function public.write_admin_audit_from_trigger();

create trigger lessons_admin_audit
after insert or update or delete on public.lessons
for each row execute function public.write_admin_audit_from_trigger();

create trigger quiz_questions_admin_audit
after insert or update or delete on public.quiz_questions
for each row execute function public.write_admin_audit_from_trigger();

create trigger behavior_rules_admin_audit
after insert or update or delete on public.behavior_rules
for each row execute function public.write_admin_audit_from_trigger();
