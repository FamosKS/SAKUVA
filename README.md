<div align="center">
  <img src="frontend/public/brand/sakuva_logo.png" alt="SAKUVA — Uangmu, Lebih Terarah." width="320" />

  <h1>SAKUVA</h1>
  <h3>Uangmu, Lebih Terarah.</h3>
  <p><strong>Allowance Management & Spending Decision Support</strong></p>
  <p>Catat uang saku. Kenali ritme pengeluaran. Uji keputusan sebelum bertindak.</p>

  <p>
    <a href="https://sakuva-web-prod.vercel.app/"><strong>Buka SAKUVA Web</strong></a>
    ·
    <a href="https://sakuva-web-prod.vercel.app/tim-pengembang">Tim Pengembang</a>
  </p>

  <p>
    <img alt="Flutter" src="https://img.shields.io/badge/Flutter-Android-02569B?logo=flutter&logoColor=white" />
    <img alt="Next.js" src="https://img.shields.io/badge/Next.js-Web-000000?logo=nextdotjs&logoColor=white" />
    <img alt="FastAPI" src="https://img.shields.io/badge/FastAPI-Backend-009688?logo=fastapi&logoColor=white" />
    <img alt="Supabase" src="https://img.shields.io/badge/Supabase-PostgreSQL%20%26%20Auth-3FCF8E?logo=supabase&logoColor=white" />
  </p>
</div>

---

## Masalah yang ingin diselesaikan

Uang saku sering tidak habis dalam satu transaksi besar. Pengeluaran kecil yang berulang bisa bergerak lebih cepat daripada perkiraan, sementara pengguna baru menyadarinya ketika saldo mulai menipis.

Aplikasi pencatat keuangan membantu menjawab *uang digunakan untuk apa*. SAKUVA ingin membantu pengguna melangkah lebih jauh: **apakah ritme pengeluaran saat ini masih masuk akal untuk sisa periode, dan apa dampak keputusan berikutnya?**

## Cara kerja produk

SAKUVA dibangun di sekitar satu alur:

`Catat → Konfirmasi → Pahami → Perkirakan → Uji keputusan`

1. **Catat** pemasukan, pengeluaran, dan anggaran dalam Rupiah.
2. **Konfirmasi** status pencatatan harian agar hari tanpa belanja tidak disamakan dengan hari yang belum dicatat.
3. **Pahami** sinyal perilaku dari Ritme Saku.
4. **Perkirakan** arah arus kas jangka pendek melalui Prediksi Saku ketika data mencukupi.
5. **Uji** keputusan pembelian atau target tabungan melalui What If? tanpa mengubah transaksi aktual.

Di Android, Prediksi Saku berada sebagai langkah lanjutan dari Ritme Saku. Beranda tidak lagi dipenuhi pintasan menuju modul yang jarang digunakan.

## Fitur inti

| Fitur | Fungsi produk |
|---|---|
| **Transaksi & Anggaran** | Fondasi data untuk mencatat pemasukan, pengeluaran, dan batas rencana pengeluaran. |
| **Tracking Harian** | Membedakan pencatatan lengkap, tidak ada pengeluaran yang dikonfirmasi, ringkasan harian, belum lengkap, dan belum diketahui. |
| **Ritme Saku** | Tiga sinyal berbasis aturan yang dapat dijelaskan: anggaran terlampaui, laju pengeluaran tinggi, dan lonjakan pengeluaran kategori. |
| **Prediksi Saku** | Estimasi tren 7 hari berdasarkan rata-rata bergerak pengeluaran terkonfirmasi; membutuhkan minimal 5 hari terkonfirmasi dan menampilkan kualitas data. |
| **What If?** | Simulasi pembelian, penghematan, dan target tabungan dengan pemisahan data aktual, asumsi, dan estimasi. Simulasi tidak mengubah saldo atau transaksi. |

### Antarmuka produk

Contoh tangkapan layar Android dari perangkat uji. Angka pada gambar menggunakan data demonstrasi, bukan data pengguna nyata.

<p align="center">
  <img src="docs/exhibition/assets/01-beranda.png" alt="SAKUVA Android — Beranda" width="260" />
  <img src="docs/exhibition/assets/03-anggaran.png" alt="SAKUVA Android — Anggaran" width="260" />
  <img src="docs/exhibition/assets/04-insight.png" alt="SAKUVA Android — Insight" width="260" />
</p>

<p align="center">
  <sub>Web portal: <a href="https://sakuva-web-prod.vercel.app/">sakuva-web-prod.vercel.app</a></sub>
</p>

## Apa yang membuat SAKUVA berbeda — dan apa yang belum terbukti

Arah diferensiasi yang sedang diuji bukan jumlah fitur. Fokusnya adalah hubungan antara:
- sinyal pengeluaran yang menjelaskan aturan dan ambangnya;
- prediksi yang dibatasi kualitas data;
- simulasi keputusan yang tidak mengubah data aktual.

Ini adalah **hipotesis diferensiasi**, bukan klaim keunggulan yang telah dibuktikan lewat studi kompetitif atau pilot pengguna.

## Status produk

**Functional product / pre-pilot.**

SAKUVA memiliki aplikasi Android, portal web, backend API, autentikasi, dan database yang telah dikembangkan untuk demonstrasi dan pengujian teknis. Namun, validasi pengguna eksternal, retensi 30 hari, akurasi prediksi di kondisi nyata, kesediaan membayar, dan product-market fit belum terbukti.

Rencana terdekat adalah pilot terbatas dengan mahasiswa berusia 18 tahun ke atas. Partisipasi pengguna di bawah 18 tahun memerlukan peninjauan persetujuan dan perlindungan data yang sesuai.

Fitur Financial Health Check, Scenario Lab, dan Learning Companion dipertahankan dalam kode tetapi tidak dipromosikan sebagai alur utama sampai ada bukti penggunaan. What If? menjadi satu-satunya simulasi keputusan yang dipromosikan; Scenario Lab tidak lagi ditautkan dari Beranda, Anggaran, atau What If?. Integrasi rekening bank, dompet digital, pembayaran, dan Safe-to-Spend otomatis bukan kapabilitas yang sedang ditawarkan.

## Prinsip data dan kepercayaan

- Nominal disimpan dan dihitung sebagai integer Rupiah.
- Hari berstatus `INCOMPLETE` atau `UNKNOWN` tidak dianggap sebagai pengeluaran Rp0.
- Data aktual, asumsi pengguna, dan estimasi selalu dibedakan.
- Prediksi tidak ditampilkan sebagai kepastian.
- Portal admin tidak menyediakan akses ke transaksi atau saldo individual.
- SAKUVA bukan bank, dompet digital, layanan kredit, atau penasihat investasi.

## Teknologi

| Lapisan | Teknologi |
|---|---|
| Android | Flutter / Dart |
| Web | Next.js / React / TypeScript |
| Backend | Python / FastAPI |
| Database & Auth | Supabase / PostgreSQL / Supabase Auth |

## Menjalankan project secara lokal

### Prasyarat
- Flutter SDK dan Dart yang sesuai dengan `pubspec.yaml`
- Node.js dan npm
- Python sesuai dependency di `backend/`
- Project Supabase dan konfigurasi environment lokal

### Clone repository

```bash
git clone https://github.com/FamosKS/SAKUVA.git
cd SAKUVA
git checkout feature/f1-03-database-foundation
```

### Android

```bash
flutter pub get
flutter run
```

### Web

```bash
cd frontend
npm install
npm run dev
```

### Backend

Dari direktori `backend/`, siapkan virtual environment dan dependency sesuai file project, lalu jalankan:

```bash
python -m uvicorn app.main:app --reload --host 127.0.0.1 --port 8000
```

Gunakan konfigurasi environment lokal. Jangan commit token, password, signing key, atau kredensial produksi.

## Tim

| Nama | NIM | Program Studi | Kontribusi |
|---|---:|---|---|
| **Famos Kinlyvent Sarumaha** | 24343034 | Informatika | Perencanaan, UI/UX, aplikasi Android dan web, backend, database, integrasi, pengujian, dan debugging. |
| **Muhammad Zahran** | 24343077 | Informatika | Diskusi kebutuhan, masukan fitur dan pengalaman pengguna, serta dukungan evaluasi dan pengujian. |

Lihat [Tim Pengembang SAKUVA](https://sakuva-web-prod.vercel.app/tim-pengembang).

## Dokumen strategi

Arah produk, prioritas fitur, dan rencana validasi dicatat di [Lean Product Pivot — December 2026](docs/product/LEAN_PRODUCT_PIVOT_DEC2026.md).

---

<div align="center">
  <strong>SAKUVA — Uangmu, Lebih Terarah.</strong>
  <p>Less feature sprawl. More useful financial decisions.</p>
</div>
