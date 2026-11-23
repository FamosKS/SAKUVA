# F1-03 Database Foundation

**Plan ID:** `005`
**Revision:** `1`
**Status:** `SUPERSEDED` *(superseded by `plans/005-f1-03-database-foundation-revision-3.md` and operationally completed under `plans/006-f1-03-database-initialization-validation.md`; reconciled under Plan 010 Revision 3 on 2026-11-23)*
**Task:** F1-03 — Initialize Supabase local configuration, core schema, migrations, and RLS
**Priority:** P0

## Objective

Establish a reproducible local Supabase PostgreSQL foundation that implements the core SAKUVA entities and ownership boundaries agreed in F1-02. The implementation must use Supabase CLI migrations and must not create application authentication, duplicate Supabase Auth credentials, or change remote environments.

## Scope

### In scope

- Initialize Supabase local project configuration only because the repository currently has no `supabase/` directory.
- Add Supabase CLI migration files for the MVP database foundation.
- Create the TDD and F1-02 entity set: profiles, consent records, financial periods, categories, income and expense transactions, daily summaries and tracking status, budgets, transaction templates, behavior rules and insights, forecast runs, learning modules, lessons, quiz questions and attempts, learning progress, and admin audit logs.
- Add ownership foreign keys to `auth.users(id)`, UUID primary keys, integer-Rupiah amounts, DATE transaction dates, and TIMESTAMPTZ system timestamps.
- Add documented uniqueness constraints, positive amount checks, indexes, and status/enum constraints required for the data model.
- Enable RLS and add owner-scoped policies for every user-owned public table.
- Add public category and published-learning read rules while restricting writes to owners or trusted admin roles as specified by the architecture.
- Add deterministic synthetic seed data for local reset testing.
- Add RLS-focused SQL tests for anon, user A, user B, and admin/owner boundaries.
- Update F1-03 and the roadmap current-position verification record only after implementation evidence is available.

### Out of scope

- FastAPI source, Next.js source, Flutter data integration, Alembic, Edge Functions, Supabase Storage, Realtime, custom authentication, password storage, or generated API clients.
- Remote linking, login, migration list/push, deployment, production schema changes, or secret handling.
- Behavior-rule thresholds, forecast formulas, and admin aggregate endpoint implementation.
- Commits, pushes, branch changes, or other Git write operations.
- Changes to F1-02 files in `contracts/openapi.json` or `contracts/fixtures/f1-02-core.json`.

## Existing repository findings

- Branch: `feature/f1-03-database-foundation`.
- Git working tree has existing untracked paths: `.github/`, `AGENTS.md`, and `plans/`; no tracked modification is currently reported.
- The latest commit is `2aa090c Complete F1-02 core contract and fixtures`.
- F1-02 is completed on master and added `contracts/openapi.json` and `contracts/fixtures/f1-02-core.json`.
- No `supabase/` directory or Supabase migration/configuration exists in the repository.
- Supabase CLI is not available on `PATH`.
- Docker CLI is available, but Docker Desktop/Linux engine is not running.
- The roadmap names F1-03 as `NOT_STARTED`, dependency F1-02 complete, and local reset/RLS verification as the acceptance target.
- The current repository contains no TDD `.docx` or PRD `.docx`; the current Markdown authority files `docs/TDD.md` and `docs/PRD.md` contain the required database and API requirements.
- F1-02 OpenAPI covers profile/consent, periods, categories, income/expense, budgets, tracking, daily summaries/templates, insights, forecasts, learning, quizzes, progress, admin rules/audit, and aggregate admin operations.

## Database requirements reconciliation

The implementation must use the following core rules:

- Supabase Auth owns identity and credentials; `public.profiles.id` is the sole application profile key and references `auth.users(id) ON DELETE CASCADE`.
- Public financial and user-owned tables use `user_id UUID REFERENCES auth.users(id)`.
- Money is `BIGINT` in whole Rupiah; transaction dates are `DATE`; system timestamps are `TIMESTAMPTZ`.
- Primary keys are UUIDs.
- Categories with `user_id IS NULL` are system categories; private categories require a non-null owner.
- `UNIQUE(user_id, tracking_date)`, budget uniqueness for period/category scope, and positive amount checks must be preserved.
- Detail and summary modes must not coexist for the same user/date. The schema must enforce or support the TDD transition without double counting.
- No public policy may expose all user transactions or balances to admins.
- Admin role authorization must use trusted `app_metadata.role`; no user-editable role field may authorize mutations.

## Composite ownership integrity

Database-level ownership must reject cross-user references without relying only on FastAPI.

- Parent tables must expose composite uniqueness for stable identity plus owner:
  - `financial_periods (id, user_id)` for period references.
  - `categories (id, user_id)` for private category references.
- User-owned child tables must use composite foreign keys where the source can contain both owner and referenced entity:
  - `(period_id, user_id) REFERENCES financial_periods (id, user_id)` for income, expense, daily summaries, tracking status, budgets, behavior insights, and forecast runs.
  - Private category references must match the same owner.
- System categories have `user_id IS NULL`, so they cannot satisfy a child composite reference on a non-null child owner. Implement a database trigger/function that permits a system category (`categories.user_id IS NULL`) or requires `categories.user_id = NEW.user_id` for private categories. Apply the same trigger to income, expense, budget, and template category changes.
- Budget category references must additionally use the period owner and the category owner. Total budgets use `category_id IS NULL`.
- Transaction templates may reference only a category available to their owner: system category or matching private category.
- Profile, consent, templates, quiz attempts, progress, and direct user-owned tables continue to use direct `user_id REFERENCES auth.users(id)` plus RLS; composite integrity is added wherever a period/category belongs to another table.
- Cross-user period/category tests must fail as foreign-key or check/trigger violations even when called directly through PostgREST as the authenticated user.

## Daily tracking integrity

The database must preserve this invariant:

- `COMPLETE` or `NO_SPENDING` uses detail mode; there must be no active `daily_expense_summaries` row for the same owner/date.
- `DAILY_SUMMARY` uses summary mode; exactly one matching summary row must exist and no expense detail row may exist for the same owner/date.
- `INCOMPLETE` or `UNKNOWN` contains no confirmed complete observation and must not be counted as spending or converted into an implicit zero.

Implement a transaction-safe transition mechanism:

- Add a PostgreSQL function, such as `transition_daily_tracking_status`, that accepts `user_id`, `period_id`, `tracking_date`, and target status, derives and verifies caller ownership, locks the existing tracking row or creates it, and performs the status and summary/detail replacement in one transaction.
- Summary-to-detail transitions delete or mark the summary inactive inside the same transaction before activating detail mode. The plan's implementation will prefer deletion and record no active summary; no double-counting state will remain.
- Detail-to-summary transitions delete expense detail rows for the same owner/date inside the same transaction before inserting the summary.
- Add database triggers on `daily_expense_summaries` and `expense_transactions` that reject writes inconsistent with the tracking status.
- Row locks on `(user_id, tracking_date)` serialize concurrent transitions. Trigger checks must re-read and lock the tracking row where needed to prevent a concurrent summary/detail race.
- `UNIQUE(user_id, tracking_date)` on `daily_tracking_status` and `UNIQUE(user_id, tracking_date)` on `daily_expense_summaries` remain mandatory.
- Direct SQL or PostgREST writes must be rejected, not silently normalized, if they would create summary/detail double counting.

## Migration strategy

Use forward-only Supabase CLI migration files, with no in-place schema edits and no second migration system.

1. **Local configuration**
   - After separate environment/tool approval, verify Docker engine availability and use `supabase init` only to create the missing local configuration.
   - Create `supabase/config.toml`, `supabase/migrations/`, and `supabase/seed.sql` without overwriting existing files.

2. **Core schema migration**
   - Add one timestamped migration for extensions and core base tables.
   - Define auth references, constraints, indexes, and ownership-safe foreign keys.
   - Keep system/admin configuration tables and their policies separate from routine user-owned financial tables.

3. **RLS migration**
   - Add one timestamped migration that enables RLS on every exposed public user-owned table.
   - Use `TO authenticated` owner policies with `(SELECT auth.uid()) = user_id` in `USING` and `WITH CHECK`, and `profiles.id = (SELECT auth.uid())`.
   - Apply category, learning, behavior-rule, and admin-role policy differences explicitly.

4. **Synthetic seed**
   - Keep fixture data in `supabase/seed.sql` synthetic and deterministic.
   - Reset must reproduce the seed and not require real credentials or personal financial data.

Each migration must be independently reviewable, resettable, and free of remote/production side effects.

## RLS testing strategy

Add Supabase SQL/pgTAP tests covering:

- anon cannot read or mutate user-owned financial records;
- user A can CRUD only rows owned by user A;
- user A cannot read or modify user B rows;
- profile access is limited to `auth.uid()`;
- system categories are readable while private categories remain owner-only;
- published learning content is readable and unpublished content is not exposed through the normal authenticated read path;
- ordinary users cannot mutate behavior rules or admin audit resources;
- trusted admin role can perform only the documented content/rule/audit operations and cannot read individual transaction or balance tables;
- summary/detail states cannot be combined for the same owner/date;
- seed and migration reset are repeatable and leave no cross-user fixture leakage.

Tests may create synthetic Auth identities locally for deterministic role and policy assertions; no real credentials or secrets are permitted.

Additional SQL test scenarios:

- Insert an expense whose `(period_id,user_id)` belongs to user B while the caller is user A: reject.
- Insert a private category reference owned by user B into user A's expense/template/budget: reject.
- Insert a system category reference into a user-owned transaction: accept.
- Change a period owner or transaction owner to create a cross-owner pair: reject.
- Transition a date from `DAILY_SUMMARY` to `COMPLETE` in two concurrent transactions: exactly one final valid state and summary absence.
- Transition a date from `COMPLETE` to `DAILY_SUMMARY` concurrently with an expense insert: exactly one transition wins and the final state contains no detail plus exactly one summary, or the losing insert is rejected.
- Attempt direct expense insert while status is `DAILY_SUMMARY`: reject.
- Attempt direct summary insert while status is `COMPLETE` or `NO_SPENDING`: reject.
- Insert/update summary/detail for `INCOMPLETE` or `UNKNOWN`: summary/detail writes that claim confirmed observations must reject or remain outside confirmed observation semantics.

### RLS policy matrix

The implementation must define and test one matrix row for every exposed public table.

Notation: `Y` = allowed under the table's documented boundary, `O` = owner-only, `P` = published/system-visible, `A` = trusted-admin-only, `-` = denied.

| Public table | anon: S/I/U/D | authenticated user: S/I/U/D | trusted admin: S/I/U/D |
|---|---|---|---|
| `profiles` | -/-/-/- | O/O/O/- | -/-/-/- |
| `consent_records` | -/-/-/- | O/O/O/O | -/-/-/- |
| `financial_periods` | -/-/-/- | O/O/O/O | -/-/-/- |
| `categories` | -/-/-/- | P + O/P system or O/private owner mutations/-; private owner O/O/O/O | P/-/-/- |
| `income_transactions` | -/-/-/- | O/O/O/O | -/-/-/- |
| `expense_transactions` | -/-/-/- | O/O/O/O | -/-/-/- |
| `daily_expense_summaries` | -/-/-/- | O/O/O/O | -/-/-/- |
| `daily_tracking_status` | -/-/-/- | O/O/O/O | -/-/-/- |
| `transaction_templates` | -/-/-/- | O/O/O/O | -/-/-/- |
| `budgets` | -/-/-/- | O/O/O/O | -/-/-/- |
| `behavior_rules` | -/-/-/- | P on active rules; -/-/-/- for mutations | Y/Y/Y/Y only for documented rule mutations |
| `behavior_insights` | -/-/-/- | O/O/O/O | -/-/-/- |
| `forecast_runs` | -/-/-/- | O/O/O/O | -/-/-/- |
| `learning_modules` | -/-/-/- | P/-/-/- | Y/Y/Y/Y |
| `lessons` | -/-/-/- | P/-/-/- | Y/Y/Y/Y |
| `quiz_questions` | -/-/-/- | P/-/-/- | Y/Y/Y/Y |
| `quiz_attempts` | -/-/-/- | O/O/O/O | -/-/-/- |
| `learning_progress` | -/-/-/- | O/O/O/O | -/-/-/- |
| `admin_audit_logs` | -/-/-/- | -/-/-/- | Y/I/I/- for audited operations |

Matrix rules:

- S/I/U/D means SELECT/INSERT/UPDATE/DELETE.
- Ownership is established by `auth.uid()` for user-owned tables; request-supplied `user_id`/`owner_id` cannot become the owner.
- Every user-owned table has RLS enabled and owner `USING` plus `WITH CHECK` policies for all operations authorized in the matrix.
- Trusted admin authorization reads only `app_metadata.role = 'admin'`; `user_metadata.role` is never consulted.
- Admin is explicitly denied SELECT/INSERT/UPDATE/DELETE on `income_transactions`, `expense_transactions`, `daily_expense_summaries`, `daily_tracking_status`, `budgets`, `forecast_runs`, and any future table that exposes individual financial values or balances.
- Admin may mutate only learning content, quiz content, behavior rules, and corresponding audit records. Admin may not receive an ordinary blanket policy over public tables.
- Security-definer aggregate functions are not in F1-03 scope; no function may expose individual financial detail.

### Matrix test scenarios

- Anon: read/write attempts fail on all user-owned and private admin/content rows.
- User A: all operations on an owned row succeed where the matrix says owner access; cross-owner operations return no visible row or violate RLS.
- User B: repeat isolation against every user-owned table and cross-user period/category references.
- Trusted admin: content/rule operations succeed only with a synthetic `app_metadata.role = 'admin'`; the same caller with normal or user-editable role metadata is denied.
- Anonymous or user role: behavior-rule mutation and audit-log mutation fail.

## Files to create or modify

| File | Action | Purpose |
|---|---|---|
| `supabase/config.toml` | Create if missing | Reproducible local Supabase configuration |
| `supabase/migrations/<timestamp>_create_sakuva_core_schema.sql` | Create | Core tables, keys, constraints, and indexes |
| `supabase/migrations/<timestamp>_enable_sakuva_rls.sql` | Create | RLS enablement and policies |
| `supabase/seed.sql` | Create | Deterministic synthetic local seed data |
| `supabase/tests/database_foundation_test.sql` | Create | pgTAP or equivalent RLS/constraint reset tests |
| `docs/DEVELOPMENT_ROADMAP.md` | Modify only after verification | Record F1-03 status, verification, and change history |

No existing contract, source, instruction, or plan file other than this plan and the roadmap is authorized for modification.

## Database schema inventory

The migration must cover only entities supported by `docs/TDD.md`, `docs/PRD.md`, and `contracts/openapi.json`.

| Table | Key columns and types | PK / FK | Required constraints and indexes | Ownership/RLS |
|---|---|---|---|---|
| `profiles` | `id UUID`, `display_name text`, `education_level text`, `age_group text`, `created_at TIMESTAMPTZ` | PK/FK `id -> auth.users(id)` | PK | Owner `id = auth.uid()` |
| `consent_records` | `id UUID`, `user_id UUID`, `consent_type text`, `status text`, `policy_version text`, `recorded_at TIMESTAMPTZ` | PK `id`; FK `user_id -> auth.users(id)` | index `(user_id, recorded_at)` | Owner |
| `financial_periods` | `id UUID`, `user_id UUID`, `name text`, `start_date DATE`, `end_date DATE`, `opening_balance BIGINT`, `status text` | PK `id`; FK `user_id -> auth.users(id)` | composite unique `(id,user_id)`; index `(user_id,start_date,end_date)`; end-date >= start-date | Owner |
| `categories` | `id UUID`, `user_id UUID NULL`, `name text`, `transaction_type text`, `is_active boolean` | PK `id`; FK `user_id -> auth.users(id)` | composite unique `(id,user_id)`; unique owner/name/type as implementation constraint | System when null; private otherwise; owner or authenticated read |
| `income_transactions` | `id UUID`, `user_id UUID`, `period_id UUID`, `category_id UUID`, `amount BIGINT`, `transaction_date DATE`, `note text`, `created_at TIMESTAMPTZ` | PK `id`; FK user/period/category | composite FK `(period_id,user_id)`; category owner trigger; `amount > 0`; index `(user_id,transaction_date)`, `(user_id,period_id)` | Owner |
| `expense_transactions` | `id UUID`, `user_id UUID`, `period_id UUID`, `category_id UUID`, `amount BIGINT`, `transaction_date DATE`, `note text`, `entry_mode text`, `created_at TIMESTAMPTZ` | PK `id`; FK user/period/category | composite FK `(period_id,user_id)`; category owner trigger; `amount > 0`; index `(user_id,transaction_date)`, `(user_id,period_id)`, `(period_id,category_id)` | Owner |
| `daily_expense_summaries` | `id UUID`, `user_id UUID`, `period_id UUID`, `tracking_date DATE`, `total_amount BIGINT`, `note text` | PK `id`; FK user/period | composite FK `(period_id,user_id)`; unique `(user_id,tracking_date)`; `total_amount >= 0`; index `(user_id,tracking_date)` | Owner |
| `daily_tracking_status` | `id UUID`, `user_id UUID`, `period_id UUID`, `tracking_date DATE`, `status text`, `confirmed_at TIMESTAMPTZ NULL` | PK `id`; FK user/period | composite FK `(period_id,user_id)`; unique `(user_id,tracking_date)`; status allowed values; index `(user_id,tracking_date)` | Owner |
| `transaction_templates` | `id UUID`, `user_id UUID`, `name text`, `normalized_name text`, `category_id UUID`, `suggested_amount BIGINT`, `last_used_at TIMESTAMPTZ`, `use_count int` | PK `id`; FK user/category | category owner trigger; unique `(user_id,normalized_name)` if name-based; `suggested_amount > 0`, `use_count >= 0` | Owner |
| `budgets` | `id UUID`, `user_id UUID`, `period_id UUID`, `category_id UUID NULL`, `budget_amount BIGINT` | PK `id`; FK user/period/category | composite FK `(period_id,user_id)`; category owner trigger; unique category within period; partial unique total budget; `budget_amount > 0` | Owner |
| `behavior_rules` | `id UUID`, `rule_key text`, `parameters JSONB`, `version text/integer`, `is_active boolean` | PK `id`; unique `rule_key` | active rule/readable as service; no user_id unless supported by an approved source | Active read; admin mutations |
| `behavior_insights` | `id UUID`, `user_id UUID`, `rule_id UUID`, `period_id UUID`, `severity text`, `status text`, `metric_snapshot JSONB`, `fingerprint text`, `generated_at TIMESTAMPTZ` | PK `id`; FK user/rule/period | composite FK `(period_id,user_id)`; index `(user_id,period_id)`, unique/lifecycle fingerprint as implemented | Owner |
| `forecast_runs` | `id UUID`, `user_id UUID`, `period_id UUID`, `as_of_date DATE`, `result JSONB`, `data_quality text`, `algorithm_version text`, `calculated_at TIMESTAMPTZ` | PK `id`; FK user/period | composite FK `(period_id,user_id)`; index `(user_id,period_id,as_of_date)` | Owner |
| `learning_modules` | `id UUID`, `title text`, `description text`, `is_published boolean`, `created_at TIMESTAMPTZ` | PK `id` | index `(is_published,created_at)` | Published read; admin write |
| `lessons` | `id UUID`, `module_id UUID`, `title text`, `content text`, `sequence_number int` | PK `id`; FK `module_id -> learning_modules(id)` | index `(module_id,sequence_number)` | Published module read; admin write |
| `quiz_questions` | `id UUID`, `lesson_id UUID`, `question text`, `options JSONB`, `correct_option text/int as contract`, `explanation text` | PK `id`; FK `lesson_id -> lessons(id)` | index `(lesson_id)` | Published lesson read; admin write |
| `quiz_attempts` | `id UUID`, `user_id UUID`, `lesson_id UUID`, `score int`, `completed_at TIMESTAMPTZ` | PK `id`; FK user/lesson | index `(user_id,lesson_id)` | Owner |
| `learning_progress` | `id UUID`, `user_id UUID`, `lesson_id UUID`, `completion_status text`, `completed_at TIMESTAMPTZ NULL` | PK `id`; FK user/lesson | unique `(user_id,lesson_id)` | Owner |
| `admin_audit_logs` | `id UUID`, `admin_id UUID`, `action text`, `resource_type text`, `resource_id UUID`, `created_at TIMESTAMPTZ` | PK `id`; FK `admin_id -> auth.users(id)` | index `(admin_id,created_at)`, `(resource_type,resource_id)` | Trusted admin write/read |

### Source reconciliation and mismatches

- F1-02 uses API field `description` for expense create and maps it to TDD database field `note`; the migration will implement `expense_transactions.note` and a service-layer mapping. This is resolved in F1-02 and no field rename is included.
- TDD lists `daily_tracking_status`; F1-02 fixtures use `daily_tracking` and `daily_summaries`. The migration will use the TDD table names and expose contract-aligned API read models later.
- TDD lists `normalized_name` as conditional; it is not a F1-02 API field. The migration may add it only as a private implementation detail for template uniqueness, not as an API response field.
- OpenAPI `BehaviorRuleUpdate` and `BehaviorRule` do not establish a database field exact type for rule `parameters` or `version`; the migration must reuse TDD JSONB/`rule_key`/`version`/`is_active` fields and must not invent threshold keys in F1-03.
- OpenAPI does not expose individual user `owner_id` fields; user ownership remains server-derived and stored in TDD `user_id` columns.
- OpenAPI learning schemas may need exact lesson/quiz column mapping in F1-04/F1-05; F1-03 includes all TDD learning tables and does not add unlisted P1/P2 entities.
- No source establishes separate savings-goals or what-if tables; those remain outside F1-03 and unmentioned in migrations.

## Acceptance criteria

F1-03 is complete only when:

1. `supabase/config.toml` exists and migration reset is reproducible locally.
2. The migration set defines all TDD/F1-02 MVP database entities required for subsequent P0 foundation and core-flow tasks.
3. UUID ownership, Rupiah integer units, DATE/TIMESTAMPTZ types, constraints, and indexes match the TDD.
4. RLS is enabled for every exposed public table.
5. User-owned policies isolate user A from user B and derive ownership from `auth.uid()`/verified identity, not request-supplied ownership fields.
6. System/private category and published/admin learning behavior follow the architecture.
7. Admin access cannot SELECT individual transaction or balance detail and every routine data operation remains caller-JWT scoped.
8. `supabase db reset` succeeds locally and synthetic seed data reloads successfully.
9. RLS, constraint, and isolation tests pass for anon/user/admin scenarios.
10. Composite ownership and daily summary/detail concurrency tests pass.
11. The RLS matrix is represented by test evidence for every exposed public table.
12. No remote database operation, secret exposure, commit, push, or F1-02 contract modification occurred.

## Validation commands

Use exact commands after Docker and the Supabase CLI are available:

```powershell
supabase --version
docker info
supabase start
supabase db reset
supabase status
supabase test db
```

If a SQL test runner is not supported by the installed CLI version, run the repository test file through the CLI-supported pgTAP/local database mechanism and record the exact command and outcome. JSON contract validation remains available as an already-completed F1-02 guard:

```powershell
python -m json.tool contracts\openapi.json > $null
python -m json.tool contracts\fixtures\f1-02-core.json > $null
```

Validation results must be recorded in the plan and roadmap with actual exit codes/outcomes. A start/reset/test failure is a blocker, not a success claim.

## Risks

- Supabase CLI or Docker is not currently ready; implementation requires Docker Desktop and a CLI available on `PATH`.
- Supabase local migration names and test syntax depend on the installed CLI version.
- Composite ownership between period/category/transaction users can be bypassed unless database constraints or consistent service-boundary validation is enforced.
- Over-broad policies can expose financial detail to admins or users; tests must prevent this.
- Placeholder policy role checks can accidentally read `user_metadata`; implementation must use `app_metadata.role`.
- A summary and detail record can double-count if status and summary transitions are not transactionally constrained.
- Seed UUIDs or fixture IDs must remain synthetic and must not be interpreted as real Auth users.

## Explicit operational approvals

The plan requires explicit Plan 005, Revision 1 approval before implementation.

- Supabase CLI installation or package/environment change requires separate explicit approval.
- Starting Docker Desktop, changing environment variables, or changing repository/tool configuration requires separate explicit approval.
- Creating or editing migration files requires separate explicit migration-creation authorization, even though the migration work is in the approved scope.
- `supabase start`, `supabase db reset`, and any local database test execution require separate explicit local-database authorization.
- Remote database login, linking, migration listing, migration push, Dashboard schema changes, and any production/staging operation remain explicitly unapproved and out of scope.
- No environment/authorization action may be inferred from approval of this plan or approval of a different plan revision.

## Approval

- **Decision:** No approval recorded for Revision 1
- **Approver:** Project owner
- **Recorded:** Not approved
- **Evidence:** None

## Revision history

| Revision | Date | Status | Change |
|---:|---|---|---|
| 0 | 2026-11-19 | PENDING_APPROVAL | Initial F1-03 discovery and implementation plan. |
| 1 | 2026-11-19 | PENDING_APPROVAL | Added composite ownership integrity, atomic daily tracking invariants and concurrency tests, the complete public-table RLS matrix, a source-matched schema inventory, reconciliation mismatches, and explicit environment/operational approvals. |
| 1 reconciliation | 2026-11-23 | `SUPERSEDED` | Reconciled under Plan 010 Revision 3 (`D-11`): Revision 1 remained unapproved and was superseded by `plans/005-f1-03-database-foundation-revision-3.md` (approved 2026-11-19) and operationally completed by `plans/006-f1-03-database-initialization-validation.md` (`COMPLETED`). No retroactive approval fabricated. |
