**PRD | PRODUCT REQUIREMENTS** 



## **PRD** 

# **Product Requirements Document** 

Spesifikasi perilaku produk, kebutuhan pengguna, fitur MVP, acceptance criteria, dan metrik. 

|**Versi dokumen**|PRD v1.2|
|---|---|
|**Tanggal**|10 November 2026|
|**Status**|Baseline v1.2 — Supabase Auth dan Supabase PostgreSQL|
|**Durasi proyek**|6 minggu|
|**Platform**|Android, web responsif, dashboard admin|
|**Target pengguna**|Remaja dan mahasiswa awal usia 17–20 tahun|
|**Nama aplikasi**|SAKUVA|
|**Tagline**|Uangmu, Lebih Terarah.|



_Brand: SAKUVA  |  Tagline: “Uangmu, Lebih Terarah.”_ 

## **Panduan isi dokumen** 

1. Ringkasan dan visi produk 

2. Target pengguna, persona, dan pekerjaan pengguna 

3. Prinsip produk dan pengalaman utama 

4. User journey 

5. Functional requirements dan prioritas MVP 

6. Aturan bisnis dan perilaku sistem 

7. Edukasi finansial dan personalisasi 

8. Dashboard admin 

9. Non-functional requirements 

10. Metrik produk, acceptance criteria, dan release scope 

SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 1 

**PRD | PRODUCT REQUIREMENTS** 

## **1. Ringkasan produk** 

SAKUVA adalah platform pengelolaan uang saku dan edukasi finansial untuk remaja dan mahasiswa awal usia 17–20 tahun. Android menjadi kanal utama; website responsif menyediakan portal pengguna dan dashboard admin. Identitas dan sesi pengguna dikelola Supabase Auth, sedangkan data aplikasi disimpan pada Supabase PostgreSQL. FastAPI tetap menjadi lapisan API dan business logic untuk validasi, financial intelligence, dan forecasting. Data domain diakses melalui FastAPI dan Supabase Data API menggunakan access token pengguna agar kebijakan Row Level Security (RLS) tetap berlaku. 

#### **Product positioning** 

Aplikasi pendamping pengelolaan uang saku yang membantu pengguna memahami pola pengeluaran, memperkirakan kecukupan uang sampai periode berikutnya, dan mengambil keputusan lebih terencana. Aplikasi bukan mobile banking, bukan alat pembayaran, dan bukan penasihat keuangan profesional. 

### **1.1 Tujuan produk** 

- Mengurangi friksi pencatatan pemasukan dan pengeluaran. 

- Membantu pengguna menyusun dan memantau anggaran uang saku. 

- Mendeteksi kondisi pengeluaran melalui Financial Behavior Intelligence Engine. 

- Memproyeksikan pengeluaran dan saldo melalui Predictive Cashflow & Budget Forecasting. 

- Menghubungkan insight dengan edukasi finansial yang relevan. 

- Memberikan informasi kualitas data agar pengguna tidak salah memahami hasil analisis. 

## **2. Target pengguna dan persona** 

|**Persona**|**Kebutuhan**|**Kendala penggunaan**|
|---|---|---|
|Pelajar SMA/SMK (17–18)|Mengatur uang saku harian/mingguan,<br>makanan, transportasi, kebutuhan sekolah,<br>dan tabungan.|Dapat menerima uang secara bertahap;<br>sebagian pengguna masih di bawah 18 tahun;<br>pencatatan harus sangat sederhana.|
||Mengatur uang bulanan/kiriman, biaya|Kategori pengeluaran beragam; jadwal|
|Mahasiswa awal (18–20)|makan, transportasi, tugas, hiburan, dan<br>kebutuhan pribadi.|penerimaan dan pengeluaran tidak selalu<br>tetap.|



### **2.1 Jobs to be Done** 

- Ketika menerima uang saku, saya ingin membagi uang ke kebutuhan dan anggaran agar uang cukup sampai periode berikutnya. 

- Ketika membayar sesuatu, saya ingin mencatat transaksi dengan cepat agar tidak lupa dan tidak merasa repot. 

- Ketika saya lupa mencatat beberapa transaksi, saya ingin melakukan rekap harian agar gambaran pengeluaran tetap dapat diperbarui. 

- Ketika pengeluaran bergerak lebih cepat daripada waktu periode, saya ingin diberi tahu beserta alasannya. 

- Ketika saya ingin mengetahui apakah uang akan cukup, saya ingin melihat proyeksi yang jelas dan mengetahui kualitas datanya. 

- Ketika sistem menemukan pola yang perlu diperhatikan, saya ingin memperoleh materi singkat yang relevan. 

## **3. Prinsip produk dan pengalaman utama** 

|**Prinsip**|**Implikasi desain**|
|---|---|
|Low-friction tracking|Quick input, field minimum, template transaksi, dan daily check-in.|
|User-confirmed data|Template tidak pernah dianggap sebagai transaksi aktual sebelum<br>dikonfirmasi pengguna.|
|Transparent intelligence|Setiap insight menampilkan rule/indikator, nilai aktual, threshold, dan<br>penjelasan.|



SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 2 

**PRD | PRODUCT REQUIREMENTS** 

|**Prinsip**|**Implikasi desain**|
|---|---|
|Forecast humility|Forecast selalu diberi label estimasi dan disertai data quality serta<br>asumsi.|
|Learning in context|Materi ditawarkan setelah pola terdeteksi, bukan hanya sebagai<br>katalog artikel.|
|Privacy by design|Data transaksi hanya terlihat oleh pemiliknya; admin menerima<br>statistik agregat.|



## **4. User journey** 

### **4.1 Onboarding dan setup periode** 

11. Pengguna membuat akun dan menyelesaikan informasi privasi/persetujuan yang relevan. 

12. Pengguna memilih periode pengelolaan uang (contoh: mingguan atau bulanan). 

13. Pengguna memasukkan saldo awal atau uang saku yang tersedia. 

14. Pengguna membuat anggaran total dan/atau anggaran kategori. 

15. Pengguna masuk ke dashboard yang menampilkan saldo, pengeluaran, anggaran, dan status pencatatan. 

### **4.2 Quick expense dan transaction memory** 

16. Pengguna membuka tombol tambah pengeluaran. 

17. Sistem menampilkan nominal, kategori, dan template transaksi terakhir/sering digunakan sebagai shortcut. 

18. Pengguna memasukkan atau mengubah nominal, memilih kategori, dan dapat menambahkan nama/catatan opsional. 

19. Pengguna menekan simpan secara eksplisit. 

20. Sistem menyimpan transaksi dan dapat memperbarui template/frekuensi penggunaan berdasarkan transaksi yang dikonfirmasi. 

#### **Batas kemampuan sistem** 

Sistem tidak mengetahui bahwa pengguna membeli ayam geprek atau steak tanpa input pengguna atau sumber transaksi yang sah. Transaction Memory hanya menyarankan template, nominal terakhir, nama, dan kategori; pengguna tetap wajib mengonfirmasi transaksi baru. 

### **4.3 Daily check-in dan rekap pengeluaran** 

21. Pada waktu pengingat pilihan pengguna, sistem dapat meminta konfirmasi kelengkapan pencatatan hari tersebut. 

22. Pengguna memilih: pencatatan detail lengkap; tidak ada pengeluaran; ada pengeluaran yang belum dirinci sehingga akan memasukkan total rekap; atau belum dapat mengonfirmasi. 

23. Jika pengguna memasukkan rekap total, sistem menyimpan satu catatan DAILY_SUMMARY untuk tanggal tersebut. 

24. Satu tanggal tidak boleh dihitung ganda melalui gabungan transaksi detail dan summary. Untuk beralih dari summary ke detail, pengguna harus mengganti summary dengan transaksi rinci atau menggunakan alur konversi yang aman. 

### **4.4 Behavior insight dan forecast** 

25. Sistem menganalisis penggunaan anggaran, spending pace, dan perubahan kategori jika data memenuhi syarat. 

26. Sistem menampilkan status, metrik yang memicu rule, dan saran tindakan. 

27. Sistem menghitung Moving Average dari hari-hari yang telah dikonfirmasi. 

28. Sistem membandingkan moving average periode berjalan dan periode pembanding. 

29. Sistem menampilkan proyeksi pengeluaran dan saldo akhir periode disertai data quality. 

## **5. Functional requirements dan prioritas MVP** 

Prioritas: P0 = wajib untuk MVP; P1 = dikerjakan bila core sudah stabil; P2 = di luar enam minggu. 

SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 3 

**PRD | PRODUCT REQUIREMENTS** 

|**ID**|**Fitur / requirement**|**Deskripsi dan acceptance**<br>**criteria**|**Prioritas**|
|---|---|---|---|
|FR-01|Registrasi & login|Registrasi, login, logout,<br>pemulihan sesi, dan refresh<br>token dikelola Supabase Auth<br>melalui SDK resmi Flutter dan<br>Next.js. FastAPI memverifikasi<br>access token Supabase; tidak<br>ada password disimpan pada<br>tabel aplikasi dan tidak ada<br>token aplikasi buatan sendiri.|P0|
|FR-02|Profil & consent|Menyimpan profil minimum,<br>status persetujuan, versi<br>pemberitahuan, serta<br>mekanisme relevan bagi<br>pengguna di bawah 18 tahun.|P0|
|FR-03|Financial period|Pengguna dapat membuat<br>periode, tanggal mulai/akhir, dan<br>saldo awal. Periode pengguna<br>tidak tumpang tindih pada akun<br>utama.|P0|
|FR-04|Income tracking|Pengguna dapat menambah,<br>melihat, mengubah, dan<br>menghapus pemasukan<br>miliknya.|P0|
|FR-05|Expense tracking|Pengguna dapat menambah,<br>melihat, mengubah, dan<br>menghapus pengeluaran<br>miliknya.|P0|
|FR-06|Quick Expense Input|Form pengeluaran cukup<br>memerlukan nominal dan<br>kategori; tanggal otomatis dan<br>catatan opsional.|P0|
|FR-07|Transaction Memory|Sistem menampilkan<br>template/recent/frequent<br>transactions. Nilai hanya menjadi<br>saran dan harus dikonfirmasi<br>pengguna.|P0|
|FR-08|Daily Check-in|Pengguna dapat mengonfirmasi<br>COMPLETE, NO_SPENDING,<br>DAILY_SUMMARY, atau<br>INCOMPLETE. Tidak ada status<br>otomatis dianggap nol.|P0|
|FR-09|Daily Summary|Pengguna dapat memasukkan<br>total pengeluaran harian agregat<br>ketika tidak mengingat detail;<br>sistem mencegah double<br>counting.|P0|
|FR-10|Categories|Pengguna dapat memilih kategori<br>bawaan dan kategori khusus; tipe<br>kategori harus sesuai dengan<br>pemasukan/pengeluaran.|P0|
|FR-11|Budget Management|Pengguna dapat mengatur<br>anggaran per kategori/periode<br>dan melihat realisasi.|P0|
|FR-12|Financial Dashboard|Menampilkan saldo tersedia,<br>total income/expense,<br>pemakaian anggaran, dan status<br>data.|P0|



SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 4 

**PRD | PRODUCT REQUIREMENTS** 

|**ID**|**Fitur / requirement**|**Deskripsi dan acceptance**<br>**criteria**|**Prioritas**|
|---|---|---|---|
|FR-13|Behavior Engine|Menjalankan configurable rules:<br>over-budget, high spending pace,<br>dan category spending spike jika<br>data cukup.|P0|
|FR-14|Insight Detail|Setiap insight menampilkan<br>kondisi, metrik, threshold,<br>periode, waktu analisis, dan<br>rekomendasi.|P0|
|FR-15|Forecast Engine|Menghitung SMA 7 hari, trend<br>current vs previous window,<br>proyeksi pengeluaran, proyeksi<br>saldo, dan cash runway bila<br>valid.|P0|
|FR-16|Data Quality|Menampilkan<br>HIGH/MEDIUM/LOW/INSUFFICIE<br>NT berdasarkan kelengkapan hari<br>terkonfirmasi.|P0|
|FR-17|Safe-to-Spend|Menampilkan rata-rata batas<br>pengeluaran harian dari anggaran<br>fleksibel yang ditetapkan<br>pengguna dan sisa hari.|P0 sederhana|
|FR-18|Microlearning|Admin dapat mengelola<br>artikel/materi singkat; pengguna<br>dapat membaca konten dasar.|P0|
|FR-19|Quiz|Pengguna dapat menjawab 3–5<br>soal per materi dan melihat hasil<br>setelah submit.|P0 sederhana|
|FR-20|Contextual learning|Insight dapat memetakan<br>rule_key ke materi yang relevan<br>menggunakan pemetaan aturan.|P0 sederhana|
|FR-21|Admin content|Admin dapat membuat,<br>mengubah, mempublikasikan,<br>dan mengarsipkan materi serta<br>kuis.|P0|
|FR-22|Admin rules|Admin berwenang dapat<br>melihat/mengubah parameter<br>rule yang diperbolehkan; setiap<br>perubahan diaudit dan divalidasi.|P0|
|FR-23|Admin analytics|Admin melihat agregat pengguna,<br>aktivitas pembelajaran,<br>penggunaan fitur, dan kualitas<br>data secara agregat.|P0|
|FR-24|Savings goal|Pengguna membuat target<br>tabungan dan mencatat<br>kontribusi.|P1|
|FR-25|What-if purchase simulation|Pengguna memasukkan nilai<br>pembelian hipotetis untuk<br>melihat estimasi dampak<br>terhadap proyeksi saldo.|P1|
|FR-26|Voice/OCR/import|Input suara, scan struk, atau<br>import statement.|P2|
|FR-27|Bank/e-wallet integration|Integrasi transaksi otomatis dari<br>penyedia keuangan.|P2|



SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 5 

**PRD | PRODUCT REQUIREMENTS** 

## **6. Aturan bisnis dan perilaku sistem** 

|**Area**|**Aturan**|
|---|---|
|Saldo tersedia|Opening balance + total income - total expense. Jika savings<br>contribution belum menjadi transaksi terpisah pada MVP, jangan<br>mengurangi saldo dua kali.|
|Anggaran|Budget utilization = actual expense kategori / budget kategori. Budget<br>nol atau tidak ada tidak boleh menghasilkan pembagian.|
|Spending pace|Bandingkan spending ratio dengan time ratio; gunakan threshold yang<br>dapat dikonfigurasi dan periode minimum yang telah berjalan.|
|Transaction template|Template tidak menghasilkan transaksi aktual. Nominal dan kategori<br>dapat diedit dan harus disimpan melalui konfirmasi eksplisit.|
|Daily tracking|Tanggal tanpa konfirmasi berstatus UNKNOWN, bukan zero expense.|
|Daily summary|Satu hari menggunakan mode DETAIL atau SUMMARY. Kedua mode<br>tidak boleh dihitung bersamaan.|
|Forecast window|Gunakan tujuh hari kalender yang sudah lengkap sebelum tanggal<br>analisis; minimal lima hari dikonfirmasi.|
|Forecast trend|Bandingkan current 7-day window dengan previous 7-day window.<br>Jika baseline sebelumnya nol, trend persentase tidak dihitung.|
|Forecast output|Selalu beri label estimasi, tanggal perhitungan, kualitas data, dan<br>asumsi tidak ada pemasukan masa depan yang belum dicatat.|
|Admin privacy|Admin tidak dapat membuka rincian transaksi, saldo individual,<br>deskripsi transaksi, atau riwayat belanja pengguna.|



## **7. Edukasi finansial** 

Edukasi menggunakan pendekatan microlearning dan contextual learning. Konten awal berorientasi pada masalah yang dekat dengan uang saku, bukan materi produk investasi atau pinjaman. 

|**Media**|**Implementasi MVP**|**Contoh**|
|---|---|---|
|Microlearning|Artikel singkat, ilustrasi, contoh kasus,<br>estimasi waktu baca 2–3 menit.|Membuat anggaran mingguan; kebutuhan vs<br>keinginan; kebiasaan menabung.|
|Contextual learning|Pemetaan rule_key ke modul edukasi.|HIGH_SPENDING_PACE -> materi<br>mengendalikan pengeluaran.|
|Interactive quiz|3–5 soal pilihan ganda per materi; jawaban<br>benar dan penjelasan ditampilkan setelah<br>submit.|Kuis tentang alokasi uang saku.|
|Action link|Tautan dari materi ke fitur anggaran atau<br>pencatatan.|Setelah belajar budgeting, pengguna<br>diarahkan membuat anggaran.|



Katalog materi awal dapat mencakup: mengenali pemasukan/pengeluaran, membuat anggaran uang saku, kebutuhan vs keinginan, mengendalikan pengeluaran, menabung secara terencana, serta memahami perbedaan saldo dan proyeksi. 

## **8. Dashboard admin** 

- Overview: jumlah akun, pengguna aktif, penggunaan fitur, dan progres belajar secara agregat. 

- Content management: modul, pelajaran, kuis, status publikasi. 

- Rule configuration: threshold, status aktif/nonaktif, versi, dan riwayat perubahan. 

- Aggregate analytics: kategori insight yang paling sering muncul dan status kualitas data secara agregat; hindari tampilan yang memungkinkan identifikasi pengguna. 

- Audit log: mencatat perubahan admin terhadap konten dan parameter. 

SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 6 

**PRD | PRODUCT REQUIREMENTS** 

## **9. Non-functional requirements** 

|**ID**|**Persyaratan**|**Target / kriteria**|
|---|---|---|
|NFR-01|Security|Supabase Auth, verifikasi JWT pada<br>FastAPI, RLS pada seluruh tabel public<br>yang terekspos, validasi input, RBAC, rate<br>limit endpoint sensitif, dan isolasi data<br>antar pengguna.|
|NFR-02|Privacy|Data minimization, privacy notice,<br>persetujuan sesuai kebutuhan,<br>akses/koreksi/penghapusan berdasarkan<br>prosedur yang berlaku.|
|NFR-03|Performance|Target uji awal: API p95 ≤1,5 detik pada beban<br>pilot; forecast satu pengguna ≤2 detik pada<br>dataset pilot.|
|NFR-04|Consistency|Android dan web membaca backend dan<br>database yang sama; saldo dan laporan<br>harus konsisten.|
|NFR-05|Reliability|Kegagalan engine tidak boleh merusak atau<br>menghapus transaksi.|
|NFR-06|Usability|Quick input transaksi sederhana ditargetkan<br>dapat diselesaikan dalam median ≤10 detik<br>pada uji kegunaan.|
|NFR-07|Compatibility|Browser modern, web responsif, Android<br>sesuai minimum OS yang diputuskan pada<br>implementasi.|
|NFR-08|Maintainability|Dokumentasi API, Supabase CLI<br>migrations, automated tests untuk RLS<br>dan business logic, serta pemisahan<br>UI/API/business logic. Tidak menggunakan<br>Alembic sebagai migration kedua.|



## **10. Metrik produk dan acceptance criteria** 

|**Metrik**|**Definisi**|**Target pilot awal**|
|---|---|---|
|Quick-entry completion|Persentase pengguna uji yang sukses<br>menyimpan transaksi tanpa bantuan.|≥80%|
|Quick-entry time|Waktu median menyelesaikan quick input<br>transaksi sederhana.|≤10 detik|
|Insight comprehension|Peserta mampu menjelaskan arti satu insight<br>dan metrik pemicunya.|≥70%|
|Forecast comprehension|Peserta dapat membedakan saldo aktual dan<br>saldo proyeksi.|≥80%|
|Learning completion|Peserta menyelesaikan minimal satu modul<br>edukasi.|≥60%|
|Data completeness|Persentase hari pada periode pilot yang<br>dikonfirmasi pengguna.|Diukur; tidak ditetapkan sebagai klaim<br>kualitas prediksi|



Target tersebut adalah sasaran pengujian yang diusulkan, bukan hasil yang sudah dicapai. Metrik perubahan perilaku finansial membutuhkan pilot yang cukup panjang dan tidak dapat disimpulkan hanya dari jumlah transaksi atau nilai kuis. 

SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 7 

**PRD | PRODUCT REQUIREMENTS** 

### **10.1 Acceptance criteria MVP** 

- Pengguna dapat mendaftar/login melalui Supabase Auth dan hanya dapat mengakses data miliknya melalui API dengan RLS aktif. 

- Pengguna dapat membuat periode, mencatat pemasukan/pengeluaran, dan membuat anggaran. 

- Quick input dan template transaksi bekerja tanpa menyimpan transaksi sebelum dikonfirmasi. 

- Pengguna dapat melakukan daily check-in dan rekap summary tanpa double counting. 

- Behavior Engine menjalankan aturan yang telah ditentukan dan menampilkan metrik serta penjelasan. 

- Forecast Engine hanya membuat forecast ketika kualitas data memenuhi ketentuan; jika tidak, sistem menyatakan data tidak cukup. 

- Android dan web menampilkan data yang konsisten dari backend yang sama. 

- Admin dapat mengelola konten, kuis, parameter yang diizinkan, dan statistik agregat. 

- Tidak ada akses admin terhadap detail transaksi pribadi. 

### **10.2 Batasan autentikasi dan akses data** 

Supabase Auth menjadi satu-satunya penyedia identitas dan sesi. Android menggunakan supabase_flutter; Next.js menggunakan @supabase/ssr dengan pola browser/server client sesuai versi framework. FastAPI tidak menyediakan endpoint register/login/refresh/logout dan tidak menyimpan password hash. Setiap request domain ke FastAPI membawa Supabase access token sebagai Bearer token. 

FastAPI memverifikasi signature dan claims access token (issuer, audience, expiry, subject, serta role) lalu meneruskan JWT pengguna pada request ke Supabase Data API/PostgREST bersama publishable key. Database menjalankan RLS berdasarkan auth.uid(). Secret key Supabase tidak boleh berada pada aplikasi client dan tidak digunakan untuk query transaksi normal. 

Role admin harus berasal dari app_metadata yang ditetapkan melalui proses tepercaya, bukan user_metadata yang dapat diubah pengguna. Dashboard admin menggunakan endpoint dan fungsi agregat yang dibatasi; tidak boleh memperoleh akses SELECT ke detail transaksi personal. 

## **11. Release scope** 

|**Release**|**Konten**|
|---|---|
|MVP enam minggu|Core financial tracking, transaction memory, daily check-in/summary,<br>behavior engine, moving average & trend forecast, dashboard user,<br>microlearning/quiz sederhana, admin dashboard, security dan<br>testing.|
|Pasca-MVP|Savings goal yang lebih lengkap, what-if simulation yang lebih kaya,<br>export laporan, import file yang divalidasi, voice input, OCR, integrasi<br>resmi penyedia keuangan, analisis lanjutan setelah data mencukupi.|



SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 8 

**PRD | PRODUCT REQUIREMENTS** 

## **12. Identitas brand dan bahasa produk** 

Nama aplikasi: SAKUVA. Tagline: “Uangmu, Lebih Terarah.” Descriptor: Smart Allowance & Personal Finance Intelligence. Gunakan nama SAKUVA pada app title, onboarding, website metadata, materi event, dan dokumentasi produk. 



_Referensi lockup logo variasi latar gelap dari brand board yang diberikan. Master vector (SVG) dan app icon final perlu diekspor/dirapikan sebelum rilis._ 

### **12.1 Label fitur untuk pengguna** 

|**Label di aplikasi**|**Nama teknis**|**Fungsi**|
|---|---|---|
|Ritme Saku|Financial Behavior Intelligence Engine|Analisis laju anggaran dan pola<br>pengeluaran.|
|Prediksi Saku|Predictive Cashflow & Budget<br>Forecasting|Estimasi pengeluaran dan saldo akhir<br>periode.|
|Batas Aman|Safe-to-Spend|Rata-rata batas penggunaan anggaran<br>fleksibel per hari; hanya tersedia bila<br>pengguna mengatur alokasi fleksibel.|
|Belajar dari Pola|Contextual Financial Education|Materi singkat yang dipetakan dari<br>kondisi atau insight pengguna.|
|Cek Sebelum Beli|What-If Purchase Simulation|Simulasi hipotetis dampak pembelian;<br>P1/pasca-MVP kecuali core stabil.|
|Transaksi Cepat / Favorit|Quick Expense & Transaction Memory|Pencatatan ringkas dan shortcut<br>template yang selalu perlu dikonfirmasi.|



SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 9 

**PRD | PRODUCT REQUIREMENTS** 

### **12.2 Design language dan warna** 

Arah visual: modern minimalism, geometris, ramah Gen Z, tetapi tetap tepercaya dan rapi. Gunakan Deep Forest untuk identitas utama dan aksi primer; Fresh Mint sebagai aksen/progres; Warm Amber untuk peringatan ringan; Dark Neutral untuk teks utama. Terapkan kontras yang memadai pada semua teks dan tombol. Putih, off-white, abu lembut, dan border menjadi warna UI netral pendukung, bukan warna inti logo. 

|**Token warna**|**HEX**|**Peran**|**Penggunaan**|
|---|---|---|---|
|**Deep Forest**|#143D35|Primary brand|Logo utama, navigasi, CTA<br>primer, heading penting.|
|**Fresh Mint**|#64D8A3|Secondary brand|Aksen, progres positif, status<br>keberhasilan; gunakan<br>kontras teks yang memadai.|
|**Warm Amber**|#F2B95E|Accent|Peringatan ringan, sorotan,<br>dan aksen kecil; bukan untuk<br>teks kecil di atas putih.|
|**Dark Neutral**|#172B27|Text / dark|Teks utama, ikon monokrom,<br>variasi logo satu warna.|



### **12.3 Microcopy dan perilaku komunikasi** 

- Gunakan kalimat yang membantu, bukan menghakimi. Contoh: “Pengeluaranmu mulai bergerak lebih cepat dari rencana” bukan “Kamu boros”. 

- Forecast harus memakai istilah “perkiraan”, “proyeksi”, atau “berpotensi”; jangan menampilkan prediksi sebagai transaksi atau kepastian. 

- Insight harus menjelaskan angka dan kondisi pemicu. Materi edukasi ditawarkan secara kontekstual, bukan memaksa pengguna menyelesaikan modul. 

- Jangan membuat pengguna merasa bersalah ketika lupa mencatat. Daily check-in bersifat opsional dan menyediakan rekap harian. 

Catatan revisi v1.2: menetapkan Supabase Auth sebagai identity provider dan Supabase PostgreSQL sebagai database terkelola; memperbarui persyaratan autentikasi, RLS, dan migration workflow. Scope bisnis, pengguna, dan fitur inti tidak berubah. 

SAKUVA  |  INTERNAL PROJECT DOCUMENT  |  Halaman 10 

