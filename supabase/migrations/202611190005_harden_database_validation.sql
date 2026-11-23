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
    if not (v_answer ? 'question_id')
       or not (v_answer ? 'selected_option')
       or jsonb_typeof(v_answer->'selected_option') <> 'number' then
      raise exception 'selected_option out of range';
    end if;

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

create or replace function public.prevent_tracking_status_conflict()
returns trigger
language plpgsql
security invoker
set search_path = pg_catalog, public
as $$
declare
  v_user_id uuid;
  v_date date;
begin
  v_user_id := coalesce(new.user_id, old.user_id);
  v_date := coalesce(new.tracking_date, old.tracking_date);
  perform public.tracking_advisory_lock(v_user_id, v_date);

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
  elsif new.status in ('NO_SPENDING', 'INCOMPLETE', 'UNKNOWN') then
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
  end if;

  return new;
end;
$$;

create trigger tracking_status_conflict_trigger
before insert or update on public.daily_tracking_status
for each row execute function public.prevent_tracking_status_conflict();
