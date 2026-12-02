# SAKUVA — Architecture & Tech Stack v1.2

**Tanggal:** 10 November 2026  
**Status:** Technical baseline  
**Durasi:** 6 minggu  
**Produk:** SAKUVA — Uangmu, Lebih Terarah.

## 1. Keputusan arsitektur

| Lapisan | Keputusan | Tanggung jawab |
|---|---|---|
| Android | Flutter + `supabase_flutter` | Aplikasi utama; Supabase Auth dan aktivitas keuangan harian. |
| Web | Next.js + TypeScript + `@supabase/ssr` | Portal pengguna dan dashboard admin. |
| API/business logic | Python FastAPI | API domain, validasi, behavior engine, forecasting. |
| Identity | Supabase Auth | Registrasi, login, session, access/refresh token. |
| Database | Supabase PostgreSQL | Source of truth seluruh data aplikasi. |
| Data API | Supabase Data API / PostgREST | Query PostgreSQL dengan JWT caller dan RLS. |
| Schema management | Supabase CLI migrations | Satu-satunya sumber perubahan schema. |
| Styling web | Tailwind CSS v4 + shadcn/ui | Menggunakan semantic tokens dari Design System. |
| Styling Android | Flutter Material 3 + SAKUVA Theme | Menggunakan token warna dan typography SAKUVA. |

**Architecture style:** Modular Monolith pada FastAPI. Tidak membangun microservices untuk MVP enam minggu.

## 2. Tanggung jawab setiap platform

### Supabase Auth
- Memiliki identity pengguna dan credential.
- Menerbitkan serta memperbarui access/refresh token.
- Tidak digandakan oleh tabel `public.users`.
- Role administrator dikelola pada `app_metadata.role` melalui proses tepercaya.

### FastAPI
- Menyediakan REST API `/api/v1`.
- Memverifikasi Supabase access token.
- Mengambil `user_id` dari claim `sub` yang sudah diverifikasi.
- Memvalidasi request dan aturan bisnis.
- Menjalankan Financial Behavior Intelligence Engine dan Forecast Engine.
- Meneruskan JWT caller ke Supabase Data API sehingga RLS tetap berlaku.

### Supabase PostgreSQL
- Menyimpan profil, consent, periode, kategori, transaksi, anggaran, tracking, template, insights, forecast, dan data edukasi.
- Menjalankan constraints, indexes, RLS policies, serta fungsi SQL yang disetujui.
- Schema dikelola melalui Supabase CLI migrations.

## 3. Request flow

1. Pengguna login melalui Supabase Auth SDK pada Flutter atau Next.js.
2. Supabase Auth memberikan session dan access token.
3. Client mengirim request domain ke FastAPI dengan `Authorization: Bearer <access_token>`.
4. FastAPI memverifikasi signature JWT, issuer, audience, expiry, subject, dan role.
5. FastAPI memanggil Supabase Data API dengan header `apikey: <publishable_key>` dan `Authorization: Bearer <caller_access_token>`.
6. PostgreSQL menjalankan RLS berdasarkan `auth.uid()` dan claim yang diizinkan.
7. FastAPI mengolah hasil, menjalankan engine bila diperlukan, lalu mengembalikan response kepada client.

Untuk Next.js server-side, gunakan `getClaims()` atau `getUser()` untuk verifikasi identitas/akses halaman. `getSession()` hanya digunakan untuk mengambil session/token yang akan diteruskan, bukan sebagai satu-satunya dasar otorisasi server.

## 4. JWT verification

- Gunakan Supabase JWKS endpoint: `https://<project-ref>.supabase.co/auth/v1/.well-known/jwks.json` untuk asymmetric signing keys.
- Cache public keys dan dukung key rotation.
- Validasi signature, `iss`, `aud`, `exp`, `sub`, dan claim role.
- Utamakan asymmetric signing key pada project baru.
- Jika project memakai legacy symmetric signing, gunakan jalur verifikasi server-side yang sesuai; jangan hanya decode JWT dan jangan menaruh JWT secret di client.
- `user_metadata` tidak boleh menjadi sumber otorisasi. Gunakan `app_metadata` yang hanya dapat ditetapkan oleh jalur tepercaya.

## 5. Data access pattern (wajib)

**Pola normal:** FastAPI → Supabase Data API/PostgREST dengan JWT caller.

Headers:

```http
apikey: <SUPABASE_PUBLISHABLE_KEY>
Authorization: Bearer <USER_ACCESS_TOKEN>
Content-Type: application/json
```

- Gunakan HTTPX request-scoped atau client yang Authorization header-nya diisolasi per request.
- Jangan mengubah default Authorization pada global client yang dipakai bersama oleh banyak pengguna.
- Jangan menggunakan `SUPABASE_SECRET_KEY` / service role untuk query transaksi normal.
- Jangan menghubungkan client Flutter atau browser langsung ke tabel domain jika keputusan arsitektur menetapkan semua operasi domain melewati FastAPI.
- FastAPI tetap melakukan ownership check tambahan; RLS bukan alasan menghapus validasi bisnis.

## 6. RLS baseline

Semua tabel pada schema `public` yang terekspos melalui Data API harus mengaktifkan RLS.

Contoh untuk tabel yang memiliki `user_id`:

```sql
alter table public.expense_transactions enable row level security;

create policy "expense_owner_all"
on public.expense_transactions
for all to authenticated
using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);
```

`public.profiles` memakai `id = auth.uid()`. Semua foreign key user-owned mengarah ke `auth.users(id)`. Kategori sistem dapat dibaca pengguna terautentikasi; kategori pribadi hanya oleh pemilik. Konten published dapat dibaca user, sementara mutasi konten/rule dibatasi untuk admin.

**Admin privacy (`C-02` & `P5-D05`):** jangan berikan policy SELECT admin pada tabel transaksi atau finansial personal. Admin hanya mengakses data agregat melalui fungsi SQL `SECURITY DEFINER` khusus dengan `SET search_path = pg_catalog, public`, pemeriksaan role berbasis `app_metadata` (`public.is_trusted_admin()`), `REVOKE ALL FROM PUBLIC, anon` (`GRANT EXECUTE TO authenticated`), dan `HAVING COUNT(DISTINCT user_id) >= 5`. Untuk mencegah serangan re-identifikasi di luar ambang `n >= 5` (`C-02`), fungsi agregat wajib menerapkan: (1) *complementary suppression* agar sel `< 5` tidak dapat direkonstruksi lewat pengurangan total dikurangi bucket terlihat; (2) larangan *multi-dimensional cross-tab* sembarang (hanya query agregat *single-dimension* terdefinisi); (3) *coarse fixed time windows* (`ALL_TIME`, `LAST_7_DAYS`, `LAST_30_DAYS` berjangkar `Asia/Jakarta`, bukan filter rentang tanggal geser bebas); serta (4) representasi Hybrid `P5-D05` (fixed named KPI cards menampilkan `suppressed: true`, `value: null`, `cohort_size: null`; dynamic top-N menghilangkan bucket `< 5` dengan flag kasar `has_suppressed_buckets`). Dua governance gate terpisah — **Analytics Rate Limiting Gate** dan **Analytics Access Auditing Gate** untuk `/api/v1/admin/dashboard/*` — tetap **`DEFERRED`** (terpisah dari `P5-D09`, `C-06`) dan wajib diputuskan Project Owner sebelum implementasi/penerimaan Stage 1B/2B; tidak ada lapisan/layanan arsitektur baru yang ditambahkan.

## 7. Auth role policy

- Role default user ditentukan server.
- Admin role disimpan pada Supabase `app_metadata.role = 'admin'`.
- Perubahan role hanya melalui Supabase Auth Admin API dari trusted operator/bootstrap, bukan dari halaman registrasi atau `user_metadata`.
- FastAPI memeriksa role claim untuk endpoint admin.
- RLS policies memeriksa claim admin pada tabel konfigurasi/konten yang memang boleh dikelola admin.
- Setelah role berubah, pastikan token diperbarui/di-refresh sebelum menguji akses baru.

## 8. Schema and migration workflow

Repository:

```text
supabase/
├── config.toml
├── migrations/
│   ├── <timestamp>_create_profiles_and_core_tables.sql
│   ├── <timestamp>_enable_rls_policies.sql
│   └── <timestamp>_create_admin_aggregate_functions.sql
└── seed.sql
```

Local workflow:

```bash
supabase start
supabase migration new create_core_schema
supabase db reset
supabase status
```

Remote workflow:

```bash
supabase login
supabase link
supabase migration list --remote
supabase db push --remote
```

Rules:
- Jangan memakai Alembic sebagai migration kedua.
- Jangan mengubah schema production langsung dari Dashboard/SQL Editor.
- Semua migration diuji lokal, direview, dan di-commit sebelum remote push.
- Hanya satu operator yang menjalankan remote push pada satu waktu.
- Data seed hanya data sintetis.
- Migration historis yang telah dicatat sebagai terdeploy (`202611190001`–`0006`) tidak boleh diedit; pensiun objek kuis PH-05 mengikuti keputusan `P5-D01` Option B secara *forward-only* (`M-06` non-destruktif revoke/freeze mempertahankan tabel dan trigger `quiz_questions_admin_audit`; `M-07` penghapusan destruktif hanya diizinkan setelah inspeksi remote read-only `C-01` mencapai `VERIFIED_PASS` dan otorisasi terpisah diberikan, sambil melindungi `admin_audit_logs` serta infrastruktur audit bersama non-kuis).
- Selalu bedakan secara eksplisit status migrasi lokal, `Remote Deployment Status` (`NOT_DEPLOYED` / `REPORTED_DEPLOYED` / `DEPLOYED_WITH_EVIDENCE`), dan `Remote Verification Status` (`UNVERIFIED` / `NOT INSPECTED` / `VERIFIED_PASS` / `VERIFIED_FAIL`).

## 9. Database ownership conventions

- `auth.users` dikelola Supabase Auth; jangan menduplikasi password/email credential.
- `public.profiles.id` adalah PK sekaligus FK ke `auth.users.id`.
- Setiap tabel transaksi/anggaran/insight/forecast menggunakan `user_id UUID REFERENCES auth.users(id)`.
- Uang disimpan BIGINT dalam Rupiah, bukan floating point.
- Tanggal transaksi DATE; timestamp TIMESTAMPTZ.
- User ID tidak boleh diterima dari body request sebagai pemilik record.

## 10. Environment variables

Client web:

```dotenv
NEXT_PUBLIC_SUPABASE_URL=
NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY=
NEXT_PUBLIC_API_BASE_URL=
```

Backend:

```dotenv
SUPABASE_URL=
SUPABASE_PUBLISHABLE_KEY=
SUPABASE_JWKS_URL=
SUPABASE_JWT_ISSUER=
SUPABASE_JWT_AUDIENCE=authenticated
CORS_ORIGINS=
ENVIRONMENT=development
```

Tidak ada secret key yang dibutuhkan untuk request user biasa. Jika secret key diperlukan untuk admin bootstrap yang terpisah, gunakan secret manager dan jangan pernah expose ke client, Git, log, atau AI agent.

## 11. Backend directory recommendation

```text
backend/
├── app/
│   ├── main.py
│   ├── core/
│   │   ├── config.py
│   │   ├── supabase_jwt.py
│   │   └── dependencies.py
│   ├── api/v1/
│   ├── schemas/
│   ├── services/
│   │   ├── financial_service.py
│   │   ├── behavior_engine.py
│   │   ├── forecast_engine.py
│   │   └── education_service.py
│   ├── repositories/
│   ├── clients/
│   │   └── supabase_data_api.py
│   └── tests/
├── requirements.txt
├── Dockerfile
└── .env.example
```

## 12. Supabase environment rules

- Dev, staging/demo, dan production harus menggunakan project/environment yang dibedakan jika tersedia.
- Jangan menggunakan data nyata pada local/demo.
- Pastikan URL dan key yang dipakai mobile, web, dan backend berasal dari project yang sama pada tiap environment.
- Restrict Auth redirect URLs dan site URL ke domain/app scheme resmi yang digunakan.
- Aktifkan email confirmation sesuai kebutuhan uji dan rencana pilot.
- Set rate limits dan CAPTCHA sesuai kapasitas serta risiko project sebelum pilot publik.

## 13. Security acceptance tests

1. User A tidak dapat membaca, memperbarui, atau menghapus data User B melalui FastAPI.
2. User A tidak dapat mengakses data User B melalui Data API secara langsung dengan publishable key.
3. Token kedaluwarsa/tidak valid menghasilkan 401.
4. Role user biasa tidak dapat memanggil admin endpoint atau mengubah behavior rules.
5. Mengubah `user_metadata.role` tidak memberikan hak admin.
6. Admin tidak dapat membaca detail transaksi dan saldo individual.
7. `SUPABASE_SECRET_KEY` tidak ditemukan pada web/mobile bundle atau Git history.
8. Migration dapat direproduksi dengan `supabase db reset`.

## 14. Referensi implementasi resmi

- Supabase Database migrations: https://supabase.com/docs/guides/deployment/database-migrations
- Supabase Row Level Security: https://supabase.com/docs/guides/database/postgres/row-level-security
- Supabase JWT signing keys: https://supabase.com/docs/guides/auth/signing-keys
- Supabase JWT overview: https://supabase.com/docs/guides/auth/jwts
- Supabase Next.js SSR: https://supabase.com/docs/guides/auth/server-side/creating-a-client
- Supabase Flutter sign-up: https://supabase.com/docs/reference/dart/auth-signup

---

**Perubahan v1.2:** Supabase Database + Supabase Auth ditetapkan sebagai baseline. FastAPI tetap menjadi domain API dan intelligence layer. Alembic dan JWT auth buatan sendiri dihapus dari critical path.

**Addendum sinkronisasi Wave 0 (`2026-12-01` — Plan 014 Rev 1):** menambahkan spesifikasi kontrol privasi agregat `C-02`/`P5-D05`, penegasan dua governance gate analitik (`Rate Limiting` & `Access Auditing`) tetap `DEFERRED`, serta batas migrasi *forward-only* `P5-D01` Option B / `C-01` pada §6 dan §8. Arsitektur modular monolith, caller-JWT PostgREST, RLS, dan alur migrasi Supabase CLI tetap tidak berubah; sinkronisasi dokumen ini bukan otorisasi implementasi PH-05.
