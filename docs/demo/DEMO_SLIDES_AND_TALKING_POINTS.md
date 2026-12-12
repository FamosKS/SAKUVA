# SAKUVA Kerangka Slide & Poin Bicara Teknis (`DEL-03`)

**Target Presentasi:** Presentasi Progres Dosen (`2026-12-07`)  
**Sumber Fakta:** Hanya bersumber dari bukti terverifikasi `PH-01` hingga `PH-06` (`F6-01` & `F6-02`); nol angka rekaan dan nol klaim SLA yang belum teruji.

---

## Slide 1: Identitas Produk & Masalah Nyata
- **Judul:** SAKUVA: Uangmu, Lebih Terarah.
- **Target Pengguna:** Pelajar dan mahasiswa usia `17` sampai `20` tahun yang mengelola uang saku secara mandiri.
- **Masalah Inti:** Pencatatan pengeluaran manual sering terputus, hari yang terlewat kerap salah dianggap nol pengeluaran, dan aplikasi biasa jarang menjelaskan pola pengeluaran atau batas ketidakpastian prediksi.
- **Batasan Produk:** Bukan bank, bukan layanan pembayaran, dan bukan penasihat keuangan profesional.

## Slide 2: Arsitektur Sistem (Modular Monolith)
- **Klien:** Flutter/Dart Android (`supabase_flutter`, Material 3, `5` tab bawah) + Next.js 16 / TypeScript Portal Pengguna & Admin (`@supabase/ssr`, Tailwind CSS v4 + shadcn/ui).
- **API Domain:** Python FastAPI modular monolith (`65/65` operasi terverifikasi paritas OpenAPI `3.1.0`; router tipis, logika di service, akses data melalui repository).
- **Identitas & Data:** Supabase Auth + PostgreSQL dengan penerusan caller JWT per request ke PostgREST sehingga Row-Level Security (`RLS`) selalu aktif (`SERVICE_ROLE_REFS = 0` di seluruh kode aplikasi).
- **Integritas Finansial:** Seluruh nominal uang disimpan dalam integer Rupiah (`BIGINT`), tanggal transaksi bertipe `DATE`, dan stempel waktu bertipe `TIMESTAMPTZ`.

## Slide 3: Fondasi Keuangan & Tracking Harian (`PH-01` - `PH-03`)
- **Manajemen Inti:** Profil & persetujuan (termasuk gerbang persetujuan usia di bawah 18 tahun), periode non-overlap (`M-01` exclusion constraint), kategori terlindungi, pemasukan/pengeluaran (Quick Add + template terkonfirmasi), anggaran, dan dashboard data aktual.
- **Status Harian yang Jujur:** Membedakan `COMPLETE`, `NO_SPENDING`, `DAILY_SUMMARY`, `INCOMPLETE`, dan `UNKNOWN`. Hari yang belum terkonfirmasi tidak pernah dihitung sebagai pengeluaran `Rp0`.
- **Anti-Double-Counting (`M-03`):** Trigger dan kunci transaksi database menolak pencampuran ringkasan harian dan transaksi detail pada tanggal yang sama (`HTTP 409 Conflict`).

## Slide 4: Mesin Kecerdasan Perilaku ("Ritme Saku") & Prediksi Arus Kas ("Prediksi Saku")
- **Ritme Saku (`PH-03`):** 3 aturan deterministik, terversi, dan dapat dijelaskan (`BUDGET_EXCEEDED`, `HIGH_SPENDING_PACE`, `CATEGORY_SPENDING_SPIKE`). Setiap insight menampilkan metrik pemicu, ambang batas, periode, waktu analisis, dan rekomendasi non-menghakimi.
- **Prediksi Saku (`PH-04`):** Algoritma `SMA7_TREND_V1` menggunakan aritmetika rasional presisi (`Fraction`) atas 7 hari kalender lengkap sebelum `as_of_date`.
- **Kualifikasi Data Ketat:** Kurang dari `5` hari terkonfirmasi di jendela 7 hari langsung berstatus `INSUFFICIENT`; rata-rata sebelumnya `0` berstatus `NEW_BASELINE` (bukan persen perubahan tak hingga); tampilan selalu memisahkan **Data Aktual** dan **Estimasi Prediksi**.

## Slide 5: Kapabilitas Finansial Kontekstual ("Panduan Saku", `PH-05`)
- **Belajar dari Pola:** Pemetaan kontekstual dari sisi server (`GET /api/v1/learning/contextual`) menghubungkan aturan perilaku aktif dan kualitas prediksi ke panduan mikro yang relevan.
- **Tautan Aksi Terkendali:** Hanya mengizinkan `action_target` internal allowlist (`BUDGETS`, `TRACKING`, `TRANSACTIONS`, `FORECAST`, `INSIGHTS`, `NONE`).
- **Progres Jujur & Tanpa Kuis:** Progres monotonik terbatas pada `read` dan `completed` (`HTTP 422` untuk nilai lain). Fitur kuis dihapus dari ruang lingkup MVP (`FR-19 REMOVED`) dan tabel kuis dibekukan lewat migrasi `M-06`.

## Slide 6: Tata Kelola Admin & Analitik Privasi (`PH-05`)
- **Pemisahan Peran:** Otorisasi admin diverifikasi hanya dari klaim tepercaya `app_metadata.role = "admin"` (`0` kebijakan `SELECT` admin pada tabel finansial personal).
- **CMS & Aturan Aman:** CMS panduan non-kuis, editor aturan perilaku dengan batas numerik aman (`P5-D06`) serta proteksi konkurensi optimistik (`expected_version` -> `HTTP 409 Conflict`), dan log audit imutabel (`UPDATE`/`DELETE` diblokir oleh trigger).
- **Analitik Agregat (`WS-6`):**
  - Ambang privasi seragam `n >= 5` + supresi komplementer anti-diferensiasi (`C-02`) + penghilangan dinamis kategori kecil (`P5-D05` Hybrid).
  - Pembatasan laju atomik PostgreSQL (`20 req/60 detik`, gagal tertutup `HTTP 429`) dan pencatatan akses imutabel (`admin_analytics_access_logs`).
  - Demo sintetis (`9` akun) memperlihatkan secara nyata `6` metrik unsuppressed (`n >= 5`) berdampingan dengan `23` metrik tersupresi (`COHORT_BELOW_THRESHOLD` & `COMPLEMENTARY_SUPPRESSION`).

## Slide 7: Buku Besar Bukti Rekayasa Terverifikasi (`PH-01` - `F6-02`)
| Lapisan | Bukti Terverifikasi (Lokal) | Hasil |
|---|---|---|
| Database & RLS | `supabase test db` (`8` berkas pgTAP) + `supabase db lint` | `210/210 PASS`, `0` error/warning |
| Backend FastAPI | `pytest backend/tests -v` + Paritas OpenAPI `3.1.0` | `129/129 PASS`, `65/65` operasi |
| Web & Admin Next.js | `npm test` + `tsc --noEmit` + `eslint` + build terisolasi `.env*` | `117/117 PASS`, `17` rute, `0` `.env*` |
| Mobile Flutter | `dart format` + `flutter analyze` + `flutter test` + APK debug | `226/226 PASS`, `0` isu, SHA-256 tercatat |
| Perangkat Fisik | UAT & peluncuran pada `Infinix X6833B` (Android 14 / API 34) | `PASS`, `0` crash / overflow |
| Keamanan & Cadangan | `SERVICE_ROLE_REFS = 0` (`205` berkas), `pg_dump` + restore terisolasi | `PASS`, paritas `22/22` tabel `public` |
| Latensi Lokal (`F6-01`) | `POST /forecast/run` `p95 = 891.70ms` (`<= 2000ms`); `6/8` API `<= 1500ms` | `PASS` (forecast), `2/8` melampaui lokal (`F6-FIND-01`) |

## Slide 8: Pengungkapan Keterbatasan Jujur & Peta Jalan Pasca-Demo
- **Lingkungan Demo:** Seluruh verifikasi pasca-migrasi `0006` bersifat lokal (`127.0.0.1`); deployment produksi/remote belum diotorisasi.
- **Item Terbuka & Tertunda (Detail di `DEL-04`):**
  1. `F6-BLK-01` (`OPEN`): Uji visual viewport Chrome DevTools (`375px`/`768px`/`1440px`) tertahan timeout MCP.
  2. `F6-FIND-01`, `F6-FIND-02`, `F6-FIND-03` (`DEFERRED`): Dijadwalkan ke paket stabilisasi pasca-presentasi (`Plan 019`) bersama perbaikan fokus keyboard header & responsivitas navigasi web mobile.
  3. `WS-7` / `M-07` & `REMOTE-C01` / `REMOTE-D10` (`DEFERRED` / `BLOCKED`): Menunggu verifikasi remote terotorisasi.
  4. `P11-D08` (`OPEN`): Tinjauan institusional/hukum persetujuan usia di bawah 18 tahun wajib sebelum uji coba pengguna nyata.

## Bank Tanya Jawab Teknis Cepat
- **Kenapa tidak memakai ML/GenAI untuk prediksi atau saran?** Sesuai BRD/PRD/TDD, MVP memprioritaskan aturan deterministik dan `SMA7_TREND_V1` yang transparan, dapat diaudit, serta tidak menimbulkan saran keuangan yang menyesatkan bagi pelajar.
- **Bagaimana menjamin admin tidak bisa mengintip transaksi mahasiswa?** Tidak ada `service_role` key di backend, tidak ada kebijakan RLS `SELECT` untuk admin pada tabel transaksi/saldo personal, dan analitik admin hanya mengembalikan agregat berambang `n >= 5` dengan anti-diferensiasi `C-02`.
- **Apakah bukti backup/restore sudah diuji tanpa mengganggu data utama?** Ya. Pada Wave 2 F6-02, klasifikasi data memastikan 100% data lokal sintetis (`example.invalid`), `pg_dump` skema `public` dipulihkan ke database terisolasi `sakuva_f602_restore_verify` dengan `ON_ERROR_STOP=1` mencapai paritas 100% di `22/22` tabel, lalu database sementara dihapus tanpa mengubah `postgres` utama.
