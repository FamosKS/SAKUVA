insert into auth.users(id, email)
values
  ('10000000-0000-4000-8000-000000000001', 'ayu@example.invalid'),
  ('10000000-0000-4000-8000-000000000002', 'bima@example.invalid'),
  ('10000000-0000-4000-8000-000000000003', 'admin@example.invalid')
on conflict (id) do nothing;

insert into public.profiles(id, display_name, education_level, age_group)
values
  ('10000000-0000-4000-8000-000000000001', 'Ayu Example', 'university', '18-20'),
  ('10000000-0000-4000-8000-000000000002', 'Bima Example', 'school', '17-18'),
  ('10000000-0000-4000-8000-000000000003', 'Admin Example', null, null)
on conflict (id) do nothing;

insert into public.categories(id, user_id, name, transaction_type)
values
  ('20000000-0000-4000-8000-000000000001', null, 'Food', 'EXPENSE'),
  ('20000000-0000-4000-8000-000000000002', null, 'Transport', 'EXPENSE'),
  ('20000000-0000-4000-8000-000000000003', null, 'Allowance', 'INCOME')
on conflict (id) do nothing;

insert into public.financial_periods(
  id, user_id, name, start_date, end_date, opening_balance, status
)
values
  (
    '30000000-0000-4000-8000-000000000001',
    '10000000-0000-4000-8000-000000000001',
    'Allowance cycle',
    '2026-10-28',
    '2026-11-30',
    500000,
    'ACTIVE'
  )
on conflict (id) do nothing;

insert into public.expense_transactions(
  id, user_id, period_id, category_id, amount,
  transaction_date, note, entry_mode
)
values
  (
    '50000000-0000-4000-8000-000000000001',
    '10000000-0000-4000-8000-000000000001',
    '30000000-0000-4000-8000-000000000001',
    '20000000-0000-4000-8000-000000000001',
    10000,
    '2026-10-28',
    'Meal',
    'QUICK_ADD'
  )
on conflict (id) do nothing;

insert into public.daily_tracking_status(
  user_id, period_id, tracking_date, status, confirmed_at
)
values
  (
    '10000000-0000-4000-8000-000000000001',
    '30000000-0000-4000-8000-000000000001',
    '2026-10-28',
    'COMPLETE',
    '2026-10-28T23:00:00Z'
  )
on conflict (user_id, tracking_date) do nothing;

select set_config(
  'request.jwt.claims',
  '{"sub":"10000000-0000-4000-8000-000000000003","app_metadata":{"role":"admin"}}',
  true
);

insert into public.learning_modules(
  id, title, description, is_published
)
values
  (
    '90000000-0000-4000-8000-000000000001',
    'Budget basics',
    'Synthetic microlearning module',
    true
  )
on conflict (id) do nothing;

insert into public.lessons(
  id, module_id, title, content, sequence_number
)
values
  (
    'a0000000-0000-4000-8000-000000000001',
    '90000000-0000-4000-8000-000000000001',
    'Needs and wants',
    'Synthetic lesson content',
    1
  )
on conflict (id) do nothing;

insert into public.quiz_questions(
  id, lesson_id, question, options, correct_option, explanation
)
values
  (
    'b0000000-0000-4000-8000-000000000001',
    'a0000000-0000-4000-8000-000000000001',
    'Which option is a need?',
    '["Food","Phone game"]'::jsonb,
    0,
    'Basic food is a need.'
  ),
  (
    'b0000000-0000-4000-8000-000000000002',
    'a0000000-0000-4000-8000-000000000001',
    'A budget helps with?',
    '["Planning","Guaranteeing luck"]'::jsonb,
    0,
    'A budget supports planning.'
  ),
  (
    'b0000000-0000-4000-8000-000000000003',
    'a0000000-0000-4000-8000-000000000001',
    'Which is a flexible budget?',
    '["Fixed only","Adjustable"]'::jsonb,
    1,
    'A flexible budget can adjust.'
  )
on conflict (id) do nothing;
