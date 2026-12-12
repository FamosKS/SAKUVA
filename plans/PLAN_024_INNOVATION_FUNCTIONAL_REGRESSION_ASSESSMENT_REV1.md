# PLAN 024 — Innovation Functional Regression Assessment

| Field | Value |
|---|---|
| Plan ID | `PLAN-024` |
| Revision | 1 |
| Status | `PENDING_APPROVAL` — document approved 2026-12-04 11:53 WIB; awaiting decisions `P24-D01`–`P24-D09` |
| Project | SAKUVA |
| Executor | Claude Opus 5.5 (Antigravity) |
| Assessment date | 2026-12-04 (Asia/Jakarta, UTC+7) |
| Environment | Local UAT only |
| Plan type | Assessment / testing. No implementation work. |
| Authorization held | Plan preparation only. Nothing in this plan may be executed until the Project Owner explicitly approves `PLAN-024` Revision 1 and decides items `P24-D01` to `P24-D09` (Section 9). |
| Storage | Out-of-repo artifact. Under §8 of the request, nothing was written to `plans/`. See `P24-D08`. |

---

## 1. Objective

Find out whether SAKUVA's existing innovations behave correctly in the running local system. Use the five existing UAT accounts, observe real behavior on the physical Android device, the live FastAPI API, and (if authorized) the Next.js Web client.

A previously passing unit, widget, integration, or feature test is **not** evidence of UAT `PASS`. Automated suites may be cited only as context in the "Limitations" field.

## 2. Scope

### 2.1 In scope

| # | Area | Primary surfaces | Test-ID prefix |
|---|---|---|---|
| 1 | Financial Health Check (`HEALTH_CHECK_V1`): `SUFFICIENT`, `LIMITED`, `INSUFFICIENT`, `UNKNOWN` | Android, API, Web | `HC` |
| 2 | Scenario Lab | Android only (client-side simulation) | `SL` |
| 3 | What If? | Android only (client-side simulation + read-only dashboard baseline) | `WI` |
| 4 | Financial Learning Companion (Panduan Saku), excluding quizzes | Android, API, Web | `LC` |
| 5 | Ritme Saku (Behavior Intelligence Engine) | Android, API, Web | `RS` |
| 6 | Prediksi Saku (SMA-7 cashflow and budget forecast) | Android, API, Web | `PS` |
| 7 | Existing manual financial management (read-only views) | Android, API, Web | `MF` |
| 8 | Authentication, authorization, isolation, consent gate | Android, API, Web | `AU` |
| 9 | Admin boundary and aggregate-only governance (read-only) | Web, API | `AD` |

### 2.2 Deferred and unavailable capabilities (classified, not assessed functionally)

| Capability | Classification | Planned check |
|---|---|---|
| Bank statement import (`FR-26`, Pillar 05B) | **DEFERRED / UNAVAILABLE — NOT IMPLEMENTED** | `DF-01`: confirm there is no user-facing entry point or API route |
| Automatic financial account aggregation (`FR-27`, Pillar 05C) | **DEFERRED / UNAVAILABLE — NOT IMPLEMENTED** | `DF-02`: same check |
| Real financial institution integration (bank or e-wallet) | **DEFERRED / UNAVAILABLE — NOT IMPLEMENTED**; outside the MVP | `DF-03`: same check |
| `FR-19` quiz functionality | **PERMANENTLY EXCLUDED** | `DF-04`: confirm there is no quiz UI, route, or endpoint |

For `DF-*` checks, `PASS` means the capability was confirmed absent, as expected. Finding any partial entry point is `FAIL` and is registered in `P024-D06`.

### 2.3 Out of scope

Persistent CRUD of any kind; schema or migration work; source, dependency, roadmap, or milestone changes; remote or production Supabase; performance or load testing; security penetration testing beyond the listed authorization-boundary checks.

## 3. Mandatory constraints and operational controls

| # | Constraint | Control during execution |
|---|---|---|
| C1 | Reuse the five existing UAT accounts | Only the five UUIDs in §4 are used. No sign-up flow is submitted. |
| C2 | Preserve fixture data | Stage 1 and Stage 5 inventories are compared (§7). Every diff is classified. |
| C3 | No account creation, deletion, promotion, or modification | No GoTrue admin calls and no `auth.users` writes. Role claims are only observed. |
| C4 | No persistent financial, tracking, budget, consent, or fixture writes | No submit or save action is pressed on any form. Forms may be opened, validated client-side, then cancelled. Write-triggering buttons are only observed (visible or enabled), never pressed, unless `P24-D01` Option B authorizes a specific call. |
| C5 | No migrations, seeds, resets, cleanup, truncation, or restoration | No `supabase db reset`, `supabase migration *`, or seed scripts. Database access is limited to `BEGIN READ ONLY` sessions. |
| C6 | No remote or production Supabase | Only `127.0.0.1:55421` (GoTrue/Kong) and `127.0.0.1:55422` (PostgreSQL). Host targets are verified in Stage 1. |
| C7 | No `.env*` access | `.env*` is never opened, listed, parsed, or copied. Services start only through the `R018-04` in-memory launcher already accepted in Plan 022/023. If a service needs `.env*`, execution stops. |
| C8 | No exposure of credentials or secrets | Tokens are held only in process memory. `Authorization` headers are redacted from saved API evidence. Every screenshot is reviewed before it is filed. Password fields stay obscured. See `P24-D04`. |
| C9 | No changes to source, dependencies, database structure, milestones, or roadmap | No edit tools are used on repository paths. |
| C10 | No Git staging, commits, pushes, branch switches, or remote operations | Only read-only Git commands are used: `rev-parse`, `status`, `diff --stat`. |
| C11 | Preserve working-tree state | The Stage 1 and Stage 5 Git manifests must match exactly. |

**Stop conditions (execution halts and the Project Owner is told):** an unexpected database diff appears during testing; a service cannot start without `.env*` or a configuration change; a secret appears in output; the installed APK does not match the source (`P24-D09`); any host is non-local; any test would need a write that has not been authorized.

## 4. Five-account coverage matrix design (`P024-D02` blueprint)

All accounts are pre-existing synthetic fixtures from Plan 023. Values are anchored at `as_of_date = 2026-12-04`.

| Account | UUID | Role / profile | Fixture anchor | Expected state | Test responsibilities |
|---|---|---|---|---|---|
| `uat.student.full@example.invalid` | `d1000000-0000-4000-8000-000000000001` | student, age group `18-20`, consented | P1 `ACTIVE` 2026-11-18 to 2026-12-17; P2 `CLOSED` 2026-11-01 to 2026-11-17 | P1 `SUFFICIENT` (score 95, 15/17 confirmed days); P2 `LIMITED` (score 91, 9/17 = 52.94%, banner shown) | HC `SUFFICIENT` and `LIMITED`, period switching, What If? baseline, Scenario Lab, budgets (Food 120%, Transport 100%, Study 30%), dashboard parity, Ritme/Prediksi read paths, learning catalog |
| `uat.student.insuff@example.invalid` | `…-000000000002` | student, `18-20`, consented | P3 `ACTIVE` 2026-11-20 to 2026-12-19 | `INSUFFICIENT`, score suppressed; ledger expense Rp47.000 vs confirmed-day expense Rp35.000; 3 confirmed days plus 1 `INCOMPLETE` (2026-11-30, Rp12.000) | HC `INSUFFICIENT`, ledger vs confirmed-day separation, forecast insufficiency, cross-user isolation probe against P1 |
| `uat.student.empty@example.invalid` | `…-000000000003` | student, `18-20`, consented | 0 periods | `UNKNOWN`, score suppressed | HC `UNKNOWN`, empty states on every feature, What If? / Scenario Lab without a baseline |
| `uat.student.minor@example.invalid` | `…-000000000004` | student, age 17, `age_group='17-18'`, 0 consents | none | Consent gate fails closed (`/app/onboarding`); feature routes blocked | Under-18 consent gate on Android, Web, and API; onboarding is not submitted |
| `uat.admin@example.invalid` | `…-000000000005` | `app_metadata.role='admin'` | Content: 2 UAT plus 1 seeded published module(s), 3 UAT plus 1 seeded lesson(s), 2 context mappings | Admin governance (Web/API); `403` on personal and `/learning/*` routes (`GAP-01`) | Admin boundary, aggregate-only analytics (`P24-D02`), content catalog read-only, audit log read |

Matrix cells use the four outcome values per account × feature × platform. A cell that is impossible by design (for example, an admin on Android student features) is filled with the expected rejection test, not left blank.

## 5. Five-stage methodology

### Stage 1 — Read-only repository and fixture baseline (`P024-D01`)

1. **Git manifest:** branch, HEAD, staged count, `git status --short` and `--untracked-files=all` counts, plus a SHA-256 of the sorted manifest text. `.env*` paths are listed by name only (Git already reports them) and never opened.
   - *Read-only snapshot taken while preparing this plan (2026-12-04 11:49 WIB):* branch `feature/f1-03-database-foundation`, HEAD `fe0f9e3ab5051986ee71d3f006bbc4788874e9be`, `STAGED=0`, `SHORT=124`, `UALL=200`. The Plan 023 closeout recorded 123/199. The newest working-tree entries date from 11:03 (the Plan 023 window), and nothing is newer. Stage 1 takes a fresh count, makes it the binding baseline, and records the 1-entry reconciliation.
2. **Service and host verification:** Docker containers `supabase_db_sakuva` and `supabase_auth_sakuva` are running. FastAPI is reachable at `127.0.0.1:8000/health` (after `P24-D05`). Next.js responds at `127.0.0.1:3000` if authorized. `adb devices` and `flutter devices` show `1027525362008986` (Infinix X6833B, Android 14 / API 34). `adb reverse` is set for 8000 and 55421.
3. **APK currency check (`P24-D09`):** record the installed `com.example.sakuva` version and `lastUpdateTime`, then compare with the latest modification time under `lib/`. If the APK predates relevant source changes, stop and escalate.
4. **Static write-trigger audit:** confirm that every write path in the clients is user-initiated. *Plan-prep evidence:* Flutter calls `POST /intelligence/behavior/analyze`, `POST /forecast/run`, and `POST /learning/lessons/{id}/complete` only from button callbacks: `insights_page.dart:211`, `forecast_page.dart:415`, `guidance_page.dart:592/605/701/714`. No `initState` auto-trigger was found. Stage 1 repeats this check for the Web portal (`frontend/lib/portal/api.ts:440/476/566`).
5. **Database inventory** (§7) inside `BEGIN READ ONLY`. Output is counts and digests only.
6. **Expected-value worksheet:** derive the expected values for HC, budgets, dashboard, SMA-7 windows, and behavior-rule thresholds by hand from fixture rows and the active `behavior_rules` configuration, read-only. Do this before any UI observation so expectations cannot be fitted to the results.

### Stage 2 — Authentication and isolation (`AU`)

| ID | Test | Account | Platform | Expected |
|---|---|---|---|---|
| AU-01 to AU-05 | Sign in | each of the 5 | Android | Students 1–3 land on the app shell; minor is routed to `/app/onboarding`; admin is rejected from or not routed into student features, as implemented |
| AU-06 | Sign in parity | all 5 | Web | Same routing as Android; admin reaches the admin area |
| AU-07 | `GET /api/v1/me` | all 5 | API | Correct `sub` and role; no client-supplied user ID honored |
| AU-08 | Admin on student routes (`/periods`, `/dashboard/summary`, `/intelligence/health-check`, `/learning/*`) | admin | API | `403` (`GAP-01`) |
| AU-09 | Student on `/admin/*` | full | API | `403` |
| AU-10 | Cross-user: `insuff` requests P1 period, dashboard, and health check with `period_id=P1` | insuff | API | `404`, no data leak |
| AU-11 | No token or malformed token | none | API | `401` |
| AU-12 | Tampered token (payload role edited in memory; signature now invalid) | full | API | `401`; never treated as admin |
| AU-13 | Minor accessing feature routes directly | minor | API, Android, Web | Consent-gate rejection as implemented (status recorded as observed); onboarding **not** submitted |
| AU-14 | Session restoration after app force-stop and relaunch | full | Android | Session restored without re-login (side effect per `P24-D03`) |
| AU-15 | Logout clears session; back navigation cannot reach protected screens | each | Android, Web | Signed-out state |
| AU-16 | Fail-closed role for missing, null, or unknown `app_metadata.role` | — | — | **NOT TESTED** in UAT: needs an account that does not exist and may not be created (C3). Logged as a limitation. |

### Stage 3 — Innovation functional regression

Every case records Test ID, preconditions, steps, expected result, observed result, account, platform, evidence reference, limitations, and outcome.

#### 3.1 Financial Health Check (`HC`)

| ID | Test | Account / period | Expected |
|---|---|---|---|
| HC-01 | `UNKNOWN` state | empty | `UNKNOWN`, no score, supportive "no period yet" guidance, no fabricated metrics |
| HC-02 | `INSUFFICIENT` state | insuff / P3 | `INSUFFICIENT`, score suppressed, 3 confirmed days and 1 `INCOMPLETE` disclosed, confirmed-day expense Rp35.000 (not Rp47.000) |
| HC-03 | `LIMITED` state | full / P2 | `LIMITED`, score 91, limited-data banner, 9/17 coverage disclosed |
| HC-04 | `SUFFICIENT` state | full / P1 | `SUFFICIENT`, score 95, 15/17 coverage |
| HC-05 | Period switching P1 ↔ P2 | full | State, score, and disclosures update with no stale carry-over |
| HC-06 | Disclosures | all | `as_of_date`, algorithm `HEALTH_CHECK_V1`, estimate/non-advice labeling, non-judgmental copy; not conveyed by color alone |
| HC-07 | Action targets | full | Android navigates to the mapped targets, including What If? and Scenario Lab; on Web those targets are `null` (recorded against `GAP-06`) |
| HC-08 | API parity with explicit `?as_of_date=2026-12-04` | all students | JSON matches the UI and the Stage 1 worksheet |
| HC-09 | Invalid input: malformed `as_of_date`, foreign `period_id` | full, insuff | `422` / `404`; no partial result |
| HC-10 | Statelessness | — | Per-table counts unchanged immediately after HC-01 to HC-09 (spot inventory) |

#### 3.2 Scenario Lab (`SL`, Android)

| ID | Test | Expected |
|---|---|---|
| SL-01 | Entry point and initial or empty state (full, empty) | Opens; clear guidance when no baseline exists |
| SL-02 | Configure a scenario | Inputs accepted; results computed and labeled as simulations or estimates |
| SL-03 | Modify inputs | Results recompute deterministically (same input gives the same output; checked against a hand calculation) |
| SL-04 | Compare scenarios or against baseline | Differences shown with correct sign and Rupiah formatting |
| SL-05 | Invalid and boundary inputs: 0, negative, very large, empty, non-numeric | Validation messages; no crash; no overflow in layout |
| SL-06 | State consistency: navigate away and back, background and foreground, rotate if supported | Defined behavior (retained or reset), with no corruption |
| SL-07 | Non-persistence | No write requests (FastAPI access log); database counts unchanged |
| SL-08 | Web availability | **NOT TESTED** — no Web surface exists (`GAP-06`); recorded as limitation `L-GAP-06` |

#### 3.3 What If? (`WI`, Android)

| ID | Test | Expected |
|---|---|---|
| WI-01 | Baseline from `GET /dashboard/summary` (full / P1) | Baseline balance Rp1.360.000 and expense Rp340.000, matching the dashboard |
| WI-02 | Adjust assumptions | Projection recomputes; labeled as an estimate; no unrecorded future income assumed unless the user enters it |
| WI-03 | Baseline toggle on/off and reset | Correct switching; reset restores defaults |
| WI-04 | Insufficient-data account (insuff / P3) | Baseline used and disclosed honestly; no certainty claims |
| WI-05 | No-period account (empty) | Graceful empty or manual-only mode |
| WI-06 | Boundary inputs | Validation, no crash |
| WI-07 | Non-persistence | As SL-07 |
| WI-08 | Web availability | **NOT TESTED** — no Web surface (`GAP-06`) |

#### 3.4 Financial Learning Companion — Panduan Saku (`LC`)

| ID | Test | Expected |
|---|---|---|
| LC-01 | Module catalog (`GET /learning/modules`) | Published modules only (2 UAT plus 1 seeded) |
| LC-02 | Module → lessons (`GAP-04`, `GET /learning/modules/{id}/lessons`) | Correct lessons in `sequence_number` order |
| LC-03 | Lesson detail | Content renders; action target is valid and navigable |
| LC-04 | Contextual guidance (`GET /learning/contextual`) with 0 derived rows | Empty or explanatory state. This is the **expected** result given `behavior_insights=0` and `forecast_runs=0`, and is not a defect (see `P24-D01`). |
| LC-05 | Contextual guidance populated (only under `P24-D01` Option B) | Mappings match the generated insight or forecast context |
| LC-06 | Mark read / complete | **NOT TESTED** under Option A (writes `learning_progress`); the button is only observed |
| LC-07 | Admin on `/learning/*` | `403` (also covered by AU-08) |
| LC-08 | Web parity of catalog browsing | Same modules and lessons as Android and API |
| DF-04 | No quiz anywhere (UI, routes, OpenAPI) | Absent → `PASS` |

#### 3.5 Ritme Saku (`RS`)

| ID | Test | Expected |
|---|---|---|
| RS-01 | Read insights for P1 / P3 (`GET /intelligence/behavior/insights`) | Empty state, because `behavior_insights=0`; supportive copy |
| RS-02 | Analyze control present and enabled for an eligible period | Observed only, not pressed (Option A) |
| RS-03 | Analyze P1 (Option B only) | Insights match the Stage 1 hand evaluation of the 3 MVP rules (budget exceeded, high spending pace, category spike) under the active rule configuration; each shows metric, threshold, period, analysis time, and non-judgmental explanation |
| RS-04 | Analyze P3 (Option B only) | Insufficient-history and zero-baseline guards hold; no long-term inference from one transaction |
| RS-05 | Insight status update (`PATCH`) | **NOT TESTED** unless separately authorized |
| RS-06 | Web parity of RS-01 (and RS-03 under Option B) | Consistent |

#### 3.6 Prediksi Saku (`PS`)

| ID | Test | Expected |
|---|---|---|
| PS-01 | Latest, history, trends for P1 / P3 | `404` or `[]` mapped to a clear "no forecast yet" state |
| PS-02 | Client-side `as_of_date` validation (malformed value entered) | Validation message, **no request sent** (the controller validates before calling) |
| PS-03 | Run P1 at 2026-12-04 (Option B only) | SMA-7 over the completed window 2026-11-27 to 2026-12-03, with the prior window for trend; values match the Stage 1 worksheet; COMPLETE/NO_SPENDING/DAILY_SUMMARY counted, UNKNOWN/INCOMPLETE treated as missing |
| PS-04 | Run P3 at 2026-12-04 (Option B only) | `INSUFFICIENT` (fewer than 5 confirmed days) |
| PS-05 | Disclosures | Estimate label, `as_of_date`, algorithm version, data quality, assumptions |
| PS-06 | Safe-to-Spend | Shown only with an explicitly configured flexible budget; otherwise hidden or explained; never presented as account balance |
| PS-07 | Web parity | Consistent |

#### 3.7 Manual financial management, read-only (`MF`)

| ID | Test | Expected |
|---|---|---|
| MF-01 | Periods list and detail | P1 / P2 for full, P3 for insuff, none for empty |
| MF-02 | Dashboard summary | P1: opening Rp200.000, income Rp1.500.000, expense Rp340.000, closing Rp1.360.000 |
| MF-03 / MF-04 | Income and expense lists | Match fixture rows; integer Rupiah; correct dates |
| MF-05 | Budgets (`GAP-03` ≥ 1.0) | Food 120% exceeded, Transport 100% reached, Study 30% |
| MF-06 | Categories | Fixture categories present |
| MF-07 | Templates | A template pre-fills a suggestion only; nothing is saved without explicit confirmation (the form is opened, then cancelled) |
| MF-08 | Tracking calendar | P3 2026-11-30 `INCOMPLETE`; DAILY_SUMMARY days on P1 shown correctly |
| MF-09 | Form validation (open, enter invalid values, cancel) | Client-side validation messages; **no submit** |
| MF-10 | Create, update, delete of periods, transactions, budgets, templates, tracking, summaries, consents, profile | **NOT TESTED** (C4) |

#### 3.8 Admin boundary (`AD`, Web and API)

| ID | Test | Expected |
|---|---|---|
| AD-01 | Admin sign-in and landing | Admin area reachable; no student financial screens |
| AD-02 | Content catalog read (modules, lessons, mappings) | Matches the Stage 1 inventory |
| AD-03 | Audit log read | Lists existing entries; no individual financial data |
| AD-04 | Behavior rules read | Matches the Stage 1 configuration |
| AD-05 | Analytics overview and learning | **Gated by `P24-D02`** (these reads append immutable access-log rows) |
| AD-06 | Cohort suppression `n >= 5` (4 student accounts exist) | Under `P24-D02` Option B: small cohorts suppressed |
| AD-07 | No individual transactions, descriptions, or balances exposed | Confirmed in every admin view tested |
| AD-08 | Admin create, update, delete (content, mappings, rules) | **NOT TESTED** |

#### 3.9 Deferred-capability absence checks

`DF-01` to `DF-03` (§2.2): inspect Android navigation, Web navigation, and the OpenAPI path list for import, aggregation, or institution-link entry points.

### Stage 4 — Cross-feature consistency (`P024-D04`)

| ID | Check | Surfaces compared |
|---|---|---|
| CF-01 | P1 closing balance Rp1.360.000 | Dashboard (Android/Web), What If? baseline, Health Check inputs, API |
| CF-02 | P1 expense Rp340.000 and income Rp1.500.000 | Dashboard, expense list total, HC, API |
| CF-03 | Budget utilization (120 / 100 / 30%) and thresholds | Dashboard, Budgets page (Android/Web — the 4 `GAP-03` surfaces) vs Health Check `BUDGET_DISCIPLINE` (≤ 1.0 semantics). Confirm the documented divergence is disclosed and not contradictory to the user. |
| CF-04 | P3 ledger Rp47.000 vs confirmed-day Rp35.000 | Expense list, dashboard (ledger), HC (confirmed-day), tracking calendar, forecast (Option B) |
| CF-05 | Data-sufficiency agreement | HC `INSUFFICIENT` (P3) vs Prediksi `INSUFFICIENT` (Option B) vs Ritme guards |
| CF-06 | Contextual learning linkage | HC/insight/forecast context vs `guidance_context_mappings` (fully checkable only under Option B) |
| CF-07 | Empty-account coherence | Every feature shows a consistent, non-crashing empty state |
| CF-08 | Minor-gate coherence | Every feature route is blocked on Android, Web, and API |
| CF-09 | Android ↔ Web parity per feature | Parity table, with `GAP-06` gaps listed explicitly |
| CF-10 | `as_of_date` and wall-clock coherence | All dated outputs agree on 2026-12-04 (`P24-D07`) |

### Stage 5 — Evidence review, fixture integrity, closeout

1. Repeat the §7 inventory and the Git manifest. Diff both against Stage 1.
2. Classify each diff as **EXPECTED** (pre-authorized under `P24-D01`, `P24-D02`, or `P24-D03`, with counts within the authorized bounds) or **UNEXPECTED**. For an unexpected diff, identify the table, row IDs, `created_at`, owning user, and probable triggering test, then report it. **No cleanup or restoration.**
3. Review every piece of evidence for secrets and redact it before it is filed.
4. Complete `P024-D05`, `P024-D06`, and `P024-D07`, then set the plan status for owner closeout.

## 6. Outcome classification and evidence schema

| Outcome | Rule |
|---|---|
| `PASS` | Observed live behavior matches the pre-recorded expectation, with evidence captured in this assessment |
| `FAIL` | Observed behavior differs from the expectation; logged in `P024-D06` with severity |
| `BLOCKED` | The test could not run because of an environment or service failure, missing authorization, a missing prerequisite, or a stop condition |
| `NOT TESTED` | Deliberately not executed: the write policy forbids it, no surface exists, or a fixture is missing. The reason is mandatory. |

No other values are used. An automated test result never produces `PASS`.

**Evidence record fields:** `Test ID` · `Stage` · `Account` (email alias and UUID suffix) · `Platform` (Android serial / API / Web) · `Preconditions` · `Steps` · `Expected` · `Observed` · `Evidence Ref` (screenshot path, redacted API capture, or SQL digest ID) · `Timestamp (WIB)` · `Limitations` · `Outcome` · `Defect ID` if `FAIL`.

**Evidence capture:** Android screenshots via `adb exec-out screencap -p`. API responses saved as JSON with `Authorization` headers stripped. SQL outputs contain counts and digests only. The storage location depends on `P24-D08`; the default proposal is the out-of-repo folder `C:\Users\A1404VA\AppData\Local\sakuva-uat-tmp\p024\`.

## 7. Fixture integrity method (`P024-D05`)

- **Connection:** `docker exec supabase_db_sakuva psql` with `BEGIN READ ONLY; … ROLLBACK;` and `SET default_transaction_read_only = on`. Read-only `SELECT` only.
- **Tables:** `auth.users` (5 UAT IDs), `public.profiles`, `consent_records`, `financial_periods`, `categories`, `budgets`, `income_transactions`, `expense_transactions`, `daily_expense_summaries`, `daily_tracking_status`, `transaction_templates`, `learning_modules`, `lessons`, `guidance_context_mappings`, `behavior_rules`, `behavior_insights`, `forecast_runs`, `learning_progress`, `admin_audit_logs`, `admin_analytics_access_logs`. Stage 1 confirms the exact names against `information_schema`; any differences are reconciled and recorded, not assumed.
- **Per table:** total row count, row count per UAT user where the table is user-owned, and `md5(string_agg(row-text ORDER BY id))` over non-volatile business columns.
- **`auth.users`:** compare `id`, `email`, `raw_app_meta_data`, `raw_user_meta_data`, `email_confirmed_at`, `banned_until`, `deleted_at`. `encrypted_password` and token columns are never selected. Sign-in volatile columns (`last_sign_in_at`, `updated_at`) are reported separately under `P24-D03`.
- **Auth session tables** (`auth.sessions`, `auth.refresh_tokens`, `auth.audit_log_entries`): counts only, per UAT user where derivable. Deltas are expected under `P24-D03`.
- **Expected-delta ledger:** before Stage 2, write down the exact expected deltas implied by the approved decisions (for example, Option A gives 0 rows in all public tables). Stage 5 compares against this ledger.

## 8. Deliverables and exit criteria

| ID | Deliverable | Content |
|---|---|---|
| `P024-D01` | Baseline Report | Git manifest and digest, service, host, device, and APK verification, static write-trigger audit, database inventory, expected-value worksheet |
| `P024-D02` | Five-Account Coverage Matrix | Account × feature × platform grid with outcomes |
| `P024-D03` | Innovation Regression Results | Full evidence records for HC, SL, WI, LC, RS, PS, MF, AD, AU, DF |
| `P024-D04` | Cross-Feature Consistency Assessment | CF-01 to CF-10 with the values compared |
| `P024-D05` | Fixture Integrity Report | Stage 1 vs Stage 5 diff, expected-delta ledger, classification of every delta |
| `P024-D06` | Defect and Limitation Register | Defects (severity, reproduction, evidence) and limitations (`GAP-06`, AU-16, `NOT TESTED` CRUD, Option-A empty states, deferred capabilities) |
| `P024-D07` | Final Assessment Report | Outcome totals, risk summary, recommendations, integrity attestation (no repo, Git, `.env*`, or unauthorized database changes) |

**Exit criteria:** every planned test has exactly one outcome; every `FAIL` and `BLOCKED` has a register entry; the Git manifest is unchanged; all database deltas are classified and every unexpected one has been investigated; no secrets appear in evidence; the deliverables have been submitted for owner review. Defect remediation is **not** part of Plan 024 and would need a separate plan.

## 9. Project Owner decision items (required before execution)

> [!IMPORTANT]
> Read-only inspection during preparation showed that several "read" interactions in SAKUVA are not completely free of side effects. These items have to be decided explicitly; the plan does not assume any answer.

### `P24-D01` — Derived-table zero-row constraint (Ritme Saku, Prediksi Saku, contextual learning)
*Evidence:* a read-only query found `behavior_insights=0`, `forecast_runs=0`, and `learning_progress=0` for all four UAT students. The populated states exist only after `POST /intelligence/behavior/analyze` (RPC `sync_period_behavior_insights`), `POST /forecast/run` (insert into `forecast_runs`), or `POST /learning/lessons/{id}/complete`. All three are database writes.
- **Option A (recommended default — strict zero-mutation):** test only empty-state reads. RS-03/04, PS-03/04, LC-05/06 and populated CF-05/06 become `NOT TESTED`, and engine correctness is checked only by the Stage 1 hand worksheet, with no live comparison.
- **Option B (narrow derived-run exception):** authorize exactly: `POST /behavior/analyze` for P1 and P3; `POST /forecast/run` for P1 and P3 at `as_of_date=2026-12-04`; optionally one `POST /lessons/{id}/complete` on one UAT lesson for `uat.student.full`. The resulting derived rows are recorded as EXPECTED deltas and **left in place** (no cleanup, per §6 of the request). No core financial, account, or consent rows are touched.

### `P24-D02` — Admin analytics reads append audit rows
*Evidence:* `backend/app/repositories/admin.py` documents that the analytics RPCs (`admin_get_dashboard_overview`, `admin_get_dashboard_learning`) record immutable `ALLOWED` / `RATE_LIMITED` access audits. Migration `202612010004_ph05_ws6_admin_analytics.sql:311` inserts into `public.admin_analytics_access_logs`.
- **Option A:** do not open admin analytics; AD-05 and AD-06 become `NOT TESTED`.
- **Option B:** authorize at most N (proposed: 4) analytics requests by `uat.admin`, which leave immutable access-log rows as EXPECTED deltas.

### `P24-D03` — GoTrue sign-in side effects in the `auth` schema
Any sign-in or session refresh writes to GoTrue's own tables (`auth.sessions`, `auth.refresh_tokens`, `auth.audit_log_entries`, `auth.users.last_sign_in_at` / `updated_at`). This cannot be avoided if authentication is tested at all. **Proposed:** treat these as EXPECTED auth-session deltas outside the fixture-integrity scope, while still counting and reporting them. Account identity, role, and metadata columns must stay byte-identical.

### `P24-D04` — Credential handling without exposing secrets
UAT passwords must not appear in chat, logs, screenshots, or documents, and the agent must not ask for them in chat. Choose one:
- **Option A:** the Project Owner types credentials on the device and in the browser. The agent drives the remaining steps and captures post-login evidence. For API tests, the owner provides tokens through a mechanism the owner controls that never shows them in chat.
- **Option B:** reuse the credential mechanism already accepted in Plan 023 Gate 3/4. The owner confirms which one, and it must involve no `.env*` reads.

### `P24-D05` — Local service activation
FastAPI (`127.0.0.1:8000`) is stopped after the server restart, and Next.js (`127.0.0.1:3000`) is not running. Authorize (a) starting FastAPI with the `R018-04` in-memory launcher and setting `adb reverse` for 8000/55421; (b) optionally starting the `.env*`-isolated Next.js production server. Note: under the sandbox, a Web server is only reachable from the command that started it. Browser-based Web UAT would need the server started outside the sandbox.

### `P24-D06` — Platform scope per innovation
**Recommended:** physical Infinix plus the API for all student innovations; Web for parity on HC, LC, RS, PS, MF and for all admin tests. Scenario Lab and What If? Web cells are `NOT TESTED` (`GAP-06`). Confirm, or narrow to Android plus API only.

### `P24-D07` — `as_of_date` anchor and wall-clock drift
If execution happens on 2026-12-04, the live UI date equals the anchor. If it slips to a later date, API tests pass `?as_of_date=2026-12-04` and UI observations record the drift (P1 stays `SUFFICIENT` through 2026-12-08 per Plan 023 reconciliation). Confirm whether a later execution date is acceptable or whether a UI-date mismatch should make the affected UI tests `BLOCKED`.

### `P24-D08` — Storage of the plan and deliverables
Repository rule §16 calls for plan files under `plans/`, but this request (§8, C9, C11) forbids repository modification. Choose one: (a) keep Plan 024 and `P024-D01` to `D07` out of the repository (artifact plus `sakuva-uat-tmp\p024\`), keeping the working tree exactly as it is; or (b) authorize writing `plans/024-innovation-functional-regression-assessment.md` (and optionally the deliverables) as the only permitted repository additions.

### `P24-D09` — Installed APK currency
The Plan 023 debug APK is installed. Stage 1 will check whether it matches the current `lib/` sources. If it is stale, rebuilding and reinstalling on the device is **not** authorized by this request. Decide in advance: (a) authorize a debug rebuild and reinstall with app data preserved (`adb install -r`), or (b) mark the affected Android tests `BLOCKED`.

## 10. Plan-preparation integrity statement

Only read-only actions were taken while preparing this revision:
- Read `backend/app/services/forecast.py`. Read-only `SELECT count(*)` on the derived tables (result `0/0/0`).
- Read-only `Select-String` scans of `backend/app`, `supabase/migrations`, `lib/`, and `frontend/` for write paths and auto-trigger locations (findings cited in `P24-D01`, `P24-D02`, Stage 1 step 4).
- Read-only Git commands: `rev-parse`, `diff --cached --name-only`, `status --short` (counts and timestamps only).

No repository files were created, modified, or deleted. No Git staging, commits, or remote operations. No database writes. No services started. No `.env*` access. No credentials handled. No assessment tests run.

## 11. Revision history

| Rev | Date | Change |
|---|---|---|
| 1 | 2026-12-04 | Initial plan for Project Owner review; decision items `P24-D01` to `P24-D09` |

## 12. Approval record

| Field | Value |
|---|---|
| Owner decision | Revision 1 document approved via the artifact approval control |
| Decisions on `P24-D01`–`P24-D09` | *Pending — requested from the Project Owner; execution remains on hold until they are recorded* |
| Date/time (WIB) | 2026-12-04 11:53 (UTC+7) |
| Approval wording | "The user has approved this document." (system record of the approval action; no additional wording supplied) |
