# F1-03 Database Foundation — Revision 3

**Plan ID:** `005`
**Revision:** `3`
**Status:** `COMPLETED` *(artifacts created under Plan 005 Revision 3 approval; runtime verification and deployment operationally completed under `plans/006-f1-03-database-initialization-validation.md` (`COMPLETED`); reconciled under Plan 010 Revision 3 on 2026-11-23)*
**Task:** F1-03 — Initialize Supabase local configuration, core schema, migrations, and RLS
**Priority:** P0

## Objective

Establish a reproducible local Supabase PostgreSQL foundation that implements the core SAKUVA entities and ownership boundaries agreed in F1-02. The implementation must use Supabase CLI migrations and must not create application authentication, duplicate Supabase Auth credentials, or change remote environments.

This revision preserves Revision 1 and Revision 2 corrections. Revision 3 closes the three owner decisions: fail-safe detail-to-summary conversion, a restricted quiz PostgreSQL RPC, and trigger-based append-only admin auditing.

## Scope

### In scope

- Initialize Supabase local project configuration only because the repository currently has no `supabase/` directory.
- Add Supabase CLI migration files for the core MVP database, RLS policies, and database enforcement mechanisms.
- Create TDD/F1-02-supported tables: profiles, consent records, periods, categories, transactions, summaries, tracking, budgets, templates, behavior rules/insights, forecast runs, learning modules/lessons, quiz questions/attempts, progress, and audit logs.
- Add ownership FKs, composite ownership integrity, UUID PKs, BIGINT Rupiah, DATE/TIMESTAMPTZ types, constraints, and indexes.
- Enable RLS for every exposed public user-owned table.
- Add public category/published-learning reads and trusted-admin mutations.
- Add deterministic synthetic seed data and SQL/pgTAP RLS, ownership, tracking, quiz-redaction, and audit tests.
- Update only F1-03 and the roadmap verification record after implementation evidence exists.

### Out of scope

- FastAPI, Next.js, Flutter source; Alembic; Edge Functions; Storage; Realtime; custom auth; password storage.
- Remote linking/login/push, deployment, production schema, and secret handling.
- Behavior formulas, forecast thresholds, aggregate-admin functions, and P1/P2 entities.
- Commits, pushes, branch changes, and F1-02 contract modifications.

## Existing repository findings

- Branch: `feature/f1-03-database-foundation`.
- Existing untracked paths: `.github/`, `AGENTS.md`, `plans/`; no tracked modification.
- Latest commit: `2aa090c Complete F1-02 core contract and fixtures`.
- No `supabase/` directory or migration/configuration exists.
- Supabase CLI is not on `PATH`; Docker CLI exists but the Linux engine is not running.
- F1-02 is completed; F1-03 is next and `NOT_STARTED`.
- Current Markdown sources are `docs/TDD.md`, `docs/PRD.md`, `docs/ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md`, and `contracts/openapi.json`.

## Database requirements reconciliation

- Supabase Auth owns identity; `profiles.id` references `auth.users(id)`.
- Every user-owned table uses `user_id UUID REFERENCES auth.users(id)`.
- Money uses BIGINT Rupiah; transactions use DATE; system timestamps use TIMESTAMPTZ.
- Categories: `user_id IS NULL` is system, private categories require owner.
- Composite ownership must reject cross-user period/category references.
- RLS uses `auth.uid()` and app `WITH CHECK` ownership.
- Admin authorization uses trusted `app_metadata.role = 'admin'`; never `user_metadata`.
- No admin policy exposes individual transactions or balances.

## Composite ownership integrity

- Parent uniqueness: `financial_periods (id, user_id)` and private `categories (id, user_id)`.
- Composite FK `(period_id,user_id) REFERENCES financial_periods (id,user_id)` for income, expense, summaries, tracking, budgets, insights, and forecasts.
- A trigger permits system categories with `categories.user_id IS NULL` or requires matching private category ownership.
- Apply category integrity to income, expense, budget, and template writes.
- Direct PostgREST cross-owner inserts must fail through FK or trigger constraints.

## Daily tracking integrity

- `COMPLETE`/`NO_SPENDING` are detail mode and require no active summary for the same owner/date.
- `DAILY_SUMMARY` requires exactly one matching summary and no expense detail for the same owner/date.
- `INCOMPLETE`/`UNKNOWN` are missing observations, never zero.
- Tracking transitions and detail/summary writes are transactionally atomic.

### Missing-row concurrency and locking

- The transition function must derive the caller as `auth.uid()`, validate owner/period, and take a transaction-level advisory lock before reading or creating the tracking row.
- The advisory lock key uses a deterministic serialization key based on `user_id` plus `tracking_date`, for example `pg_advisory_xact_lock(hashtextextended(user_id::text || ':' || tracking_date::text, 0))`.
- The same lock key must be acquired inside:
  - `transition_daily_tracking_status`;
  - expense summary/detail insert/update/delete enforcement functions or triggers;
  - direct summary insertion enforcement.
- Expense and summary triggers must acquire the same transaction-level advisory lock before checking or changing tracking state. This serializes first-time row creation and existing-row transitions without `SELECT FOR UPDATE` on a nonexistent row.
- After obtaining the lock, inspect/create the tracking row and perform summary/detail and status changes in one transaction.
- For an existing tracking row, use `SELECT ... FOR UPDATE` after obtaining the advisory lock; the advisory lock is mandatory for the first row when no row exists to lock.
- Summary-to-detail may delete the daily summary record in the same transaction because that aggregate record is being replaced by detail data.
- Detail-to-summary must not delete, update, or otherwise remove expense transactions merely to create a summary. The migration will reject a detail-to-summary transition unless an explicit, separately designed archival/consolidation mechanism is approved; it will not silently discard transaction data.
- The current F1-03 database plan does not add an expense `is_active`, `replaced_by`, or archive column because no source establishes that field.
- No direct summary write may coexist with detail data; no direct expense write may coexist with an active DAILY_SUMMARY state.
- Reject any direct write that would leave summary and detail modes active together.
- Retain `UNIQUE(user_id, tracking_date)` on tracking and summaries.

### Tracking concurrency tests

- Two simultaneous first-time tracking-row creations for the same user/date must serialize; one valid row remains and no duplicate row or lost state is created.
- Simultaneous summary-to-detail and detail-to-summary transitions end in one valid mode.
- Concurrent tracking transition and expense insertion end with either detail mode and no summary or summary mode and no detail.
- Concurrent tracking transition and summary insertion use the same lock and cannot produce double counting.
- Direct summary/detail writes outside the transition mechanism fail when inconsistent with status.
- Simulate `COMPLETE` -> `DAILY_SUMMARY`: existing expense rows remain unchanged and the transition is rejected until a separately approved and auditable consolidation mechanism exists.
- Simulate `DAILY_SUMMARY` -> `COMPLETE`: the summary is removed only in the same transaction and detail mode becomes active.
- Attempt direct insert of expense detail for a date already in `DAILY_SUMMARY`; reject.
- Attempt direct insert of a summary for a date already containing detail or in `COMPLETE`/`NO_SPENDING`; reject.

### Tracking status authority

- `COMPLETE`, `NO_SPENDING`, `DAILY_SUMMARY`, `INCOMPLETE`, and `UNKNOWN` are all database-valid TDD and F1-02 status values.
- The migration will implement this exact five-value status set; no sixth status is added.
- `UNKNOWN` and `INCOMPLETE` are accepted tracking states, remain missing observations, and must not set an implicit zero or create summary/detail records.

## Quiz answer redaction

- The base `quiz_questions.correct_option` column remains required for trusted evaluation.
- Regular and anonymous database roles must not receive direct table/column access to `quiz_questions.correct_option`.
- Revoke direct `SELECT` on `quiz_questions` from ordinary `authenticated`/`anon` roles; grant ordinary roles only the answer-redacted public view.
- Use a PostgreSQL RPC named `submit_quiz_lesson` with `SECURITY DEFINER`, invoked by FastAPI F1-04.
- The RPC must validate `auth.uid() IS NOT NULL`, the lesson exists and is accessible, every answer index is within the options array, and every submitted question belongs to the lesson.
- The RPC reads `correct_option` only internally, evaluates the submitted answers server-side, records the owner's quiz attempt atomically, and returns only the F1-02 `QuizEvaluation`/`QuizResult` fields.
- The RPC must use `SET search_path = pg_catalog, public` or an equally fixed, non-mutably writable search path and must not expose the base quiz table or caller-selected SQL/column projection.
- Owner privileges inside the definer function are granted only to the function implementation; minimum `EXECUTE` is granted to `authenticated`, and no direct `SELECT`/`EXECUTE` grant is given to `anon`.
- RLS is supplementary; column revocation and the redacted view are the redaction boundary.
- Expose an answer-redacted database view, for example `public.quiz_questions_public`, containing only `id`, `lesson_id`, `question`, `options`, and no correct answer or hidden explanation.
- Grant normal read access to the public view and align the view with the F1-02 `QuizQuestionPublic` and `LessonDetail` response shapes.
- The lesson-detail mechanism may read the view only.
- Quiz submission grading may use a security-limited mechanism that verifies caller ownership, reads `correct_option` server-side, and returns evaluated results only through the F1-02 `QuizResult`/`QuizEvaluation` contract.
- Admin question management may use the full table through trusted admin mechanisms and receive F1-02 `AdminQuizQuestion`, which intentionally includes `correct_option`.
- Ordinary users, anon, and non-admin mechanisms must not read `correct_option` directly through base-table SELECT or PostgREST column selection.

### Quiz redaction tests

- A user can select public view fields `id`, `lesson_id`, `question`, and `options`.
- A user cannot select `quiz_questions.correct_option` or `quiz_questions.explanation` through the base table or PostgREST.
- A request selecting `correct_option` from the public view or through the restricted mechanism fails or omits the field.
- `submit_quiz_lesson` called with a mismatched lesson/question set, out-of-range answer index, or anonymous principal is rejected.
- `submit_quiz_lesson` called by authenticated user A for user B cannot evaluate or persist under user B; it validates `auth.uid()` and derives/records user A.
- The RPC returns only F1-02 quiz-result fields after trusted evaluation; it does not expose a raw correct-answer table or arbitrary result relation.
- An admin with `app_metadata.role = 'admin'` can manage correct answers; a normal user cannot.
- An anon, authenticated normal user, or trusted admin calls direct INSERT on `admin_audit_logs`: reject.
- A trusted admin or other role calls UPDATE or DELETE on `admin_audit_logs`: reject by privilege and trigger.
- An accepted admin mutation creates exactly one matching audit record in the same transaction; an attempted mutation rejected by role validation creates no audit record.

## RLS policy matrix

Notation: `S/I/U/D` = SELECT/INSERT/UPDATE/DELETE; `Y` allowed, `O` owner, `P` published/system, `A` trusted-admin-only, `-` denied.

| Public table | anon S/I/U/D | authenticated user S/I/U/D | trusted admin S/I/U/D |
|---|---|---|---|
| `profiles` | -/-/-/- | O/O/O/- | -/-/-/- |
| `consent_records` | -/-/-/- | O/O/O/O | -/-/-/- |
| `financial_periods` | -/-/-/- | O/O/O/O | -/-/-/- |
| `categories` | -/-/-/- | P + O/private reads and private owner writes | P/-/-/- |
| `income_transactions` | -/-/-/- | O/O/O/O | -/-/-/- |
| `expense_transactions` | -/-/-/- | O/O/O/O | -/-/-/- |
| `daily_expense_summaries` | -/-/-/- | O/O/O/O | -/-/-/- |
| `daily_tracking_status` | -/-/-/- | O/O/O/O | -/-/-/- |
| `transaction_templates` | -/-/-/- | O/O/O/O | -/-/-/- |
| `budgets` | -/-/-/- | O/O/O/O | -/-/-/- |
| `behavior_rules` | -/-/-/- | P for active rows; -/-/-/- mutations | Y/Y/Y/Y for documented rule mutations |
| `behavior_insights` | -/-/-/- | O/O/O/O | -/-/-/- |
| `forecast_runs` | -/-/-/- | O/O/O/O | -/-/-/- |
| `learning_modules` | -/-/-/- | P/-/-/- | Y/Y/Y/Y |
| `lessons` | -/-/-/- | P/-/-/- | Y/Y/Y/Y |
| `quiz_questions` base table | -/-/-/- | -/-/-/- | Y/Y/Y/Y |
| `quiz_questions_public` view | P/-/-/- | P/-/-/- | P/-/-/- |
| `quiz_attempts` | -/-/-/- | O/O/O/O | -/-/-/- |
| `learning_progress` | -/-/-/- | O/O/O/O | -/-/-/- |
| `admin_audit_logs` | -/-/-/- | -/-/-/- | Y/-/-/- |

Matrix rules:

- Admin access to individual transactions, summaries, budgets, tracking, forecasts, or balances is denied.
- Admin authorization reads `app_metadata.role = 'admin'`.
- Base quiz questions are not exposed for ordinary SELECT; published public view is answer-redacted.
- Admin audit log is append-only through database triggers: admin is allowed `SELECT` only. Direct `INSERT`, `UPDATE`, and `DELETE` are denied.

## Admin audit log immutability

- `admin_audit_logs` is immutable after insertion.
- Revoke direct `INSERT`, `UPDATE`, and `DELETE` privileges from anon, authenticated, and admin application roles.
- Relevant admin mutations on learning modules, lessons, quiz questions, and behavior rules fire database triggers that atomically insert a corresponding audit record in the same transaction.
- Each audit trigger validates `app_metadata.role = 'admin'` from the trusted JWT claim context before insertion.
- Audit insertion derives `admin_id` from the verified authenticated principal and captures action, resource type, resource ID, and timestamp.
- The trigger is the only implementation-authorized writer; the admin role receives no direct INSERT privilege.
- Add a second database trigger rejecting UPDATE and DELETE on `admin_audit_logs`, independent of RLS.
- Admin may SELECT audit records only under an authorized read policy; direct UPDATE/DELETE remain denied by privilege and trigger.
- No source of truth authorizes audit record modification or deletion.

## Migration strategy

Use forward-only Supabase CLI migrations.

1. Local config with explicit owner authorization.
2. Core-schema migration for tables, composite keys, constraints, indexes, and quiz/audit columns.
3. RLS migration with owner, category, learning, quiz, admin, and audit policies.
4. Mechanism migration for atomic tracking locking/transitions.
5. Privilege migration for GRANT/REVOKE definitions: revoke direct audit INSERT/UPDATE/DELETE, grant trusted-admin audit SELECT only, grant only minimum RPC EXECUTE on `submit_quiz_lesson`, revoke ordinary direct quiz-table access, and grant only the redacted quiz view.
6. RPC migration for restricted `submit_quiz_lesson` with SECURITY DEFINER, fixed search_path, authenticated-principal validation, lesson/answer validation, internal `correct_option` access, and F1-02 result shape.
7. Audit migration for triggers covering relevant admin mutations to learning modules, lessons, quiz questions, and behavior rules. Each trigger validates trusted `app_metadata.role = 'admin'`, derives `admin_id` from the authenticated principal, and inserts atomically in the source mutation transaction.
8. Trigger migration for rejecting UPDATE and DELETE on `admin_audit_logs`, independent of RLS.
9. Synthetic seed data.

No Alembic or second migration system.

## Schema inventory

The migration includes only entities from TDD/PRD/OpenAPI:

| Table/view | Key columns | PK/FK and constraints | Ownership |
|---|---|---|---|
| `profiles` | id, display_name, education_level, age_group, created_at | id -> auth.users; unique PK | owner |
| `consent_records` | id, user_id, consent_type, status, policy_version, recorded_at | id PK; user FK | owner |
| `financial_periods` | id, user_id, name, dates, opening_balance, status | composite `(id,user_id)`; date/owner indexes | owner |
| `categories` | id, nullable user_id, name, transaction_type, is_active | composite `(id,user_id)` | system/public or owner |
| `income_transactions` | id, user_id, period_id, category_id, amount, date, note | composite period owner; category trigger; amount > 0 | owner |
| `expense_transactions` | id, user_id, period_id, category_id, amount, date, note, entry_mode | composite period owner; category trigger; amount > 0 | owner |
| `daily_expense_summaries` | id, user_id, period_id, tracking_date, total_amount, note | composite period owner; unique owner/date | owner |
| `daily_tracking_status` | id, user_id, period_id, tracking_date, status, confirmed_at | composite period owner; unique owner/date | owner |
| `transaction_templates` | id, user_id, name, category_id, suggested_amount, last_used_at, use_count | category integrity; unique owner/normalized name | owner |
| `budgets` | id, user_id, period_id, nullable category_id, budget_amount | composite period owner; category trigger; amount > 0 | owner |
| `behavior_rules` | id, rule_key, parameters JSONB, version, is_active | unique rule_key | active read/admin mutation |
| `behavior_insights` | id, user_id, rule_id, period_id, severity, status, metric_snapshot, fingerprint, generated_at | composite period owner | owner |
| `forecast_runs` | id, user_id, period_id, as_of_date, result, data_quality, algorithm_version, calculated_at | composite period owner | owner |
| `learning_modules` | id, title, description, is_published, created_at | PK | published/admin |
| `lessons` | id, module_id, title, content, sequence_number | module FK; sequence index | published/admin |
| `quiz_questions` | id, lesson_id, question, options JSONB, correct_option, explanation | lesson FK; correct answer protected | admin full/public redacted |
| `quiz_questions_public` | id, lesson_id, question, options | security/redaction view, no correct_option/explanation | public read |
| `quiz_attempts` | id, user_id, lesson_id, score, completed_at | user/lesson FK; owner index | owner |
| `learning_progress` | id, user_id, lesson_id, completion_status, completed_at | unique owner/lesson | owner |
| `admin_audit_logs` | id, admin_id, action, resource_type, resource_id, created_at | admin FK; immutable; trigger insert only; direct SELECT only | trusted admin |

### Source reconciliation

- Expense `description` maps to TDD `expense_transactions.note`.
- TDD `daily_tracking_status` is used; API/fixture read names remain contract-aligned later.
- `quiz_questions.correct_option` is retained but hidden from ordinary users; F1-02 remains consistent with public, admin, and evaluation schemas.
- F1-02 fixture and TDD names are reconciled without adding savings goals or what-if tables.

## Acceptance criteria

1. Migration reset is reproducible locally.
2. Every TDD/F1-02 MVP entity exists with documented keys and ownership.
3. Composite foreign keys/triggers reject cross-owner period/category references.
4. Tracking and summary/detail transitions are atomic and concurrency-safe.
5. RLS matrix tests pass for anon, user A, user B, and trusted admin.
6. User regular-role tokens cannot SELECT or infer `quiz_questions.correct_option`.
7. Quiz public view matches F1-02 public quiz schema; evaluation/admin behavior matches F1-02.
8. Admin mutations create audit records atomically; direct INSERT is denied, SELECT is allowed by policy, and UPDATE/DELETE are rejected.
9. `supabase db reset` succeeds and synthetic seed reload succeeds.
10. No remote database operation, secret exposure, commit, push, or F1-02 modification occurs.
11. Direct expense/summary writes cannot create summary/detail conflicts.
12. Detail-to-summary transition neither deletes nor hides existing expense transactions.
13. All five TDD/OpenAPI tracking statuses are accepted and UNKNOWN/INCOMPLETE remain missing observations.

## Summary of changes from Revision 2

- Preserved the fail-safe detail-to-summary rule from Revision 2.
- Changed quiz evaluation to a specific restricted `SECURITY DEFINER` RPC `submit_quiz_lesson`, with FastAPI F1-04 as caller.
- Changed audit insertion from an unresolved authorized mechanism to relevant database triggers that atomically audit admin mutations.
- Corrected the audit matrix to `Y/-/-/-`: trusted admin SELECT only; direct INSERT/UPDATE/DELETE denied.
- Added RPC-specific validation and test requirements.

## Validation commands

```powershell
supabase --version
docker info
supabase start
supabase db reset
supabase status
supabase test db
python -m json.tool contracts\openapi.json > $null
python -m json.tool contracts\fixtures\f1-02-core.json > $null
```

Actual exit codes and outcomes must be recorded; unrun checks are explicitly not passed.

## Risks

- Advisory lock misuse or inconsistent keys can still permit races.
- Direct privileged grants or broad views could expose quiz answers.
- A poorly designed SECURITY DEFINER function could broaden privileges; fixed search_path, explicit EXECUTE grants, and RPC input validation are mandatory.
- RLS role checks incorrectly reading `user_metadata` could grant unauthorized access.
- Trigger/FK ordering may need review against the installed PostgreSQL/Supabase version.
- Immutable audit enforcement must include both privilege and trigger defenses.
- Audit triggers must cover only mutation types supported by the source and must not accidentally expose or mutate financial transaction detail.
- Migration SQL is implemented but not yet executed; PostgreSQL/Supabase parser and runtime behavior require local reset and test authorization.

## Closed decisions

1. **Detail-to-summary consolidation:** fail-safe rejection is approved; no detail transaction may be deleted or hidden.
2. **Quiz evaluation:** PostgreSQL `SECURITY DEFINER` RPC `submit_quiz_lesson` is approved, with FastAPI F1-04 as caller.
3. **Authorized audit insertion:** database triggers are approved for relevant admin mutations, with atomic audit creation and trusted `app_metadata.role` validation.

## Explicit operational approvals

- Plan 005 Revision 3 approval is required before implementation.
- Supabase CLI install/environment changes require separate approval.
- Docker/start and environment changes require separate approval.
- Migration creation requires separate migration-creation authorization.
- `supabase start`, `db reset`, and database tests require separate local-database authorization.
- Remote login/link/push, Dashboard schema changes, and production/staging operations remain unapproved.

## Implementation progress

- Migration and test artifacts were created within the approved scope.
- Supabase CLI installation and Docker/Supabase startup were not performed.
- No database reset or remote/database operation was performed.
- Static file reads and OpenAPI/fixture JSON parsing passed.
- Runtime migration, RLS, RPC, trigger, and concurrency verification remain blocked by missing separate database execution authorization.
- **2026-11-23 Closeout Reconciliation (Plan 010 Revision 3 / `D-11`):** Operational initialization, local reset, 50 pgTAP tests, public-schema lint, and authorized remote deployment of migrations `0001`–`0006` were subsequently completed under separately approved `plans/006-f1-03-database-initialization-validation.md` (`COMPLETED`, approved `2026-11-19 22:43:17 +07:00`). Under Plan 010 Revision 3 (`2026-11-23`), re-running local/remote Supabase CLI commands (`D-09`/`D-10`) was deferred and not re-executed; Plan 005 Revision 3 is closed as `COMPLETED` by cross-reference to Plan 006.

## Approval

- **Decision:** APPROVED
- **Approver:** Project owner
- **Recorded:** 2026-11-19 12:16:04 +07:00
- **Evidence:** “Saya secara eksplisit menyetujui Plan 005 — F1-03 Database Foundation Revision 3” and “Project owner authorizes implementation of Plan 005 Revision 3 within the approved scope.”
- **Operational exclusions:** No Supabase CLI installation, environment change, Docker/Supabase execution, database reset, or remote database operation is authorized.

## Revision history

| Revision | Date | Status | Change |
|---:|---|---|---|
| 0 | 2026-11-19 | PENDING_APPROVAL | Initial F1-03 discovery plan. |
| 1 | 2026-11-19 | PENDING_APPROVAL | Composite ownership, tracking invariants, full RLS matrix, schema inventory, and separate approvals. |
| 2 | 2026-11-19 | PENDING_APPROVAL | Added quiz correct-answer redaction, transaction advisory locking for first-time tracking rows, and immutable append/read-only admin audit semantics. |
| 3 | 2026-11-19 | PENDING_APPROVAL | Closed detail-to-summary fail-safe behavior, specified the restricted quiz submission SECURITY DEFINER RPC, and specified trigger-based atomic admin audit insertion. |
| 3 | 2026-11-19 | APPROVED / IN_PROGRESS | Project owner explicitly approved implementation within Revision 3 scope; operational exclusions for CLI, environment, Docker/Supabase, reset, and remote operations remain in effect. |
| 3 closeout | 2026-11-23 | `COMPLETED` | Reconciled under Plan 010 Revision 3 (`D-11`): cross-referenced operational completion in `plans/006-f1-03-database-initialization-validation.md` (`COMPLETED`) and closed status from `IN_PROGRESS` to `COMPLETED`. Original 2026-11-19 approval record preserved verbatim. |
