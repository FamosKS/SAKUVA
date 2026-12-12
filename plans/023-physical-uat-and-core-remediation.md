# Plan 023 — Revision 1.1: Physical Android, Security RBAC, Budget Boundary & Learning Catalog Remediation

- **Plan ID:** `PLAN-023`
- **Revision:** `1.1`
- **Status:** `IN_PROGRESS` (Authorized for Gates 1–5 by Project Owner on `2026-12-04`)
- **Approval Evidence:** Explicit Project Owner Execution Authorization (`2026-12-04`, Asia/Jakarta): *"The Project Owner has explicitly authorized execution of all five gates under Plan 023 Revision 1.1, incorporating the final clarification for fail-closed `app_metadata` handling."*
- **Governing Baseline:** Branch `feature/f1-03-database-foundation`, HEAD `fe0f9e3ab5051986ee71d3f006bbc4788874e9be` (`STAGED=0`, `WT_COUNT=72` prior to Plan 023 execution).

## 1. Authorized Scope

- **Gate 0:** Baseline manifest capture excluding `.env*`.
- **Gate 1:** Local-only synthetic UAT fixture provisioning (`5` deterministic `@example.invalid` identities, reconciled `P1`/`P2`/`P3` + empty + age-17 minor, deterministic `as_of_date = 2026-12-04`, inventory stored at `%LOCALAPPDATA%\sakuva-uat-tmp\uat_inventory.json` without passwords/tokens).
- **Gate 2:** Local-only privileged Admin promotion for `d1000000-0000-4000-8000-000000000005` (`uat.admin@example.invalid`) and audited UAT learning content.
- **Gate 3 (`GAP-01`):** Fail-closed `app_metadata` parsing (`401` on `null`/non-object `app_metadata` or `null`/blank/non-string `role`; default `"user"` only when absent; normalized unknown string preserved and rejected with `403`) + shared `require_student_principal`, `require_admin_principal`, `require_known_principal` across all 16 routers.
- **Gate 4:** `PHY-01` (main manifest `INTERNET` permission), `GAP-02` (`Annotated[tuple[str, ...], NoDecode]` CORS env parsing), `PHY-06` (minimal unauthenticated `/health` hidden from OpenAPI + runbook note), `GAP-04` (`GET /api/v1/learning/modules/{module_id}/lessons` + OpenAPI `67` ops + Flutter/Next.js consumers), `GAP-03` (`>= 1.0` with `budgetAmount > 0` guard across 4 Android/Web UI surfaces without modifying `HEALTH_CHECK_V1`), `PHY-02`/`PHY-04`/`PHY-05` (scrollable landscape/keyboard-safe auth forms, client validation, busy state, themed error banner, Semantics/AutofillHints, `android:label="SAKUVA"`, preserving `com.example.sakuva`).
- **Gate 5:** Physical `Infinix X6833B` (`1027525362008986`, Android 14 / API 34) debug APK rebuild, install, and regression/UAT verification.

## 2. Explicit Boundaries Preserved

- Zero `.env*` reads; zero service-role credentials in backend code; zero `supabase db reset`; zero schema migrations; zero Git staging/commits/pushes/remote operations; zero `FR-19` quiz reactivation; zero changes to `HEALTH_CHECK_V1`/`BUDGET_DISCIPLINE` formula; `applicationId` kept `com.example.sakuva`.

