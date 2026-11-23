begin;

create extension if not exists pgtap;

select plan(33);

select has_table('public', 'profiles', 'profiles table exists');
select has_table('public', 'consent_records', 'consent_records table exists');
select has_table('public', 'financial_periods', 'financial_periods table exists');
select has_table('public', 'categories', 'categories table exists');
select has_table('public', 'income_transactions', 'income_transactions table exists');
select has_table('public', 'expense_transactions', 'expense_transactions table exists');
select has_table('public', 'daily_expense_summaries', 'daily_expense_summaries table exists');
select has_table('public', 'daily_tracking_status', 'daily_tracking_status table exists');
select has_table('public', 'transaction_templates', 'transaction_templates table exists');
select has_table('public', 'budgets', 'budgets table exists');
select has_table('public', 'behavior_rules', 'behavior_rules table exists');
select has_table('public', 'behavior_insights', 'behavior_insights table exists');
select has_table('public', 'forecast_runs', 'forecast_runs table exists');
select has_table('public', 'learning_modules', 'learning_modules table exists');
select has_table('public', 'lessons', 'lessons table exists');
select has_table('public', 'quiz_questions', 'quiz_questions table exists');
select has_table('public', 'quiz_attempts', 'quiz_attempts table exists');
select has_table('public', 'learning_progress', 'learning_progress table exists');
select has_table('public', 'admin_audit_logs', 'admin_audit_logs table exists');
select has_view('public', 'quiz_questions_public', 'answer-redacted quiz view exists');

select has_function('public', 'submit_quiz_lesson', array['uuid', 'jsonb'], 'restricted quiz RPC exists');
select has_function('public', 'transition_daily_tracking_status', array['uuid', 'date', 'public.tracking_status'], 'tracking transition function exists');
select has_function('public', 'create_daily_summary', array['uuid', 'date', 'bigint', 'text'], 'daily summary function exists');

select has_type('public', 'tracking_status', 'tracking status enum exists');
select is((select enum_range(NULL::public.tracking_status)::text),
          '{COMPLETE,NO_SPENDING,DAILY_SUMMARY,INCOMPLETE,UNKNOWN}', 'five documented tracking statuses');

select has_column('public', 'expense_transactions', 'amount', 'expense amount exists');
select col_type_is('public', 'expense_transactions', 'amount', 'bigint', 'expense amount is BIGINT');
select col_type_is('public', 'expense_transactions', 'transaction_date', 'date', 'expense date is DATE');
select col_type_is('public', 'expense_transactions', 'created_at', 'timestamp with time zone', 'expense timestamp is TIMESTAMPTZ');

select has_column('public', 'quiz_questions', 'correct_option', 'correct option column exists');
select hasnt_column('public', 'quiz_questions_public', 'correct_option', 'public quiz view redacts correct_option');
select hasnt_column('public', 'quiz_questions_public', 'explanation', 'public quiz view redacts explanation');

select has_trigger('public', 'admin_audit_logs', 'prevent_admin_audit_mutation', 'audit UPDATE/DELETE trigger exists');

select relrowsecurity
from pg_class
where oid = 'public.expense_transactions'::regclass;

select *
from finish();

rollback;
