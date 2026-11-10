# SAKUVA — AI Agent Rules (v1.2)

## 1. Source of truth
Read these files before changing code:
1. `docs/BRD_SAKUVA_v1.1_unchanged.docx`
2. `docs/PRD_SAKUVA_v1.2.docx`
3. `docs/TDD_SAKUVA_v1.2.docx`
4. `docs/ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md`
5. `design-system/SAKUVA_Design_System_v1.0.md`

If implementation and docs disagree, stop and report the conflict. Do not silently choose a new architecture.

## 2. Locked stack
- Android: Flutter + Dart + `supabase_flutter` for Auth.
- Web: Next.js + TypeScript + `@supabase/ssr` for Auth.
- Backend: Python FastAPI modular monolith.
- Database: Supabase PostgreSQL.
- Identity/session: Supabase Auth. Do not build password storage or custom JWT issuance.
- Domain data access: FastAPI → Supabase Data API/PostgREST with the caller's Supabase access token.
- Styling: Tailwind CSS v4 + shadcn/ui on web; Flutter Material 3 theme on Android.
- Database migrations: Supabase CLI only. Do not add Alembic.

## 3. Auth and token rules
- Use official Supabase Auth SDKs in Flutter and Next.js.
- FastAPI must verify JWT signature and claims (issuer, audience, expiry, subject, role) before processing protected requests.
- Use Supabase JWKS for asymmetric signing keys and support key rotation. If legacy symmetric signing is configured, use a trusted server-side verification path; never decode-only.
- Derive `user_id` only from verified `sub`. Never accept a client-provided user_id as the authorization source.
- Admin role comes only from trusted `app_metadata.role`; never authorize from `user_metadata`.
- Next.js server protection uses `getClaims()` or `getUser()` as appropriate. Do not rely on `getSession()` alone for server-side authorization.
- Do not add FastAPI `/auth/register`, `/auth/login`, `/auth/refresh`, or `/auth/logout` endpoints. Supabase SDK owns those flows.

## 4. Supabase and RLS rules
- Every exposed user-owned table must have RLS enabled and tested.
- User-owned rows must be scoped with `auth.uid()` equality to `user_id` (or `profiles.id`).
- FastAPI must forward the exact caller access token to PostgREST with the publishable key so RLS evaluates the caller.
- Use request-scoped headers/clients. Never mutate shared global Authorization headers across users.
- Never use a Supabase secret/service-role key for normal user CRUD or analytics reads.
- Never expose secret keys, DB passwords, JWT secrets, access tokens, or refresh tokens in client code, logs, docs, prompts, screenshots, or Git.
- Admin may manage approved content/rules but must not read individual financial transactions, descriptions, or balances.
- Admin analytics must return aggregates only; add minimum-cohort suppression (default n >= 5) where user-level data could be inferred.
- `auth.users` is managed by Supabase. Use `public.profiles` with `id REFERENCES auth.users(id)`; do not create a second public credential table.

## 5. Migration rules
- All schema changes live in `supabase/migrations/*.sql`.
- Test migrations locally with `supabase db reset` before commit.
- Do not change remote/production schema manually through the Dashboard or SQL Editor.
- Remote migration push requires review and one designated operator.
- Seed data must be synthetic.

## 6. Product and algorithm invariants
- The two core engines are configurable Rule-Based Financial Behavior Intelligence and Moving Average + Trend Forecasting.
- UNKNOWN/INCOMPLETE tracking days are not zero-spending days.
- DAILY_SUMMARY and detailed transactions must never be double-counted on the same date.
- A transaction template is a suggestion only. It never creates or saves a transaction automatically.
- The user must confirm amount/category and explicitly save each new transaction.
- Forecast is an estimate; return data quality, as-of date, algorithm version, and assumptions.
- Do not add bank/e-wallet integration, SMS reading, OCR, voice input, ML, GenAI, or payment flows to the six-week MVP.

## 7. UI/UX rules
- Follow the SAKUVA Design System semantic tokens; do not hardcode random HEX values in page components.
- Avoid over-boxing and nested cards. Use whitespace, clear typography hierarchy, and restrained surfaces.
- Use brand colors consistently: Deep Forest `#143D35`, Fresh Mint `#64D8A3`, Warm Amber `#F2B95E`, Dark Neutral `#172B27`.
- Actual and forecast values must be distinguished by labels and line style, not color alone.
- Use non-judgmental microcopy. Never shame users for spending or forgetting to track.
- Keep key touch targets at least 44px/dp where practical and respect reduced-motion settings.

## 8. Engineering workflow
- Work on one bounded task at a time with explicit acceptance criteria.
- Inspect existing code before editing. Do not rewrite working modules without reason.
- Keep API routers thin; put business logic in services; data access in repositories/clients.
- Add tests for every new rule, formula, permission boundary, and migration.
- Do not weaken RLS or skip ownership tests to make a feature work.
- Before finishing, run formatter, linter, type checks, tests, and relevant build commands.
- Report changed files, commands run, test results, known limitations, and manual verification steps.
- Do not claim tests passed unless they were actually executed.
- Do not deploy or push schema to remote without explicit task/approval.

## 9. Six-week scope control
Prioritize core transaction tracking, low-friction entry, daily check-in, Behavior Engine, Forecast Engine, user dashboard, contextual microlearning, and admin aggregate dashboard. Keep optional features out of critical path.
