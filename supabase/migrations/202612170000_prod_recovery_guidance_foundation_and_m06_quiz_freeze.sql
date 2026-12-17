-- PROD-01 Recovery Migration (Targeted Guidance Foundation & M-06 Quiz Freeze)
--
-- Applies ONLY Sections 1, 2, 3, and 5 of 202612010001_ph05_guidance_foundation_and_m06_quiz_freeze.sql.
-- Section 4 (`create or replace function public.admin_update_behavior_rule`) is
-- INTENTIONALLY OMITTED to preserve the newer bounded + P0001 conflict RPC already
-- deployed on Production by migrations 202612010002 and 202612010003.
--
-- Recorded under its own accurate migration version (202612170000) rather than
-- falsely marking 202612010001 as applied.

begin;

-- 1. Lessons allowlisted internal navigation target (P5-D04 Option A).
alter table public.lessons
  add column if not exists action_target text not null default 'NONE';

alter table public.lessons
  drop constraint if exists lessons_action_target_check;

alter table public.lessons
  add constraint lessons_action_target_check
  check (
    action_target in (
      'BUDGETS',
      'TRACKING',
      'TRANSACTIONS',
      'FORECAST',
      'INSIGHTS',
      'NONE'
    )
  );

-- 2. Normalized contextual guidance mapping table (P5-D04 Option A).
create table if not exists public.guidance_context_mappings (
  id uuid primary key default gen_random_uuid(),
  lesson_id uuid not null references public.lessons(id) on delete cascade,
  context_type text not null,
  context_key text not null,
  created_at timestamptz not null default now(),
  constraint guidance_context_mappings_type_key_check check (
    (
      context_type = 'BEHAVIOR_RULE'
      and context_key in (
        'BUDGET_EXCEEDED',
        'HIGH_SPENDING_PACE',
        'CATEGORY_SPENDING_SPIKE'
      )
    )
    or (
      context_type = 'FORECAST_QUALITY'
      and context_key in (
        'INSUFFICIENT',
        'LOW',
        'OVER_BUDGET_PROJECTION'
      )
    )
  ),
  constraint guidance_context_mappings_lesson_context_unique
    unique (lesson_id, context_type, context_key)
);

create index if not exists guidance_context_mappings_context_idx
  on public.guidance_context_mappings(context_type, context_key);

create index if not exists guidance_context_mappings_lesson_idx
  on public.guidance_context_mappings(lesson_id);

alter table public.guidance_context_mappings enable row level security;

revoke all on table public.guidance_context_mappings from public, anon;
grant select, insert, update, delete on table public.guidance_context_mappings to authenticated;

drop policy if exists guidance_context_mappings_published_read on public.guidance_context_mappings;
create policy guidance_context_mappings_published_read
  on public.guidance_context_mappings
  for select to authenticated
  using (
    exists (
      select 1
      from public.lessons l
      join public.learning_modules m on m.id = l.module_id
      where l.id = lesson_id
        and m.is_published
    )
  );

drop policy if exists guidance_context_mappings_admin_all on public.guidance_context_mappings;
create policy guidance_context_mappings_admin_all
  on public.guidance_context_mappings
  for all to authenticated
  using (public.is_trusted_admin())
  with check (public.is_trusted_admin());

drop trigger if exists guidance_context_mappings_admin_audit on public.guidance_context_mappings;
create trigger guidance_context_mappings_admin_audit
  after insert or update or delete on public.guidance_context_mappings
  for each row execute function public.write_admin_audit_from_trigger();

-- 3. Strict MVP learning progress statuses: 'read' or 'completed' only (C-05).
alter table public.learning_progress
  drop constraint if exists learning_progress_completion_status_check;

alter table public.learning_progress
  add constraint learning_progress_completion_status_check
  check (completion_status in ('read', 'completed'));

-- 5. Non-destructive M-06 quiz-object privilege revocation / freeze (P5-D01 Option B).
revoke all on table public.quiz_questions_public from public, anon, authenticated;
revoke all on function public.submit_quiz_lesson(uuid, jsonb) from public, anon, authenticated;
revoke all on table public.quiz_attempts from public, anon, authenticated;
revoke all on table public.quiz_questions from public, anon, authenticated;

commit;
