# SAKUVA — Web & Admin Dashboard Functional Audit Consolidated Report

**Project:** SAKUVA Informatics — “Uangmu, Lebih Terarah.”  
**Repository:** `D:\Flutter\sakuva` (`feature/f1-03-database-foundation`, `HEAD`: `fe0f9e3ab5051986ee71d3f006bbc4788874e9be`)  
**Audit Date:** 2026-12-07 (`Asia/Jakarta`)  
**Execution Mode:** CONTROLLED FUNCTIONAL AUDIT — STRICT READ-ONLY  
**Source Reports:**
- Phase A: [SAKUVA_Web_Functional_Audit_Report.md](file:///C:/Users/A1404VA/.gemini/antigravity/brain/748a2758-2c5c-4a1d-8f95-410394ecc4d7/SAKUVA_Web_Functional_Audit_Report.md)
- Phase B: [SAKUVA_Admin_Dashboard_Functional_Audit_Report.md](file:///C:/Users/A1404VA/.gemini/antigravity/brain/748a2758-2c5c-4a1d-8f95-410394ecc4d7/SAKUVA_Admin_Dashboard_Functional_Audit_Report.md)

---

## 1. Consolidated Executive Overview

Audit fungsional berurutan terhadap **Web Application (Fase A)** dan **Admin Dashboard (Fase B)** telah selesai secara read-only dengan **0 modifikasi source code, 0 mutasi database, 0 pembacaan `.env*`, dan 0 operasi Git**.

### Ringkasan Matriks Fungsional Gabungan (26 Baris Evaluasi)

| Permukaan | `PASS` | `PARTIAL` | `FAIL` | `BLOCKED` | `NOT IMPLEMENTED` | Total |
|---|---:|---:|---:|---:|---:|---:|
| **Phase A — Web Application** (12 area §3.2 + 4 modul Web) | 0 | 10 | 2 | 1 | 3 | **16** |
| **Phase B — Admin Dashboard** (9 area §4.2 + 1 Audit Viewer) | 0 | 5 | 1 | 2 | 2 | **10** |
| **Total Gabungan** | **0** | **15** | **3** | **3** | **5** | **26** |

*(Catatan: Invarian produk & privasi inti—Rupiah integer, `Asia/Jakarta`, pemisahan aktual vs estimasi, non-`Rp0` untuk `INCOMPLETE`/`UNKNOWN`, 5 status tracking, placeholder Safe-to-Spend, larangan quiz `FR-19 REMOVED`, dan supresi kohort admin `n >= 5`—terverifikasi **`PASS` secara statis & unit/DOM test (`129/129`)**, sementara baris fungsional end-to-end tetap diklasifikasikan jujur sebagai `PARTIAL`/`BLOCKED` karena tidak ada server lokal/sesi live terautentikasi dan kebijakan read-only melarang mutasi maupun eksekusi `/admin/analytics` live.)*

### Ringkasan Severity Temuan

| Lingkup | Critical | High | Medium | Low | Total |
|---|---:|---:|---:|---:|---:|
| **Web Findings (`WEB-001`–`WEB-009`)** | 0 | 3 | 4 | 2 | **9** |
| **Admin Findings (`ADM-001`–`ADM-007`)** | 0 | 3 | 2 | 2 | **7** |
| **Total Record Temuan (Original IDs)** | **0** | **6** | **6** | **4** | **16** |
| **Total Akar Masalah Unik (Deduplikasi 2 Pasangan Bersama)** | **0** | **5** | **5** | **4** | **14** |

---

## 2. Merged Defect Register (Original Finding IDs Preserved)

| Original ID(s) | Surface | Domain Defect | Severity | Priority | Ringkasan Defect & Lokasi |
|---|---|---|---|---|---|
| **`WEB-006`** | Web | Data Integrity / Authorization | Medium | **P0** | ConsentGate ([consent.ts](file:///d:/Flutter/sakuva/frontend/lib/portal/consent.ts#L172-L177)) hanya mengecek `policy_version` non-kosong, tidak memverifikasi `policy_version === "1.0"`. |
| **`WEB-005` + `ADM-002`** | Web & Admin *(shared)* | Authorization | High *(Admin)* / Medium *(Web)* | **P0** | Frontend ([guards.ts](file:///d:/Flutter/sakuva/frontend/lib/auth/guards.ts#L42), [client.ts](file:///d:/Flutter/sakuva/frontend/lib/api/client.ts#L166)) memakai perbandingan ketat `app_metadata?.role === "admin" ? "admin" : "user"`, berbeda dengan backend ([auth.py](file:///d:/Flutter/sakuva/backend/app/core/auth.py#L74)) yang memakai `strip().lower()` + fail-closed. |
| **`ADM-004`** | Admin | Privacy / Audit Integrity (Frontend) | Medium | **P0** | `AppShell` ([app-shell.tsx](file:///d:/Flutter/sakuva/frontend/components/app-shell.tsx#L75-L83)) merender `<Link href="/admin/analytics">` tanpa `prefetch={false}`, berisiko memicu write immutable ke `admin_analytics_access_logs` & menghabiskan kuota rate-limit. |
| **`WEB-001` + `ADM-001`** | Web & Admin *(shared)* | Authorization / Routing (Frontend) | High | **P1** | `login()` ([login/actions.ts](file:///d:/Flutter/sakuva/frontend/app/login/actions.ts#L33)) selalu `redirect("/")` dan `(user)/layout.tsx` menerima role `"admin"` → admin mendarat di dashboard student dengan header `"Admin Portal"` dan langsung terkena `403 Forbidden` (GAP-01). |
| **`ADM-003`** | Admin & Web *(infra/DB)* | Configuration / DB Schema | High | **P1** | Remote Supabase produksi `zustwhsvmpxkqkzwmhva` baru menerapkan `6/14` migration (`8` belum diterapkan), sehingga RPC `/admin/analytics`, tabel `guidance_context_mappings`, seed `behavior_rules`, seeded `categories`, dan RPC `admin_update_behavior_rule` belum ada di production DB. |
| **`WEB-002`** | Web | Frontend Parity Gap | High | **P1** | `What If?` dan `Scenario Lab` **`NOT IMPLEMENTED`** di Web; target rekomendasi `WHAT_IF` & `SCENARIO_LAB` di [health-check-view.ts](file:///d:/Flutter/sakuva/frontend/lib/portal/health-check-view.ts#L90-L93) mengembalikan `null`. |
| **`WEB-003`** | Web | Frontend Entry / Auth Parity | High | **P1** | Tidak ada `/register` dan tidak ada public landing page di Web ([login/page.tsx](file:///d:/Flutter/sakuva/frontend/app/login/page.tsx)); `/` langsung redirect ke `/login`. |
| **`WEB-004`** | Web & Admin | Frontend Middleware / Config | Medium | **P2** | [proxy.ts](file:///d:/Flutter/sakuva/frontend/proxy.ts#L9-L30) memanggil `getSupabaseConfig()` dan `supabase.auth.getUser()` tanpa `try/catch`, menyebabkan unhandled `500` saat env hilang atau Supabase outage. |
| **`ADM-005`** | Admin | Frontend Error Handling | Medium | **P2** | [admin/layout.tsx](file:///d:/Flutter/sakuva/frontend/app/admin/layout.tsx#L35) re-throw error non-auth tanpa `app/admin/error.tsx`, memicu unhandled `500` saat Supabase Auth/env gagal. |
| **`WEB-007`** | Web | Frontend / API Contract | Medium | **P2** | [settings/page.tsx](file:///d:/Flutter/sakuva/frontend/app/(user)/settings/page.tsx#L364-L426) menampilkan tombol edit & nonaktifkan untuk kategori sistem read-only (`user_id === null`). |
| **`WEB-009`** | Web & Admin | Configuration | Low | **P2** | [client.ts](file:///d:/Flutter/sakuva/frontend/lib/api/client.ts#L103) diam-diam fallback `FASTAPI_BASE_URL ?? "http://localhost:8000"` tanpa fail-fast di environment produksi. |
| **`WEB-008`** | Web | Frontend UX | Low | **P3** | 6 route inti `(user)` tidak memiliki `loading.tsx`, tidak ada `(user)/error.tsx`, dan kartu CTA dashboard tidak menautkan `/health-check`. |
| **`ADM-006`** | Admin | Backend / Frontend Scalability | Low | **P3** | CMS Panduan membatasi `pageSize = 100` tanpa paginasi ([loaders-core.ts](file:///d:/Flutter/sakuva/frontend/lib/admin/loaders-core.ts#L29-L32)), dan `_fetch_mappings_for_lessons` ([repositories/admin.py](file:///d:/Flutter/sakuva/backend/app/repositories/admin.py#L217-L220)) menarik seluruh tabel mapping tanpa filter `in.(...)`. |
| **`ADM-007`** | Admin | Frontend UX / Pagination | Low | **P3** | Audit viewer memakai `logs.length >= pageSize` ([loaders-core.ts](file:///d:/Flutter/sakuva/frontend/lib/admin/loaders-core.ts#L76)) dan empty-state copy hanya menyebut CMS Panduan ([admin-audit-viewer.tsx](file:///d:/Flutter/sakuva/frontend/components/admin/admin-audit-viewer.tsx#L82-L83)). |

---

## 3. Shared Root Causes vs. Independent Root Causes (Evidence-Only)

### 3.1 Akar Masalah Bersama yang Terbukti
1. **Shared Root Cause #1 (`WEB-001` + `ADM-001`):** `frontend/app/login/actions.ts:33` (`redirect("/")`) dan `frontend/app/(user)/layout.tsx:18` (`requireUser()` menerima `admin`). Ini merupakan penyebab langsung mengapa akun admin yang login melalui `/login` mendarat pada layar error `"Data Belum Dapat Diverifikasi"` (`403`) di bawah header `"Admin Portal"`.
2. **Shared Root Cause #2 (`WEB-005` + `ADM-002`):** Parser role di `frontend/lib/auth/guards.ts:42` & `frontend/lib/api/client.ts:166` bersifat case-sensitive (`=== "admin"`) dan fallback ke `"user"`, tidak sinkron dengan `backend/app/core/auth.py:74` (`strip().lower()` + fail-closed).
3. **Shared Root Cause #3 (`ADM-003` — Database Migration Parity):** Remote Supabase `zustwhsvmpxkqkzwmhva` masih pada `6/14` migrations (`8` unapplied), menghambat sekaligus sub-halaman Admin (`/admin/analytics`, `/admin/guidance`, `/admin/rules`) dan sub-fitur Student Web (`/guidance` recommendations, `/insights` rule sync, kategori sistem).
4. **Shared Root Cause #4 (`WEB-004` + `ADM-005` + `WEB-009`):** Ketahanan konfigurasi/runtime Next.js saat Supabase atau FastAPI tidak tersedia (tanpa `try/catch` di `proxy.ts`, tanpa `admin/error.tsx`, dan fallback diam-diam `FASTAPI_BASE_URL` ke `localhost:8000`).

### 3.2 Pemisahan Tegas dari Masalah APK Android Release (Bukan Akar Masalah Bersama)
- **APK Android Release (`"Konfigurasi aplikasi tidak tersedia atau tidak valid."`):** Disebabkan oleh hilangnya `--dart-define` HTTPS pada waktu build `flutter build apk --release` (`lib/core/config/supabase_config.dart` & `api_config.dart`), sudah teridentifikasi terpisah dan tidak berbagi kode maupun mekanisme dengan Next.js Web/Admin.
- **Web Admin Dashboard:** Menggunakan runtime env Next.js (`NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY`, `FASTAPI_BASE_URL`) dan gagal karena `ADM-001` (post-login redirect ke `/` → `403`), `ADM-002` (claim `app_metadata.role`), `ADM-003` (`8/14` migration belum diterapkan), dan ketersediaan backend FastAPI.

---

## 4. Defect Separation by Technical Domain

| Domain | Finding IDs | Karakteristik Masalah |
|---|---|---|
| **Frontend (UI, Routing, Middleware, Error Boundaries)** | `WEB-001`/`ADM-001`, `WEB-002`, `WEB-003`, `WEB-004`, `WEB-008`, `ADM-004`, `ADM-005`, `ADM-007` | Routing pasca-login, parity fitur Web, proteksi prefetch analitik, `try/catch` proxy, error/loading boundaries, paginasi UI. |
| **Backend (FastAPI Repository / Query Efficiency)** | `ADM-006` *(bagian repository)* | `_fetch_mappings_for_lessons` menarik seluruh tabel `guidance_context_mappings` tanpa filter `lesson_id=in.(...)`. *(Kontrak keamanan & endpoint FastAPI sendiri solid dan lulus 157/157 pytest pada sesi sebelumnya.)* |
| **API Contract (Frontend–Backend Semantics)** | `WEB-007` | `GET /api/v1/categories` mengembalikan kategori sistem read-only (`user_id: null`) + kustom user, tetapi UI `/settings` memperlakukan seluruh item sebagai mutable. |
| **Authorization & Data Governance** | `WEB-001`/`ADM-001`, `WEB-005`/`ADM-002`, `WEB-006`, `ADM-004` | Pemisahan role di layout, normalisasi & fail-closed parsing `app_metadata.role`, verifikasi `policy_version === "1.0"`, isolasi side-effect audit log. |
| **Configuration & Infrastructure / DB Parity** | `ADM-003`, `WEB-009` | 8 migration Supabase produksi belum diterapkan di `zustwhsvmpxkqkzwmhva`; `FASTAPI_BASE_URL` fallback ke `localhost:8000` tanpa guard produksi; FastAPI backend belum ter-deploy/terhubung ke Web hosting. |

---

## 5. Web Parity Gaps & Intentionally Deferred Scope

### 5.1 Fitur Belum Memiliki Web Parity (Perlu Keputusan Project Owner)
1. **`What If?` (`WEB-002`):** Tersedia di Flutter Android, **`NOT IMPLEMENTED`** di Web. Rekomendasi Health Check bertarget `WHAT_IF` tidak memiliki tautan di Web.
2. **`Scenario Lab` (`WEB-002`):** Tersedia di Flutter Android, **`NOT IMPLEMENTED`** di Web. Rekomendasi Health Check bertarget `SCENARIO_LAB` tidak memiliki tautan di Web.
3. **Self-Service Registration (`/register`) & Public Landing Page (`WEB-003`):** Flutter Android memiliki `RegisterPage`, sedangkan Web hanya memiliki `/login`.

### 5.2 Fitur `NOT IMPLEMENTED` yang Konsisten dengan Batasan MVP / Privasi
- **Connected Accounts / Statement Import / Auto-Aggregation:** Konsisten dengan `FR-26`/`FR-27` deferred (tidak ada UI palsu).
- **Admin User Management:** Konsisten dengan larangan akses data individual pengguna di portal admin.
- **Admin System Monitoring Dashboard:** Belum dibangun; hanya tersedia endpoint `GET /health` pada FastAPI.

---

## 6. End-to-End Dependency Blockers

Agar portal Web dan Admin Dashboard dapat beroperasi end-to-end secara penuh dan diverifikasi secara live, empat dependency berikut harus diselesaikan:
1. **Production Supabase Migration Parity (`ADM-003`):** 8 migration (`202611230001`–`202612010004`) telah lulus 5/5 aggregate pre-flight checks (`SAKUVA_Five_Aggregate_Preflight_Report.md`), tetapi masih menunggu **otorisasi eksplisit deployment** dari Project Owner.
2. **Hosted FastAPI Backend & `FASTAPI_BASE_URL` Wiring:** Deployment FastAPI (Render HTTPS — Docker & `render.yaml` sudah diverifikasi lokal) dan penyetelan `FASTAPI_BASE_URL` di environment Web Next.js (tanpa jatuh ke `localhost:8000`).
3. **Custom Admin Account Claim Verification:** Memastikan akun admin kustom Project Owner di Supabase Auth menyimpan role pada **`app_metadata.role = "admin"`** (bukan `user_metadata`), serta memperbaiki `WEB-001`/`ADM-001` & `WEB-005`/`ADM-002`.
4. **Controlled Staging / Non-Production Live Verification Environment:** Pengujian live browser untuk alur mutasi CRUD (`BLOCKED — MUTATION REQUIRED`) dan `/admin/analytics` (`BLOCKED — SIDE EFFECT RISK`) wajib dijalankan pada lingkungan staging/lokal terisolasi, bukan terhadap data produksi.

---

## 7. Prioritized Recommendations (P0 – P3)

### P0 — Keamanan, Privasi, Kebocoran Data, atau Integritas Data
1. **`WEB-005` + `ADM-002`:** Selaraskan ekstraksi `app_metadata.role` di frontend (`trim().toLowerCase()`, fail-closed pada nilai tidak dikenal, tetap tolak `user_metadata`) agar identik dengan `backend/app/core/auth.py`.
2. **`WEB-006`:** Perketat `isValidConsentRecordData` di `frontend/lib/portal/consent.ts` untuk memverifikasi `record.policy_version.trim() === CONSENT_POLICY_VERSION` (`"1.0"`).
3. **`ADM-004`:** Tambahkan `prefetch={false}` pada seluruh `<Link>` di `ADMIN_PORTAL_NAV_ITEMS` (`frontend/components/app-shell.tsx`) agar navigasi header tidak berisiko memicu write immutable ke `admin_analytics_access_logs` atau mengonsumsi rate-limit `/admin/analytics`.

### P1 — Fungsi Inti Tidak Dapat Digunakan atau Alur Utama Terputus
4. **`WEB-001` + `ADM-001`:** Buat post-login role-aware redirect di `frontend/app/login/actions.ts` (`admin` → `/admin`, `user` → `/`) dan arahkan role `admin` keluar dari `frontend/app/(user)/layout.tsx` ke `/admin`.
5. **`ADM-003`:** Setelah otorisasi deployment eksplisit Project Owner, terapkan 8 migration Supabase yang tertunda ke `zustwhsvmpxkqkzwmhva` agar endpoint Admin Analytics, Guidance Context Mappings, Behavior Rules RPC, dan seed system categories berfungsi di produksi.
6. **Backend Hosting Connection:** Deploy FastAPI backend (Render HTTPS) dan hubungkan `FASTAPI_BASE_URL` Web ke URL HTTPS backend.
7. **`WEB-002` & `WEB-003` (Keputusan Produk Project Owner):** Putuskan apakah `What If?`, `Scenario Lab`, dan `/register` + public landing page masuk ke scope remediasi Web berikutnya atau ditandai eksplisit sebagai mobile-only pada UI Web.

### P2 — Fungsi Parsial, Integrasi Belum Lengkap, atau UX Penghambat
8. **`WEB-004` & `ADM-005`:** Bungkus `getSupabaseConfig()` dan `supabase.auth.getUser()` di `frontend/proxy.ts` dengan `try/catch` fail-closed, tangani error tak terduga di `frontend/app/admin/layout.tsx`, dan tambahkan `frontend/app/admin/error.tsx`.
9. **`WEB-007`:** Sembunyikan/nonaktifkan kontrol `Perbarui` dan `Nonaktifkan` untuk kategori sistem (`user_id === null`) di `frontend/app/(user)/settings/page.tsx`.
10. **`WEB-009`:** Fail-fast di `frontend/lib/api/client.ts` apabila `FASTAPI_BASE_URL` kosong pada `NODE_ENV === "production"` (alih-alih fallback ke `http://localhost:8000`).

### P3 — Penyempurnaan Minor & Polish
11. **`WEB-008`:** Tambahkan `loading.tsx` untuk 6 route inti `(user)`, tambahkan `frontend/app/(user)/error.tsx`, dan tambahkan kartu CTA `/health-check` di dashboard.
12. **`ADM-006`:** Tambahkan filter `lesson_id=in.(...)` pada `_fetch_mappings_for_lessons` di `backend/app/repositories/admin.py` dan tambahkan paginasi CMS Panduan bila konten melampaui 100 item.
13. **`ADM-007`:** Perbaiki deteksi `hasNextPage` pada `/admin/audit` (mis. fetch `pageSize + 1`) dan perbarui teks empty state untuk mencakup audit perubahan Aturan Perilaku.

---

## 8. Recommended Remediation Sequence (Most Effective Execution Order)

1. **Wave R1 — Auth, Governance & Security Hardening (P0 + P1 Auth):**
   - Perbaiki `WEB-005`/`ADM-002` (normalisasi & fail-closed role), `WEB-001`/`ADM-001` (role-aware login redirect + isolasi `(user)/layout.tsx`), `WEB-006` (ConsentGate `policy_version === "1.0"`), dan `ADM-004` (`prefetch={false}` pada `AppShell` admin nav).
2. **Wave R2 — Production Infrastructure & Schema Readiness (P1 Infra — memerlukan otorisasi operator terpisah):**
   - Terapkan 8 migration Supabase (`ADM-003`) → deploy FastAPI ke Render HTTPS → konfigurasikan `FASTAPI_BASE_URL` Web + fail-fast guard (`WEB-009`) → pastikan akun admin kustom memiliki `app_metadata.role = "admin"`.
3. **Wave R3 — Fault Tolerance & Settings Contract Fix (P2):**
   - Tambahkan `try/catch` di `proxy.ts` (`WEB-004`), error handling + `admin/error.tsx` (`ADM-005`), dan read-only guard untuk kategori sistem di `/settings` (`WEB-007`).
4. **Wave R4 — Web Parity Decision & UX Polish (P1 Produk + P3):**
   - Eksekusi keputusan Project Owner untuk `What If?` / `Scenario Lab` (`WEB-002`) dan `/register` / landing page (`WEB-003`), diikuti polish `WEB-008`, `ADM-006`, `ADM-007`.

---

## 9. Verification Tests to Re-Run After Remediation

| Layer | Command / Test Suite | Target Verifikasi |
|---|---|---|
| **Frontend Static** | `npm --prefix frontend run typecheck` & `npm --prefix frontend run lint` | `0` error TypeScript & ESLint. |
| **Frontend Unit & DOM** | `npm --prefix frontend test -- --test-concurrency=1` | Semua test lama (`129/129`) + test baru untuk: role-aware login redirect (`auth-actions.test.mjs`), case-insensitive & fail-closed role parser (`auth-guards.test.mjs`), ConsentGate `policy_version !== "1.0"` (`portal-consent.test.mjs`), `prefetch={false}` di `AppShell` (`admin-governance-dom.test.mjs`), system category read-only di `/settings`, dan `proxy.ts` fault fallback. |
| **Backend Pytest** | `pytest` di `backend/` | Seluruh `157/157` test + test baru filter `lesson_id=in.(...)` untuk `_fetch_mappings_for_lessons` (`ADM-006`). |
| **Supabase Schema** | `supabase db reset` (lokal) & post-deploy read-only verification (`supabase migration list --remote`) | `14/14` migrations parity & keberadaan RPC `admin_get_dashboard_*`, `admin_update_behavior_rule`, dan tabel `guidance_context_mappings`. |
| **Controlled Staging Live Browser E2E** | Browser verification pada staging/lokal terisolasi (desktop `1440px`, tablet `768px`, mobile `390px`) | (1) Login akun admin → langsung masuk `/admin` tanpa `403`, (2) Login student → ConsentGate → seluruh menu Web, (3) CRUD transaksi/tracking/budget/kategori non-sistem, (4) `/admin/guidance`, `/admin/rules` (termasuk `409`), `/admin/audit`, dan `/admin/analytics` (memverifikasi supresi `n < 5` & rate-limit). |

---

## 10. Final Read-Only Integrity Verification

Seluruh safeguard audit read-only terjaga **`0` pelanggaran** di seluruh Fase A, Fase B, dan Konsolidasi. Tidak ada kode, konfigurasi, database, ataupun Git state yang dimodifikasi. Seluruh pekerjaan dihentikan pada tahap penyerahan laporan ini sambil menunggu tinjauan dan keputusan Project Owner.
