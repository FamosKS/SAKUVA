<!-- SAKUVA — Project README -->

<div align="center">
  <img src="frontend/public/brand/sakuva_logo.png" alt="SAKUVA — Uangmu, Lebih Terarah." width="360" />

  <h1>SAKUVA</h1>
  <h3>Uangmu, Lebih Terarah.</h3>
  <p><strong>Smart Allowance & Personal Finance Intelligence</strong></p>

  <p>
    Membantu generasi muda memahami arus keuangan, membangun kebiasaan finansial yang lebih sehat,
    dan mengambil keputusan uang dengan lebih terarah.
  </p>

  <p>
    <a href="https://sakuva-web-prod.vercel.app/"><strong>🌐 Buka Website</strong></a>
    ·
    <a href="https://sakuva-web-prod.vercel.app/tim-pengembang">Tim Pengembang</a>
  </p>

  <p>
    <img alt="Flutter" src="https://img.shields.io/badge/Flutter-Android-02569B?logo=flutter&logoColor=white" />
    <img alt="Next.js" src="https://img.shields.io/badge/Next.js-Web-000000?logo=nextdotjs&logoColor=white" />
    <img alt="FastAPI" src="https://img.shields.io/badge/FastAPI-Backend-009688?logo=fastapi&logoColor=white" />
    <img alt="Supabase" src="https://img.shields.io/badge/Supabase-Database%20%26%20Auth-3FCF8E?logo=supabase&logoColor=white" />
  </p>
</div>

---

## Tentang SAKUVA

Mengelola uang bukan sekadar mencatat pemasukan dan pengeluaran. Tantangan sebenarnya adalah memahami ke mana uang digunakan, menjaga anggaran tetap realistis, dan mempertimbangkan konsekuensi sebelum mengambil keputusan finansial.

**SAKUVA** adalah aplikasi pengelolaan keuangan pribadi dan pendamping pengambilan keputusan finansial yang dirancang dengan mempertimbangkan kebutuhan generasi muda—terutama pelajar SMA/SMK dan mahasiswa awal.

Melalui pencatatan transaksi, pengelolaan anggaran, insight keuangan, pemeriksaan kesehatan finansial, serta simulasi skenario, SAKUVA membantu pengguna melihat kondisi keuangannya dengan lebih jelas dan merencanakan langkah berikutnya secara lebih sadar.

> **Bukan hanya tahu uang ke mana pergi. Mulai pahami apa yang bisa dilakukan selanjutnya.**

## Mengapa SAKUVA?

- **Lebih sadar:** pahami pola pemasukan dan pengeluaran melalui pencatatan yang terstruktur.
- **Lebih terencana:** susun anggaran dan pantau realisasinya.
- **Lebih reflektif:** kenali kondisi finansial melalui Financial Health Check dan insight.
- **Lebih siap mengambil keputusan:** gunakan What If? dan Scenario Lab untuk mengeksplorasi kemungkinan sebelum menentukan pilihan.
- **Lebih berkembang:** akses panduan kontekstual melalui Learning Companion.

SAKUVA merupakan alat bantu pencatatan, pembelajaran, dan eksplorasi keputusan. Hasil analisis maupun simulasi bukan jaminan hasil finansial dan tidak menggantikan nasihat profesional.

## Fitur Utama

| Fitur | Manfaat |
|---|---|
| **Dashboard Keuangan** | Ringkasan kondisi keuangan dan aktivitas utama dalam satu tampilan. |
| **Pencatatan Transaksi** | Catat pemasukan dan pengeluaran agar arus uang lebih mudah dipahami. |
| **Pengelolaan Anggaran** | Rencanakan alokasi dana dan pantau penggunaannya. |
| **Financial Health Check** | Refleksikan beberapa aspek kondisi dan kebiasaan finansial. |
| **Financial Insights** | Bantu memahami pola keuangan berdasarkan data yang tersedia. |
| **What If?** | Eksplorasi dampak dari pilihan atau perubahan asumsi keuangan. |
| **Scenario Lab** | Bandingkan skenario untuk mendukung pertimbangan sebelum mengambil keputusan. |
| **Learning Companion** | Temukan panduan finansial kontekstual untuk memperluas pemahaman. |

## Akses Produk

- **Website:** [sakuva-web-prod.vercel.app](https://sakuva-web-prod.vercel.app/)
- **Halaman Tim Pengembang:** [Lihat tim di website](https://sakuva-web-prod.vercel.app/tim-pengembang)

Aplikasi Android tersedia dalam bentuk APK Release untuk distribusi dan demonstrasi. APK tidak disertakan langsung di README ini; distribusikan melalui kanal resmi tim agar pengguna memperoleh berkas dan versi yang tepat.

## Platform & Teknologi

SAKUVA dikembangkan sebagai solusi lintas platform dengan komponen berikut:

| Lapisan | Teknologi | Peran |
|---|---|---|
| Android | Flutter / Dart | Aplikasi mobile untuk perangkat Android. |
| Web | Next.js / React / TypeScript | Portal web responsif. |
| Backend API | Python / FastAPI | Layanan API dan logika backend. |
| Database | Supabase / PostgreSQL | Penyimpanan data aplikasi. |
| Authentication | Supabase Auth | Autentikasi dan pengelolaan sesi pengguna. |

### Gambaran Arsitektur

```text
┌─────────────────────┐       ┌─────────────────────┐
│   Android App       │       │     Web Portal      │
│   Flutter / Dart    │       │ Next.js / React     │
└──────────┬──────────┘       └──────────┬──────────┘
           │                             │
           └──────────────┬──────────────┘
                          │ HTTPS
                 ┌────────▼────────┐
                 │   FastAPI API   │
                 │ Business Logic  │
                 └────────┬────────┘
                          │
                 ┌────────▼────────┐
                 │ Supabase        │
                 │ PostgreSQL      │
                 │ Authentication │
                 └─────────────────┘
```

*Diagram di atas merupakan gambaran konseptual alur komponen; detail integrasi dapat berbeda menurut fitur dan jalur permintaan.*

## Menjalankan Project Secara Lokal

Repository ini berisi aplikasi Flutter pada root project serta aplikasi web di direktori `frontend/` dan backend pada `backend/`.

### Prasyarat

- Flutter SDK dan Dart yang sesuai dengan konfigurasi project.
- Node.js dan npm.
- Python versi yang kompatibel dengan dependency backend.
- Project Supabase dan konfigurasi environment lokal.
- Android Studio atau perangkat/emulator Android untuk menjalankan aplikasi mobile.

### 1. Clone repository

```bash
git clone https://github.com/FamosKS/SAKUVA.git
cd SAKUVA
```

Pilih branch pengembangan yang digunakan tim:

```bash
git checkout feature/f1-03-database-foundation
```

### 2. Menjalankan aplikasi Flutter

```bash
flutter pub get
flutter run
```

Sesuaikan konfigurasi endpoint dan environment melalui mekanisme konfigurasi lokal project. Jangan memasukkan kredensial produksi ke source code atau Git.

### 3. Menjalankan web

```bash
cd frontend
npm install
npm run dev
```

Web development server biasanya tersedia di `http://localhost:3000`.

### 4. Menjalankan backend

Ikuti dependency dan konfigurasi yang disediakan di direktori `backend/`. Contoh alur menjalankan FastAPI setelah environment lokal dan dependency disiapkan:

```bash
python -m uvicorn app.main:app --reload --host 127.0.0.1 --port 8000
```

Pastikan konfigurasi lokal menunjuk ke layanan yang benar. Jangan menyalin file rahasia, signing key, token, atau konfigurasi produksi ke repository.

## Struktur Repository

```text
SAKUVA/
├── android/             # Konfigurasi native Android
├── backend/             # FastAPI backend
├── docs/                # Dokumentasi produk dan teknis
├── frontend/            # Next.js web application
├── lib/                 # Flutter application source
├── scripts/              # Build dan utilitas project
├── supabase/             # Konfigurasi dan migrasi Supabase
├── test/                 # Flutter tests
├── web/                  # Flutter web resources
└── README.md
```

## Tim Pengembang

SAKUVA dikembangkan oleh:

| Nama | NIM | Program Studi | Peran |
|---|---:|---|---|
| **Famos Kinlyvent Sarumaha** | 24343034 | Informatika | Pengembang Utama |
| **Muhammad Zahran** | 24343077 | Informatika | Anggota Tim Pengembang |

Lihat profil dan deskripsi kontribusi tim melalui halaman [Tim Pengembang SAKUVA](https://sakuva-web-prod.vercel.app/tim-pengembang).

## Prinsip Produk

SAKUVA dibangun dengan perhatian pada kejelasan informasi, pengalaman pengguna, dan penggunaan data yang bertanggung jawab. Angka aktual perlu dibedakan dari estimasi; informasi yang belum tersedia tidak boleh dianggap sebagai nol; dan fitur analitik harus tetap mengikuti batas akses serta persetujuan yang berlaku.

## Status Proyek

SAKUVA telah memiliki website production dan APK Android Release untuk kebutuhan demonstrasi. Pengembangan dan penyempurnaan dapat berlanjut sesuai hasil evaluasi, pengujian, dan kebutuhan pengguna.

---

<div align="center">
  <strong>SAKUVA — Uangmu, Lebih Terarah.</strong>
  <br />
  <sub>Dibangun untuk membantu generasi muda lebih memahami dan mengarahkan keputusan finansialnya.</sub>
</div>
