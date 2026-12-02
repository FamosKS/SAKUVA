# SAKUVA — Plan 015 Revision 1
## PH-05 Implementation Plan

**Plan ID:** `015`  
**Revision:** `1`  
**Status:** `APPROVED` *(Accepted by Project Owner `2026-12-01`)*  
**Plan:** PH-05  
**Basis:** Plan 014 Revision 1, Wave 0 Execution Report, and Gate 1 Assessment (`ACCEPT WITH CONDITIONS`)  
**Implementation Authorization:** `STAGE_0_THROUGH_STAGE_4_WS6_ACCEPTED_PASS` *(Stage 0, Stage 1A / `WS-1` / `M-06`, Stage 1B / `WS-2` / `F5-01`, Stage 2 / `WS-3` / `F5-02` + `WS-4` read-only, Stage 2 Closeout Local Full-Stack Smoke Verification, Stage 3 / `WS-5` Concurrency-Safe Behavior Rule Governance [`P5-D06`], and **Stage 4 / `WS-6` Privacy-Hardened Admin Aggregate Analytics [`F5-03`]** accepted `PASS` locally by Project Owner [`2026-12-01`–`2026-12-02`]; `WS-7` / `M-07` remains `DEFERRED / BLOCKED` pending `C-01` remote verification; remote database operations, Git staging/commit/push, quiz implementation, and deployment remain `NOT GRANTED`)*  
**Repository:** `D:\Flutter\sakuva`  
**Executor:** Gemini 4 Neon in Antigravity

---

## Owner Approval & Authorization Record

- **Plan ID & Revision:** `Plan 015 Revision 1`
- **Decision:** `APPROVED` (Plan 015 Revision 1 accepted as the approved PH-05 implementation plan; archived at `plans/015-ph05-implementation.md`; no further planning-document revision cycle)
- **Date/Time:** `2026-12-01 09:58:34 +07:00`
- **Approval Wording (Faithful Quotation):**
  > *"I explicitly approve and authorize the following: Accept Plan 015 Revision 1 as the approved PH-05 implementation plan. Save the approved document at `plans/015-ph05-implementation.md`. Do not initiate another planning-document revision cycle. ... Authorization granted: Plan 015 archival, Stage 0, and Stage 1A local-only implementation and verification. Authorization not granted: Stage 1B, Stage 2A, Stage 2B, Stage 2C, WS-5, WS-6, WS-7, M-07, remote operations, Git staging/commit/push, and deployment."*

### Execution & Closeout Acceptance Record (`2026-12-01`)

| Stage / Workstream | Execution & Verification Summary | Project Owner Status |
|---|---|---|
| Stage 0 — Contract Hygiene (`G1-F01`) | One-line response description fix in `contracts/openapi.json` (`Published contextual financial guide details.`); JSON, `$ref`, and `65`-op baseline verified. | **ACCEPTED (`PASS`)** |
| Stage 1A — DB Foundation & `M-06` (`WS-1`) | Local Supabase (`127.0.0.1:55422`): `11/11` migrations applied, `supabase test db` `135/135 PASS`, `supabase db lint --schema public` `0` errors / `0` warnings; `M-06` non-destructive quiz revoke/freeze verified; `0` remote operations. | **ACCEPTED (`PASS`)** |
| Stage 1B — Contextual Financial Guidance (`WS-2` / `F5-01`) | Implemented across FastAPI, Next.js `/guidance`, and Flutter `/app/guidance` (`5` bottom tabs preserved, zero quizzes, canonical `GET /api/v1/learning/contextual`, strict `read`/`completed` `C-05`, allowlisted `action_target`). Verified `116` backend pytest, `102` frontend tests (`typecheck`/`lint`/`next build --webpack`), `226` Flutter tests (`dart format`/`flutter analyze` `0` issues). | **ACCEPTED (`PASS`)** |
| Stage 2 — Admin Governance (`WS-3` / `F5-02` + `WS-4` read-only) | Implemented non-quiz Admin Guidance CMS, immutable Audit Viewer, and read-only Behavior Rules Viewer (`P5-D06` lock enforced) across FastAPI and Next.js (`/admin`, `/admin/guidance`, `/admin/audit`, `/admin/rules`). Verified `120` backend pytest, `62/65` OpenAPI parity (exact `3` blocked ops unimplemented: `PATCH /admin/behavior-rules/{key}`, `GET /admin/dashboard/{overview,learning}`), `112` frontend tests, `typecheck`, `lint`, `next build --webpack` `exit 0`. | **ACCEPTED (`PASS`)** |
| Stage 2 Closeout — Live Local Full-Stack Smoke Verification (`2026-12-01`) | Executed against live local Docker Supabase (`127.0.0.1:55421` API / `55422` PostgreSQL, `ES256` JWKS), live FastAPI, and live Next.js (`next start`): **Live local full-stack smoke: `PASS`**; **JWT / RLS / Admin authorization: `PASS`** (`401` unauth, `403` non-admin, `0` `/api/v1/admin/*` calls from non-admin SSR, cross-user PostgREST RLS & admin personal-financial isolation verified); **Next.js under-18 `guardian_acknowledgement` consent gate: `PASS`** (streaming `NEXT_REDIRECT;replace;/onboarding;307;` before guardian consent, `200 OK` after acceptance); **Immutable audit triggers & DB immutability (`prevent_admin_audit_mutation`): `PASS`**; **WS-4 active+inactive visibility & WS-5 (`405`) / WS-6 (`404`) locks: `PASS`**. **Repository baseline preservation (pre-closeout-sync): `153/153` non-environment working-tree entries unchanged** (`0` staged; `.env.local` excluded and never accessed). | **ACCEPTED (`PASS`)** |
| Stage 3 — Concurrency-Safe Behavior Rule Governance (`WS-5` / `P5-D06`, `2026-12-01`) | Implemented `PATCH /api/v1/admin/behavior-rules/{key}` across PostgreSQL (2 forward-only migrations), FastAPI, and Next.js `/admin/rules` editor enforcing all 6 approved `P5-D06` bounds, cross-parameter `threshold_gap + minimum_elapsed_ratio <= 0.90`, permanent `BUDGET_EXCEEDED.is_active = true`, toggleable `is_active` for the other two rules, immutable fields (`id`, `rule_key`, `version`, `severity`, `window_days = 7`, `min_confirmed_days = 5`), optimistic concurrency `expected_version` (`HTTP 409`), and immutable audit logging. Verified `172/172` pgTAP, `0` DB lint errors, `125/125` FastAPI pytest, `63/65` OpenAPI parity, `0` service-role refs, `114/114` Next.js tests, TypeScript `PASS`, ESLint `PASS`, Webpack production build `PASS`, `10/10` live local full-stack smoke groups `PASS`, and `130/130` unrelated baseline entries preserved. | **ACCEPTED — `PASS`** |
| Stage 4 — Privacy-Hardened Admin Aggregate Analytics (`WS-6` / `F5-03`, `2026-12-02`) | Implemented `GET /api/v1/admin/dashboard/overview` and `GET /api/v1/admin/dashboard/learning` across PostgreSQL (1 forward-only local migration `202612010004_ph05_ws6_admin_analytics.sql`), FastAPI, OpenAPI (`65/65` parity + additive `429`/`422`), and Next.js `/admin/analytics` under approved Gate 1 (`G1-D1`, `G1-D2`: atomic PostgreSQL `20 req / 60s` per admin & endpoint, fail-closed `429` + `Retry-After` + `X-RateLimit-*`) and Gate 2 (`G2-D1`–`G2-D4`, `G0-D1`: dedicated immutable `admin_analytics_access_logs` recording `ALLOWED`/`RATE_LIMITED` only, structured FastAPI security logs for `401`/`403` without tokens/PII, uniform `n < 5` suppression including `n = 0`, complementary suppression `C-02`, dynamic top-N omission `P5-D05`, zero quiz metrics, zero admin `SELECT` on personal tables, analytics-focused UI without extra audit viewer). Verified `210/210` pgTAP, `0` DB lint errors/warnings, `129/129` FastAPI, `65/65` OpenAPI parity, `0` service-role refs, `117/117` Next.js tests, TypeScript/ESLint/Webpack build `PASS`, and `9/9` live local full-stack smoke `PASS` (local verification only; does not imply remote verification or production deployment). | **ACCEPTED — `PASS`** |

### Stage 3 / WS-5 Acceptance Record (`2026-12-01`)

- **Decision:** **`STAGE 3 / WS-5: ACCEPTED — PASS`** (`2026-12-01`)
- **Accepted Verification Evidence:**

| Verification | Accepted result |
|---|---|
| Database migrations | 2 forward-only migrations applied (no `supabase db reset`; local `127.0.0.1:55422` only) |
| pgTAP | `172/172 PASS` (`7/7` files) |
| Database lint | `0` errors (`supabase db lint --schema public`) |
| FastAPI | `125/125 PASS` |
| Next.js | `114/114 PASS` |
| TypeScript | `PASS` (`tsc --noEmit`, `0` errors) |
| ESLint | `PASS` (`eslint .`, `0` errors / `0` warnings) |
| Webpack production build | `PASS` (`next build --webpack`, `exit 0`) |
| Full-stack smoke | `10/10 PASS` (live local Docker Supabase + FastAPI + Next.js `next start`) |
| OpenAPI parity | `63/65` (only blocked `WS-6` analytics ops unimplemented) |
| Service-role scan | `0` references |
| Repository preservation | `130/130` unrelated baseline entries preserved (`0` staged; `.env.local` excluded) |

- **Applied Forward-Only Migrations:**
  1. `supabase/migrations/202612010002_ph05_ws5_behavior_rule_bounds.sql` (table CHECK constraint keeping `BUDGET_EXCEEDED` active + updated `admin_update_behavior_rule` enforcing approved `P5-D06` bounds, cross-parameter guard, activation policy, and immutable field locks).
  2. `supabase/migrations/202612010003_ph05_ws5_fix_postgrest_conflict_errcode.sql` (concurrency correction).
- **Concurrency Correction Recorded:**
  - PostgreSQL SQLSTATE `40001` (`serialization_failure`) caused PostgREST `14.18` / hasql to retry deterministic version conflicts in a backoff loop until upstream timeout (`HTTP 504` → FastAPI `502`).
  - Corrective forward-only migration `202612010003_ph05_ws5_fix_postgrest_conflict_errcode.sql` raises `'behavior_rule_version_conflict'` with SQLSTATE **`P0001`** (consistent with all other SAKUVA conflict RPCs) so stale `expected_version` returns **`HTTP 409 Conflict`** immediately without overwriting newer changes.
- **Retained Immutable Audit Evidence (Stage 3 / WS-5 Local Smoke):**
  - `51` total rows in local `public.admin_audit_logs` at final smoke cleanup:
    - `36` previously retained rows (`5` historical rows + `31` immutable Stage 2 smoke rows).
    - `15` additional immutable WS-5 smoke audit rows (covering live WS-5 smoke mutations and audited seed-version restoration).
  - `0` historical audit rows deleted or modified. Immutable audit records were **not** cleaned up or deleted.
  - All `3` behavior rules were restored to exact seeded `parameters`, `is_active = true`, and `version = 1`; synthetic smoke learner records were deleted; synthetic smoke admin accounts remain disabled.

**Stage 3 / WS-5 Acceptance & Two-Document Closeout Sync Authorization (`2026-12-01`):**
> *"The Project Owner has explicitly decided: STAGE 3 / WS-5: ACCEPTED — PASS. ... The Project Owner also explicitly authorizes a narrowly scoped synchronization of the following two authoritative documents: `plans/015-ph05-implementation.md`, `docs/DEVELOPMENT_ROADMAP.md`. ... Blocked workstreams must remain blocked: WS-6 / F5-03 — Aggregate Analytics; WS-7 / M-07 — Destructive Quiz Removal. The Project Owner has NOT authorized: Git staging, Git commit, Git push, Branch switching, Git reset, Discarding existing modifications, Deployment."*

### Stage 4 / WS-6 Acceptance Record (`2026-12-02`)

- **Decision:** **`STAGE 4 / WS-6 (F5-03): ACCEPTED — PASS`** *(local implementation & verification accepted `2026-12-02`; `WS-1` through `WS-6` implemented and locally verified; `WS-7` / `M-07` remains `DEFERRED / BLOCKED` and `C-01` remote verification remains pending; no remote database verification or production deployment is implied)*
- **Approved Governance Decisions Implemented:**
  - `G1-D1` & `G1-D2` (Analytics Rate Limiting Gate): PostgreSQL-backed atomic rate limiting (`public.admin_analytics_rate_limits`, zero direct `public`/`anon`/`authenticated` privileges) inside `SECURITY DEFINER` analytics RPCs enforcing `20` requests per `60` seconds per verified `admin_id` and endpoint, fail-closed behavior, `HTTP 429` (`RATE_LIMITED`), `Retry-After`, and `X-RateLimit-*` (`X-RateLimit-Limit`, `X-RateLimit-Remaining`, `X-RateLimit-Reset`) + `X-Correlation-Id` headers.
  - `G2-D1` & `G2-D2` (Analytics Access Auditing Gate): Dedicated immutable table `public.admin_analytics_access_logs` (separate from write-only `public.admin_audit_logs`, scalar-only columns, `BEFORE UPDATE OR DELETE` trigger `prevent_admin_analytics_audit_mutation`, admin-only `SELECT` RLS) recording `ALLOWED` (`200`) and `RATE_LIMITED` (`429`) atomically fail-closed with zero unused `DENIED` database outcome; HTTP `401`/`403` security denials recorded via structured FastAPI security logs (`sakuva.security.admin_analytics`) without tokens or personal information.
  - `G2-D3` (Privacy / `C-02` & `P5-D05` Hybrid): Uniform cohort suppression for every `n < 5` including `n = 0` (`COHORT_BELOW_THRESHOLD`), complementary suppression (`COMPLEMENTARY_SUPPRESSION`) on mutually exclusive partitions and dynamic age-group breakdowns, dynamic top-N omission with coarse `meta.has_suppressed_buckets`, coarse fixed `Asia/Jakarta` windows (`ALL_TIME`, `LAST_7_DAYS`, `LAST_30_DAYS`), zero quiz metrics, and zero admin `SELECT` RLS policies on personal financial tables.
  - `G2-D4` (Frontend Scope): Dedicated Next.js `/admin/analytics` workspace focused on analytics overview and learning/capability analytics; no additional audit viewer UI introduced.
  - `G0-D1` (Migration & Contract Sync): One forward-only local migration (`supabase/migrations/202612010004_ph05_ws6_admin_analytics.sql`) plus additive OpenAPI `429` (`TooManyRequests`) and `422` (`ValidationError`) responses in `contracts/openapi.json`.
- **Accepted Verification Evidence:**

| Verification | Accepted result |
|---|---|
| Database migration | `1` forward-only local migration applied (`202612010004_ph05_ws6_admin_analytics.sql` on local `127.0.0.1:55422` only; no `supabase db reset`; zero remote ops) |
| pgTAP | `210/210 PASS` (`8/8` files; `172` existing + `38` new WS-6 assertions) |
| Database lint | `0` errors and `0` warnings (`supabase db lint --schema public`) |
| FastAPI | `129/129 PASS` |
| OpenAPI parity | `65/65` operations (`0` broken `$ref`s; additive `429`/`422` verified) |
| Next.js | `117/117 PASS`, TypeScript `PASS` (`0` errors), ESLint `PASS` (`0` errors / `0` warnings) |
| Webpack production build | `PASS` (`next build --webpack`, `exit 0`; `/admin/analytics` dynamic `ƒ`) |
| Live local full-stack smoke | `9/9 PASS` (local Docker Supabase `55421`/`55422` + live FastAPI + live Next.js `next start`) |
| Security & isolation | `0` service-role runtime references; `0` admin `SELECT` RLS policies on personal financial tables; `0` unused `DENIED` rows in PostgreSQL |
| Repository preservation | `139/139` unrelated baseline entries preserved byte-for-byte (`0` staged; `frontend/.env.example` left unstaged; `.env.local` never accessed) |

- **Non-Blocking Operational Limitation Recorded (Fail-Closed):**
  - Under high single-admin burst concurrency exceeding PostgREST's default 10-connection pool (e.g., 12+ simultaneous requests from the same admin to the same analytics endpoint), queued calls serialize behind the per-`(admin_id, endpoint, window_start)` PostgreSQL row lock and **fail closed (`HTTP 502`)** if waiting past `httpx`'s 5-second default timeout — preserving fail-closed safety with zero unthrottled leaks. Modest burst concurrency (`<= 4` concurrent calls) completes cleanly within seconds.
- **Retained Local Immutable Audit Evidence (Stage 4 / WS-6 Local Smoke):**
  - `99` total rows in local `public.admin_audit_logs` (`51` prior + `48` immutable WS-6 smoke CMS setup/teardown rows; `0` historical rows deleted or modified).
  - `133` total rows in local `public.admin_analytics_access_logs` (`100%` `ALLOWED`/`RATE_LIMITED`, `0` `DENIED`; `0` rows deleted or modified).
  - `0` rows remaining in `public.admin_analytics_rate_limits`; all synthetic smoke learners/periods/tracking/forecasts/progress/modules/lessons removed (seed counts intact: `profiles = 3`, `behavior_rules = 3`, `learning_modules = 1`, `lessons = 1`); synthetic smoke admin accounts remain disabled.
- **Stage 4 / WS-6 Closeout Synchronization & Allowlist Preparation Authorization (`2026-12-02`):**
  > *"The Project Owner has explicitly authorized: 1. Acceptance of WS-6 as PASS. 2. Closeout synchronization of: `plans/015-ph05-implementation.md`, `docs/DEVELOPMENT_ROADMAP.md`. 3. Preparation of an exact curated Git checkpoint allowlist for subsequent Project Owner review. This authorization does NOT include Git staging, commit, push, remote database operations, or WS-7/M-07 implementation."*

**Retained Synthetic Audit & Local Database Evidence (Stage 2 Smoke Closeout):**
- `5` historical `admin_audit_logs` rows preserved intact (`0` historical audit records deleted).
- `31` immutable synthetic smoke audit rows retained (`14` from initial interrupted run + `17` from completed run; total `36` rows in local `public.admin_audit_logs`) because `admin_audit_logs` is enforced immutable by PostgreSQL trigger (`prevent_admin_audit_mutation`). Immutable audit records were **not** cleaned up or deleted.
- Both synthetic admin accounts (`smoke.admin.s2smoke1796130112@example.invalid` and `smoke.admin.s2smoke1796130867@example.invalid`) remain disabled (`encrypted_password = ''`, `banned_until = 'infinity'`, `role` removed from `raw_app_meta_data`) to satisfy the `admin_audit_logs.admin_id -> auth.users(id)` foreign key without mutating immutable audit records.
- All synthetic non-admin accounts and all synthetic test modules, lessons, context mappings, financial records, and synthetic inactive rule were removed (`0` remaining; seed counts preserved: `behavior_rules = 3`, `learning_modules = 1`, `lessons = 1`, `guidance_context_mappings = 0`).

**Closeout Synchronization Authorization (`2026-12-01`):**
> *"The Project Owner accepts the reported PASS results for: Stage 0, Stage 1A, Stage 1B / WS-2 / F5-01, Stage 2 / WS-3 / F5-02, Stage 2 / WS-4 read-only, Stage 2 local full-stack smoke verification. Proceed with formal closeout synchronization and preparation for the next governance gate. ... This authorization does NOT authorize: WS-5 implementation, Behavior-rule PATCH endpoint changes, Database migrations, WS-6 aggregate analytics, C-02 implementation, WS-7 M-07, Destructive SQL, Remote Supabase operations, Git staging, commit, or push."*

---

## 1. Purpose

This plan defines the implementation sequence, scope boundaries, verification requirements, and acceptance criteria for PH-05.

Plan 015 is based on the accepted Gate 1 outcome:

**ACCEPT WITH CONDITIONS**

The plan may schedule workstreams assessed as ready, while preserving explicit blockers for workstreams that depend on unresolved governance decisions or additional authorization.

Approval of Plan 015 does not authorize implementation. Each implementation stage remains subject to separate, explicit Project Owner authorization.

## 2. Baseline and Governance Constraints

The following conditions are mandatory:

1. Preserve the existing repository branch and HEAD baseline.
2. Preserve every pre-existing unrelated working-tree change.
3. Do not stage, commit, push, deploy, or perform remote database mutations.
4. Do not read, open, hash, parse, copy, or otherwise process `.env.local` or other protected Class III secret contents.
5. Never introduce service-role credentials into application or backend runtime code.
6. Preserve Supabase caller-JWT and RLS security boundaries.
7. Preserve existing PH-04 closure limitations and accepted physical-device UAT evidence.
8. Preserve the existing five-tab Flutter navigation structure.
9. Do not fabricate transactions, financial activity, or analytics data.
10. Rupiah financial values remain integer-only.
11. Maintain Asia/Jakarta date semantics.
12. All implementation must follow the existing project architecture and favor minimal, maintainable abstractions.

### 2.1 Existing repository integrity baseline

The Gate 1 assessment reports:

- Branch and HEAD unchanged.
- Six authorized documentation/contract files modified by Wave 0.
- Zero staged changes.
- Ninety-five unrelated pre-existing non-environment entries preserved.
- No source, database, migration, test, or dependency changes during Gate 1.
- `.env.local` excluded from inspection and processing.

Before any future implementation stage, the executor must independently establish a fresh working-tree baseline manifest. The manifest must distinguish authorized existing changes from new stage changes.

The executor must not reset, clean, stash, overwrite, or otherwise disturb pre-existing work.

## 3. Gate 1 Conditions and Required Hygiene

### 3.1 G1-F01 — OpenAPI response description

The OpenAPI response description still contains stale quiz-related wording:

`Lesson and answer-redacted quiz questions.`

Required correction:

`Published contextual financial guide details.`

Schedule this one-line correction in the first separately authorized contract-editing window. It must not be silently applied during plan preparation.

### 3.2 G1-F02 — TDD diagram/OCR wording

The non-normative OCR/comment in TDD §2 containing the old quiz wording is optional documentation maintenance.

It is not a PH-05 implementation blocker and must not expand the initial remediation scope.

### 3.3 G1-F03 — Historical roadmap wording

Historical PH-03/PH-04 wording in the roadmap is non-blocking.

Do not rewrite historical records merely to make them resemble current status. Any cleanup must preserve historical accuracy and be separately scoped.

## 4. Workstream Authorization Boundaries

### 4.1 Eligible for scheduling

The following workstreams are assessed as ready for detailed implementation planning:

| Workstream | Scope | Planning / Execution status |
|---|---|---|
| WS-1 | Stage 1A database schema and non-destructive M-06 quiz-object freeze/revoke | `PASS` (Accepted `2026-12-01`) |
| WS-2 | F5-01 contextual financial guidance vertical slice | `PASS` (Accepted `2026-12-01`, incl. live smoke) |
| WS-3 | F5-02 non-quiz Admin Guidance CMS and immutable audit viewer | `PASS` (Accepted `2026-12-01`, incl. live smoke) |
| WS-4 | Behavior rules read-only administrative views | `PASS` (Accepted `2026-12-01`, incl. live smoke) |

### 4.2 Explicitly blocked

| Workstream | Scope | Required condition |
|---|---|---|
| WS-5 | Behavior rules mutation | **`ACCEPTED — PASS` / `COMPLETED` (`2026-12-01`)** — `P5-D06` implemented & verified across PostgreSQL, FastAPI, Next.js, and live local smoke |
| WS-6 | Admin Aggregate Analytics | **`ACCEPTED — PASS` / `COMPLETED` (`2026-12-02`)** — Approved Gate 1 (`G1-D1`, `G1-D2`) and Gate 2 (`G2-D1`–`G2-D4`, `G0-D1`) implemented & locally verified (`210/210` pgTAP, `0` DB lint, `129/129` FastAPI, `65/65` OpenAPI parity, `117/117` Next.js, `9/9` live local smoke; local PASS does not imply remote deployment) |
| WS-7 | M-07 destructive quiz database removal | **`DEFERRED / BLOCKED`** — `C-01` remote verification remains pending (`VERIFIED_PASS` required), followed by separate explicit destructive-operation authorization |

No implementation stage may bypass these conditions.

## 5. Proposed Implementation Sequence

### Stage 0 — Contract Hygiene

**Scope**

- Correct G1-F01 in `contracts/openapi.json`.
- Confirm the revised response description remains consistent with the published contextual financial guide contract.
- Validate JSON syntax and OpenAPI references.
- Confirm no quiz-related contract surface is reintroduced.

**Acceptance criteria**

- The exact stale description is absent.
- The replacement wording is present.
- OpenAPI remains valid.
- No unrelated contract changes are introduced.
- Existing 65-operation contract baseline is preserved unless a separately approved change explicitly requires otherwise.

**Authorization:** Explicitly granted (`2026-12-01`).

### Stage 1A — Database Foundation and M-06

**Scope**

- Implement the approved PH-05 database foundation.
- Implement M-06 as a non-destructive quiz object revoke/freeze operation.
- Retain required audit tables and triggers.
- Preserve existing financial and learning data invariants.
- Do not perform M-07 destructive drops.

**Required verification**

- Migration syntax and ordering.
- Local database migration execution.
- Relevant pgTAP coverage.
- RLS and privilege checks.
- Idempotency and rollback/recovery considerations.
- Confirmation that audit records and required triggers remain available.
- Confirmation that quiz objects are frozen/revoked without destructive removal.

**Acceptance criteria**

- M-06 behavior matches the approved contract.
- No destructive quiz database operation occurs.
- No service-role credential is introduced into application runtime code.
- Database security boundaries remain intact.
- Tests and migration checks pass.

**Authorization:** Explicitly granted for local Supabase (`127.0.0.1:55422`) only (`2026-12-01`).

### Stage 1B — F5-01 Contextual Financial Guidance

**Scope**

Implement the contextual financial guidance vertical slice across:

1. FastAPI backend.
2. Next.js user portal.
3. Flutter Android application.

The implementation must follow the Wave 0 contracts and existing architecture.

**Functional boundaries**

- Guidance content is contextual and educational.
- The feature must not represent estimates or guidance as confirmed financial transactions.
- Existing transaction records remain untouched.
- No synthetic transaction generation is permitted.
- Preserve integer Rupiah semantics.
- Maintain existing authentication, caller-JWT, and RLS boundaries.
- Preserve the five-tab Flutter navigation structure.
- Do not reintroduce quiz functionality or quiz response fields.

**Required verification**

- Backend unit and route tests.
- Contract/API parity checks.
- Next.js component and route tests.
- TypeScript and lint checks.
- Flutter targeted tests and relevant existing regression tests.
- Cross-platform consistency checks.
- Working-tree baseline comparison.

**Acceptance criteria**

- The feature is functional across the three intended application surfaces.
- No unauthorized API or database contract changes occur.
- No existing financial workflow regresses.
- User-facing copy remains supportive and non-judgmental.
- Tests and static checks pass.

**Authorization:** Explicitly granted and accepted (`PASS`, `2026-12-01`, including Stage 2 Closeout live local full-stack smoke verification).

### Stage 2A — F5-02 Admin Guidance CMS

**Scope**

Implement the non-quiz Admin Guidance CMS.

Before implementation, confirm the minimal MVP navigation and preview scope required by C-06. Do not expand into a general-purpose content management system.

**Required capabilities**

- Authorized administrators can manage the approved guidance content.
- Existing admin role enforcement remains mandatory.
- Unauthorized users receive appropriate denial responses.
- Existing immutable write audit logging remains in effect.
- No individual user financial records are exposed to administrators.
- No quiz authoring or quiz management surface is introduced.

**Required verification**

- Admin authorization and negative-access tests.
- Content creation/update validation tests.
- Audit trigger and audit record verification.
- API contract parity.
- Frontend tests and production build.
- Regression checks for existing admin routes.

**Acceptance criteria**

- Only authorized administrators can perform permitted content operations.
- Write actions remain auditable.
- The implementation stays within the agreed minimal MVP scope.
- No individual financial data is exposed.

**Authorization:** Explicitly granted as part of Stage 2 and accepted (`PASS`, `2026-12-01`, including live local full-stack smoke verification).

### Stage 2B — F5-02 Immutable Audit Viewer

**Scope**

Provide an administrative read-only viewer for the approved immutable write audit records associated with guidance management.

This workstream must remain distinct from the deferred Analytics Access Auditing Gate.

**Required boundaries**

- Read-only access to the intended audit records.
- No audit record modification or deletion.
- No broad access to unrelated security or analytics audit datasets.
- Existing administrator authorization remains mandatory.
- Preserve existing audit triggers and tables.

**Acceptance criteria**

- Viewer data is read-only.
- Unauthorized access is denied.
- Existing audit records remain immutable.
- No deferred analytics governance capability is implicitly implemented.

**Authorization:** Explicitly granted as part of Stage 2 and accepted (`PASS`, `2026-12-01`, including live local full-stack smoke verification and DB immutability proof).

### Stage 2C — Behavior Rules Read-Only Views

**Scope**

Implement the approved read-only administrative views for behavior rules.

**Explicit exclusions**

- No behavior rule creation or mutation.
- No numeric threshold changes.
- No assumption that P5-D06 is final.
- No analytics aggregation or access beyond the currently approved boundaries.

**Acceptance criteria**

- Read-only behavior is enforced at the API and database layers.
- Unauthorized users cannot access the views.
- Existing behavior rules remain unchanged.
- No mutation endpoint is introduced as part of this workstream.

**Authorization:** Explicitly granted as part of Stage 2 and accepted (`PASS`, `2026-12-01`, including live local full-stack smoke verification; `WS-5` mutations remain blocked on `P5-D06`).

## 6. Deferred Workstreams

### 6.1 WS-5 — Behavior Rules Mutation (`ACCEPTED — PASS` / `COMPLETED` `2026-12-01`)

Project Owner explicitly approved all `P5-D06` governance decisions and authorized Stage 3 / `WS-5` local implementation (`2026-12-01`):

- `BUDGET_EXCEEDED.threshold ∈ [1.00, 1.25]` (default `1.00`), `BUDGET_EXCEEDED.is_active` permanently `true`.
- `HIGH_SPENDING_PACE.threshold_gap ∈ [0.10, 0.45]` (default `0.20`), `HIGH_SPENDING_PACE.minimum_elapsed_ratio ∈ [0.15, 0.45]` (default `0.20`), cross-parameter invariant `threshold_gap + minimum_elapsed_ratio <= 0.90`, `is_active` toggleable.
- `CATEGORY_SPENDING_SPIKE.increase_threshold ∈ [0.15, 1.50]` (default `0.30`), integer Rupiah `min_previous_daily_average ∈ [5000, 100000]` (default `10000`), integer `min_current_spending_days ∈ [2, 5]` (default `2`), `is_active` toggleable.
- Immutable fields strictly enforced at PostgreSQL RPC and FastAPI layers: `id`, `rule_key`, `version`, `severity`, `window_days = 7`, `min_confirmed_days = 5`; optimistic concurrency `expected_version` (`HTTP 409`) and immutable `admin_audit_logs` preserved.
- Authorized forward-only local migration without `supabase db reset`; `WS-6` (`F5-03`), `WS-7` (`M-07`), remote operations, Git staging/commit/push, and deployment remain strictly `NOT GRANTED`.

### 6.2 WS-6 — Admin Aggregate Analytics (`ACCEPTED — PASS` / `COMPLETED` `2026-12-02`)

Project Owner explicitly approved Gate 1 (`G1-D1`, `G1-D2`) and Gate 2 (`G2-D1`–`G2-D4`, `G0-D1`), authorized Stage 4 / `WS-6` (`F5-03`) local implementation, and accepted the verification results as **`PASS`** (`2026-12-02`):

- **Gate 1 (Analytics Rate Limiting):** PostgreSQL-backed atomic rate limiting (`public.admin_analytics_rate_limits`) inside trusted `SECURITY DEFINER` RPCs enforcing `20` requests per `60` seconds per verified admin and endpoint with fail-closed behavior, `HTTP 429` (`RATE_LIMITED`), `Retry-After`, and `X-RateLimit-*` headers.
- **Gate 2 (Analytics Access Auditing):** Dedicated immutable `public.admin_analytics_access_logs` (distinct from write-only `public.admin_audit_logs`) atomically recording `ALLOWED` (`200`) and `RATE_LIMITED` (`429`) fail-closed with zero unused `DENIED` database outcome; HTTP `401`/`403` security events logged via structured FastAPI security logs without tokens or personal information.
- **Privacy & UI Scope:** Uniform cohort suppression for every `n < 5` including `n = 0`, complementary suppression (`C-02`), dynamic top-N omission (`P5-D05`), coarse `Asia/Jakarta` windows, zero quiz metrics, zero admin `SELECT` RLS policies on personal tables, zero service-role usage, and focused Next.js `/admin/analytics` UI without an additional audit viewer.
- **Verification & Operational Limitation:** `1` forward-only local migration (`202612010004_ph05_ws6_admin_analytics.sql`), `210/210` pgTAP, `0` DB lint errors/warnings, `129/129` FastAPI, `65/65` OpenAPI parity (with additive `429`/`422`), `117/117` Next.js tests, TypeScript/ESLint/Webpack production build `PASS`, `9/9` live local full-stack smoke `PASS`. Non-blocking fail-closed operational limitation: single-admin burst concurrency exceeding PostgREST's 10-connection pool serializes on the PostgreSQL row lock and fails closed (`HTTP 502`) past `httpx`'s 5-second timeout. Local `PASS` does not imply remote verification (`C-01` pending) or production deployment.

### 6.3 WS-7 — M-07 Destructive Quiz Database Removal (`DEFERRED / BLOCKED`)

Remain blocked until:

1. C-01 remote verification is independently completed.
2. The result is explicitly recorded as `VERIFIED_PASS`.
3. The Project Owner issues separate explicit authorization for the destructive operation.

M-06 must not be interpreted as permission to execute M-07.

## 7. Cross-Platform Integration and Regression Strategy

Cross-platform verification must proceed incrementally.

After each eligible vertical slice:

- Verify FastAPI request/response behavior against OpenAPI.
- Verify Next.js behavior against the same contract.
- Verify Flutter API integration and user-facing behavior.
- Run targeted tests before broader regression suites.
- Confirm that existing PH-04 functionality remains unaffected.
- Preserve all unrelated dirty working-tree entries.

Full PH-05 closeout must not be declared solely because WS-1 through WS-4 are implemented.

WS-5 and WS-6 remain outstanding governance-dependent work. The final PH-05 status must accurately reflect any unresolved workstream or limitation.

## 8. Clean-Code and Engineering Requirements

All implementation must:

- Follow existing module and folder conventions.
- Avoid unnecessary abstraction layers, repositories, use cases, dependency injection frameworks, or code generation.
- Prefer straightforward, maintainable implementations.
- Keep validation and authorization at the correct backend/database boundaries.
- Avoid duplicated business rules across platforms where the existing API contract is the source of truth.
- Include meaningful negative tests, not only happy-path tests.
- Avoid unrelated refactoring and opportunistic dependency upgrades.
- Avoid introducing dependencies unless a concrete requirement justifies them.

## 9. Stage-Level Repository Integrity Protocol

Before each separately authorized stage:

1. Record branch and HEAD.
2. Record staged and unstaged changes.
3. Record untracked paths.
4. Create a modified-path baseline manifest.
5. Exclude `.env.local` and protected secret contents from all processing.
6. Identify the exact paths authorized for that stage.

After each stage:

1. Compare the working tree against the baseline manifest.
2. Confirm only authorized paths changed.
3. Confirm pre-existing dirty entries were preserved.
4. Confirm no unexpected staged files exist.
5. Run `git diff --check`.
6. Report every changed, added, deleted, and untracked path.
7. Report tests and checks with exact results.

Never use destructive Git cleanup commands to achieve a clean status.

## 10. Reporting Requirements

Each stage report must include:

- Stage identifier and authorization reference.
- Actual implementation summary.
- Exact changed-path inventory.
- Database/API/UI changes, where applicable.
- Tests executed and exact pass/fail counts.
- Static analysis, lint, typecheck, and build results.
- Security and authorization verification.
- Repository integrity comparison.
- Known limitations and unresolved observations.
- Explicit confirmation that deferred workstreams were not implemented.

A failed check must be reported as failed. Do not substitute an assumption or an unexecuted check for verification evidence.

## 11. PH-05 Closeout Criteria

PH-05 may only be considered complete when:

- All required, authorized PH-05 workstreams have passed their acceptance criteria.
- Cross-platform integration verification is complete.
- Existing regression tests pass.
- Database and API security boundaries are verified.
- No unresolved critical or high-severity implementation defects remain.
- Deferred governance work is either resolved through explicit decisions or accurately recorded as a limitation.
- Repository integrity is demonstrated.
- The Project Owner explicitly accepts the final evidence.

If WS-5, WS-6, or WS-7 remains blocked, the final status must state the limitation. No workstream may be silently treated as complete.

## 12. Authorization Statement

This document is a planning artifact only.

**Plan 015 Revision 1 approval does not grant implementation authority.**

Each stage requires a separate, explicit Project Owner authorization specifying the permitted stage and scope.

No implementation, migration execution, dependency installation, remote database action, destructive operation, Git staging, commit, push, or deployment is authorized by this plan alone.

---

**End of Plan 015 Revision 1 — APPROVED (`WS-1` through `WS-6` / Stages 0–4 Accepted `PASS` Locally `2026-12-01`–`2026-12-02`; `WS-7` / `M-07` `DEFERRED / BLOCKED`, `C-01` Remote Verification Pending, Quiz Feature Hold Point Active, and Remote Operations, Git Staging/Commit/Push, and Deployment Remain `NOT GRANTED`)**
