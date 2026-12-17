# Plan 025 — Seed SAKUVA Learning Companion Curriculum v1.0 (Local Migration)

- **Plan ID:** `025`
- **Revision:** `1`
- **Status:** `IN_PROGRESS`
- **Created:** `2026-12-17`
- **Branch:** `feature/f1-03-database-foundation`
- **Target Environment:** Local Supabase PostgreSQL only (`supabase/migrations/` + local `supabase db reset`). **Remote / Production Supabase is strictly out of scope.**

---

## 1. Objective & Scope

Seed the user-supplied **SAKUVA Learning Companion — Paket Materi Literasi Keuangan Versi 1.0** (Modul 01–08) into the existing Learning Companion schema (`public.learning_modules`, `public.lessons`, and `public.guidance_context_mappings`) via one forward-only, idempotent Supabase CLI migration.

### In Scope
1. Create one new forward-only migration file under `supabase/migrations/`:
   - `supabase/migrations/202612170001_seed_learning_companion_v1_modules.sql`
2. Seed all **8 published modules** (`public.learning_modules`), **8 structured lessons** (`public.lessons`, `sequence_number = 1` per module, formatted as clean plain text with preserved newlines matching `whitespace-pre-line` / Flutter `Text` rendering — zero raw Markdown syntax), and **contextual guidance mappings** (`public.guidance_context_mappings`) using deterministic, non-colliding UUIDs.
3. Preserve all existing database invariants:
   - Forward-only DDL/DML; never edit historical migrations (`202611190001`–`202612010004`).
   - Zero quiz records (respecting M-06 quiz freeze).
   - Keep `lessons_action_target_check` allowlist intact (`BUDGETS`, `TRACKING`, `TRANSACTIONS`, `FORECAST`, `INSIGHTS`, `NONE`).
   - Keep `guidance_context_mappings_type_key_check` allowlist intact (`BEHAVIOR_RULE`: `BUDGET_EXCEEDED`, `HIGH_SPENDING_PACE`, `CATEGORY_SPENDING_SPIKE`; `FORECAST_QUALITY`: `INSUFFICIENT`, `LOW`, `OVER_BUDGET_PROJECTION`).
   - Temporarily disable and immediately re-enable `learning_modules_admin_audit`, `lessons_admin_audit`, and `guidance_context_mappings_admin_audit` strictly inside the migration transaction (following the approved precedent in `202611290001_seed_behavior_rules_and_insight_dedup.sql`), keeping all runtime admin audit triggers and RLS policies active.
4. Add/update local verification checks (SQL/backend test confirming idempotency, row counts, RLS visibility for authenticated users, and re-enabled audit triggers) and test locally with `supabase db reset` (only after explicit authorization).

### Out of Scope
- Any remote/Production Supabase migration push or direct SQL write.
- Any modification to `supabase/seed.sql` (existing synthetic `90000000-...` / `a0000000-...` seed rows stay untouched and non-colliding).
- Any frontend, Flutter, or FastAPI schema/UI code changes.
- Any Git staging, commit, push, or deployment.

---

## 2. Module, Lesson, Action Target & Contextual Mapping Design

Deterministic UUID namespaces (disjoint from `supabase/seed.sql`'s `90000000`/`a0000000` and behavior rules' `c1000000`):
- Modules: `91000000-0000-4000-8000-000000000001` .. `91000000-0000-4000-8000-000000000008`
- Lessons: `a1000000-0000-4000-8000-000000000001` .. `a1000000-0000-4000-8000-000000000008`
- Mappings: `d1000000-0000-4000-8000-000000000001` .. `d1000000-0000-4000-8000-000000000008`

| # | Module Title (`learning_modules`) | Description Metadata | `action_target` | Contextual Mapping (`guidance_context_mappings`) |
|---|---|---|---|---|
| 01 | `Modul 01 — Memahami Kebutuhan dan Keinginan` | `Dasar Keuangan · Pemula · 3–5 menit — Membedakan kebutuhan dan keinginan serta menentukan prioritas sebelum menggunakan uang.` | `TRANSACTIONS` | `BEHAVIOR_RULE:CATEGORY_SPENDING_SPIKE` |
| 02 | `Modul 02 — Mengenal dan Menyusun Anggaran` | `Budgeting · Pemula · 3–5 menit — Memahami fungsi anggaran dan menyusun rencana penggunaan uang berdasarkan prioritas.` | `BUDGETS` | `BEHAVIOR_RULE:BUDGET_EXCEEDED`, `FORECAST_QUALITY:OVER_BUDGET_PROJECTION` |
| 03 | `Modul 03 — Memahami Arus Kas Pribadi` | `Cash Flow · Pemula · 3–5 menit — Memahami hubungan antara pemasukan, pengeluaran, dan saldo keuangan.` | `TRACKING` | `FORECAST_QUALITY:INSUFFICIENT`, `FORECAST_QUALITY:LOW` |
| 04 | `Modul 04 — Membangun Kebiasaan Menabung` | `Saving · Pemula · 3–5 menit — Menentukan tujuan tabungan dan membangun kebiasaan menyisihkan uang secara konsisten.` | `BUDGETS` | *(Catalog browseable)* |
| 05 | `Modul 05 — Mengenal Dana Darurat` | `Emergency Fund · Menengah · 3–5 menit — Memahami fungsi dana darurat dan membedakannya dari tabungan tujuan.` | `BUDGETS` | *(Catalog browseable)* |
| 06 | `Modul 06 — Mengambil Keputusan Pembelian dengan Bijak` | `Financial Decisions · Menengah · 3–5 menit — Mengevaluasi keputusan pembelian berdasarkan kebutuhan, kemampuan, dan dampaknya.` | `INSIGHTS` | `BEHAVIOR_RULE:HIGH_SPENDING_PACE` |
| 07 | `Modul 07 — Memahami Risiko Utang dan Bunga` | `Debt Awareness · Menengah · 3–5 menit — Memahami kewajiban pembayaran utang, bunga, dan risiko pinjaman tanpa perencanaan.` | `BUDGETS` | *(Catalog browseable)* |
| 08 | `Modul 08 — Mengevaluasi Kesehatan Keuangan Pribadi` | `Financial Evaluation · Menengah · 3–5 menit — Mengevaluasi kebiasaan keuangan berdasarkan transaksi, anggaran, dan tujuan.` | `INSIGHTS` | `BEHAVIOR_RULE:HIGH_SPENDING_PACE`, `FORECAST_QUALITY:LOW` |

> **Note on `action_target` for Modul 06:** The current locked database constraint `lessons_action_target_check` permits `BUDGETS`, `TRACKING`, `TRANSACTIONS`, `FORECAST`, `INSIGHTS`, and `NONE`. Modul 06's text still guides users to try **What If?** and **Scenario Lab** in the "Praktik di SAKUVA" section, while using allowlisted `INSIGHTS` as its primary button target so no schema constraint expansion or cross-stack code edits are needed.

> **Plain-text rendering fidelity:** Both Web (`whitespace-pre-line` in `guidance-workspace.tsx`) and Flutter (`Text(lesson.content)` in `guidance_page.dart`) render `lessons.content` as plain text rather than Markdown. Each lesson will preserve the full approved copy (Tujuan Pembelajaran, Materi, Studi Kasus, Refleksi, Praktik di SAKUVA, plus Penutup on Modul 08) formatted cleanly with plain headings, bullet points, and readable Rupiah figures (no raw `###`, `**`, or pipe-table markup).

---

## 3. Affected Files

1. **Create:** `supabase/migrations/202612170001_seed_learning_companion_v1_modules.sql`
2. **Create (test):** `backend/tests/test_learning_curriculum_seed_migration.py` (static/SQL contract verification covering all 8 modules, 8 lessons, allowlisted `action_target`, allowlisted `guidance_context_mappings`, trigger re-enablement, zero quiz inserts, and zero raw Markdown symbols)

---

## 4. Implementation Steps

1. Author `supabase/migrations/202612170001_seed_learning_companion_v1_modules.sql` using idempotent `INSERT ... ON CONFLICT DO NOTHING` and transaction-scoped trigger disable/re-enable.
2. Author `backend/tests/test_learning_curriculum_seed_migration.py` to validate the migration SQL contract and ensure existing backend tests remain green.
3. Run local database verification:
   - Confirm target is strictly local Supabase (`127.0.0.1:55421` / `55422`).
   - Run `supabase db reset` locally (only if separately authorized — note `supabase db reset` resets the local Docker database!).
   - Verify via read-only local SQL queries:
     - 8 curriculum modules exist and are `is_published = true`.
     - 8 curriculum lessons exist with valid `action_target`.
     - 8 contextual mappings exist with valid `(context_type, context_key)`.
     - All three `*_admin_audit` triggers have `tgenabled = 'O'` (re-enabled).
     - RLS allows authenticated `SELECT` and blocks non-admin `INSERT/UPDATE/DELETE`.
     - Re-running the seed SQL is idempotent (0 duplicates).
4. Run `pytest` in `backend/`.

---

## 5. Dependencies & Risks

- **Dependencies:** Existing migrations `202611190001`–`202612010004`, local Docker/Supabase CLI for `supabase db reset`.
- **Risks & Mitigations:**
  - *Risk:* Running `supabase db reset` wipes any unexported custom local demo records in the local Docker DB.  
    *Mitigation:* Require separate explicit confirmation before executing `supabase db reset` (alternatively, apply the migration file non-destructively to the running local DB or confirm `supabase db reset` is acceptable).
  - *Risk:* Trigger stays disabled if migration fails partway.  
    *Mitigation:* Supabase executes each migration file inside a transaction; if any statement fails, PostgreSQL rolls back the entire transaction including `DISABLE TRIGGER`.
  - *Risk:* Existing tests expecting a specific count of seeded modules in `supabase/seed.sql`.  
    *Mitigation:* Verify all existing backend/database tests pass after applying the migration.

---

## 6. Acceptance Criteria

- [ ] `supabase/migrations/202612170001_seed_learning_companion_v1_modules.sql` exists, is forward-only, and is idempotent (`ON CONFLICT DO NOTHING`).
- [ ] All 8 modules (`Modul 01`–`Modul 08`) and 8 lessons are seeded as published (`is_published = true`) with clean plain-text formatting and zero quiz rows.
- [ ] All `action_target` and `guidance_context_mappings` values conform strictly to existing CHECK constraints.
- [ ] All three `*_admin_audit` triggers remain enabled after the migration completes, and RLS remains enforced.
- [ ] Local Supabase verification passes cleanly without touching Production Supabase.
- [ ] Backend test suite (`pytest`) passes with 0 failures.

---

## 7. Required Authorizations Before Execution

Per `AGENTS.md` §16, execution is paused until you explicitly approve:
1. **Plan approval:** Explicit approval of **Plan 025 Revision 1**.
2. **Operation-specific database authorization:** Explicit authorization to create the migration file under `supabase/migrations/` and confirm whether you authorize running **`supabase db reset`** on **Local Supabase** (which resets local Docker DB state to migrations + `seed.sql`), or prefer applying the SQL non-destructively to local Postgres without resetting local demo data.

---

## 8. Approval & Execution Log

- **Approval Decision:** `APPROVED` (non-destructive local apply; `supabase db reset` prohibited)
- **Approved Revision:** `Plan 025 Revision 1`
- **Approval Timestamp:** `2026-12-17T18:51:29+07:00`
- **Approval Evidence:** `"AUTHORIZATION: APPROVED WITH THE FOLLOWING SCOPE AND GUARDRAILS — Use plans/025-seed-learning-companion-v1-curriculum.md Revision 1 as the implementation baseline. Create the forward-only, idempotent migration: supabase/migrations/202612170001_seed_learning_companion_v1_modules.sql. Apply ONLY this new migration to the currently running Local Supabase database. Use non-destructive local verification. Preserve all existing local demo records."`
