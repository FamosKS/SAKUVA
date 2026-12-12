# SAKUVA Naskah Presentasi & Panduan Demo Terukur (`DEL-02`)

**Acara:** Presentasi Progres Pengembangan SAKUVA (`2026-12-07`)  
**Durasi Target:** `12` hingga `15` menit (ditambah sesi tanya jawab)  
**Perangkat Utama:** Ponsel Android fisik `Infinix X6833B` (via USB `adb reverse`) + Browser lokal `http://127.0.0.1:3000`  
**Data Demo:** 100% data sintetis (`*.demo2026@example.invalid`), seluruh layanan berjalan lokal di `127.0.0.1`.

---

## Ringkasan Alur Waktu (`14` Menit)

| Segmen | Durasi | Kanal | Fokus Utama |
|---|---|---|---|
| Pembukaan & Konteks Produk | `1.5` menit | Slide | Masalah uang saku pelajar/mahasiswa (17-20 tahun), batasan MVP, arsitektur modular monolith. |
| Babak 1: Pengalaman Mahasiswa di Android | `6.0` menit | `Infinix X6833B` | Dashboard (`5` tab), Quick Add & Tracking Harian (`409` anti-double-counting), Ritme Saku, Prediksi Saku (`HIGH` vs `INSUFFICIENT`), Panduan Saku (tanpa kuis). |
| Babak 2: Portal Web Pengguna & Tata Kelola Admin | `4.5` menit | `http://127.0.0.1:3000` | Konsistensi web pengguna, CMS Panduan non-kuis, Aturan Perilaku (`409` concurrency), Log Audit imutabel, Analitik Agregat (`n >= 5` & supresi `C-02`). |
| Penutup, Bukti Uji & Keterbatasan Jujur | `2.0` menit | Slide + `DEL-04` | Ringkasan hasil uji otomatis + UAT fisik, keterbatasan terbuka, dan rencana pasca-presentasi. |

---

## Pembukaan (`00:00` - `01:30`)

**Poin bicara:**
- SAKUVA ("Uangmu, Lebih Terarah.") membantu pelajar dan mahasiswa usia 17 sampai 20 tahun mencatat uang saku, memantau anggaran, membaca pola pengeluaran yang bisa dijelaskan, melihat estimasi arus kas berbasis kualitas data, dan belajar langkah finansial yang relevan dengan kondisinya.
- Tegaskan batasan produk sejak awal: SAKUVA bukan bank, bukan dompet digital, dan bukan penasihat keuangan profesional. Seluruh data dalam demo hari ini adalah data sintetis di lingkungan lokal.

---

## Babak 1: Aplikasi Mobile Android di `Infinix X6833B` (`01:30` - `07:30`)

### 1.1 Dashboard & Transparansi Anggaran (`01:30` - `02:30`)
1. Masuk sebagai **`ayu.demo2026@example.invalid`** (`Periode Desember 2026`, `2026-11-18` sampai `2026-12-17`).
2. Tunjukkan **5 tab navigasi bawah** yang tetap terjaga rapi dan label **Data Aktual**:
   - Saldo tersedia `Rp1.500.000` (saldo awal `Rp200.000` + pemasukan `Rp1.500.000` - pengeluaran `Rp200.000`).
   - Pos **Makan & Minum** di `120%` (`Rp120.000 / Rp100.000`, status melebihi batas) dan pos **Transportasi** di `40%` (`Rp40.000 / Rp100.000`, status aman).
   - Tunjukkan bagian **Safe-to-Spend** yang secara jujur ditampilkan sebagai placeholder tidak tersedia pada MVP (`P11-D03` Opsi B) karena bukan saldo rekening atau jaminan kemampuan belanja.

### 1.2 Tracking Harian & Perlindungan Anti-Double-Counting (`02:30` - `03:30`)
1. Buka tab **Tracking** (`14` hari terkonfirmasi: kombinasi `COMPLETE`, `NO_SPENDING`, dan `DAILY_SUMMARY`).
2. Jelaskan aturan integritas data SAKUVA:
   - Hari `UNKNOWN` atau `INCOMPLETE` **tidak** dianggap pengeluaran nol (`Rp0`), berbeda dengan hari `NO_SPENDING` yang dikonfirmasi pengguna.
   - Hari yang sudah memakai `DAILY_SUMMARY` tidak boleh dicampur dengan transaksi detail pada tanggal yang sama (API menolak dengan `HTTP 409 Conflict` agar tidak terjadi penghitungan ganda).

### 1.3 Ritme Saku (`/app/insights`) (`03:30` - `04:30`)
1. Buka **Ritme Saku** dari kartu CTA di Dashboard.
2. Tunjukkan insight aktif **`BUDGET_EXCEEDED`** (`CRITICAL`) pada kategori Makan & Minum:
   - Menampilkan metrik aktual, ambang batas, periode acuan, waktu analisis, versi aturan, dan rekomendasi berbahasa suportif (tidak menghakimi pengguna).
   - Tunjukkan bahwa status insight dapat diperbarui (`ACTIVE`, `RESOLVED`, `DISMISSED`).

### 1.4 Prediksi Saku (`/app/forecast`): `HIGH` vs `INSUFFICIENT` (`04:30` - `06:00`)
1. Buka **Prediksi Saku** untuk `ayu.demo2026`:
   - Tunjukkan pemisahan tegas **Data Aktual** dan **Estimasi Prediksi**.
   - Kualitas data **`HIGH`** (`SMA7_TREND_V1`, `7/7` hari terkonfirmasi di jendela saat ini dan `7/7` di jendela sebelumnya), lengkap dengan `as_of_date`, versi algoritma, dan daftar asumsi.
2. Jelaskan (atau tunjukkan singkat dengan **`budi.demo2026@example.invalid`**) kasus data kurang:
   - Budi hanya memiliki `3` hari terkonfirmasi (`< 5` hari pada jendela 7 hari).
   - SAKUVA menampilkan status **`INSUFFICIENT`** dan menolak memaksakan angka estimasi palsu.
   - Pada saat bersamaan, akun Budi tidak dapat mengakses periode Ayu (terisolasi `HTTP 404` oleh caller JWT dan PostgreSQL RLS).

### 1.5 Panduan Saku (`/app/guidance`): Belajar Kontekstual Tanpa Kuis (`06:00` - `07:30`)
1. Buka **Panduan Saku** untuk `ayu.demo2026`:
   - Sistem secara otomatis mencocokkan panduan *"Menata Ulang Pos Makan Saat Anggaran Terlewati"* berdasarkan insight aktif `BUDGET_EXCEEDED` dari sisi server (`GET /api/v1/learning/contextual`).
   - Tunjukkan progres mandiri ketat **`read` ke `completed`** (tanpa klaim `"applied"` dan **tanpa fitur kuis** sesuai keputusan ruang lingkup PH-05).
   - Ketuk tombol aksi internal **`Buka Anggaran`** (`action_target: BUDGETS`) yang mengarahkan langsung ke halaman Anggaran.

---

## Babak 2: Portal Web Pengguna & Portal Admin (`07:30` - `12:00`)

### 2.1 Konsistensi Portal Web Pengguna (`07:30` - `08:30`)
1. Buka `http://127.0.0.1:3000` di browser dan tunjukkan bahwa halaman terproteksi gagal tertutup (`307 -> /login`) sebelum masuk.
2. Masuk sebagai `ayu.demo2026@example.invalid` dan tunjukkan konsistensi data antara Android dan Web pada `/insights`, `/forecast`, dan `/guidance` (sumber kebenaran tunggal dari FastAPI + Supabase PostgreSQL).

### 2.2 Portal Admin: CMS Non-Kuis, Aturan Perilaku, Audit & Analitik Privasi (`08:30` - `12:00`)
1. Keluar dan masuk sebagai **`admin.demo2026@example.invalid`** (otorisasi ketat berbasis `app_metadata.role = "admin"`, bukan `user_metadata`; akun mahasiswa biasa diblokir dengan `Akses Terbatas` / `403`).
2. **`/admin/guidance` (CMS Panduan):** Tunjukkan manajemen modul, materi, pemetaan konteks (`BEHAVIOR_RULE` / `FORECAST_QUALITY`), dan `action_target` allowlist tanpa fitur kuis.
3. **`/admin/rules` (Tata Kelola Aturan Perilaku):** Tunjukkan batas numerik aman (`P5-D06`), larangan menonaktifkan `BUDGET_EXCEEDED`, dan perlindungan konkurensi optimistik (`expected_version` usang langsung ditolak `HTTP 409 Conflict`).
4. **`/admin/audit` (Log Audit Imutabel):** Tunjukkan jejak perubahan admin yang hanya bisa ditambah (trigger PostgreSQL memblokir `UPDATE` dan `DELETE`).
5. **`/admin/analytics` (Analitik Agregat Terjaga Privasi, `LAST_30_DAYS`):**
   - Tunjukkan **6 metrik tampil normal (`n >= 5`)** berkat kohort sintetis (misalnya `total_accounts = 11`, `active_users = 8`, `account_age_group:18-20 = 8`, `guidance_learners_total = 7`, `guidance_module_learners = 6`).
   - Tunjukkan **23 metrik tersupresi secara otomatis** dengan kartu garis putus-putus Warm Amber dan ikon gembok: mencakup supresi ambang batas (`COHORT_BELOW_THRESHOLD`, `n < 5`) dan supresi komplementer anti-diferensiasi (`COMPLEMENTARY_SUPPRESSION` / `C-02` pada `guidance_learners_completed` dan `guidance_progress_completed`), tanpa satu pun data transaksi individual atau metrik kuis.

---

## Penutup & Pengungkapan Jujur (`12:00` - `14:00`)

- Sampaikan ringkasan bukti verifikasi otomatis dan perangkat fisik (`210` pgTAP, `129` FastAPI, `117` Next.js, `226` Flutter, `0` referensi service-role, UAT fisik `Infinix X6833B` lulus).
- Ungkapkan secara terbuka daftar keterbatasan yang terdokumentasi di `DEL-04` (lingkungan lokal saja, `F6-BLK-01`, temuan tertunda `F6-FIND-01` sampai `F6-FIND-03`, `WS-7`/`M-07` tertunda, serta tinjauan legal `P11-D08` sebelum uji coba pengguna nyata).

---

## Cabang Cadangan (Fallback) & Panduan Tanya Jawab

| Kendala Saat Demo | Langkah Pemulihan Cepat |
|---|---|
| Kabel USB `Infinix X6833B` terputus | Jalankan perintah 1 baris `adb reverse` dari `DEL-01 §4.4`; jika tetap terputus, beralih ke emulator `Medium_Phone_API_37.0` atau tangkapan layar cadangan sintetis (`2026-12-06`). |
| Muat awal `/app/guidance` atau `/forecast` terasa lambat | Sudah dimitigasi oleh pemanasan 30 detik sebelum sesi; jika terjadi gangguan jaringan sesaat (`F6-OBS-01`), tekan tombol muat ulang sekali. |
| Pertanyaan dosen tentang angka tepat `100%` anggaran | Jelaskan secara jujur temuan `F6-FIND-02` (perbedaan `>` di UI web PH-02 vs `>=` di mesin backend) yang sudah diobservasi dan dijadwalkan untuk paket stabilisasi pasca-demo. |
| Pertanyaan dosen tentang deployment produksi / data asli | Tegaskan bahwa fase F6-02 dibatasi untuk demo lokal dan bahan rilis; migrasi jarak jauh (`REMOTE-C01`/`D10`), `M-07`, dan tinjauan legal usia di bawah 18 tahun (`P11-D08`) memerlukan otorisasi terpisah sebelum rilis produksi atau uji coba nyata. |
