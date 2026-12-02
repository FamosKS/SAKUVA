**TDD | TECHNICAL DESIGN** 



## **TDD** 

# **Technical Design Document** 

Arsitektur perangkat lunak, data, API, algoritma intelligence, keamanan, testing, dan 

rencana implementasi. 

|**Versi dokumen**|TDD v1.3|
|---|---|
|**Tanggal**|1 Desember 2026|
|**Status**|Technical baseline v1.3 — Supabase Auth, PostgreSQL & Sinkronisasi PH-05 Wave 0 (Plan 014 Rev 1)|
|**Durasi proyek**|6 minggu|
|**Platform**|Android, web responsif, dashboard admin|
|**Target pengguna**|Remaja dan mahasiswa awal usia 17–20 tahun|
|**Nama aplikasi**|SAKUVA|
|**Tagline**|Uangmu, Lebih Terarah.|



_Brand: SAKUVA  |  Tagline: “Uangmu, Lebih Terarah.”_ 

## **Panduan isi dokumen** 

1. System overview dan technology stack 

2. Arsitektur backend dan alur data 

3. Struktur project dan konvensi implementasi 

4. Database design dan ERD 

5. API specification 

6. Financial Behavior Intelligence Engine 

7. Predictive Cashflow & Budget Forecasting 

8. Low-friction tracking dan data completeness 

9. Frontend design 

10. Security dan privacy 

11. Testing strategy 

SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 1 

**TDD | TECHNICAL DESIGN** 

##### 12. Deployment dan task breakdown enam minggu 

## **1. System overview** 

TDD ini menerjemahkan BRD dan PRD SAKUVA menjadi rancangan implementasi teknis untuk MVP enam minggu. Sistem menggunakan Flutter Android, Next.js/TypeScript, Python FastAPI, Supabase Auth, dan Supabase PostgreSQL. Supabase mengelola identitas/sesi dan database terkelola; FastAPI tetap menjadi application layer untuk validasi, business logic, Financial Behavior Intelligence Engine, serta Predictive Cashflow & Budget Forecasting. Akses data aplikasi melewati FastAPI ke Supabase Data API/PostgREST dengan access token pengguna agar RLS diberlakukan. 

### **1.1 Architectural decisions** 

|Area<br>Mobile|Keputusan<br>Flutter / Dart + supabase_flutter|Alasan<br>Aplikasi Android utama; Supabase SDK<br>menangani sign-up, sign-in, session, dan<br>refresh token.|
|---|---|---|
|Web|Next.js / TypeScript + @supabase/ssr|Portal pengguna dan admin;<br>browser/server clients memakai<br>cookie/session pattern yang sesuai.|
|Backend|Python FastAPI (Modular Monolith)|REST API, validasi, business logic,<br>verifikasi JWT, dan kedua intelligence<br>engine.|
|Database|Supabase PostgreSQL|PostgreSQL terkelola sebagai source of<br>truth, dengan RLS, constraint, index, dan<br>JSONB.|
|Authentication|Supabase Auth|Identity provider dan session/token<br>lifecycle; tidak membuat password table<br>atau JWT issuer sendiri.|
|Data access|FastAPI → Supabase Data API / PostgREST|Request menggunakan publishable key +<br>JWT pengguna; RLS mengevaluasi<br>auth.uid() dan role claims.|
|Schema migration|Supabase CLI migrations|Satu sumber perubahan schema di<br>supabase/migrations; tidak menggunakan<br>Alembic bersamaan.|
|Architecture / API|Modular Monolith + REST/OpenAPI|Sederhana untuk enam minggu, dengan<br>kontrak API terdokumentasi.|
|Deployment|Supabase managed services + deploy<br>FastAPI/Next.js|Supabase mengelola Auth/DB; Docker<br>dapat digunakan untuk lingkungan<br>backend dan web.|



Prinsip data / Supabase PostgreSQL adalah source of truth. Android dan web tidak menyimpan database transaksi sendiri. Autentikasi berlangsung melalui Supabase Auth. Seluruh operasi data domain melewati FastAPI, yang meneruskan JWT pengguna ke Supabase Data API agar RLS tetap aktif. 

### **1.2 Pembagian tanggung jawab Supabase dan FastAPI** 

Supabase Auth mengelola registrasi, login, verifikasi email bila diaktifkan, sesi, access token, refresh token, dan logout. Flutter memakai supabase_flutter; Next.js memakai @supabase/ssr dengan browser/server client. FastAPI tidak membuat endpoint register/login/refresh/logout, tidak menyimpan password hash, dan tidak menerbitkan JWT sendiri. 

SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 2 

**TDD | TECHNICAL DESIGN** 

Supabase PostgreSQL menyimpan seluruh data domain. Supabase CLI menjadi satu-satunya jalur migration schema. FastAPI menangani validasi bisnis, financial calculations, behavior rules, forecasting, dan pembentukan response. Supabase Storage/Realtime/Edge Functions tidak menjadi dependensi MVP kecuali ada keputusan baru. 

Aplikasi Flutter dan Next.js menggunakan Supabase SDK hanya untuk Auth pada alur utama. Operasi domain (transaksi, anggaran, insights, forecast, konten, dan analytics) dikirim ke FastAPI. FastAPI meneruskan access token pengguna ke Supabase Data API/PostgREST bersama Supabase publishable key, sehingga query memakai identitas dan RLS pengguna yang sama. 

### **1.3 Verifikasi token dan role** 

FastAPI memverifikasi signature JWT Supabase menggunakan public JWKS endpoint untuk signing key asimetris, memvalidasi issuer, audience, expiry, subject (sub), dan claim role. Cache JWKS harus mendukung key rotation. Untuk project dengan legacy symmetric signing, gunakan jalur verifikasi server-side yang aman terhadap Supabase Auth atau migrasikan signing key; jangan menerima token hanya dengan decode tanpa verifikasi signature. 

Pilih asymmetric signing key untuk project baru bila tersedia. `user_id` selalu diambil dari claim `sub` hasil verifikasi; jangan pernah menerima user_id dari request body sebagai sumber otorisasi. Role admin ditempatkan pada `app_metadata.role` dan hanya dapat ditetapkan melalui proses tepercaya. Jangan gunakan `user_metadata` untuk otorisasi karena dapat diubah pengguna. 

Pada Next.js server-side, lindungi halaman/data memakai getClaims() atau getUser() sesuai kebutuhan. getSession() dapat digunakan untuk mengambil raw access token yang akan diteruskan ke FastAPI, tetapi objek user dari getSession() tidak boleh menjadi dasar otorisasi server karena session yang tersimpan belum tentu diverifikasi ulang. 

### **1.4 Data access dan Row Level Security** 

FastAPI menggunakan HTTPX dengan header apikey berisi SUPABASE_PUBLISHABLE_KEY dan Authorization berisi Bearer access token caller. Gunakan request-scoped headers/client agar token user A tidak mungkin terbawa ke request user B. Jangan memakai SUPABASE_SECRET_KEY/service role untuk operasi transaksi pengguna normal karena key administratif dapat melewati RLS. 

Aktifkan RLS pada seluruh tabel di schema public yang dapat diakses melalui Data API. Tabel milik pengguna memiliki user_id yang mereferensikan auth.users(id), dengan policy USING dan WITH CHECK yang membandingkan user_id terhadap auth.uid(). profiles menggunakan id = auth.uid(). Default privilege untuk anon harus dibatasi; grant hanya operasi yang memang dibutuhkan kepada authenticated. 

Admin tidak mendapat SELECT langsung pada tabel transaksi, saldo, atau detail pengeluaran. Untuk statistik admin, gunakan endpoint/RPC agregat dengan output yang telah dibatasi, role check di database, dan minimal cohort threshold (disarankan n >= 5). Policy admin pada tabel konten dan behavior_rules hanya mengizinkan role pada app_metadata. Jangan membuat policy yang membuka semua baris keuangan kepada admin. 

### **1.5 Schema migrations dan sumber kebenaran** 

Gunakan struktur repository `supabase/config.toml`, `supabase/migrations/*.sql`, dan `supabase/seed.sql`. Local development menggunakan `supabase start`; reset dan tes migration menggunakan `supabase db reset`. Remote schema hanya diubah melalui migration file yang sudah direview dan di-commit, kemudian `supabase db push --remote`. Jangan mengubah schema production langsung melalui Dashboard/SQL Editor dan jangan memakai Alembic bersamaan. 

SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 3 

**TDD | TECHNICAL DESIGN** 

## **2. Arsitektur sistem** 



<!-- Start of picture text -->
ARSITEKTUR SAKUVA v1.2 — SUPABASE AUTH + DATABASE<br>supabase Auth SOK NSroiSeted admin routes N@stpabacevssr<br>Income «"Expense = Buaget = Period Connigurabie Rule engine moving Average Trend Leaming= Quiz = Aggregate only<br>(CRESS)<br>Surasase POSTGRESoL<br>Finsights + Forecasts + Learning.<br>[- Wie Soe wore i]<br><!-- End of picture text -->

_Gambar 1. Arsitektur tingkat tinggi SAKUVA._ 

### **2.1 Lapisan sistem** 

|Layer<br>Client|Komponen<br>Flutter Android + supabase_flutter|Tanggung jawab<br>Autentikasi Supabase, pencatatan,<br>dashboard harian, insight, forecast,<br>materi edukasi.|
|---|---|---|
|Client|Next.js user portal + @supabase/ssr|Auth browser/server, akses keuangan dan<br>edukasi melalui FastAPI.|
|Client|Next.js admin dashboard|Pengelolaan panduan kontekstual, pemetaan konteks, konfigurasi rule tervalidasi, audit log immutable, statistik agregat terlindungi privasi (tanpa kuis).|
|Identity|Supabase Auth|Credential management, session,<br>access/refresh token, user identity.|
|API|FastAPI routers + JWT verifier|Validasi request, verifikasi token<br>Supabase, authorization dan response<br>DTO.|
|Domain services|Financial / Behavior / Forecast / Education|Business rules dan perhitungan domain.|
|Data gateway|FastAPI HTTPX client → Supabase Data<br>API/PostgREST|Meneruskan JWT caller per request agar<br>operasi dievaluasi oleh RLS; publishable<br>key sebagai API key.|
|Database|Supabase PostgreSQL + RLS|Penyimpanan relasional terkelola,<br>constraints, policies, SQL functions,<br>migrations.|



SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 4 

**TDD | TECHNICAL DESIGN** 

### **2.2 Modul backend** 

|**Modul**|**Tanggung jawab**|**Dependensi utama**|
|---|---|---|
|auth|Memvalidasi access token Supabase,<br>menurunkan user_id dari sub, dan<br>memeriksa app_metadata.role untuk<br>admin. Sign-up/login/refresh/logout<br>dilakukan SDK Supabase.|Supabase Auth, JWKS, profiles,<br>consent_records|
|financial|Periods, income, expenses, categories,<br>budgets, daily tracking.|Users, financial tables|
|transaction_memory|Template transaksi, recent/frequent<br>suggestion.|Expense transactions|
|behavior|Load rule, calculate metrics, evaluate<br>conditions, persist insights.|Financial data, behavior rules|
|forecast|Build daily series, quality gate, SMA, trend,<br>projections.|Financial data, daily tracking|
|education|Contextual financial guidance: modules, lessons/guides, contextual mapping (`rule_key` & forecast `data_quality` via `GET /api/v1/learning/contextual`), allowlisted `action_target`, progres `read`/`completed` (tanpa kuis).|Learning tables (`P5-D03` Option A), `guidance_context_mappings` (`P5-D04` Option A), rule keys, forecast runs|
|admin_analytics|Privacy-hardened aggregate counts (`n >= 5` + `C-02` anti-differencing + `P5-D05` Hybrid), guidance engagement stats (tanpa metrik kuis), rule history, immutable audit logs.|Aggregate `SECURITY DEFINER` RPCs, audit logs|



### **2.3 Alur integrasi** 



<!-- Start of picture text -->
ALUR DATA MENUJU INSIGHT DAN FORECAST<br>Behavior Engine<br>Input pengguna Data completeness __—r{ Rules +ttrestolgs | User insight<br>Income / Expense /Budget || Confirmed / Summary/Unknown Status + explanation + action<br>care =<br>Forecast Engine<br>MAT + trend + projection<br><!-- End of picture text -->

_Gambar 2. Alur input, penilaian kualitas data, analisis perilaku, dan forecast._ 

Untuk MVP, perhitungan dijalankan secara synchronous ketika dashboard/endpoint analisis diminta atau ketika user memicu refresh. Hindari menambah message broker atau microservices sebelum ada kebutuhan volume yang nyata. Hasil analisis disimpan sebagai snapshot dengan algorithm_version dan rule_version agar dapat ditelusuri. 

## **3. Struktur project dan aturan implementasi** 

### **3.1 Backend directory** 

<mark>backend/</mark> app/ main.py core/                 # settings, supabase_jwt, dependencies, http client api/v1/               # routers: me, profile, periods, income, expenses, budgets, # tracking, dashboard, behavior, forecast, education, admin schemas/              # Pydantic request/response schemas services/             # financial, behavior, forecast, education logic repositories/         # PostgREST data access, request-scoped user JWT clients/              # Supabase Data API HTTPX client tests/                # unit, integration, JWT/RLS/permission tests 

SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 5 

**TDD | TECHNICAL DESIGN** 

<mark>requirements.txt      # fastapi, httpx, PyJWT[crypto], pydantic, etc.</mark> Dockerfile .env.example README.md 

# Supabase schema/migrations live at repository root: supabase/ 

### **3.2 Separation of concerns** 

- Router menerima request, memeriksa autentikasi, memvalidasi schema, memanggil service, lalu mengembalikan response. 

- Service berisi aturan bisnis dan pemanggilan engine; jangan menanam algoritma di dalam router. 

- Repository memanggil Supabase Data API/PostgREST melalui client HTTPX yang scope-nya per request dan meneruskan JWT caller; jangan gunakan satu global client dengan Authorization mutable antar pengguna. 

- Pydantic schema memisahkan request/response dari domain data. Supabase Auth adalah pemilik identity; tabel public.profiles hanya menyimpan profil aplikasi. 

- Seluruh query finansial menerima user_id dari authenticated principal; jangan mempercayai user_id yang dikirim client untuk menentukan kepemilikan. 

- Semua perubahan schema dilakukan melalui file SQL Supabase CLI di supabase/migrations; jangan menggunakan Alembic sebagai migration kedua. 

### **3.3 Frontend organization** 

|**Aplikasi**|**Pembagian modul yang disarankan**|
|---|---|
|Flutter|features/auth, dashboard, transactions, budgets, insights, forecast,<br>learning, profile; shared/api, models, repositories, state.|
|Next.js|app/(user), app/admin, components, features, lib/api-client,<br>schemas, auth/route guards.|



Gunakan satu pendekatan state management Flutter (misalnya Riverpod atau Bloc) dan satu pendekatan server-state pada web (misalnya TanStack Query atau mekanisme fetch yang konsisten). Pemilihan final dilakukan tim pada minggu pertama; hindari mencampur banyak library dengan fungsi sama. 

## **4. Database design** 

### **4.1 Konvensi penyimpanan** 

- Primary key menggunakan UUID. 

- Nominal Rupiah disimpan sebagai BIGINT dalam satuan rupiah penuh; jangan menggunakan floating point untuk uang. 

- Tanggal transaksi menggunakan DATE; timestamp sistem menggunakan TIMESTAMPTZ. 

- Waktu bisnis ditampilkan dengan zona Asia/Jakarta. 

- Snapshot perhitungan dapat disimpan sebagai JSONB, tetapi data transaksi sumber tetap dinormalisasi. 

- Tabel finansial memiliki user_id dan seluruh query dibatasi berdasarkan user_id terautentikasi. 

SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 6 

**TDD | TECHNICAL DESIGN** 



<!-- Start of picture text -->
ERD KONSEPTUAL SAKUVA v1.2 — AUTH IDENTITY DIKELOLA SUPABASE<br>J J Une Be NS<br>a, Gauy_wacking_ame | oeclingdate /status \4 ~<br>tf fp ; ia.ouie (\ eee | Ceounasetse<br>W/o wramsncton_semplates | Haiftngary. \\ a<br>WY/ aamin_auai_togs | SEMMAG EK. wae y NN<br>Z J Z =<br>‘aut users (managed) Sinallprover faenuy | snancial_periods | YES oy ate = budgers Elgar ee<br>XN . BoP Rian \ Tee<br>ance va ne<br>\ os sau ee an uve PK<br>\ proties | SGheaton tovel { expense_wansactons | Sargon. are<br>AW SSe2procs' ( z Setar ante<br>\<br><!-- End of picture text -->

_Gambar 3. ERD konseptual entitas utama. Diagram disederhanakan untuk keterbacaan; constraint lengkap dijelaskan pada subbab berikutnya._ 

### **4.2 Daftar entitas dan kolom utama** 

|**Tabel**|**Kolom penting**|**Keterangan**|
|---|---|---|
|auth.users (managed)|id UUID PK, email, credential/provider<br>identity, app_metadata|Dikelola Supabase Auth; jangan membuat<br>atau mengubah tabel auth.users secara<br>manual.|
|profiles|id UUID PK/FK → auth.users(id),<br>display_name, education_level,<br>age_group, created_at|Profil aplikasi; identity, email, password,<br>dan provider metadata dikelola Supabase<br>Auth pada schema auth.|
|consent_records|id, user_id FK → auth.users(id),<br>consent_type, status, policy_version,<br>recorded_at|Catatan persetujuan dan versinya.|
|financial_periods|id, user_id → auth.users(id), name,<br>start_date, end_date, opening_balance,<br>status|Periode uang saku/keuangan.|
|categories|id, user_id → auth.users(id) nullable, name,<br>transaction_type, is_active|Kategori sistem atau kategori milik user.|
|income_transactions|id, user_id → auth.users(id), period_id,<br>category_id, amount BIGINT,<br>transaction_date, note|Pemasukan aktual.|
|expense_transactions|id, user_id → auth.users(id), period_id,<br>category_id, amount BIGINT,<br>transaction_date, note, entry_mode|Pengeluaran detail atau hasil quick input.|



SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 7 

**TDD | TECHNICAL DESIGN** 

|**Tabel**|**Kolom penting**|**Keterangan**|
|---|---|---|
|daily_expense_summaries|id, user_id → auth.users(id), period_id,<br>tracking_date, total_amount, note|Satu total pengeluaran agregat per hari ketika<br>detail tidak tersedia.|
|daily_tracking_status|id, user_id → auth.users(id), tracking_date,<br>status, confirmed_at|Status kelengkapan pencatatan.|
|transaction_templates|id, user_id → auth.users(id), name,<br>category_id, suggested_amount,<br>last_used_at, use_count|Shortcut transaksi; bukan transaksi aktual.|
|budgets|id, user_id → auth.users(id), period_id,<br>category_id nullable, budget_amount|Anggaran total atau kategori.|
|behavior_rules|id, rule_key unique, parameters JSONB, version (`TEXT not null`, direkonsiliasi atomik dengan increment integer), is_active|Konfigurasi rule engine dengan optimistic concurrency `expected_version` (`HTTP 409`, `C-03`; `P5-D06` batas numerik min/max `NOT FINAL`).|
|behavior_insights|id, user_id → auth.users(id), rule_id,<br>period_id, severity, status,<br>metric_snapshot JSONB, fingerprint,<br>generated_at|Hasil analisis yang dapat ditelusuri.|
|forecast_runs|id, user_id → auth.users(id), period_id,<br>as_of_date, result JSONB, data_quality,<br>algorithm_version, calculated_at|Snapshot hasil forecast.|
|learning_modules|id, title, description, is_published, created_at|Modul panduan kontekstual (nama tabel dipertahankan per `P5-D03` Option A).|
|lessons|id, module_id, title, content, sequence_number, action_target (`CHECK` allowlist: `BUDGETS`, `TRACKING`, `TRANSACTIONS`, `FORECAST`, `INSIGHTS`, `NONE`)|Konten panduan singkat (“Belajar dari Pola”) + tautan aksi internal (`P5-D04` Option A).|
|guidance_context_mappings|id, lesson_id FK → lessons(id), context_type (`BEHAVIOR_RULE` / `FORECAST_QUALITY`), context_key|Pemetaan many-to-many insight & kualitas forecast ke panduan terpublikasi (`P5-D04` Option A; admin RLS + `write_admin_audit_from_trigger()`).|
|quiz_questions *(DEPRECATED — `P5-D01` Option B)*|id, lesson_id, question, options JSONB, correct_option, explanation|**Staged retirement (`P5-D01` Option B / `C-01` Hard Gate):** `Remote Deployment Status = REPORTED_DEPLOYED` (`F1-03` `202611190001`–`0006`), `Remote Verification Status = UNVERIFIED` (`NOT INSPECTED`). Jangan edit migrasi historis. `M-06` non-destruktif mencabut hak akses/freeze sambil mempertahankan tabel dan trigger `quiz_questions_admin_audit`; `M-07` menghapus destruktif (`quiz_questions_admin_audit` pertama → `quiz_questions_public` → `submit_quiz_lesson(uuid, jsonb)` → `quiz_attempts` → `quiz_questions`, mempertahankan `admin_audit_logs` & fungsi/trigger audit bersama non-kuis) **hanya setelah** verifikasi remote read-only `C-01` menghasilkan `VERIFIED_PASS` dan otorisasi terpisah diberikan.|
|quiz_attempts *(DEPRECATED — `P5-D01` Option B)*|id, user_id → auth.users(id), lesson_id, score, completed_at|**Staged retirement (`P5-D01` Option B / `C-01` Hard Gate):** dibekukan pada `M-06`; dihapus pada `M-07` hanya setelah `C-01` `VERIFIED_PASS` dan otorisasi terpisah.|
|learning_progress|id, user_id → auth.users(id), lesson_id, completion_status (`CHECK IN ('read','completed')`), completed_at|Progres belajar mandiri ketat `read` / `completed` (`C-05`; klaim `"applied"` dilarang dan dipisahkan dari hasil perilaku finansial).|
|admin_audit_logs|id, admin_id, action, resource_type, resource_id, created_at|Riwayat perubahan tulis admin bersifat immutable (`prevent_admin_audit_mutation`; trigger bersama `write_admin_audit_from_trigger()` mencakup `learning_modules`, `lessons`, `behavior_rules`, dan nantinya `guidance_context_mappings`).|



### **4.3 Daily tracking state model** 

|**Status**|**Arti**|**Dampak pada seri harian**|
|---|---|---|
|COMPLETE|Pengguna menyatakan detail transaksi hari<br>tersebut sudah dicatat.|Gunakan jumlah expense detail hari itu; bisa<br>bernilai nol jika dikonfirmasi tidak ada<br>pengeluaran.|
|NO_SPENDING|Pengguna mengonfirmasi tidak ada<br>pengeluaran pada tanggal itu.|Nilai harian = 0.|
|DAILY_SUMMARY|Pengguna hanya mengetahui total<br>pengeluaran harian.|Gunakan total daily_expense_summaries;<br>tandai asal data agregat.|
|INCOMPLETE|Pengguna mengetahui pencatatan belum<br>lengkap.|Jangan masukkan hari sebagai observasi<br>penuh dalam SMA.|
|UNKNOWN|Belum ada konfirmasi pengguna.|Jangan menganggap nilainya nol.|



**Pencegahan double counting** 

SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 8 

**TDD | TECHNICAL DESIGN** 

Pada satu tanggal, mode DETAIL (COMPLETE/NO_SPENDING) dan mode SUMMARY tidak boleh aktif bersamaan. Jika pengguna mengubah summary menjadi detail, sistem harus menghapus/menandai summary sebagai digantikan dalam satu transaksi database sebelum mengaktifkan detail. Jangan menjumlahkan daily summary dengan transaksi rinci pada tanggal yang sama. 

### **4.4 Constraint dan index penting** 

- Email uniqueness dikelola Supabase Auth; UNIQUE(profiles.id) memastikan satu profil aplikasi per auth.users.id. 

- UNIQUE(daily_tracking_status.user_id, daily_tracking_status.tracking_date). 

- UNIQUE(transaction_templates.user_id, transaction_templates.normalized_name) jika template berbasis nama digunakan. 

- UNIQUE(budgets.period_id, budgets.category_id) untuk anggaran kategori; anggaran total menggunakan penanda kategori null dengan unique partial index atau kolom budget_scope. 

- CHECK(amount > 0) untuk transaksi dan anggaran. 

- Index pada (user_id, transaction_date), (user_id, period_id), (user_id, tracking_date), dan (period_id, category_id). 

- Pastikan foreign key period_id dan category_id konsisten dengan user pemilik. Terapkan composite constraints atau validasi service yang didukung constraint database. 

- Kategori bawaan menggunakan user_id null; kategori khusus harus dimiliki user yang sedang aktif. 

### **4.5 Supabase Auth dan pemetaan identitas** 

Tabel `auth.users` dimiliki dan dikelola Supabase Auth. Jangan membuat tabel public.users yang menggandakan email/password atau mengubah schema auth secara manual. Buat `public.profiles` dengan `id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE`. Tabel consent dan seluruh tabel user-owned menyimpan `user_id UUID REFERENCES auth.users(id)`. Role administrator dikelola pada `app_metadata` melalui jalur admin tepercaya, bukan disimpan sebagai field yang dapat diedit pengguna. 

### **4.6 Baseline RLS policy** 

ALTER TABLE public.expense_transactions ENABLE ROW LEVEL SECURITY; CREATE POLICY "expense_owner_all" ON public.expense_transactions FOR ALL TO authenticated 

USING ((SELECT auth.uid()) = user_id) 

WITH CHECK ((SELECT auth.uid()) = user_id); 

Pola di atas harus diterapkan dan disesuaikan pada setiap tabel user-owned: income_transactions, financial_periods, budgets, daily_tracking_status, daily_expense_summaries, transaction_templates, behavior_insights, forecast_runs, learning_progress, dan consent_records (`quiz_attempts` berstatus staged deprecation sesuai `P5-D01` Option B). `profiles` menggunakan policy pada kolom id. Tambahkan index pada user_id untuk mendukung filter RLS dan query.

Kategori sistem boleh dibaca pengguna terautentikasi, tetapi kategori khusus hanya dapat dibaca/diubah pemiliknya. Learning modules, lessons, dan `guidance_context_mappings` yang published dapat dibaca authenticated; operasi tulis hanya admin (`app_metadata.role = 'admin'`) dengan audit trigger `write_admin_audit_from_trigger()`. Behavior rules aktif boleh dibaca service melalui request pengguna; mutasi rule hanya admin melalui fungsi atomik concurrency-safe (`expected_version`) dan setiap perubahan ditulis ke `admin_audit_logs`.

Jangan menambahkan policy SELECT admin pada tabel transaksi atau finansial personal untuk kebutuhan dashboard. Sediakan fungsi agregat khusus dengan `SECURITY DEFINER`, `SET search_path = pg_catalog, public`, role check `public.is_trusted_admin()`, `REVOKE ALL FROM PUBLIC, anon` (`GRANT EXECUTE TO authenticated`), `HAVING COUNT(DISTINCT user_id) >= 5`, serta kontrol anti-differencing `C-02`: (1) *complementary suppression* terhadap rekonstruksi sel `< 5` melalui pengurangan total dikurangi bucket terlihat; (2) query *single-dimension* terdefinisi saja (dilarang cross-tab multi-dimensi sembarang); (3) *coarse fixed time windows* (`ALL_TIME`, `LAST_7_DAYS`, `LAST_30_DAYS` `Asia/Jakarta`); dan (4) representasi Hybrid `P5-D05` (fixed KPI card menggunakan `value: null, cohort_size: null, suppressed: true, suppression_reason: "COHORT_BELOW_THRESHOLD"`; dynamic top-N menghilangkan bucket `< 5` dengan `has_suppressed_buckets`). Fungsi tersebut harus diuji sebagai admin, user biasa, dan anon (`n = 0, 1..4, >= 5`, termasuk kasus complementary suppression). Dua governance gate terpisah (**Analytics Rate Limiting** & **Analytics Access Auditing**) tetap **`DEFERRED`** (terpisah dari `P5-D09`, `C-06`) menunggu keputusan Project Owner sebelum implementasi/penerimaan Stage 1B/2B.

### **4.7 Supabase client keys dan environment** 

Client: SUPABASE_URL dan SUPABASE_PUBLISHABLE_KEY boleh tersedia pada aplikasi client (misalnya NEXT_PUBLIC_* pada Next.js) karena key ini bukan rahasia; akses tetap dibatasi oleh Auth dan RLS. Server FastAPI juga memerlukan SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY, SUPABASE_JWKS_URL, SUPABASE_JWT_ISSUER, dan SUPABASE_JWT_AUDIENCE. SUPABASE_SECRET_KEY tidak diperlukan untuk request user biasa; jika suatu operasi administratif benar-benar memerlukan key tersebut, simpan hanya pada secret manager server/one-off script dan jangan kirim ke frontend, repository, log, atau agent. 

Jangan pernah memasukkan DB password, Supabase secret key, JWT secret lama, access token, atau refresh token ke source code, screenshot, dokumen, prompt agent, maupun Git. `.env.example` hanya berisi nama variabel dan placeholder kosong. 

SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 9 

**TDD | TECHNICAL DESIGN** 

## **5. API specification** 

### **5.1 Standar API** 

- Base path: /api/v1. 

- Transport: HTTPS; format body JSON; API didokumentasikan melalui OpenAPI. 

- Autentikasi: Authorization: Bearer <Supabase access_token>. FastAPI memverifikasi JWT; sign-in/session lifecycle bukan tanggung jawab endpoint FastAPI. 

- Response konsisten menggunakan success, message, data, dan error_code jika gagal. 

- Pagination untuk list; filter tanggal/periode; validasi nominal dan ownership pada backend. 

- Gunakan idempotency key untuk operasi yang berpotensi terkirim ulang jika diperlukan; pada MVP dapat dimulai untuk create transaksi dari retry client. 

|**Area**<br>Supabase Auth|**Method**<br>SDK|**Endpoint**<br>Flutter: supabase_flutter|**Fungsi**<br>Sign-up/sign-in/sign-out/<br>session refresh di Supabase<br>Auth.|
|---|---|---|---|
|Supabase Auth|SDK|Next.js: @supabase/ssr|Browser/server auth dan<br>cookie session; proteksi server<br>memakai getClaims/getUser.|
|Identity|Bearer|Semua /api/v1/*|FastAPI verifikasi Supabase<br>access token dan meneruskan<br>token pengguna ke PostgREST.|
|Profile|GET|/me|Mengembalikan<br>identitas/claims dan profil<br>pengguna yang sudah<br>terverifikasi.|
|Profile|GET/PUT|/profile|Melihat dan memperbarui profil<br>aplikasi; user_id berasal dari<br>JWT.|
|Consent|GET/POST|/consents|Lihat dan catat consent.|
|Periods|GET/POST|/periods|Daftar/buat periode.|
|Periods|GET/PUT/DELETE|/periods/{id}|Detail/perubahan periode.|
|Categories|GET/POST|/categories|Daftar/buat kategori.|
|Categories|PUT/DELETE|/categories/{id}|Ubah/nonaktifkan kategori.|
|Income|GET/POST|/incomes|Daftar/tambah pemasukan.|
|Income|GET/PUT/DELETE|/incomes/{id}|Detail/ubah/hapus pemasukan.|
|Expenses|GET/POST|/expenses|Daftar/tambah pengeluaran.|
|Expenses|GET/PUT/DELETE|/expenses/{id}|Detail/ubah/hapus pengeluaran.|
|Templates|GET|/transaction-templates|Daftar template milik user.|
|Templates|GET|/transaction-templates/suggestions|Saran template berdasarkan<br>frekuensi/terakhir digunakan.|
|Templates|POST|/transaction-templates|Buat template.|
|Templates|PATCH/DELETE|/transaction-templates/{id}|Ubah/nonaktifkan template.|
|Budgets|GET/POST|/budgets|Daftar/buat anggaran.|
|Budgets|PUT/DELETE|/budgets/{id}|Ubah/hapus anggaran.|
|Tracking|GET/PUT|/tracking/days/{date}|Lihat/perbarui status hari.|
|Tracking|POST|/tracking/days/{date}/summary|Buat rekap pengeluaran harian.|
|Dashboard|GET|/dashboard/summary|Ringkasan keuangan.|



SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 10 

**TDD | TECHNICAL DESIGN** 

|**Area**|**Method**|**Endpoint**|**Fungsi**|
|---|---|---|---|
|Dashboard|GET|/dashboard/categories|Pengeluaran per kategori.|
|Dashboard|GET|/dashboard/trends|Data tren grafik.|
|Behavior|POST|/intelligence/behavior/analyze|Jalankan analisis behavior.|
|Behavior|GET|/intelligence/behavior/insights|Daftar insight user.|
|Behavior|PATCH|/intelligence/behavior/insights/{id}|Tandai resolved/dismissed.|
|Forecast|POST|/forecast/run|Jalankan forecast.|
|Forecast|GET|/forecast/latest|Hasil terbaru.|
|Forecast|GET|/forecast/history|Riwayat forecast.|
|Forecast|GET|/forecast/trends|Perbandingan tren.|
|Learning|GET|/learning/modules|Daftar modul panduan terpublikasi.|
|Learning|GET|/learning/contextual|Endpoint kanonis tunggal panduan kontekstual berdasarkan insight aktif & kualitas forecast caller (`C-04`, `P5-D02`/`P5-D03`).|
|Learning|GET|/learning/lessons/{id}|Detail panduan (termasuk `action_target` & pemetaan konteks; tanpa `quiz_questions`).|
|Learning|POST|/learning/lessons/{id}/complete|Catat progres mandiri secara idempoten dengan status ketat `read` atau `completed` (`C-05`).|
|Learning|GET|/learning/progress|Progres belajar caller (`read`/`completed` saja; `C-05`).|
|Admin|GET|/admin/dashboard/overview|Statistik agregat overview (`n >= 5` + `C-02` anti-differencing + `P5-D05` Hybrid; dua gate analitik `DEFERRED`).|
|Admin|GET|/admin/dashboard/learning|Analitik agregat kapabilitas & keterlibatan panduan (`read`/`completed`, tanpa metrik kuis; `C-02`/`P5-D05`; dua gate analitik `DEFERRED`).|
|Admin|GET/POST|/admin/learning/modules|Daftar/buat modul panduan.|
|Admin|PUT/DELETE|/admin/learning/modules/{id}|Ubah/arsip modul panduan.|
|Admin|GET/POST|/admin/learning/lessons|Daftar/buat panduan (termasuk `action_target` & pemetaan konteks).|
|Admin|PUT/DELETE|/admin/learning/lessons/{id}|Ubah/arsip panduan (tanpa endpoint kuis).|
|Admin|GET|/admin/behavior-rules|Daftar seluruh `behavior_rules` untuk admin (`P5-D02`/`P5-D06`).|
|Admin|GET/PATCH|/admin/behavior-rules/{key}|Lihat/perbarui rule dengan `expected_version` (`409` conflict, `422` validation, `C-03`; batas operasional resmi `P5-D06` `APPROVED`).|
|Admin|GET|/admin/audit-logs|Riwayat tindakan tulis admin bersifat immutable.|



### **5.2 Quick Expense Input API** 

Endpoint: POST /api/v1/expenses. Template dapat digunakan untuk mengisi form awal, tetapi request transaksi baru tetap dikirim setelah pengguna mengonfirmasi nominal dan kategori. 

<mark>{</mark> "period_id": "<uuid>", "category_id": "<uuid-category-makanan>", "amount": 15000, "transaction_date": "2026-11-04", "description": "Ayam geprek", "entry_mode": "QUICK_ADD", "template_id": "<uuid-or-null>" } 

Response sukses menggunakan HTTP 201 dan mengembalikan transaction_id, amount, category, transaction_date, entry_mode, created_at, serta ringkasan periode bila diperlukan. user_id diambil dari token, bukan dari body request. 

### **5.3 Daily summary API** 

<mark>POST /api/v1/tracking/days/2026-11-04/summary</mark> { "period_id": "<uuid>", "total_amount": 42000, 

SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 11 

**TDD | TECHNICAL DESIGN** 

<mark>"note": "Rekap pengeluaran hari ini"</mark> 

} 

Endpoint harus menolak operasi yang akan membuat daily summary dan transaksi detail aktif pada tanggal yang sama tanpa proses konversi eksplisit. Response mencantumkan entry_mode=DAILY_SUMMARY dan status tracking=DAILY_SUMMARY. 

### **5.4 Example forecast response** 

<mark>{</mark> "as_of_date": "2026-11-04", "algorithm_version": "SMA7_TREND_V1", "data_quality": "HIGH", "confirmed_days_current_window": 7, "current_ma7": 50000, "previous_ma7": 40000, "trend_change_percent": 25.0, "actual_expenses_to_date": 450000, "remaining_days": 10, "projected_period_expenses": 950000, "budget_total": 800000, "projected_budget_variance": 150000, "current_available_balance": 400000, "projected_ending_balance": -100000, "cash_runway_days": 8, "assumptions": [ "No future income is included unless recorded.", "Projection assumes recent average spending continues." ] } 

## **6. Financial Behavior Intelligence Engine** 

Engine menggunakan configurable rule-based system. Setiap rule memiliki rule_key, parameter threshold, versi, status aktif, severity, dan penjelasan. Semua rule dievaluasi menggunakan data milik user dan periode yang diminta. 

|**Rule**|**Rumus / kondisi**|**Output**|
|---|---|---|
|BUDGET_EXCEEDED|actual_spending >= budget_amount; hanya<br>jika budget_amount > 0.|OVER_BUDGET / CRITICAL.|
|HIGH_SPENDING_PACE|spending_ratio - time_ratio >= threshold_gap;<br>gunakan minimum_elapsed_ratio.|HIGH_SPENDING_PACE / WARNING.|
|CATEGORY_SPENDING_SPIKE|MA current category > MA previous category<br>dengan threshold; kedua window harus<br>memiliki data cukup.|CATEGORY_SPENDING_SPIKE / WARNING.|



### **6.1 Formula** 

Budget utilization = actual category spending / category budget. Spending ratio dan time ratio sama-sama berupa rasio 0–1. Pace gap adalah selisih poin persentase dalam bentuk rasio: spending_ratio - time_ratio. Threshold awal 0,20 berarti selisih 20 poin persentase. 

<mark>spending_ratio = actual_spending / budget_amount</mark> time_ratio = elapsed_days / total_days pace_gap = spending_ratio - time_ratio 

if budget_amount > 0 and elapsed_days > 0: if actual_spending >= budget_amount: 

SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 12 

**TDD | TECHNICAL DESIGN** 

<mark>emit("BUDGET_EXCEEDED")</mark> elif (time_ratio >= min_elapsed_ratio and pace_gap >= threshold_gap): emit("HIGH_SPENDING_PACE") 

Category spending spike membandingkan rata-rata harian kategori pada jendela terkini dan sebelumnya. Bila previous average = 0, jangan menghitung persentase dengan pembagi nol; keluarkan NEW_BASELINE atau tidak ada kesimpulan trend. 

### **6.2 Konfigurasi contoh** 

<mark>{</mark> 

"HIGH_SPENDING_PACE": { 

"threshold_gap": 0.20, 

"minimum_elapsed_ratio": 0.20, "severity": "WARNING", "version": 1 }, "CATEGORY_SPENDING_SPIKE": { "increase_threshold": 0.30, 

- "min_previous_daily_average": 10000, "severity": "WARNING", 

"version": 1 }, "BUDGET_EXCEEDED": { "threshold": 1.0, "severity": "CRITICAL", "version": 1 } } 

- "BUDGET_EXCEEDED": {

**Tata kelola pembaruan aturan & concurrency control (`C-03` / `P5-D06` — `APPROVED` `2026-12-01`):**
- **Field & invariant struktural immutable (tidak dapat diubah melalui admin API maupun RPC; gagal tertutup `HTTP 422 VALIDATION_ERROR`):** `id`, `rule_key`, `version` (dinaikkan atomik oleh server saja), `severity` (`BUDGET_EXCEEDED = "CRITICAL"`, `HIGH_SPENDING_PACE = "WARNING"`, `CATEGORY_SPENDING_SPIKE = "WARNING"`), `CATEGORY_SPENDING_SPIKE.window_days = 7`, dan `CATEGORY_SPENDING_SPIKE.min_confirmed_days = 5`; kunci JSON tidak dikenal, boolean tersamar angka, `NaN`/`Infinity`, atau nilai Rupiah non-integer wajib ditolak dengan `HTTP 422`.
- **Kebijakan aktivasi (`is_active`):** `BUDGET_EXCEEDED.is_active` wajib selalu `true` (ditegakkan di PostgreSQL CHECK constraint, RPC `admin_update_behavior_rule`, dan FastAPI; percobaan `is_active = false` ditolak `HTTP 422`). `HIGH_SPENDING_PACE.is_active` dan `CATEGORY_SPENDING_SPIKE.is_active` boleh diaktifkan/dinonaktifkan oleh admin terpercaya.
- **Batas numerik operasional resmi `P5-D06` (`APPROVED`, ditegakkan baik di PostgreSQL RPC maupun FastAPI Pydantic):**
  - `BUDGET_EXCEEDED.threshold`: finite float dalam **`[1.00, 1.25]`** (default `1.00`).
  - `HIGH_SPENDING_PACE.threshold_gap`: finite float dalam **`[0.10, 0.45]`** (default `0.20`).
  - `HIGH_SPENDING_PACE.minimum_elapsed_ratio`: finite float dalam **`[0.15, 0.45]`** (default `0.20`).
  - **Invariant lintas-parameter `HIGH_SPENDING_PACE`:** **`threshold_gap + minimum_elapsed_ratio <= 0.90`** (menggunakan aritmetika eksak `numeric`/`Decimal`).
  - `CATEGORY_SPENDING_SPIKE.increase_threshold`: finite float dalam **`[0.15, 1.50]`** (default `0.30`).
  - `CATEGORY_SPENDING_SPIKE.min_previous_daily_average`: integer Rupiah ketat dalam **`[5000, 100000]`** (default `10000`).
  - `CATEGORY_SPENDING_SPIKE.min_current_spending_days`: integer ketat dalam **`[2, 5]`** (default `2`; menjaga lantai single-outlier `>= 2` dan keterjangkauan pada minimum `min_confirmed_days = 5`).
- **Concurrency-safe version governance:** `PATCH /api/v1/admin/behavior-rules/{key}` wajib menyertakan `expected_version` (`integer >= 1`) dan dieksekusi atomik di PostgreSQL melalui `public.admin_update_behavior_rule` (`SELECT ... FOR UPDATE` + conditional `UPDATE ... WHERE id = ... AND version = expected_version::text`, menaikkan `version` secara aman antara penyimpanan `TEXT` dan representasi `integer` tepat sekali per mutasi aktual); ketidakcocokan versi wajib mengembalikan `HTTP 409 Conflict` tanpa menimpa pembaruan lain, dan setiap pembaruan sukses tercatat otomatis di `admin_audit_logs`.

### **6.3 Insight lifecycle** 

- Insight mempunyai fingerprint dari user_id + period_id + rule_key + category_id (jika ada) untuk mencegah duplikasi. 

- Saat analisis ulang, insight aktif diperbarui dengan snapshot terbaru, bukan dibuat berulang untuk kondisi yang sama. 

- Jika kondisi tidak lagi terpenuhi, insight dapat menjadi RESOLVED. 

- Setiap insight menyimpan rule version, metrik, threshold, tanggal analisis, dan recommendation text. 

- Satu transaksi ekstrem tidak otomatis berarti perubahan kebiasaan; deteksi anomali harus bersifat informatif. 

## **7. Predictive Cashflow & Budget Forecasting** 

Forecast Engine menggunakan Simple Moving Average 7 hari dan perbandingan dua jendela 7 hari berurutan. Jendela menggunakan tujuh hari kalender yang sudah selesai sebelum as_of_date. Sistem tidak memasukkan tanggal UNKNOWN atau INCOMPLETE sebagai nol. 

### **7.1 Kualitas data** 

|**Confirmed days per 7-day window**|**Data quality**|**Perilaku sistem**|
|---|---|---|
|0–4|INSUFFICIENT|Jangan keluarkan angka prediksi sebagai<br>forecast yang layak; tampilkan alasan data<br>belum cukup.|
|5|LOW|Forecast dapat dihitung dengan label kualitas<br>rendah dan peringatan.|
|6|MEDIUM|Forecast dihitung dengan label kualitas<br>sedang.|
|7|HIGH|Forecast dihitung dengan label kualitas tinggi.|



SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 13 

**TDD | TECHNICAL DESIGN** 

Aturan jendela: proyeksi periode dapat dijalankan jika current window memenuhi minimum lima hari terkonfirmasi. Perbandingan trend memerlukan current window dan previous window masing-masing memenuhi minimum lima hari terkonfirmasi. Jika previous window belum cukup, forecast tetap dapat ditampilkan tetapi trend berstatus INSUFFICIENT_HISTORY. 

### **7.2 Daily expense series** 

Untuk setiap tanggal dalam jendela, sistem mengambil salah satu sumber: (a) jumlah transaksi detail jika status COMPLETE; (b) nol jika NO_SPENDING; atau (c) total daily summary jika DAILY_SUMMARY. Bila status UNKNOWN atau INCOMPLETE, tanggal tidak masuk denominator moving average. Jika terdapat konflik sumber, forecast harus gagal tertutup (fail closed) dan menandai data invalid. 

### **7.3 Moving Average** 

<mark>MA7 = sum(expense_for_conf</mark> i <mark>rmed_days) / confrmed_day_count</mark> i # Require at least 5 confirmed days out of 7. if confirmed_day_count < 5: data_quality = "INSUFFICIENT" forecast = None 

### **7.4 Trend analysis** 

<mark>if previous_ma is None:</mark> trend_status = "INSUFFICIENT_HISTORY" elif previous_ma == 0: trend_status = "NEW_BASELINE" else: trend_change_percent = ((current_ma - previous_ma) / previous_ma) * 100 

Trend positif menunjukkan rata-rata pengeluaran meningkat dibanding jendela sebelumnya; bukan bukti otomatis bahwa pengguna boros. Trend negatif menunjukkan penurunan rata-rata pengeluaran. 

### **7.5 Budget forecasting dan saldo proyeksi** 

<mark>projected_period_expenses = actual_expenses_to_date + (MA7 * remaining_days)</mark> projected_budget_variance = projected_period_expenses - total_budget 

current_available_balance = opening_balance + total_income - total_expenses projected_ending_balance = current_available_balance - (MA7 * remaining_days) 

cash_runway_days = (current_available_balance / MA7) if MA7 > 0 else None 

Rumus mengasumsikan tidak ada pemasukan masa depan yang belum dicatat dan pola pengeluaran rata-rata terkini berlanjut. Jika pengguna memasukkan pemasukan terjadwal di masa depan pada versi berikutnya, rumus harus memasukkan tanggal dan nominal pemasukan tersebut secara eksplisit. 

### **7.6 Safe-to-Spend calculation** 

Safe-to-Spend bukan saldo rekening dan bukan jaminan kemampuan belanja. Fitur ini hanya ditampilkan jika pengguna mengalokasikan anggaran fleksibel secara eksplisit. Pengeluaran pada kategori fleksibel mengurangi sisa alokasi tersebut. 

<mark>remaining_f</mark> l <mark>exible_budget = max(</mark> 0, flexible_budget_amount - actual_flexible_expenses ) if remaining_days > 0 and flexible_budget_configured: safe_to_spend_per_day = ( remaining_flexible_budget / remaining_days 

SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 14 

**TDD | TECHNICAL DESIGN** 

<mark>)</mark> else: 

safe_to_spend_per_day = None 

Jangan menghitung anggaran kebutuhan wajib atau alokasi tabungan sebagai dana fleksibel. Jika pengguna belum menetapkan anggaran fleksibel, tampilkan “belum tersedia” alih-alih mengambil seluruh saldo sebagai safe-to-spend. 

### **7.7 Backtesting** 

- Gunakan data historis sintetis dan, jika tersedia, data pilot yang telah disetujui pengguna. 

- Untuk setiap tanggal prediksi, hanya gunakan data yang tersedia sebelum tanggal tersebut. 

- Bandingkan proyeksi dengan realisasi aktual setelah horizon berakhir. 

- Hitung MAE = mean(abs(actual - forecast)); WAPE dapat ditambahkan jika total aktual tidak nol. 

- Laporkan jumlah observasi, rentang data, dan kondisi missing data; jangan mengklaim akurasi universal. 

## **8. Low-friction tracking dan data completeness** 

### **8.1 Transaction memory** 

Transaction Memory menyimpan template transaksi yang sering dipilih pengguna, misalnya “Ayam geprek”, kategori Makanan, dan nominal terakhir atau nominal saran. Template bukan transaksi aktual dan tidak boleh menambahkan transaksi tanpa konfirmasi pengguna. 

|**Field template**|**Fungsi**|
|---|---|
|name / normalized_name|Nama pendek transaksi, misalnya Ayam geprek.|
|category_id|Kategori yang disarankan.|
|suggested_amount|Nominal terakhir atau nilai saran; dapat diedit.|
|use_count|Frekuensi pengguna memilih template.|
|last_used_at|Waktu penggunaan terakhir.|



Contoh: pengguna biasanya membeli ayam geprek Rp15.000 tetapi suatu hari membeli steak Rp150.000. Sistem tidak mengasumsikan nominal lama. Pengguna memasukkan Rp150.000 atau membuat transaksi baru, kemudian memilih kategori Makanan. Engine dapat menandai transaksi sebagai nominal yang tidak biasa, tetapi tidak boleh menyimpulkan adanya perubahan perilaku jangka panjang dari satu transaksi saja. 

### **8.2 Quick input UX contract** 

- Field minimum: amount dan category; date default hari ini; description opsional. 

- Nominal harus >0 dan disimpan sebagai integer Rupiah. 

- Template dapat mengisi name/category/suggested amount; semua dapat diedit sebelum save. 

- Tampilkan konfirmasi simpan dan sediakan edit/delete sesuai kebijakan transaksi. 

- Setelah sukses, perbarui saldo, budget utilization, dan status analisis yang relevan. 

### **8.3 Daily check-in dan rekap** 

|**Pilihan user**|**Database effect**|
|---|---|
|Semua transaksi hari ini sudah dicatat|Set status COMPLETE; gunakan expense detail sebagai total hari.|
|Tidak ada pengeluaran|Set status NO_SPENDING; nilai hari = 0.|
|Ada pengeluaran tetapi tidak ingat rincian|Minta total; simpan satu daily_expense_summary; set status<br>DAILY_SUMMARY.|
|Belum sempat memastikan|Set status INCOMPLETE atau biarkan UNKNOWN; jangan masukkan<br>ke SMA.|



SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 15 

**TDD | TECHNICAL DESIGN** 

Reminder bersifat opsional, waktu dapat dipilih pengguna, dan dapat dimatikan. Sistem tidak boleh mengirim pengingat terlalu sering atau menghukum pengguna melalui streak yang memaksa. 

## **9. Frontend technical design** 

### **9.1 Flutter Android screens** 

|**Screen**|**Konten inti**|
|---|---|
|Onboarding/Auth|Penjelasan produk, register, login, privacy/consent flow.|
|Home|Available balance, remaining period, safe-to-spend jika anggaran<br>fleksibel tersedia, status data.|
|Quick Add|Nominal, kategori, nama opsional, recent/frequent template, confirm<br>save.|
|Transactions|Daftar transaksi, filter tanggal/kategori, edit/delete.|
|Budget|Anggaran per kategori dan realisasi.|
|Daily Check-in|Confirm detail complete, no spending, daily summary, atau<br>incomplete.|
|Behavior Insights|Insight aktif, alasan, metrik, threshold, rekomendasi.|
|Forecast|MA7, trend current vs previous, projected spending/balance, data<br>quality, assumptions.|
|Learning (“Belajar dari Pola”)|Daftar panduan kontekstual (`/app/guidance` melalui CTA Dashboard serta kartu kontekstual pada Insight & Forecast; mempertahankan tepat `5` bottom navigation tabs sesuai `P5-D07` Option A), detail panduan, tautan aksi `action_target` allowlist, progres `read`/`completed` (tanpa kuis).|
|Settings|Periode, reminder, profil, privacy controls.|



### **9.2 Web user portal dan admin** 

- User portal: overview, income/expenses, budgets, behavior insights, forecasts, panduan kontekstual (`/guidance`, tanpa kuis).

- Admin: overview & analitik agregat terlindungi privasi (`C-02`/`P5-D05`; dua governance gate analitik tetap `DEFERRED`), guidance content & context-mapping CMS (tanpa kuis), rule configuration concurrency-safe (`C-03`; `P5-D06` batas numerik `NOT FINAL`), immutable audit logs.

- Admin routes dilindungi pada frontend dan backend; pemeriksaan role wajib di backend. 

- Grafik harus membedakan actual data dan forecast menggunakan legend, warna, serta label yang jelas. 

### **9.3 Visualization rules** 

|**Visual**|**Pemakaian**|
|---|---|
|Bar chart|Actual expense per category.|
|Line chart|Daily expense trend dan current vs previous window.|
|Actual/forecast line|Garis aktual dan segmen proyeksi harus dibedakan; forecast diberi<br>label.|
|Budget progress|Persentase budget terpakai; overflow ditampilkan secara eksplisit.|
|Insight card|Status, angka aktual, threshold, tanggal, dan rekomendasi.|



## **10. Security dan privacy** 

- HTTPS untuk semua komunikasi di luar lingkungan lokal. 

- Password, credential, dan session dikelola Supabase Auth; aplikasi tidak menyimpan password hash sendiri. Backend hanya memverifikasi Supabase access token. 

- Access token dan refresh token mengikuti lifecycle Supabase Auth/SDK; FastAPI tidak membuat atau menyimpan refresh token sendiri. 

- RLS aktif pada setiap tabel public yang terekspos; FastAPI juga menerapkan ownership check dan role check. Admin role berasal dari app_metadata tepercaya. 

SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 16 

**TDD | TECHNICAL DESIGN** 

- Validasi input Pydantic, request melalui Supabase Data API, CORS allowlist, rate limit endpoint sensitif, security headers, dan RLS. Tidak menggunakan service key untuk operasi user biasa. 

- Secret disimpan pada environment variables/secret manager; file .env tidak masuk repository. 

- Log tidak boleh berisi password, token, atau deskripsi transaksi personal yang tidak diperlukan. 

- Admin dashboard hanya menyajikan data agregat (`n >= 5` + kontrol anti-differencing `C-02` + representasi Hybrid `P5-D05`); tidak menyediakan endpoint untuk detail transaksi individual. Dua governance gate analitik tetap **`DEFERRED`** (terpisah dari `P5-D09`, `C-06`) menunggu keputusan Project Owner sebelum implementasi/penerimaan Stage 1B/2B: (1) **Analytics Rate Limiting Gate** untuk `/api/v1/admin/dashboard/*` (parameter request limits, time windows, dan scope admin menunggu persetujuan tanpa batas numerik yang diasumsikan), dan (2) **Analytics Access Auditing Gate** untuk event akses baca `/api/v1/admin/dashboard/*` (atribut desain: actor identity, action/endpoint, timestamp, outcome tanpa data finansial personal, bersifat immutable; terpisah dari trigger `admin_audit_logs` eksisting yang saat ini hanya mencatat mutasi tulis).

- Gunakan data sintetis untuk demonstrasi event dan dokumentasi screenshot. 

- Untuk peserta di bawah 18 tahun, siapkan proses persetujuan yang sesuai dan tinjau mekanismenya bersama institusi/pembimbing sebelum pilot. 

Dokumen ini merupakan rancangan teknis dan bukan pendapat hukum. Kebijakan privasi, dasar pemrosesan, mekanisme persetujuan, retensi, dan penghapusan data perlu ditinjau terhadap peraturan yang berlaku serta kebijakan institusi sebelum penggunaan nyata. 

## **11. Testing strategy** 

### **11.1 Unit test Behavior Engine** 

|**Test ID**|**Input**|**Expected**|
|---|---|---|
|BE-01|Actual expense < budget|Tidak menghasilkan OVER_BUDGET.|
|BE-02|Actual expense = budget|Menghasilkan OVER_BUDGET.|
|BE-03|Actual expense > budget|Menghasilkan OVER_BUDGET.|
|BE-04|Pace gap di bawah threshold|Tidak menghasilkan HIGH_SPENDING_PACE.|
|BE-05|Pace gap di atas threshold dan elapsed ratio<br>memenuhi minimum|Menghasilkan HIGH_SPENDING_PACE.|
|BE-06|Budget = 0 atau tidak ada|Tidak terjadi division by zero.|
|BE-07|Rule inactive|Rule tidak dijalankan.|



### **11.2 Unit test Forecast Engine** 

|**Test ID**|**Input**|**Expected**|
|---|---|---|
|FE-01|7 hari confirmed|MA7 dihitung dari tujuh nilai.|
|FE-02|5 hari confirmed, 2 unknown|MA dihitung dari lima hari; data quality LOW.|
|FE-03|4 hari confirmed|INSUFFICIENT; tidak memberi forecast yang<br>menyesatkan.|
|FE-04|Hari confirmed NO_SPENDING|Nilai pengeluaran hari tersebut = 0.|
|FE-05|Hari UNKNOWN|Tidak dianggap nol.|
|FE-06|Previous MA = 0|Trend percent tidak dihitung;<br>NEW_BASELINE.|
|FE-07|Remaining days = 0|Projected additional expense = 0.|
|FE-08|MA7 = 0|Cash runway tidak dihitung.|



### **11.3 Integration dan end-to-end** 

- Registrasi -> buat periode -> input pemasukan -> buat anggaran -> quick expense -> dashboard. 

- Gunakan template transaksi -> ubah nominal -> konfirmasi -> transaksi tersimpan hanya sekali. 

- Daily summary -> pastikan total summary digunakan dan tidak dijumlah dengan detail hari yang sama. 

- Behavior analyze -> insight muncul dengan metrik yang dapat direkonsiliasi manual. 

- Forecast -> bandingkan hasil perhitungan API dengan fixture perhitungan manual. 

- Login user A tidak dapat membaca atau mengubah data user B. 

- Admin hanya dapat melihat agregat dan tidak dapat membuka riwayat transaksi individual. 

SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 17 

**TDD | TECHNICAL DESIGN** 

- Perubahan data pada Android muncul pada web setelah fetch/sync ulang. 

## **12. Deployment dan environment** 

|**Environment**|**Tujuan**|**Data**|
|---|---|---|
|Local development|Pengembangan dan unit test.|Data sintetis.|
|Staging/demo|Integrasi, UAT, dan latihan presentasi.|Data dummy/sintetis; akun demo.|
|Production/pilot|Uji coba terbatas dengan persetujuan yang<br>sesuai.|Data pengguna nyata seminimal mungkin dan<br>kontrol akses.|



- Gunakan Supabase CLI untuk local stack (supabase start; Docker digunakan oleh local Supabase). Jalankan FastAPI dan Next.js secara lokal; jangan membuat PostgreSQL lokal terpisah yang menyimpang dari schema Supabase. 

- Frontend mobile dan web mengakses base URL API berdasarkan environment. 

- Uji migration dengan supabase db reset pada local, lalu deploy perubahan schema melalui supabase db push --remote setelah review dan persetujuan. 

- Aktifkan backup database dan uji prosedur restore sederhana. 

- Jangan menyimpan secret atau data personal dalam GitHub repository. 

### **12.1 Supabase local development dan release workflow** 

Inisialisasi Supabase CLI pada root repository. Struktur minimum: supabase/config.toml, supabase/migrations/, dan supabase/seed.sql. Developer menjalankan `supabase start`, memperoleh URL/key lokal dari CLI, kemudian menjalankan backend dan frontend dengan environment lokal. Test schema dari kondisi kosong memakai `supabase db reset`. 

Untuk perubahan schema, buat file dengan `supabase migration new <descriptive_name>`, isi SQL, jalankan reset/test, review bersama tim, dan commit migration ke Git. Hanya satu anggota yang ditunjuk melakukan `supabase db push --remote` pada environment remote setelah migration disetujui. Jangan mengedit schema production langsung melalui Dashboard/SQL Editor karena membuat migration history tidak sinkron. 

Backup/restore, PITR, dan retensi mengikuti fitur serta paket Supabase yang dipilih. Tetapkan prosedur ekspor/backup yang benar-benar tersedia pada paket proyek; jangan menjanjikan fitur backup berbayar sebelum memeriksa konfigurasi akun. 

### **12.2 Environment variables** 

NEXT_PUBLIC_SUPABASE_URL= NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY= NEXT_PUBLIC_API_BASE_URL= SUPABASE_URL= SUPABASE_PUBLISHABLE_KEY= SUPABASE_JWKS_URL= SUPABASE_JWT_ISSUER= SUPABASE_JWT_AUDIENCE=authenticated 

Jangan menggunakan SUPABASE_SECRET_KEY untuk alur user biasa. Variabel rahasia untuk admin bootstrap, jika benar-benar diperlukan, harus terpisah dan disimpan pada secret manager yang hanya dapat diakses operator tepercaya. 

## **13. Task breakdown enam minggu** 

Rencana ini disusun dengan asumsi tim dapat bekerja paralel. Jumlah anggota dan keahlian belum ditentukan, sehingga workstream dibagi berdasarkan tanggung jawab, bukan jumlah orang. 

SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 18 

**TDD | TECHNICAL DESIGN** 

|**Minggu**|**Backend / Database**|**Android**|**Web / Admin**|**QA / Analyst / Integrasi**|
|---|---|---|---|---|
|1|Setup Supabase<br>project/CLI, local stack,<br>FastAPI scaffold,<br>Supabase JWT verifier,<br>PostgREST HTTPX client,<br>core migrations dan<br>RLS. Tanpa Alembic.|Setup Flutter, routing,<br>theme, auth screens.|Setup Next.js, layout,<br>user/admin routes, design<br>system.|Finalisasi BRD/PRD/TDD,<br>ERD, API contract, test<br>data.|
|2|Integrasi Supabase Auth<br>token verification,<br>profiles/consent,<br>periods, categories,<br>income, expenses,<br>budgets, tracking API<br>melalui PostgREST<br>dengan caller JWT.|Auth, quick input,<br>transaction list, budget<br>UI.|Auth, forms, financial<br>tables, admin shell.|API tests, ownership<br>tests, validate database<br>constraints.|
|3|Transaction templates,<br>daily summary, Behavior<br>Engine, rules, insights.|Smart suggestions, daily<br>check-in, behavior<br>insights.|Behavior dashboard, rule<br>configuration, insight<br>view.|Unit test rules, test<br>duplicate/double-count<br>prevention.|
|4|MA7, quality gate, trend,<br>budget forecast, cashflow<br>projection.|Forecast screen, data<br>quality, actual/forecast<br>charts.|Forecast dashboard and<br>trends.|Backtesting fixtures,<br>compare manual<br>calculations, edge cases.|
|5|Integrate<br>dashboard/education/ad<br>min aggregate APIs;<br>optimize.|Integrate all flows and<br>contextual guidance<br>(`/app/guidance`, 5 tabs).|Complete user portal,<br>Guidance CMS (tanpa kuis),<br>rule governance, dan<br>privacy-hardened aggregate<br>admin analytics.|Integration tests, role<br>tests, privacy/suppression,<br>responsive and sync tests.|
|6|Bug fixes, security<br>review RLS/JWT,<br>migration release<br>melalui Supabase CLI,<br>backup/restore plan,<br>production config.|Regression, device<br>testing, release APK.|Responsive testing,<br>deploy web, admin<br>verification.|UAT, test report, demo<br>scenario, documentation<br>and rehearsal.|



### **13.1 Critical path** 

- Minggu 1: API contract dan model data harus disepakati sebelum integrasi paralel. 

- Minggu 2: transaksi dan periode menjadi sumber data bagi kedua engine. 

- Minggu 3: behavior rule harus diuji sebelum dijadikan input recommendation/insight. 

- Minggu 4: forecast harus menggunakan status kelengkapan data yang benar. 

- Minggu 5: integrasi lintas platform dan role admin. 

- Minggu 6: stabilisasi dan demo; hindari fitur baru yang mengubah skema inti. 

## **14. Kriteria selesai (Definition of Done)** 

- Fitur mempunyai acceptance criteria dan skenario uji. 

- API memiliki schema request/response dan status code yang jelas. 

- Tidak ada error kritis pada unit/integration test yang disepakati. 

- Data ownership dan role authorization diuji. 

- Perhitungan saldo, behavior, dan forecast cocok dengan test fixture manual. 

- Actual dan forecast dibedakan jelas di antarmuka. 

- Dokumentasi setup, environment, API, dan database migration tersedia. 

- Fitur tidak menyimpan transaksi otomatis dari template tanpa konfirmasi pengguna. 

SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 19 

**TDD | TECHNICAL DESIGN** 

## **15. Batasan teknis dan pengembangan berikutnya** 

|**Fitur lanjutan**|**Syarat sebelum dipertimbangkan**|
|---|---|
|Voice input|Validasi speech-to-text, konfirmasi hasil ekstraksi, dan uji lingkungan<br>bising.|
|Receipt OCR|Model/OCR, confidence threshold, deteksi duplikat, dan validasi<br>manual.|
|Bank/e-wallet integration|Penyedia resmi, mekanisme consent, keamanan, dan peninjauan<br>persyaratan integrasi.|
|Machine Learning|Dataset yang memadai, label/target jelas, evaluasi bias, dan<br>pembanding rule-based.|
|What-if simulation lanjutan|Model kebutuhan wajib, anggaran yang dialokasikan, dan<br>konsekuensi transaksi hipotetis.|
|Offline sync|Strategi conflict resolution, idempotency, dan proteksi transaksi<br>ganda.|



#### **Keputusan akhir teknis** 

Dalam enam minggu, prioritaskan dua engine yang transparan dan dapat diuji, didukung pencatatan berfriksi rendah. Jangan menambahkan integrasi otomatis atau model AI kompleks sebelum kualitas data dan alur inti terbukti. 

## **Lampiran A. Contoh fixture perhitungan forecast** 

|**Hari dalam current window**|**Status**|**Pengeluaran**|
|---|---|---|
|D-7|COMPLETE|Rp40.000|
|D-6|COMPLETE|Rp50.000|
|D-5|NO_SPENDING|Rp0|
|D-4|COMPLETE|Rp40.000|
|D-3|DAILY_SUMMARY|Rp50.000|
|D-2|COMPLETE|Rp60.000|
|D-1|COMPLETE|Rp50.000|



Jumlah = Rp290.000; confirmed days = 7; MA7 = Rp41.428,57. Forecast harus menggunakan nilai presisi pada perhitungan dan membulatkan hanya untuk tampilan Rupiah. DAILY_SUMMARY dihitung sebagai satu total harian dan tidak digabung dengan transaksi detail pada tanggal yang sama. 

## **Lampiran B. Keputusan yang tidak boleh dilanggar** 

- Template transaksi bukan bukti transaksi dan tidak auto-save. 

- Tanggal UNKNOWN bukan berarti nol pengeluaran. 

- Daily summary dan detail transaksi pada hari yang sama tidak boleh dihitung bersamaan. 

- Admin tidak mengakses detail transaksi personal. 

- Forecast adalah estimasi dengan asumsi yang harus ditampilkan. 

- Tidak ada integrasi bank/e-wallet dalam MVP enam minggu. 

SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 20 

**TDD | TECHNICAL DESIGN** 

## **16. Brand system dan implementasi UI SAKUVA** 

Seluruh platform menggunakan identitas visual SAKUVA. Token warna harus didefinisikan satu kali pada design system web dan Flutter theme agar warna, status, serta komponen tetap konsisten. 



_Referensi lockup logo variasi latar gelap dari brand board yang diberikan. Master vector (SVG) dan app icon final perlu diekspor/dirapikan sebelum rilis._ 

### **16.1 Color tokens** 

|**Token warna**|**HEX**|**Peran**|**Penggunaan**|
|---|---|---|---|
|**Deep Forest**|#143D35|Primary brand|Logo utama, navigasi, CTA<br>primer, heading penting.|
|**Fresh Mint**|#64D8A3|Secondary brand|Aksen, progres positif, status<br>keberhasilan; gunakan<br>kontras teks yang memadai.|
|**Warm Amber**|#F2B95E|Accent|Peringatan ringan, sorotan,<br>dan aksen kecil; bukan untuk<br>teks kecil di atas putih.|
|**Dark Neutral**|#172B27|Text / dark|Teks utama, ikon monokrom,<br>variasi logo satu warna.|



### **16.2 Implementasi token web** 

:root { 

--sakuva-primary: #143D35; --sakuva-mint: #64D8A3; 

- --sakuva-amber: #F2B95E; 

- --sakuva-dark: #172B27; --sakuva-bg: #F7F9F7; 

- --sakuva-surface: #FFFFFF; 

- --sakuva-muted: #5D7069; --sakuva-border: #DFE8E2; } 

### **16.3 Flutter theme mapping** 

- ColorScheme.primary menggunakan Deep Forest (#143D35); secondary menggunakan Fresh Mint (#64D8A3); tertiary/accent menggunakan Warm Amber (#F2B95E). 

SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 21 

**TDD | TECHNICAL DESIGN** 

- Warna surface dan background menggunakan neutral terang turunan; teks utama menggunakan Dark Neutral (#172B27). 

- Jangan mengandalkan warna saja untuk menyampaikan status. Sertakan label teks, ikon, atau pola visual untuk warning, success, dan insufficient data. 

- Gunakan tipografi sans-serif yang konsisten (misalnya Plus Jakarta Sans atau Inter bila tersedia pada proyek); prioritaskan keterbacaan nominal dan label di layar ponsel. 

### **16.4 Asset dan metadata aplikasi** 

- App display name: SAKUVA. Tagline utama: Uangmu, Lebih Terarah. 

- Asset target: brand-assets/logo-primary.svg, brand-assets/logo-mark.svg, brand-assets/app-icon-1024.png, favicon, dan brand reference board. File SVG/app icon final belum tersedia dari brand board raster dan harus diekspor/dirapikan sebelum release. 

- Android: gunakan simbol S sebagai launcher icon; uji keterbacaan pada ukuran kecil dan adaptive icon mask. 

- Web: gunakan primary logo pada halaman publik/login; gunakan simbol ringkas pada favicon dan navigasi sempit. 

- Jangan menyertakan seluruh brand board atau garis bantu desain sebagai logo produksi. Simpan brand board hanya sebagai referensi desain. 

## **17. AI-assisted development handoff** 

Codex dan GitHub Copilot dapat digunakan bergantian. Keduanya wajib mengacu pada dokumen BRD, PRD, dan TDD versi terbaru sebagai sumber kebenaran proyek. 

- Sediakan AGENTS.md pada root repository untuk instruksi Codex dan .github/copilot-instructions.md untuk GitHub Copilot. Isi keduanya harus konsisten. 

- Simpan dokumentasi dalam folder docs/ dan brand reference pada folder brand-assets/. Jangan membuat keputusan arsitektur baru tanpa memperbarui dokumentasi terkait. 

- Kerjakan satu task terdefinisi pada satu waktu. Sebelum mengubah modul lintas aplikasi, periksa API contract dan dependency yang ada. 

- Setiap task harus menyertakan ringkasan file yang berubah, hasil test, risiko, dan langkah verifikasi manual. Buat Git commit setelah perubahan yang telah diperiksa. 

- Jangan mengubah rumus Behavior Engine, Forecast Engine, ownership, atau aturan privasi tanpa test dan pembaruan TDD. 

Catatan revisi v1.2: mengganti database/Auth mandiri dengan Supabase PostgreSQL dan Supabase Auth; menetapkan PostgREST per-request JWT, RLS, Supabase CLI migrations, dan aturan agent terkait secrets serta schema changes.

Catatan revisi v1.3 (1 Desember 2026 — Plan 014 Rev 1 Wave 0 & Plan 015 Rev 1 Stage 3 / WS-5): menyelaraskan desain teknis PH-05 menjadi Financial Capability & Decision Support (`P5-D01` Option B staged `M-06`/`M-07` + `C-01` remote verification hard gate; `P5-D02`–`P5-D05`; **`P5-D06` `APPROVED` `2026-12-01`** dengan 6 batas numerik operasional, cross-parameter `threshold_gap + minimum_elapsed_ratio <= 0.90`, `BUDGET_EXCEEDED.is_active = true` permanen, toggle `is_active` untuk `HIGH_SPENDING_PACE` & `CATEGORY_SPENDING_SPIKE`, dan field immutable terkunci di PostgreSQL RPC + FastAPI; `P5-D07`–`P5-D09`; `C-01`–`C-06`), menghapus endpoint/layar/fitur kuis dari spesifikasi aktif, menambahkan `GET /api/v1/learning/contextual` & `GET /api/v1/admin/behavior-rules` (`65` total operasi OpenAPI), dan menegaskan dua governance gate analitik (`Rate Limiting` & `Access Auditing`) tetap `DEFERRED`. Bagian §7 (PH-04 Predictive Cashflow & Budget Forecasting) tidak diubah.

SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 22 

