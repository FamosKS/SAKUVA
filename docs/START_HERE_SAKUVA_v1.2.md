# SAKUVA — Start Here v1.2

**Brand:** SAKUVA  
**Tagline:** Uangmu, Lebih Terarah.  
**Product descriptor:** Smart Allowance & Personal Finance Intelligence for Young People.  
**Target:** Pelajar SMA/SMK dan mahasiswa awal usia 17–20 tahun.  
**Delivery constraint:** 6 minggu.

## Source of truth

1. `docs/BRD_SAKUVA_v1.1_unchanged.docx` — business requirements (unchanged; architecture choice does not affect the business baseline).
2. `docs/PRD_SAKUVA_v1.2.docx` — product behavior and requirements, updated for Supabase Auth.
3. `docs/TDD_SAKUVA_v1.2.docx` — implementation design, updated for Supabase PostgreSQL/Auth, RLS, JWT forwarding, migrations, algorithms, testing, six-week plan.
4. `docs/ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md` — concise technical source of truth for architecture and Supabase workflow.
5. `docs/AI_AGENT_OPERATIONS_v1.2.md` — Codex/Copilot handoff and Supabase safety workflow.
6. `AGENTS.md` and `.github/copilot-instructions.md` — instructions both agents must follow.
7. `brand-assets/` — logo/brand-board references.
8. `design-system/` — SAKUVA Design System v1.0, unchanged by this backend architecture decision.

## Locked architecture v1.2

- Flutter Android + `supabase_flutter` for Supabase Auth.
- Next.js + TypeScript + `@supabase/ssr` for web/admin Auth.
- Python FastAPI modular monolith for domain API and intelligence engines.
- Supabase PostgreSQL as managed database.
- Supabase Auth as identity/session provider.
- FastAPI validates Supabase JWT and forwards the caller JWT to Supabase Data API/PostgREST with the publishable key. RLS must remain active.
- Supabase CLI migrations are the only schema migration workflow. No Alembic.
- Admin role comes from trusted `app_metadata.role`, not `user_metadata`.
- Admin gets aggregate analytics only; no raw personal transaction access.

## Product invariants

- Core 1: Financial Behavior Intelligence Engine — configurable, explainable rules.
- Core 2: Predictive Cashflow & Budget Forecasting — 7-day Moving Average and trend comparison.
- Transaction memory is suggestion only. User must confirm amount/category and explicitly save.
- Daily summaries must not double-count detail transactions.
- UNKNOWN/INCOMPLETE days are not zero-spending days.
- Forecast must disclose data quality, as-of date, algorithm version, and assumptions.
- No bank/e-wallet integration, SMS reading, OCR, voice input, ML, GenAI, payment, or transfer flow in the six-week MVP.

## Required local setup

- Flutter SDK and Android toolchain.
- Node.js version compatible with the selected Next.js version.
- Python version compatible with FastAPI and dependencies.
- Docker Desktop for local Supabase CLI stack.
- Supabase CLI.
- Git.

Do not ask the developer to paste secrets into chat or an AI prompt. Create local `.env` files from `.env.example` and keep them ignored by Git.

## Suggested kickoff sequence

### Step 1 — Inspect repository
Check the current repo tree, branch status, SDK versions, and any existing implementation. Do not overwrite existing code or project config blindly.

### Step 2 — Establish Supabase local project
Initialize or inspect `supabase/config.toml`; run `supabase start`; record local URL and publishable key in local environment only.

### Step 3 — Design the first migration
Create `profiles` referencing `auth.users(id)`; do not create a public users/password table. Add consent and core financial tables. Enable RLS and add user ownership policies in the same migration or a clearly ordered migration. Add seed data only for synthetic categories/content.

### Step 4 — Scaffold FastAPI
Add JWT verification via Supabase JWKS, request-scoped PostgREST client using the caller token, Pydantic schemas, and tests for user isolation. Do not add custom login/register endpoints.

### Step 5 — Scaffold Flutter and Next.js
Configure Supabase Auth SDKs, app navigation, Design System, and API clients. Domain requests go to FastAPI; do not build an alternate direct-write path to the domain tables.

### Step 6 — Build one vertical slice
Register/login → create financial period → add income → quick expense → dashboard summary. Verify the same data appears from Android and web and that user B cannot access user A's records.

## First prompt for a new coding chat

> Bertindak sebagai technical lead dan senior full-stack engineer untuk SAKUVA. Baca BRD, PRD v1.2, TDD v1.2, Architecture/Tech Stack v1.2, AGENTS.md, dan Design System sebelum membuat perubahan. Stack sudah dikunci: Flutter + supabase_flutter, Next.js + @supabase/ssr, FastAPI, Supabase Auth, Supabase PostgreSQL, Supabase CLI migrations. Jangan membuat custom JWT/password storage, jangan menggunakan Alembic, dan jangan menggunakan service-role key untuk request user normal. Domain data melewati FastAPI; FastAPI memverifikasi Supabase JWT dan meneruskan caller token ke Supabase Data API agar RLS berlaku. Mulai dengan audit repository dan setup Week 1. Berikan plan task kecil, acceptance criteria, test plan, lalu kerjakan satu task pada satu waktu. Jangan push migration ke remote atau deploy tanpa persetujuan saya. Jelaskan keputusan agar saya memahami sistem untuk presentasi.

## Definition of kickoff-ready

- Repository dan branch strategy siap.
- BRD, PRD, TDD, architecture, design system, dan agent rules berada di `docs/`/root.
- Supabase CLI local stack berjalan.
- Migration pertama dapat direproduksi dengan `supabase db reset`.
- RLS tests untuk user A/user B/admin/anon tersedia.
- FastAPI memverifikasi token Supabase dan dapat membaca data menggunakan caller JWT.
- Flutter dan Next.js dapat sign-in melalui Supabase Auth.
- Vertical slice sederhana berjalan end-to-end.
