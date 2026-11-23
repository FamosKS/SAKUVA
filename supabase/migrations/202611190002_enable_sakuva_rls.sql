alter table public.profiles enable row level security;
alter table public.consent_records enable row level security;
alter table public.financial_periods enable row level security;
alter table public.categories enable row level security;
alter table public.income_transactions enable row level security;
alter table public.expense_transactions enable row level security;
alter table public.daily_expense_summaries enable row level security;
alter table public.daily_tracking_status enable row level security;
alter table public.transaction_templates enable row level security;
alter table public.budgets enable row level security;
alter table public.behavior_rules enable row level security;
alter table public.behavior_insights enable row level security;
alter table public.forecast_runs enable row level security;
alter table public.learning_modules enable row level security;
alter table public.lessons enable row level security;
alter table public.quiz_questions enable row level security;
alter table public.quiz_attempts enable row level security;
alter table public.learning_progress enable row level security;
alter table public.admin_audit_logs enable row level security;

create policy profiles_owner_all on public.profiles
  for all to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

create policy consent_owner_all on public.consent_records
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy periods_owner_all on public.financial_periods
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy categories_read on public.categories
  for select to authenticated
  using (user_id is null or (select auth.uid()) = user_id);

create policy categories_owner_insert on public.categories
  for insert to authenticated
  with check (user_id is not null and (select auth.uid()) = user_id);

create policy categories_owner_update on public.categories
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy categories_owner_delete on public.categories
  for delete to authenticated
  using ((select auth.uid()) = user_id);

create policy income_owner_all on public.income_transactions
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy expense_owner_all on public.expense_transactions
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy daily_summary_owner_all on public.daily_expense_summaries
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy daily_tracking_owner_all on public.daily_tracking_status
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy template_owner_all on public.transaction_templates
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy budget_owner_all on public.budgets
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy behavior_rules_active_read on public.behavior_rules
  for select to authenticated
  using (is_active);

create policy behavior_insights_owner_all on public.behavior_insights
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy forecast_owner_all on public.forecast_runs
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy learning_modules_published_read on public.learning_modules
  for select to authenticated
  using (is_published);

create policy lessons_published_read on public.lessons
  for select to authenticated
  using (
    exists (
      select 1
      from public.learning_modules m
      where m.id = module_id and m.is_published
    )
  );

create policy quiz_attempts_owner_all on public.quiz_attempts
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy learning_progress_owner_all on public.learning_progress
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create or replace function public.is_trusted_admin()
returns boolean
language sql
stable
set search_path = pg_catalog, public
as $$
  select coalesce(
    (auth.jwt() -> 'app_metadata' ->> 'role') = 'admin',
    false
  );
$$;

create policy content_admin_all on public.learning_modules
  for all to authenticated
  using (public.is_trusted_admin())
  with check (public.is_trusted_admin());

create policy lessons_admin_all on public.lessons
  for all to authenticated
  using (public.is_trusted_admin())
  with check (public.is_trusted_admin());

create policy quiz_admin_all on public.quiz_questions
  for all to authenticated
  using (public.is_trusted_admin())
  with check (public.is_trusted_admin());

create policy behavior_rules_admin_all on public.behavior_rules
  for all to authenticated
  using (public.is_trusted_admin())
  with check (public.is_trusted_admin());

create policy audit_admin_select on public.admin_audit_logs
  for select to authenticated
  using (public.is_trusted_admin());
