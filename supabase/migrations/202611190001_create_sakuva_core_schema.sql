create extension if not exists pgcrypto;



create type public.tracking_status as enum (
  'COMPLETE',
  'NO_SPENDING',
  'DAILY_SUMMARY',
  'INCOMPLETE',
  'UNKNOWN'
);

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  education_level text,
  age_group text,
  created_at timestamptz not null default now()
);

create table public.consent_records (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  consent_type text not null,
  status text not null,
  policy_version text not null,
  recorded_at timestamptz not null default now()
);
create index consent_records_owner_recorded_idx on public.consent_records(user_id, recorded_at);

create table public.financial_periods (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  start_date date not null,
  end_date date not null,
  opening_balance bigint not null default 0,
  status text not null default 'ACTIVE',
  constraint financial_period_dates_check check (end_date >= start_date),
  constraint financial_period_owner_unique unique (id, user_id)
);
create index financial_periods_owner_dates_idx on public.financial_periods(user_id, start_date, end_date);

create table public.categories (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete cascade,
  name text not null,
  transaction_type text not null,
  is_active boolean not null default true,
  constraint categories_owner_unique unique (id, user_id),
  constraint categories_transaction_type_check check (transaction_type in ('INCOME', 'EXPENSE'))
);
create index categories_owner_idx on public.categories(user_id);

create or replace function public.category_is_available(p_category_id uuid, p_user_id uuid)
returns boolean
language sql
stable
set search_path = pg_catalog, public
as $$
  select exists (
    select 1
    from public.categories c
    where c.id = p_category_id
      and (c.user_id is null or c.user_id = p_user_id)
  );
$$;

create table public.income_transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  period_id uuid not null,
  category_id uuid not null,
  amount bigint not null check (amount > 0),
  transaction_date date not null,
  note text,
  created_at timestamptz not null default now(),
  constraint income_period_owner_fk foreign key (period_id, user_id)
    references public.financial_periods(id, user_id)
);
create index income_owner_date_idx on public.income_transactions(user_id, transaction_date);
create index income_owner_period_idx on public.income_transactions(user_id, period_id);

create table public.expense_transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  period_id uuid not null,
  category_id uuid not null,
  amount bigint not null check (amount > 0),
  transaction_date date not null,
  note text,
  entry_mode text not null default 'QUICK_ADD',
  created_at timestamptz not null default now(),
  constraint expense_period_owner_fk foreign key (period_id, user_id)
    references public.financial_periods(id, user_id)
);
create index expense_owner_date_idx on public.expense_transactions(user_id, transaction_date);
create index expense_owner_period_idx on public.expense_transactions(user_id, period_id);
create index expense_period_category_idx on public.expense_transactions(period_id, category_id);

create table public.daily_expense_summaries (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  period_id uuid not null,
  tracking_date date not null,
  total_amount bigint not null check (total_amount >= 0),
  note text,
  constraint daily_summary_period_owner_fk foreign key (period_id, user_id)
    references public.financial_periods(id, user_id),
  constraint daily_summary_owner_date_unique unique (user_id, tracking_date)
);
create index daily_summary_owner_date_idx on public.daily_expense_summaries(user_id, tracking_date);

create table public.daily_tracking_status (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  period_id uuid not null,
  tracking_date date not null,
  status public.tracking_status not null,
  confirmed_at timestamptz,
  constraint daily_tracking_period_owner_fk foreign key (period_id, user_id)
    references public.financial_periods(id, user_id),
  constraint daily_tracking_owner_date_unique unique (user_id, tracking_date),
  constraint daily_tracking_confirmed_check check (
    ((status in ('INCOMPLETE', 'UNKNOWN')) and confirmed_at is null)
    or ((status not in ('INCOMPLETE', 'UNKNOWN')) and confirmed_at is not null)
  )
);
create index daily_tracking_owner_date_idx on public.daily_tracking_status(user_id, tracking_date);

create table public.transaction_templates (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  normalized_name text not null,
  category_id uuid not null,
  suggested_amount bigint check (suggested_amount is null or suggested_amount > 0),
  last_used_at timestamptz,
  use_count integer not null default 0 check (use_count >= 0),
  constraint transaction_template_owner_name_unique unique (user_id, normalized_name)
);

create table public.budgets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  period_id uuid not null,
  category_id uuid,
  budget_amount bigint not null check (budget_amount > 0),
  constraint budget_period_owner_fk foreign key (period_id, user_id)
    references public.financial_periods(id, user_id)
);
create unique index budgets_period_category_unique
  on public.budgets(period_id, category_id)
  where category_id is not null;
create unique index budgets_total_unique
  on public.budgets(period_id)
  where category_id is null;

create table public.behavior_rules (
  id uuid primary key default gen_random_uuid(),
  rule_key text not null unique,
  parameters jsonb not null default '{}'::jsonb,
  version text not null,
  is_active boolean not null default true
);

create table public.behavior_insights (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  rule_id uuid not null references public.behavior_rules(id),
  period_id uuid not null,
  severity text not null,
  status text not null,
  metric_snapshot jsonb not null,
  fingerprint text not null,
  generated_at timestamptz not null default now(),
  constraint insight_period_owner_fk foreign key (period_id, user_id)
    references public.financial_periods(id, user_id)
);
create index behavior_insights_owner_period_idx on public.behavior_insights(user_id, period_id);

create table public.forecast_runs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  period_id uuid not null,
  as_of_date date not null,
  result jsonb not null,
  data_quality text not null,
  algorithm_version text not null,
  calculated_at timestamptz not null default now(),
  constraint forecast_period_owner_fk foreign key (period_id, user_id)
    references public.financial_periods(id, user_id)
);
create index forecast_owner_period_date_idx on public.forecast_runs(user_id, period_id, as_of_date);

create table public.learning_modules (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text,
  is_published boolean not null default false,
  created_at timestamptz not null default now()
);
create index learning_modules_published_idx on public.learning_modules(is_published, created_at);

create table public.lessons (
  id uuid primary key default gen_random_uuid(),
  module_id uuid not null references public.learning_modules(id) on delete cascade,
  title text not null,
  content text not null,
  sequence_number integer not null check (sequence_number >= 1)
);
create index lessons_module_sequence_idx on public.lessons(module_id, sequence_number);

create table public.quiz_questions (
  id uuid primary key default gen_random_uuid(),
  lesson_id uuid not null references public.lessons(id) on delete cascade,
  question text not null,
  options jsonb not null,
  correct_option integer not null check (correct_option >= 0),
  explanation text not null
);
create index quiz_questions_lesson_idx on public.quiz_questions(lesson_id);

create table public.quiz_attempts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  lesson_id uuid not null references public.lessons(id),
  score integer not null check (score >= 0),
  completed_at timestamptz not null default now()
);
create index quiz_attempts_owner_lesson_idx on public.quiz_attempts(user_id, lesson_id);

create table public.learning_progress (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  lesson_id uuid not null references public.lessons(id),
  completion_status text not null,
  completed_at timestamptz,
  constraint learning_progress_owner_lesson_unique unique (user_id, lesson_id)
);

create table public.admin_audit_logs (
  id uuid primary key default gen_random_uuid(),
  admin_id uuid not null references auth.users(id),
  action text not null,
  resource_type text not null,
  resource_id uuid,
  created_at timestamptz not null default now()
);
create index admin_audit_admin_created_idx on public.admin_audit_logs(admin_id, created_at);
create index admin_audit_resource_idx on public.admin_audit_logs(resource_type, resource_id);
