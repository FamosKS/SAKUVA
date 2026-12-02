**BRD | BUSINESS REQUIREMENTS** 



## **BRD** 

# **Business Requirements Document** 

Dasar kebutuhan bisnis, sasaran pengguna, manfaat, batasan, dan keberhasilan produk. 



<!-- Start of picture text -->
Versi dokumen BRD v1.2<br>Tanggal 1 Desember 2026<br>Status Baseline v1.2 — Sinkronisasi PH-05 Wave 0 (Plan 014 Rev 1)<br>Durasi proyek 6 minggu<br>Platform Android, web responsif, dashboard admin<br>Target pengguna Remaja dan mahasiswa awal usia 17–20 tahun<br>Nama aplikasi SAKUVA<br>Tagline Uangmu, Lebih Terarah.<br><!-- End of picture text -->

_Brand: SAKUVA  |  Tagline: “Uangmu, Lebih Terarah.”_ 

## **Panduan isi dokumen** 

1. Ringkasan eksekutif dan konteks bisnis 

2. Masalah, peluang, dan proposisi nilai 

3. Target pengguna dan pemangku kepentingan 

4. Tujuan bisnis dan indikator keberhasilan 

5. Ruang lingkup dan batasan 

6. Kebutuhan bisnis dan aturan operasional 

7. Model nilai produk dan diferensiasi 

8. Risiko, asumsi, dan dependensi 

9. Rencana validasi dan penerimaan bisnis 

SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 1 

**BRD | BUSINESS REQUIREMENTS** 

## **1. Ringkasan eksekutif** 

SAKUVA adalah platform pengelolaan uang saku dan edukasi keuangan pribadi untuk remaja dan mahasiswa awal usia 17–20 tahun. Produk menggabungkan aplikasi Android sebagai kanal penggunaan utama, website responsif untuk pengguna, dashboard admin, backend terpusat, dan database bersama. 

Fokus bisnis produk bukan menggantikan mobile banking atau menjadi alat transaksi. Produk membantu pengguna menjawab pertanyaan yang lebih berorientasi pada keputusan: berapa batas pengeluaran yang wajar, apakah uang berpotensi cukup sampai periode berikutnya, pola pengeluaran apa yang perlu diperhatikan, dan tindakan apa yang dapat dipertimbangkan. 

Nilai pembeda utama dibangun melalui dua kapabilitas: (1) Financial Behavior Intelligence Engine berbasis aturan yang dapat dikonfigurasi; dan (2) Predictive Cashflow & Budget Forecasting berbasis Moving Average serta perbandingan tren pengeluaran. Edukasi finansial menjadi pendamping kontekstual terhadap temuan analisis. 

#### **Pernyataan nilai produk** 

SAKUVA mengubah catatan uang saku menjadi analisis perilaku, proyeksi kondisi keuangan, dan panduan belajar yang dapat ditindaklanjuti. Produk tidak melakukan transaksi, tidak mengakses rekening, dan tidak menjanjikan prediksi yang pasti. 

## **2. Konteks bisnis dan latar belakang** 

Pengguna usia 17–20 tahun mulai mengambil keputusan keuangan secara mandiri, tetapi sumber dana mereka umumnya masih terbatas dan dapat diterima secara harian, mingguan, bulanan, atau tidak teratur. Mereka perlu membagi uang untuk kebutuhan rutin, transportasi, makanan, kegiatan sosial, hiburan, dan tabungan. 

Mobile banking membantu pengguna melihat saldo dan transaksi pada rekening yang bersangkutan. Namun, produk ini mengambil posisi berbeda: membantu pengguna menggabungkan gambaran uang saku lintas sumber secara manual, menetapkan batas pengeluaran, memahami laju penggunaan anggaran, serta memproyeksikan kondisi sampai akhir periode. Produk tidak mengklaim bahwa semua mobile banking tidak memiliki fitur analisis; diferensiasi harus dibuktikan melalui pengalaman yang berfokus pada uang saku dan keputusan harian. 

### **2.1 Kondisi yang ingin diperbaiki** 

- Pengguna tidak selalu mengetahui berapa batas pengeluaran harian yang aman setelah kebutuhan dan alokasi prioritas diperhitungkan. 

- Pengguna dapat terlambat menyadari bahwa pengeluaran suatu kategori bergerak lebih cepat daripada waktu periode berjalan. 

- Pengguna sulit memperkirakan apakah saldo yang tersedia cukup sampai uang saku berikutnya. 

- Pencatatan transaksi yang memerlukan banyak langkah menimbulkan beban penggunaan dan berisiko ditinggalkan. 

- Edukasi finansial yang terpisah dari kondisi aktual pengguna berisiko terasa umum dan kurang relevan. 

### **2.2 Pernyataan masalah bisnis** 

Belum ada pengalaman produk yang divalidasi untuk segmen pilot yang menghubungkan pencatatan uang saku berfriksi rendah, analisis perilaku yang dapat dijelaskan, prediksi pengeluaran, dan edukasi kontekstual dalam satu alur sederhana. Proyek ini bertujuan membangun dan menguji pengalaman tersebut dalam waktu enam minggu. 

## **3. Target pengguna dan pemangku kepentingan** 

### **3.1 Target pengguna utama** 

Remaja dan mahasiswa awal usia 17–20 tahun, terutama pelajar SMA/SMK dan mahasiswa semester awal yang mengandalkan uang saku atau pemasukan terbatas dan perlu mengatur uang sampai periode penerimaan berikutnya. 

|**Segmen**|**Karakteristik**|**Kebutuhan utama**|
|---|---|---|
|Pelajar SMA/SMK, 17–18 tahun|Uang saku dapat diterima harian/mingguan;<br>transaksi harian sederhana; sebagian<br>pengguna masih di bawah 18 tahun.|Cara cepat mencatat uang saku,<br>pengeluaran, dan batas penggunaan harian.|



SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 2 

**BRD | BUSINESS REQUIREMENTS** 

|**Segmen**|**Karakteristik**|**Kebutuhan utama**|
|---|---|---|
|Mahasiswa awal, 18–20 tahun|Uang saku atau kiriman dapat diterima<br>bulanan/tidak teratur; lebih banyak kategori<br>pengeluaran dan mobilitas.|Penganggaran per kategori, proyeksi saldo,<br>serta pemantauan tren.|



### **3.2 Pemangku kepentingan** 

|**Stakeholder**|**Kepentingan / tanggung jawab**|
|---|---|
|Pengguna|Mencatat pemasukan/pengeluaran, mengatur anggaran, membaca<br>insight dan materi edukasi.|
|Administrator konten|Mengelola panduan kontekstual, pemetaan konteks aturan/forecast,<br>tautan aksi internal, dan publikasi konten edukasi (tanpa kuis).|
|Administrator sistem|Mengelola akun admin, parameter rule yang diizinkan, dan statistik<br>agregat.|
|Tim pengembang|Membangun Android, web, backend, database, pengujian, dan<br>deployment.|
|Pembimbing / penyelenggara event|Menilai relevansi masalah, implementasi teknologi, manfaat, dan<br>kualitas demonstrasi.|
|Orang tua/wali atau institusi terkait|Terlibat pada mekanisme persetujuan yang relevan untuk<br>pemrosesan data pengguna di bawah 18 tahun.|



## **4. Tujuan bisnis dan indikator keberhasilan** 

|**ID**|**Tujuan bisnis**|**Indikator awal**|
|---|---|---|
|BO-01|Membantu pengguna mencatat keuangan<br>dengan usaha minimal.|Pengguna dapat menyelesaikan quick input<br>dalam uji kegunaan; target awal median ≤10<br>detik untuk transaksi sederhana.|
|BO-02|Meningkatkan pemahaman terhadap laju<br>pengeluaran.|Pengguna mampu menjelaskan arti spending<br>pace dan status anggaran setelah melihat<br>insight.|
|BO-03|Memberi gambaran prospektif tentang<br>kecukupan uang.|Forecast menampilkan estimasi, kualitas<br>data, dan asumsi secara benar.|
|BO-04|Menghubungkan analisis dengan<br>pembelajaran finansial & dukungan keputusan.|Pengguna dapat membuka panduan kontekstual<br>yang relevan dengan kondisi/insight terdeteksi<br>dan menavigasi langsung ke fitur terkait (tanpa kuis).|
|BO-05|Menyediakan sistem terintegrasi untuk<br>demonstrasi event.|Android, web, backend, database, dan admin<br>dashboard menggunakan sumber data yang<br>sama.|



_Target numerik pilot merupakan hipotesis awal dan harus disesuaikan setelah pengujian. Contoh: 80% peserta mampu menyelesaikan tugas_ 

_utama tanpa bantuan; 70% memahami penjelasan insight; dan minimal 60% peserta menyelesaikan satu materi edukasi. Angka tersebut bukan klaim capaian sebelum pengujian dilakukan._ 

## **5. Ruang lingkup bisnis** 

### **5.1 Termasuk dalam MVP** 

- Aplikasi Android sebagai kanal utama pencatatan dan pemantauan keuangan. 

- Website responsif untuk akses pengguna dan dashboard admin. 

- Pencatatan pemasukan, pengeluaran, kategori, periode, dan anggaran. 

- Quick Expense Input dengan jumlah langkah minimal. 

- Smart Transaction Memory: template/shortcut dari transaksi yang sering digunakan; bukan deteksi transaksi otomatis. 

- Daily Check-in dan Daily Expense Summary untuk membantu pengguna yang lupa mencatat satu per satu. 

- Financial Data Completeness untuk menilai kelengkapan data harian. 

SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 3 

**BRD | BUSINESS REQUIREMENTS** 

- 

- 

- 

- 

- 

- Financial Behavior Intelligence Engine dengan threshold yang dapat dikonfigurasi. 

- Predictive Cashflow & Budget Forecasting menggunakan Moving Average dan perbandingan tren. 

- Ringkasan anggaran, Safe-to-Spend berbasis alokasi fleksibel, serta insight yang dapat dijelaskan. 

- Materi microlearning singkat dan panduan finansial kontekstual (“Belajar dari Pola”) dengan tautan aksi internal yang divalidasi (tanpa fitur kuis).

- Dashboard admin untuk mengelola panduan kontekstual, pemetaan konteks, parameter aturan yang diizinkan, audit log immutable, dan statistik agregat terlindungi privasi (`n >= 5` dan kontrol anti-differencing).

### **5.2 Di luar MVP**

- Fitur kuis (pertanyaan kuis, percobaan kuis, skor, atau rebranding “self-check”) secara menyeluruh berada di luar ruang lingkup produk PH-05.

- Integrasi otomatis rekening bank atau e-wallet, Open Banking, scraping aplikasi bank, atau pembacaan SMS transaksi. 

- Pembayaran, transfer dana, penyimpanan dana, atau layanan keuangan berizin. 

- OCR struk, voice transaction input, dan import statement otomatis. 

- Machine Learning/deep learning untuk personalisasi atau forecasting. 

- Generative AI financial advisor atau chatbot yang memberi rekomendasi finansial personal. 

- Media sosial, kompetisi antarpengguna, dan gamifikasi kompleks. 

- What-If Simulation kompleks; versi sederhana dapat menjadi prioritas tambahan hanya setelah fungsi inti stabil. 

## **6. Kebutuhan bisnis** 

|**ID**|**Kebutuhan bisnis**|**Prioritas**|
|---|---|---|
|BR-01|Pengguna dapat membuat profil dan<br>mengatur periode uang saku.|Must|
|BR-02|Pengguna dapat mencatat pemasukan dan<br>pengeluaran secara manual atau quick input.|Must|
|BR-03|Sistem menyediakan template transaksi<br>berulang dan saran kategori tanpa<br>menyimpan transaksi otomatis.|Must|
|BR-04|Pengguna dapat merekap pengeluaran harian<br>apabila tidak mencatat setiap transaksi.|Must|
|BR-05|Sistem membedakan hari lengkap, rekap<br>agregat, tidak ada pengeluaran, dan belum<br>diketahui.|Must|
|BR-06|Pengguna dapat membuat anggaran total/per<br>kategori untuk periode tertentu.|Must|
|BR-07|Sistem menganalisis penggunaan anggaran<br>berdasarkan aturan yang dikonfigurasi.|Must|
|BR-08|Sistem memproyeksikan pengeluaran dan<br>saldo serta membandingkan tren historis.|Must|
|BR-09|Sistem menjelaskan hasil analisis dengan<br>metrik dan asumsi yang terlihat.|Must|
|BR-10|Pengguna dapat mempelajari panduan singkat<br>kontekstual (“Belajar dari Pola”), mencatat<br>progres baca/selesai (`read`/`completed`), dan<br>mengakses tautan aksi internal fitur SAKUVA<br>tanpa kuis.|Must|
|BR-11|Admin dapat mengelola panduan kontekstual,<br>pemetaan konteks, threshold yang diizinkan<br>secara tervalidasi & teraudit, dan melihat<br>statistik agregat terlindungi privasi (`n >= 5`<br>& anti-differencing) tanpa akses transaksi<br>individual.|Must|
|BR-12|Pengguna dapat membuat target tabungan<br>dan simulasi pembelian lanjutan.|Should / setelah core stabil|



SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 4 

**BRD | BUSINESS REQUIREMENTS** 

## **7. Model nilai produk dan diferensiasi** 

|**Alternatif / sistem**|**Peran utama**|**Peran SAKUVA**|
|---|---|---|
|Mobile banking|Melihat saldo rekening dan menjalankan<br>transaksi pada penyedia bank terkait.|Tidak menggantikan transaksi bank;<br>membantu perencanaan dan evaluasi uang<br>saku lintas sumber yang dimasukkan<br>pengguna.|
|Aplikasi expense tracker|Mencatat dan mengelompokkan transaksi.|Menambahkan analisis laju anggaran,<br>proyeksi sampai akhir periode, dan edukasi<br>kontekstual untuk pengguna muda.|
|Konten edukasi finansial umum|Menyampaikan konsep dan pengetahuan.|Menghubungkan materi dengan pola atau<br>kebutuhan belajar yang terdeteksi dari<br>aktivitas pengguna.|



#### **Diferensiasi yang harus dibuktikan** 

Produk tidak boleh mengklaim bahwa fitur budgeting, grafik, atau analisis transaksi belum pernah ada di aplikasi lain. Keunggulan yang diuji adalah integrasi khusus pengelolaan uang saku: input berfriksi rendah, rule engine transparan, forecasting dengan kualitas data, dan edukasi yang kontekstual. 

## **8. Risiko, asumsi, dan dependensi** 

|**Risiko / asumsi**|**Dampak**|**Mitigasi**|
|---|---|---|
|Pengguna lupa atau malas mencatat<br>transaksi.|Data tidak lengkap; insight dan forecast<br>menurun kualitasnya.|Quick input, template transaksi, daily check-<br>in, rekap agregat, status kelengkapan data.|
|Pengguna menganggap template sebagai<br>transaksi otomatis.|Nominal atau transaksi yang salah tersimpan.|Template hanya mengisi saran; pengguna<br>mengonfirmasi nominal dan menyimpan<br>secara eksplisit.|
|Data historis belum cukup untuk forecasting.|Prediksi tidak stabil atau menyesatkan.|Minimum 5 dari 7 hari terkonfirmasi;<br>tampilkan INSUFFICIENT jika tidak<br>memenuhi.|
|Pengeluaran tidak rutin/outlier.|Moving Average dapat berubah drastis.|Tampilkan perbandingan tren, tandai outlier<br>sebagai informasi, jangan menyimpulkan<br>perilaku dari satu transaksi.|
|Scope melebar selama enam minggu.|Fitur inti tidak selesai.|Bekukan Must-have; voice, OCR, import, ML,<br>dan bank integration berada di luar MVP.|
|Pengguna usia 17 tahun.|Kebutuhan persetujuan dan privasi<br>tambahan.|Data minimization, privacy notice,<br>mekanisme persetujuan wali sesuai<br>ketentuan dan peninjauan institusi.|
|Admin mengakses detail transaksi pribadi.|Risiko privasi dan hilangnya kepercayaan.|Dashboard hanya statistik agregat; tidak ada<br>endpoint admin untuk transaksi individual.|



### **8.1 Asumsi proyek** 

- Durasi dari perencanaan teknis sampai demo adalah enam minggu. 

- Tim dapat membagi pekerjaan backend/database, Android, web/admin, dan QA secara paralel; ukuran tim belum ditetapkan dalam dokumen ini. 

- Seluruh transaksi pada MVP diinput atau dikonfirmasi pengguna; tidak ada integrasi rekening. 

- Aplikasi menggunakan Rupiah dan zona waktu Asia/Jakarta. 

- Kebutuhan dan threshold awal akan divalidasi dengan calon pengguna dan data pengujian. 

SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 5 

**BRD | BUSINESS REQUIREMENTS** 

## **9. Rencana validasi bisnis** 

|**Aktivitas**|**Target awal**|**Pertanyaan yang dijawab**|
|---|---|---|
|Wawancara pelajar|4–6 orang|Bagaimana uang saku diterima, dicatat, dan<br>dibagi?|
|Wawancara mahasiswa awal|4–6 orang|Bagaimana pengguna mengelola beberapa<br>kategori dan sumber uang?|
|Survei eksploratif|30–50 responden|Seberapa sering uang habis sebelum periode<br>berikutnya? Seberapa sering lupa mencatat?|
|Usability test|5–8 orang|Apakah quick input dan daily check-in mudah<br>dipahami?|
|Pilot penggunaan|Kelompok kecil selama 1–2 minggu jika<br>jadwal memungkinkan|Apakah pengguna kembali memakai produk<br>dan apakah insight dipahami?|



### **9.1 Pertanyaan validasi prioritas** 

10. Apakah pengguna merasa kesulitan mengetahui batas pengeluaran yang aman per hari? 

11. Apakah pengguna pernah kehabisan uang sebelum menerima uang saku berikutnya? 

12. Apakah pengguna bersedia mencatat transaksi secara manual jika prosesnya kurang dari 10 detik? 

13. Apakah template transaksi dan daily check-in mengurangi beban pencatatan? 

14. Apakah pengguna memahami bahwa angka forecast adalah estimasi yang bergantung pada kelengkapan data? 

## **10. Kriteria penerimaan bisnis** 

- Pengguna sasaran dapat menjelaskan manfaat aplikasi tanpa menyamakannya dengan mobile banking. 

- Pengguna dapat mencatat transaksi dengan quick input dan memperbaiki transaksi yang salah. 

- Pengguna dapat melihat insight dan memahami angka yang mendasarinya. 

- Pengguna dapat membedakan transaksi aktual, rekap harian, dan angka proyeksi. 

- Dashboard admin menunjukkan statistik kapabilitas/pembelajaran dan penggunaan secara agregat (`n >= 5` serta kontrol anti-differencing) tanpa ketergantungan kuis dan tanpa membuka detail transaksi individual.

- Tim dapat mendemonstrasikan alur lengkap dari input data sampai analisis dan forecast. 

## **11. Glosarium** 

|**Istilah**|**Definisi**|
|---|---|
|Quick Expense Input|Form singkat untuk mencatat pengeluaran dengan nominal dan<br>kategori minimum.|
|Transaction Template|Shortcut transaksi berulang yang hanya memberi saran dan tidak<br>menyimpan transaksi otomatis.|
|Daily Check-in|Konfirmasi pengguna tentang kelengkapan pencatatan pada suatu<br>tanggal.|
|Daily Summary|Rekap total pengeluaran harian ketika pengguna tidak mencatat<br>setiap transaksi secara rinci.|
|Behavior Engine|Modul aturan yang mendeteksi pola atau kondisi berdasarkan<br>parameter tertentu.|
|Forecast|Estimasi pengeluaran/saldo di masa depan berdasarkan histori dan<br>asumsi.|
|Safe-to-Spend|Batas pengeluaran fleksibel yang dihitung dari anggaran fleksibel<br>tersisa dibagi sisa hari.|



SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 6 

**BRD | BUSINESS REQUIREMENTS** 

## **12. Identitas merek dan arah brand SAKUVA** 

Nama aplikasi resmi untuk proyek ini adalah SAKUVA. Tagline: “Uangmu, Lebih Terarah.” Descriptor produk: Smart Allowance & Personal Finance Intelligence for Young People. 

SAKUVA diposisikan sebagai pendamping pengelolaan uang saku bagi pelajar dan mahasiswa awal. Merek tidak diposisikan sebagai bank digital, aplikasi pembayaran, atau pengganti mobile banking. 



_Referensi lockup logo variasi latar gelap dari brand board yang diberikan. Master vector (SVG) dan app icon final perlu diekspor/dirapikan sebelum rilis._ 

### **12.1 Makna dan kepribadian merek** 

- Simbol S merepresentasikan nama SAKUVA; bentuk kantong/dompet mengacu pada pengelolaan uang pribadi; panah naik melambangkan perkembangan dan keputusan finansial yang lebih terarah. 

- Kepribadian brand: intelligent, friendly, guiding, dan adaptive. Bahasa harus mudah dipahami, positif, dan tidak menghakimi pengguna. 

- Janji produk: membantu pengguna memahami pola pengeluaran, memperkirakan kecukupan uang sampai periode berikutnya, dan mengambil keputusan yang lebih terencana. 

SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 7 

**BRD | BUSINESS REQUIREMENTS** 

### **12.2 Palet warna** 

Warna UI netral seperti putih, off-white, abu lembut, dan border dapat digunakan sebagai warna pendukung; warna tersebut bukan warna inti logo. 

|**Token warna**|**HEX**|**Peran**|**Penggunaan**|
|---|---|---|---|
|**Deep Forest**|#143D35|Primary brand|Logo utama, navigasi, CTA<br>primer, heading penting.|
|**Fresh Mint**|#64D8A3|Secondary brand|Aksen, progres positif, status<br>keberhasilan; gunakan<br>kontras teks yang memadai.|
|**Warm Amber**|#F2B95E|Accent|Peringatan ringan, sorotan,<br>dan aksen kecil; bukan untuk<br>teks kecil di atas putih.|
|**Dark Neutral**|#172B27|Text / dark|Teks utama, ikon monokrom,<br>variasi logo satu warna.|



### **12.3 Batas penggunaan brand** 

- Logo pada brand board merupakan referensi visual raster. Jangan menganggap potongan gambar dalam dokumen ini sebagai master vector. Siapkan versi SVG/PNG transparan dan app icon khusus sebelum rilis. 

- Periksa keterbacaan simbol pada ukuran kecil, clear space, kontras, serta konsistensi bentuk antara primary logo, app icon, dark variation, dan monochrome. 

- Ketersediaan merek dagang, domain, username media sosial, dan nama aplikasi pada store belum dinyatakan lolos pemeriksaan. Verifikasi sebelum publikasi resmi. 

- Hindari klaim bahwa SAKUVA mengetahui seluruh transaksi otomatis, menjamin uang cukup, atau memberikan nasihat keuangan profesional. 

Catatan revisi v1.1: memperbarui nama produk dari nama kerja menjadi SAKUVA serta menambahkan tagline, arah logo, palet warna, dan batas penggunaan brand. 

Catatan revisi v1.2 (1 Desember 2026 — Plan 014 Rev 1 Wave 0): menyelaraskan cakupan bisnis PH-05 menjadi Financial Capability & Decision Support (`P5-D01` Option B, `P5-D02`–`P5-D05`, `P5-D06` `NOT FINAL`, `P5-D07`–`P5-D09`, `C-01`–`C-06`), menghapus fitur kuis secara menyeluruh dari ruang lingkup MVP, menjaga `BR-12` (`FUT-01`/`FUT-02`) di luar MVP inti, serta mempertahankan kedua governance gate analitik (Rate Limiting & Access Auditing) berstatus `DEFERRED`. Sinkronisasi dokumen ini bukan otorisasi implementasi PH-05.

SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 8 

