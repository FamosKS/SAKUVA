# SAKUVA — Exhibition Deliverables & Template Compliance Report

**Product:** SAKUVA Informatics — *"Uangmu, Lebih Terarah."*  
**Exhibition Date:** 18 December 2026  
**Repository Baseline:** `D:\Flutter\sakuva` (`feature/f1-03-database-foundation`)  
**Report Date:** 16 December 2026  

---

## 1. Files Created and Locations

All exhibition deliverables were created under `docs/exhibition/` without modifying application source code, database schemas, environment files, or the original reference templates.

### Primary Publication Deliverables

| Deliverable | File Path | Format & Dimensions | Visual QA Status |
|---|---|---|---|
| **Promotional Flyer (Editable Source)** | `docs/exhibition/SAKUVA_Exhibition_Flyer.pptx` | PowerPoint (`.pptx`), 1 slide, A4 Portrait (`21.01 × 29.69 cm`) | **PASS** (0 `KASIRKU` text, 0 leftover `[brackets]`) |
| **Promotional Flyer (Print-Ready PDF)** | `docs/exhibition/SAKUVA_Exhibition_Flyer.pdf` | PDF, 1 page, A4 Portrait (`21.01 × 29.69 cm`) | **PASS** (visually verified — zero clipping/overlap) |
| **Promotional Flyer (High-Res Preview)** | `docs/exhibition/SAKUVA_Exhibition_Flyer_Preview.png` | PNG, `2480 × 3508 px` (300 DPI) | **PASS** (visually verified) |
| **Product Specification (Editable Source)** | `docs/exhibition/SAKUVA_Product_Specification.docx` | Word (`.docx`), Letter Portrait (`21.59 × 27.94 cm`), 9 sections, 7 tables | **PASS** (0 `KASIRKU` text, 3 embedded media assets, only intentional `[Diisi Tim: ...]` & checklist markers) |
| **Product Specification (Print-Ready PDF)** | `docs/exhibition/SAKUVA_Product_Specification.pdf` | PDF, 10 pages, Letter Portrait (`21.59 × 27.94 cm`) | **PASS** (all 10 pages visually verified — clean logo separation, no orphan table headers, full-width architecture diagram outside Table 5, caption cleanly above 5-screen gallery) |
| **Deliverables Report** | `docs/exhibition/EXHIBITION_DELIVERABLES_REPORT.md` | Markdown (`.md`) | **COMPLETE** |

### Supporting Visual Assets (`docs/exhibition/assets/`)

| Asset | File Path | Description & Provenance |
|---|---|---|
| Official Full Logo | `docs/exhibition/assets/sakuva_logo.png` | Copied from `assets/images/logo/sakuva_logo.png` |
| Official App Icon | `docs/exhibition/assets/sakuva_icon.png` | Copied from `assets/images/logo/sakuva_icon.png` |
| Flyer 4-Screen Showcase | `docs/exhibition/assets/sakuva_flyer_showcase.png` | `2180 × 714 px` (300 DPI) composite of 4 authentic physical-device Android screenshots (`Beranda & Saldo`, `Tren Pengeluaran`, `Transaksi & Filter`, `Anggaran & Status`) |
| Spec 5-Screen UI Gallery | `docs/exhibition/assets/sakuva_spec_ui_gallery.png` | `2000 × 920 px` (300 DPI) composite of all 5 primary Android navigation tabs (`Beranda`, `Transaksi`, `Anggaran`, `Insight`, `Profil`) |
| Architecture Diagram | `docs/exhibition/assets/sakuva_architecture_diagram.png` | `2100 × 760 px` (300 DPI) SAKUVA Modular-Monolith Architecture Diagram (`Flutter` & `Next.js` -> `FastAPI` -> `Supabase Auth & PostgreSQL 17` with `Bearer (RLS)`) |
| Authentic Device Captures | `docs/exhibition/assets/01-beranda.png` .. `05-profil.png` | 6 authentic Android screenshots (`01-beranda.png`, `01b-beranda-scrolled.png`, `02-transaksi.png`, `03-anggaran.png`, `04-insight.png`, `05-profil.png`) captured from physical device Infinix X6833B (Android 14 / API 34) with synthetic data |

### Reference Templates Preserved Untouched

- `docs/exhibition/references/Template Flyer Produk.pptx` — **Unmodified**
- `docs/exhibition/references/template spesifikasi project pameran.docx` — **Unmodified**

---

## 2. Template Compliance Summary

Strict template compliance was applied as the overriding layout constraint for both deliverables:

### A. Promotional Flyer (`Template Flyer Produk.pptx` -> `SAKUVA_Exhibition_Flyer.pptx`)
- **Preserved verbatim:** Exact A4 Portrait slide dimensions (`21.01 × 29.69 cm`), top-to-bottom zone hierarchy (Header Banner -> Problem & Solution Columns -> 4-Tile Core Feature Grid -> Visual Product Preview -> Tech/Platform Bar -> Booth Call-to-Action & Footer).
- **Sample cleanup:** Removed the `KASIRKU` example slide (Slide 2) so the final deliverable is a single clean exhibition flyer page.
- **Branding adaptation within template:** Replaced template accent colors with SAKUVA Design System v1.0 tokens (`Deep Forest #143D35`, `Fresh Mint #64D8A3`, `Warm Amber #F2B95E`, `Dark Neutral #172B27`, `Background #F7F9F7`), embedded the official `sakuva_logo.png` and `sakuva_icon.png`, and populated the visual showcase with authentic physical-device Android captures (`sakuva_flyer_showcase.png`).
- **Truthfulness on QR/URL zone:** Because no public production HTTPS URL or Play Store link exists yet, the template's QR block was converted into an honest `"DEMO BOOTH 18 DES 2026"` badge with the official SAKUVA icon rather than encoding a fabricated URL.

### B. Product Specification (`template spesifikasi project pameran.docx` -> `SAKUVA_Product_Specification.docx`)
- **Preserved verbatim:** Exact Letter Portrait page setup (`21.59 × 27.94 cm`), margins (`top 1.83 cm`, `bottom 1.78 cm`, `left/right 2.08 cm`), exact 9-section outline (`1. Ringkasan Produk` through `9. Lampiran dan Checklist Penyerahan`), and all 7 original tables (`Identitas`, `Ringkasan Komponen`, `Lingkup Fungsional F-01..F-11`, `Kebutuhan Nonfungsional`, `Arsitektur & Teknologi`, `Skenario Demo 0–7 Menit`, `Pengujian T-01..T-06`).
- **Branding adaptation within template:** Added the official SAKUVA logo cleanly on its own line above the header banner, applied `Deep Forest #143D35` table headers with repeating header rows (`HeadingFormat = -1`) and orphan-header prevention (`KeepWithNext = -1`), embedded `sakuva_architecture_diagram.png` cleanly in Section 3 above Table 5, and embedded `sakuva_spec_ui_gallery.png` cleanly in Section 9 under `Lampiran Visual`.
- **Honest metadata placeholders:** Team member names, NIM, course/class name, and lecturer name are not recorded anywhere in the repository; they remain explicitly marked as `[Diisi Tim: ...]` in Table 1 and flagged in Checklist item 7 so the team can fill them in before printing.

---

## 3. Product & Stack Versions Identified

All version numbers were verified directly from repository manifests and local runtime toolchains, with software package versions clearly separated from documentation versioning:

| Component | Verified Version | Authoritative Source |
|---|---|---|
| **Android Mobile App (Flutter)** | `v1.0.0+1` (local exhibition build; not Play Store signed) | `pubspec.yaml` |
| **Web & Admin Portal (Next.js)** | `v0.1.0` | `frontend/package.json` |
| **Product Specification Document** | `Spec v1.0` (Exhibition Edition, 18 Dec 2026) | Exhibition publication metadata |
| **Flutter / Dart SDK** | Flutter `3.47.2` / Dart `3.13.2` (`go_router 18.1.4`, `supabase_flutter 2.18.3`, `http 1.6.0`) | Local toolchain & `pubspec.lock` |
| **Web Stack** | Next.js `16.4.6`, React `19.2.0`, TypeScript `5.9.3`, Tailwind CSS `4.3.5`, `@supabase/ssr 0.7.0`, `@supabase/supabase-js 2.81.1`, Node `v24.20.0` | `frontend/package.json` / `package-lock.json` |
| **Backend API** | Python `3.13.7`, FastAPI `0.166.0`, Uvicorn `0.56.0`, `httpx 0.29.0`, `PyJWT 2.15.1`, `pydantic-settings 2.16.4` | `backend/.venv` & `backend/requirements.txt` |
| **Database & Auth** | Supabase PostgreSQL `17.11`, PostgREST, GoTrue `v2.198.0` (14 local migrations / 22 tables; 9 cloud migrations / 19 tables on `zustwhsvmpxkqkzwmhva`) | Local Supabase & verified Production schema inspection |

---

## 4. Features Verified Against Actual Implementation

Every feature listed across both the Flyer and Product Specification was verified in source code and tests:

- **F-01 Beranda (Actual Financial Dashboard):** Available balance, income/expense summaries, opening period balance, confirmed daily spending trend chart, and category/budget overview (`lib/features/dashboard/`, `frontend/app/dashboard/`).
- **F-02 Transactions & Shared Date Filter:** Quick-add & full income/expense CRUD in integer Rupiah (`BIGINT`), manual-confirmation transaction templates (never auto-saved), period filter, and shared date filter (`Hari Ini`, `7 Hari Terakhir`, `Bulan Ini`, `Rentang Kustom` + native calendar picker).
- **F-03 Budgets & Honest Safe-to-Spend State:** Total period budget and per-category budgets (`Terkendali`, `Mendekati batas`, `Melewati batas`, `Anggaran belum diatur`). Safe-to-Spend displays an honest placeholder (`"Belum tersedia — anggaran fleksibel belum dikonfigurasi"`).
- **F-04 Daily Check-In & Tracking Status:** All 5 official statuses (`COMPLETE`, `NO_SPENDING`, `DAILY_SUMMARY`, `INCOMPLETE`, `UNKNOWN`), fail-closed `HTTP 409` conflict guard preventing double-counting summary vs detailed expenses, and strict guarantee that `INCOMPLETE`/`UNKNOWN` days are never treated as `Rp0`.
- **F-05 Behavior Intelligence (`Ritme Saku`):** 3 deterministic, explainable rules (`BUDGET_EXCEEDED`, `HIGH_SPENDING_PACE`, `CATEGORY_SPENDING_SPIKE`), active fingerprint deduplication, and `ACTIVE`/`RESOLVED`/`DISMISSED` lifecycle. Behavior rule migrations are applied in both Local Supabase and Cloud Production (`zustwhsvmpxkqkzwmhva`).
- **F-06 Cashflow Forecasting (`Prediksi Saku` — `SMA7_TREND_V1`):** 7-day confirmed moving average (minimum 5 confirmed days; `<5` -> `INSUFFICIENT`), consecutive-window trend comparison (`NEW_BASELINE` when prior average is 0), explicit `Estimasi` badge, and data-quality disclosure (`HIGH`/`MEDIUM`/`LOW`/`INSUFFICIENT`).
- **F-07 Financial Health Check (`HEALTH_CHECK_V1`):** Read-only 5-indicator evaluation (`Konsistensi Pencatatan`, `Kesadaran Pengeluaran`, `Kedisiplinan Anggaran`, `Kebiasaan Menyisihkan Dana`, `Kesiapan Dana Cadangan` 14-day target) presented in 4 supportive habit bands — explicitly not a credit score.
- **F-08 Contextual Learning (`Panduan Saku`):** Context-aware micro-guides with `read`/`completed` tracking. **Confirmed removed:** `FR-19` quiz/exam mechanics are permanently absent from the codebase and explicitly excluded from all materials.
- **F-09 `What If?` & `Scenario Lab`:** Client-side stateless, read-only financial decision simulations (purchase impact, saving adjustments, savings targets, and 6-step allocation exercise) that never mutate actual balances and clearly separate `Data Aktual`, `Asumsi`, and `Estimasi`.
- **F-10 Public Landing, Registration, Password Recovery & Consent/Profile:** Public Next.js landing page (`/`), `/register` (explicit post-registration success state -> `/login`), `/forgot-password`, `/reset-password`, profile/period/custom-category management, and guardian consent acknowledgment for ages 17–18.
- **F-11 Admin Portal:** Contextual guidance CMS, behavior rule parameter bounds management (`admin_update_behavior_rule` with `HTTP 409` optimistic concurrency check), immutable `admin_audit_logs`, and aggregate-only analytics (`n >= 5` cohort suppression; zero access to individual transactions or balances).

### Verified Automated & Physical Test Baseline Referenced

- **Flutter:** `345 / 345` automated tests passing, `dart analyze` 0 issues, `dart format` clean, physical Android visual verification on Infinix X6833B (Android 14 / API 34) with 0 clipping / 0 `RenderFlex` overflow / 0 fatal crash.
- **Web (Next.js):** `201 / 201` automated tests passing, `tsc --noEmit` 0 errors, `eslint` 0 issues, `next build --webpack` clean.
- **Security & Production Recovery:** RLS isolation (`auth.uid()`), non-admin rejection (`403`/`42501`), rule version conflict (`409`/`P0001`), anti-double-count (`409`), and 3 targeted Behavior Insight migrations + 4/4 negative RPC bound guards verified on `zustwhsvmpxkqkzwmhva`.

---

## 5. Features Unavailable, Incomplete, or Explicitly Out of Scope

Both publication documents disclose these limitations honestly:

1. **Safe-to-Spend Calculation:** Not yet computed automatically; displays placeholder `"Belum tersedia — anggaran fleksibel belum dikonfigurasi"` until flexible-budget configuration is implemented post-MVP.
2. **Public Deployment & Play Store Release:** No public HTTPS hosting for FastAPI/Next.js and no signed Play Store APK release exist yet; exhibition demos run via local/booth server + verified Android debug APK over USB ADB reverse (or connected Supabase cloud project).
3. **Cloud Schema Parity (5 Unpushed Migrations):** On Supabase cloud project `zustwhsvmpxkqkzwmhva`, 9 of 14 migrations are applied (including the 3 Behavior Insight migrations); 5 non-insight migrations (default system categories, `Panduan Saku` M-06 tables, and Admin Analytics WS-6 views) remain local-only until separately authorized.
4. **Real-User Validation & Under-18 Legal Review (`P11-D08`):** No real student pilot has been conducted yet because guardian consent policy for users under 18 requires institutional/legal review prior to processing real personal data.
5. **Production Demo Account Interactive Password (`T-06`):** Provisioning of `demo.sakuva@example.invalid` on Supabase Production awaits interactive operator password execution (passwords are never hardcoded into scripts or logs).
6. **Cold-Start Latency on 2 Local Aggregation Endpoints:** `/forecast/latest` and `/learning/contextual` exceed `1,500 ms` on un-warmed local cold starts (mitigated by pre-stage warmup to `661.3 ms`; async query parallelization is scheduled in the post-exhibition roadmap).
7. **Out-of-Scope Capabilities (Never Claimed):** Bank/e-wallet API integration, SMS reading, receipt OCR, voice input, payment/transfer features, GenAI/LLM financial advice, and quiz modules (`FR-19`).

---

## 6. Print Readiness & Visual Quality Assessment

| Check | Flyer (`SAKUVA_Exhibition_Flyer.pdf` & `_Preview.png`) | Product Specification (`SAKUVA_Product_Specification.pdf`) |
|---|---|---|
| **Page Size & Orientation** | A4 Portrait (`21.01 × 29.69 cm`), 1 page — matches template | Letter Portrait (`21.59 × 27.94 cm`), 10 pages — matches template |
| **Resolution & Legibility** | Vector text/shapes + 300-DPI PNG preview (`2480 × 3508 px`) + 300-DPI UI composite | Vector text/tables + 300-DPI architecture diagram & 5-screen UI gallery |
| **Visual Defects Found & Fixed** | Initial check passed cleanly on first render (zero clipping/overlap) | First draft caught 3 layout issues (architecture diagram accidentally inside Table 5 header cell, inline logo on Page 1, orphan Table 2 header on Page 1) plus caption order on Page 10 — **all 4 fixed and visually re-verified PASS** across all 10 pages |
| **Print Bleed Note** | Uses standard template margins without external commercial trim/bleed marks; ready for office laser/inkjet or digital press A4 printing (`Fit to actual size / 100%`) | Uses standard Letter margins matching the faculty specification template; ready for duplex Letter or A4-scaled printing |

---

## 7. Remaining Operator Action Items Before 18 December 2026

1. **Fill Academic Identity Metadata:** Open `docs/exhibition/SAKUVA_Product_Specification.docx` Table 1 and replace the three `[Diisi Tim: ...]` cells (Course/Class/Semester, Team Member Names & NIMs, Lecturer Name), update Checklist item 7, and re-export `SAKUVA_Product_Specification.pdf`.
2. **Optional Booth Contact Footer on Flyer:** If the team wants to add booth number or team contact handles on the flyer footer, edit `docs/exhibition/SAKUVA_Exhibition_Flyer.pptx` and re-export PDF.
3. **Interactive Demo Account Password (if demonstrating against Supabase Cloud):** Run the authorized interactive demo provisioning script for `demo.sakuva@example.invalid` without exposing credentials in logs or Git.
4. **Pre-Demo Warmup:** Before judges/visitors arrive, verify `adb reverse tcp:8000 tcp:8000` (and `tcp:55421` if running local Supabase) and perform 1x warmup on `/forecast/latest`.

---

## 8. Safety & Governance Attestation

- Zero `.env*` files, secrets, tokens, or credentials were read, printed, copied, or embedded.
- Zero application source files, migrations, or production database records were modified.
- Zero Git staging, commits, pushes, or branch switches were performed.
- Both original reference templates under `docs/exhibition/references/` remain completely unmodified.
