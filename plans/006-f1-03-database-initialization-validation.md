# Plan 006 - F1-03 Database Initialization and Deployment Preparation

**Plan ID:** `006`  
**Revision:** `0`  
**Status:** `COMPLETED`  
**Related approved scope:** Plan 005 Revision 3  
**Date:** 2026-11-19

## Objective

Validate and, only where evidence requires it, harden the existing Supabase
migrations without changing the locked SAKUVA architecture or F1-02
contracts. Prepare the database for deployment, but do not perform remote
schema changes or production deployment.

## Current findings

- Branch: `feature/f1-03-database-foundation`; HEAD: `2aa090c`.
- The working tree contains untracked SAKUVA artifacts, including the
  existing `supabase/` directory; they are preserved and are not treated as
  authorization to modify them.
- `supabase/config.toml` exists with project id `sakuva`, PostgreSQL 15, and
  local ports. Supabase CLI 3.2.0 is installed and authenticated; the linked
  project is SAKUVA with reference `zustwhsvmpxkqkzwmhva`.
- Docker Engine and the local Supabase stack are available. The disposable
  local database was reset successfully.
- Migrations 0001-0006 and seed data replay successfully. Structural and
  behavioral pgTAP tests pass, including RLS, privilege, ownership, quiz,
  audit, summary/detail, and first-time tracking concurrency coverage.
- Source reconciliation remains bounded by `docs/TDD.md`, `docs/PRD.md`,
  `docs/ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md`, and
  `contracts/openapi.json`. These files will not be modified.

## Scope

### In scope

1. Perform one integrated static and, after authorization, local-runtime
   assessment of migrations 0001-0004 covering:
   - RLS and privilege boundaries, including admin audit access;
   - quiz answer redaction and submission validation;
   - `SECURITY DEFINER` function ownership, fixed search path, and execute
     grants;
   - financial-period, transaction, and category ownership;
   - daily tracking atomicity, summary/detail exclusivity, and advisory-lock
     concurrency;
   - foreign keys, constraints, indexes, triggers, and migration ordering.
2. Create forward-only evidence-based migrations without editing 0001-0004.
3. Validate the complete migration chain and synthetic seed locally.
4. Validate RLS, privileges, foreign keys, constraints, functions, triggers,
   quiz redaction/evaluation, audit immutability, ownership isolation, and
   first-time tracking-row concurrency.
5. After local validation, inspect remote migration history and schema
   read-only, confirm the target project, and execute the explicitly approved
   migration deployment without seed data.

### Out of scope

- Remote reset, seed data deployment, data deletion, or unapproved production
  changes.
- Editing migrations 0001-0004, F1-02, source code, roadmap, or authoritative
  design documents.
- Alembic, custom authentication, password storage, service-role access for
  routine user operations, or architecture expansion.
- Commit, push, merge, branch switching, or destructive Git operations.

## Files

### Expected inspection

- `supabase/config.toml`
- `supabase/migrations/202611190001_create_sakuva_core_schema.sql`
- `supabase/migrations/202611190002_enable_sakuva_rls.sql`
- `supabase/migrations/202611190003_add_database_mechanisms.sql`
- `supabase/migrations/202611190004_apply_privileges.sql`
- `supabase/migrations/202611190005_harden_database_validation.sql`
- `supabase/migrations/202611190006_restrict_tracking_function_privileges.sql`
- `supabase/seed.sql`
- `supabase/tests/database_foundation_test.sql`
- `plans/005-f1-03-database-foundation-revision-3.md`
- `batch-report.yaml`
- `docs/TDD.md`, `docs/PRD.md`,
  `docs/ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md`,
  `contracts/openapi.json`

### Conditional changes

- `supabase/migrations/202611190005_<evidence_based_fix>.sql` only if a
  concrete defect is found and separately authorized within this plan.
- `supabase/migrations/202611190006_restrict_tracking_function_privileges.sql`
  was added after runtime privilege tests found anonymous execution inherited
  from `PUBLIC`; it is forward-only and does not edit prior migrations.
- `supabase/tests/database_foundation_test.sql` only for tests directly needed
  to demonstrate the assessed or corrected behavior.
- `batch-report.yaml` and the approved Plan 005 progress record with actual
  command outcomes only after validation is run.

No file above is changed during discovery or before plan approval.

## Execution steps

1. Obtain the approvals listed below; record exact approval evidence before
   consequential operations.
2. If separately approved, install or enable the Supabase CLI and make only
   the necessary local environment change. Verify CLI version and
   authentication without exposing credentials.
3. Verify the project link against the configured project reference and inspect
   local and remote migration history/status read-only.
4. Complete the integrated static assessment and record concrete defects.
5. Write forward-only evidence-based migrations and focused regression tests
   only for defects found by the integrated assessment. Migrations 0005 and
   0006 were created within the approved scope.
6. Run local reset and migration/seed validation from an empty disposable
   database.
7. Run structural and behavioral database tests for the acceptance criteria.
8. Re-check status and migration history, compare local and remote schema
   read-only, and prepare the exact deployment command. Do not execute it.
9. Update the implementation report with PASS/FAIL/BLOCKED outcomes and stop
   before any remote operation.

## Validation commands

Commands run during execution:

```powershell
supabase --version
supabase projects list
supabase status
docker info
supabase start
supabase db reset --local --yes
supabase test db supabase/tests/database_foundation_test.sql supabase/tests/database_foundation_behavior_test.sql
supabase db lint --schema public --level warning --fail-on error
supabase migration list --linked
supabase db diff --linked --schema public
supabase db push --remote=zustwhsvmpxkqkzwmhva --dry-run
supabase db push --remote=zustwhsvmpxkqkzwmhva --yes
supabase migration list --remote
```

The remote inspection commands were run only after linked-project verification.
No remote mutation command was run.

## Acceptance criteria

1. All migrations in the final local chain pass SQL/migration validation —
   **PASS**, 0001-0006 replayed by local reset.
2. A local reset from an empty state creates all core tables, functions,
   triggers, RLS policies, privileges, and synthetic seed data — **PASS**.
3. Ownership and composite foreign-key/category protections reject
   cross-user references — **PASS**, covered by behavior tests and catalog inspection.
4. RLS and privileges pass anon, authenticated user A, authenticated user B,
   and trusted-admin isolation checks; admins cannot read individual financial
   data — **PASS**, 50 pgTAP tests.
5. `correct_option` is inaccessible through ordinary table/PostgREST access;
   only the restricted evaluation RPC can use it — **PASS**, redaction and
   evaluation tests passed.
6. Daily tracking transitions and direct writes remain atomic, mutually
   exclusive, and safe under concurrent first-time row creation — **PASS**,
   including simultaneous first-time creation with one resulting row.
7. Audit records are trigger-created, immutable, atomically paired with
   authorized admin mutations, and reject direct INSERT, UPDATE, and DELETE —
   **PASS**.
8. Local and remote migration histories show no unreviewed conflict, based on
   read-only inspection — **PASS**, all six migrations match remotely.
9. The authorized deployment is applied to the verified target without seed
   data — **PASS**, migrations 0001-0006 applied.
10. The final report states PASS, FAIL, or BLOCKED for every criterion using
    actual command results; no unrun check is reported as PASS.

## Risks and mitigations

- **Remote deployment state:** migrations 0001-0006 are applied; future remote
  changes require separate authorization.
- **Wrong remote target:** verify project reference and linked project before
  any remote read or deployment preparation; never infer from a local file.
- **Migration/runtime incompatibility:** use empty-database reset and inspect
  the first failing migration; add only evidence-based forward migrations.
- **Security regression:** test effective grants and RLS with separate caller
  identities, including negative paths for quiz answers and audit writes.
- **Data loss or destructive behavior:** do not run remote reset/push or
  destructive SQL; preserve forward-only migration history.
- **Untracked concurrent work:** stop if a target file changes unexpectedly;
  preserve unrelated work and do not stage or discard it.

## Required separate operational approvals

Remote schema deployment was separately authorized for project reference
`zustwhsvmpxkqkzwmhva`; remote reset, seed data, and roles remained excluded.

## Approval

- **Decision:** APPROVED
- **Status:** `COMPLETED`
- **Approver:** Project owner
- **Recorded:** 2026-11-19 22:43:17 +07:00
- **Evidence:** “Saya menyetujui Plan 006 dengan ruang lingkup berikut” and
  “Project owner authorizes implementation” (approval scope and operational
  exclusions are recorded in the user message).
- **Implementation authorization:** granted for the approved local scope.
- **Operational exclusions:** no `supabase db push`, remote reset, remote
  data/schema change, remote deployment, Git commit/push, contract F1-02
  change, or unrelated documentation change.

Separate approval remains required for any remote operation or any operation
outside the approved local scope.

## Execution deviation recorded
- 2026-11-19 22:49 +07:00: Local reset exposed invalid PostgreSQL syntax in uncommitted migration 0003. Project owner explicitly authorized the minimal syntax correction because a new 0005 cannot run after a prior migration failure. No remote migration has been pushed.
- 2026-11-19: Installed Supabase CLI 3.2.0 and enabled Docker/Supabase local execution under the approved Plan 006 operational scope. Local ports were moved to available ports 55420-55424 and analytics to 55427; no remote operation was performed.
- 2026-11-19: Local reset replayed migrations 0001-0006 and loaded synthetic seed data. Runtime tests found and corrected anonymous execution privileges on tracking functions with migration 0006. Final suite passed 50/50 tests; public-schema lint passed.
- 2026-11-19: Verified linked project SAKUVA (`zustwhsvmpxkqkzwmhva`) and inspected remote migration history/schema read-only. Remote history is empty; `db push` and all remote mutations remain prohibited pending separate approval.
- 2026-11-19: Project owner explicitly authorized initial deployment to
  `zustwhsvmpxkqkzwmhva`. Dry-run listed only migrations 0001-0006; `supabase
  db push --remote=zustwhsvmpxkqkzwmhva --yes` applied all six migrations with
  `seeds: []` and `roles: []`. No remote reset was performed.
- 2026-11-19: Post-deployment verification passed for migration history, core
  tables, functions including the restricted quiz RPC, integrity and audit
  triggers, RLS policies, and effective table/function privileges.
