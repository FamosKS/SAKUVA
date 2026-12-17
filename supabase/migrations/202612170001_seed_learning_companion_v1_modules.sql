-- Plan 025 (Rev 1): Seed SAKUVA Learning Companion Curriculum v1.0 (Modul 01-08)
--
-- Governance invariants:
--   * Forward-only, idempotent migration (ON CONFLICT DO NOTHING).
--   * Zero quiz rows created (M-06 quiz freeze strictly preserved).
--   * All lessons use existing allowlisted action_target values
--     (BUDGETS, TRACKING, TRANSACTIONS, FORECAST, INSIGHTS, NONE) and
--     plain-text formatting compatible with Web (whitespace-pre-line) and
--     Flutter (Text) rendering.
--   * Deterministic UUID namespaces (91000000 / a1000000 / d1000000) prevent
--     collisions with supabase/seed.sql (90000000 / a0000000) or existing
--     CMS/user records.
--   * Admin audit triggers are temporarily disabled strictly inside this
--     migration transaction (matching 202611290001 precedent) and re-enabled
--     immediately so all runtime writes remain audited and RLS-enforced.

begin;

alter table public.learning_modules disable trigger learning_modules_admin_audit;
alter table public.lessons disable trigger lessons_admin_audit;
alter table public.guidance_context_mappings disable trigger guidance_context_mappings_admin_audit;

-- 1. Seed 8 published Learning Companion modules (ordered Modul 01 -> Modul 08)
insert into public.learning_modules(id, title, description, is_published, created_at)
values
  (
    '91000000-0000-4000-8000-000000000001',
    'Modul 01 — Memahami Kebutuhan dan Keinginan',
    'Dasar Keuangan · Pemula · 3–5 menit — Membedakan kebutuhan dan keinginan serta menentukan prioritas sebelum menggunakan uang.',
    true,
    '2026-12-17T00:01:00Z'
  ),
  (
    '91000000-0000-4000-8000-000000000002',
    'Modul 02 — Mengenal dan Menyusun Anggaran',
    'Budgeting · Pemula · 3–5 menit — Memahami fungsi anggaran dan menyusun rencana penggunaan uang berdasarkan prioritas.',
    true,
    '2026-12-17T00:02:00Z'
  ),
  (
    '91000000-0000-4000-8000-000000000003',
    'Modul 03 — Memahami Arus Kas Pribadi',
    'Cash Flow · Pemula · 3–5 menit — Memahami hubungan antara pemasukan, pengeluaran, dan saldo keuangan.',
    true,
    '2026-12-17T00:03:00Z'
  ),
  (
    '91000000-0000-4000-8000-000000000004',
    'Modul 04 — Membangun Kebiasaan Menabung',
    'Saving · Pemula · 3–5 menit — Menentukan tujuan tabungan dan membangun kebiasaan menyisihkan uang secara konsisten.',
    true,
    '2026-12-17T00:04:00Z'
  ),
  (
    '91000000-0000-4000-8000-000000000005',
    'Modul 05 — Mengenal Dana Darurat',
    'Emergency Fund · Menengah · 3–5 menit — Memahami fungsi dana darurat dan membedakannya dari tabungan untuk kebutuhan yang sudah direncanakan.',
    true,
    '2026-12-17T00:05:00Z'
  ),
  (
    '91000000-0000-4000-8000-000000000006',
    'Modul 06 — Mengambil Keputusan Pembelian dengan Bijak',
    'Financial Decisions · Menengah · 3–5 menit — Mengevaluasi keputusan pembelian berdasarkan kebutuhan, kemampuan, dan dampaknya terhadap kondisi keuangan.',
    true,
    '2026-12-17T00:06:00Z'
  ),
  (
    '91000000-0000-4000-8000-000000000007',
    'Modul 07 — Memahami Risiko Utang dan Bunga',
    'Debt Awareness · Menengah · 3–5 menit — Memahami kewajiban pembayaran utang, bunga, dan risiko mengambil pinjaman tanpa perencanaan.',
    true,
    '2026-12-17T00:07:00Z'
  ),
  (
    '91000000-0000-4000-8000-000000000008',
    'Modul 08 — Mengevaluasi Kesehatan Keuangan Pribadi',
    'Financial Evaluation · Menengah · 3–5 menit — Mengevaluasi kebiasaan keuangan berdasarkan catatan transaksi, anggaran, dan tujuan yang telah dibuat.',
    true,
    '2026-12-17T00:08:00Z'
  )
on conflict (id) do nothing;

-- 2. Seed 8 structured plain-text lessons (1 lesson per module, sequence_number = 1)
insert into public.lessons(id, module_id, title, content, sequence_number, action_target)
values
  (
    'a1000000-0000-4000-8000-000000000001',
    '91000000-0000-4000-8000-000000000001',
    'Memahami Kebutuhan dan Keinginan',
    $lesson01$Kategori: Dasar Keuangan | Estimasi membaca: 3–5 menit | Tingkat: Pemula

TUJUAN PEMBELAJARAN
Setelah mempelajari materi ini, kamu mampu membedakan kebutuhan dan keinginan serta menentukan prioritas sebelum menggunakan uang.

MATERI
Tidak semua hal yang ingin kita beli merupakan sesuatu yang benar-benar kita butuhkan.

Kebutuhan adalah sesuatu yang diperlukan untuk menunjang kehidupan dan aktivitas sehari-hari. Contohnya makanan, transportasi, perlengkapan sekolah, dan kebutuhan komunikasi untuk belajar.

Keinginan adalah sesuatu yang ingin dimiliki untuk memberikan kenyamanan atau kepuasan, tetapi pemenuhannya dapat ditunda. Contohnya mengganti ponsel yang masih berfungsi, membeli aksesori tambahan, atau mengikuti tren tertentu.

Keinginan bukan sesuatu yang salah. Kita tetap boleh menikmati hasil dari uang yang dimiliki. Namun, kebutuhan penting sebaiknya diprioritaskan agar pengeluaran tidak mengganggu kondisi keuangan.

Sebelum membeli sesuatu, coba tanyakan tiga hal:
1. Apakah barang ini benar-benar diperlukan?
2. Apakah kebutuhan utama saya sudah terpenuhi?
3. Apakah pembelian ini sesuai dengan kondisi anggaran?

STUDI KASUS
Raka menerima uang bulanan sebesar Rp500.000. Ia memiliki kebutuhan transportasi Rp150.000 dan makan tambahan Rp200.000. Ia juga ingin membeli earphone seharga Rp200.000.

Jika Raka membeli earphone sekarang, total pengeluarannya menjadi Rp550.000, melebihi uang yang tersedia.

Raka perlu mempertimbangkan untuk menunda pembelian tersebut atau mencari alternatif yang lebih sesuai dengan anggarannya.

REFLEKSI
• Apa satu keinginan yang pernah kamu beli tanpa benar-benar mempertimbangkannya?
• Bagaimana kamu menentukan apakah pembelian perlu dilakukan sekarang atau dapat ditunda?

PRAKTIK DI SAKUVA
Gunakan fitur Transaksi untuk mencatat pengeluaran dan Anggaran untuk memahami batas pengeluaran yang sudah direncanakan.$lesson01$,
    1,
    'TRANSACTIONS'
  ),
  (
    'a1000000-0000-4000-8000-000000000002',
    '91000000-0000-4000-8000-000000000002',
    'Mengenal dan Menyusun Anggaran',
    $lesson02$Kategori: Budgeting | Estimasi membaca: 3–5 menit | Tingkat: Pemula

TUJUAN PEMBELAJARAN
Kamu mampu memahami fungsi anggaran dan menyusun rencana penggunaan uang berdasarkan prioritas.

MATERI
Anggaran adalah rencana penggunaan uang dalam periode tertentu. Anggaran membantu kita mengetahui berapa uang yang tersedia, untuk apa uang tersebut digunakan, dan berapa batas pengeluaran yang sebaiknya dijaga.

Tanpa anggaran, seseorang mungkin merasa masih memiliki banyak uang, padahal sebagian besar sudah digunakan untuk berbagai pengeluaran kecil.

Salah satu pendekatan sederhana adalah membagi uang ke dalam beberapa kelompok:
• Kebutuhan utama.
• Tabungan atau tujuan keuangan.
• Keinginan dan hiburan.

Pembagian tersebut tidak harus selalu menggunakan persentase yang sama untuk setiap orang. Kondisi keuangan, jumlah pemasukan, dan kebutuhan setiap individu berbeda.

Hal terpenting adalah membuat anggaran yang realistis dan mengevaluasinya secara berkala.

STUDI KASUS
Dina memiliki uang bulanan Rp1.000.000. Ia membuat rencana alokasi berikut:
• Makan dan kebutuhan harian: Rp400.000
• Transportasi: Rp200.000
• Tabungan: Rp200.000
• Hiburan: Rp100.000
• Kebutuhan lainnya: Rp100.000
Total anggaran: Rp1.000.000

Dengan rencana tersebut, Dina mempunyai batas penggunaan uang yang lebih jelas.

Anggaran bukan berarti Dina dilarang mengeluarkan uang untuk hiburan. Anggaran membantu memastikan hiburan tidak mengambil alokasi kebutuhan utama.

REFLEKSI
• Apakah kamu sudah mengetahui berapa uang yang tersedia setiap bulan?
• Kategori pengeluaran apa yang paling membutuhkan batas anggaran?

PRAKTIK DI SAKUVA
Gunakan fitur Anggaran untuk menyusun alokasi dana dan memantau penggunaannya melalui transaksi yang dicatat.$lesson02$,
    1,
    'BUDGETS'
  ),
  (
    'a1000000-0000-4000-8000-000000000003',
    '91000000-0000-4000-8000-000000000003',
    'Memahami Arus Kas Pribadi',
    $lesson03$Kategori: Cash Flow | Estimasi membaca: 3–5 menit | Tingkat: Pemula

TUJUAN PEMBELAJARAN
Kamu mampu memahami hubungan antara pemasukan, pengeluaran, dan saldo keuangan.

MATERI
Arus kas atau cash flow menggambarkan pergerakan uang masuk dan uang keluar dalam suatu periode.

Pemasukan dapat berasal dari uang saku, gaji, beasiswa, hasil pekerjaan sampingan, atau sumber lainnya.

Pengeluaran dapat berasal dari biaya makan, transportasi, pendidikan, hiburan, dan kebutuhan sehari-hari.

Untuk mengetahui perubahan saldo, kita dapat menggunakan rumus sederhana:
Saldo akhir = Saldo awal + Total pemasukan − Total pengeluaran

Contohnya, jika saldo awal Rp100.000, pemasukan Rp500.000, dan pengeluaran Rp350.000, maka:
Rp100.000 + Rp500.000 − Rp350.000 = Rp250.000.
Artinya, saldo akhir adalah Rp250.000.

Mencatat transaksi secara konsisten membantu kita memahami ke mana uang digunakan. Pengeluaran kecil yang sering dilakukan juga dapat memberikan pengaruh besar jika dikumpulkan selama satu bulan.

STUDI KASUS
Andi memiliki saldo awal Rp50.000. Selama satu minggu, ia menerima uang Rp300.000 dan mengeluarkan uang Rp275.000.

Saldo akhirnya:
Rp50.000 + Rp300.000 − Rp275.000 = Rp75.000.

Andi dapat menggunakan catatan transaksi untuk mengetahui kategori mana yang paling banyak menggunakan uangnya.

REFLEKSI
• Apakah kamu mengetahui saldo yang tersisa saat ini?
• Pengeluaran apa yang paling sering kamu lakukan dalam satu minggu?

PRAKTIK DI SAKUVA
Catat pemasukan dan pengeluaran melalui fitur Transaksi serta konfirmasi Tracking Harian, lalu amati perubahan kondisi keuangan pada Beranda.$lesson03$,
    1,
    'TRACKING'
  ),
  (
    'a1000000-0000-4000-8000-000000000004',
    '91000000-0000-4000-8000-000000000004',
    'Membangun Kebiasaan Menabung',
    $lesson04$Kategori: Saving | Estimasi membaca: 3–5 menit | Tingkat: Pemula

TUJUAN PEMBELAJARAN
Kamu mampu menentukan tujuan tabungan dan membangun kebiasaan menyisihkan uang secara konsisten.

MATERI
Menabung merupakan kebiasaan menyisihkan sebagian uang untuk digunakan pada masa mendatang.

Menabung tidak harus dimulai dengan jumlah besar. Konsistensi dan tujuan yang jelas lebih penting daripada memaksakan nominal yang tidak sesuai dengan kemampuan.

Sebelum menabung, tentukan:
1. Tujuan: apa yang ingin dicapai?
2. Target: berapa dana yang dibutuhkan?
3. Waktu: kapan target tersebut ingin dicapai?
4. Kemampuan: berapa yang realistis untuk disisihkan?

Contohnya, seseorang ingin mengumpulkan Rp600.000 dalam enam bulan.

Jika ia menabung dengan jumlah yang sama setiap bulan, perhitungannya:
Rp600.000 ÷ 6 = Rp100.000 per bulan.

Jumlah tersebut menjadi target sederhana yang dapat dievaluasi secara berkala.

STUDI KASUS
Salsa ingin membeli perlengkapan kuliah seharga Rp450.000 dalam tiga bulan.

Ia perlu menyisihkan:
Rp450.000 ÷ 3 = Rp150.000 per bulan.

Namun, Salsa tetap harus memastikan kebutuhan utama dan pengeluaran wajibnya terpenuhi.

REFLEKSI
• Apa tujuan tabungan yang ingin kamu capai?
• Berapa jumlah yang realistis untuk kamu sisihkan secara rutin?

PRAKTIK DI SAKUVA
Gunakan fitur Anggaran untuk merencanakan alokasi tabungan dan catat penyisihan dana sesuai kondisi pencatatan keuanganmu.$lesson04$,
    1,
    'BUDGETS'
  ),
  (
    'a1000000-0000-4000-8000-000000000005',
    '91000000-0000-4000-8000-000000000005',
    'Mengenal Dana Darurat',
    $lesson05$Kategori: Emergency Fund | Estimasi membaca: 3–5 menit | Tingkat: Menengah

TUJUAN PEMBELAJARAN
Kamu memahami fungsi dana darurat dan mampu membedakannya dari tabungan untuk kebutuhan yang sudah direncanakan.

MATERI
Dana darurat adalah sejumlah uang yang disiapkan untuk menghadapi kebutuhan tidak terduga.

Contohnya:
• Biaya kesehatan yang tidak direncanakan.
• Perbaikan kendaraan yang digunakan untuk beraktivitas.
• Kebutuhan mendesak akibat perubahan kondisi keluarga.
• Pengeluaran penting yang muncul secara tiba-tiba.

Dana darurat berbeda dari tabungan untuk membeli barang atau berlibur. Dana darurat sebaiknya tidak digunakan untuk memenuhi keinginan yang sebenarnya dapat ditunda.

Tidak ada satu nominal yang cocok untuk semua orang. Besarnya dana yang perlu disiapkan bergantung pada pengeluaran, tanggungan, kestabilan pemasukan, dan kondisi masing-masing.

Untuk pelajar atau mahasiswa yang masih bergantung pada uang saku, memulai dengan nominal kecil yang realistis tetap merupakan langkah yang baik.

STUDI KASUS
Bima menyimpan uang untuk membeli sepatu baru. Namun, sepeda yang digunakannya untuk pergi ke kampus mengalami kerusakan dan perlu diperbaiki.

Bima perlu membedakan antara dana yang memang disiapkan untuk kebutuhan mendadak dan dana yang telah dialokasikan untuk pembelian sepatu.

Kasus ini menunjukkan mengapa memiliki cadangan dana dapat membantu menghadapi kondisi tidak terduga.

REFLEKSI
• Apakah kamu memiliki dana yang dapat digunakan untuk kebutuhan mendesak?
• Bagaimana kamu membedakan tabungan tujuan dan dana darurat?

PRAKTIK DI SAKUVA
Gunakan fitur Anggaran untuk membantu merencanakan alokasi dana cadangan dan evaluasi apakah alokasi tersebut realistis.$lesson05$,
    1,
    'BUDGETS'
  ),
  (
    'a1000000-0000-4000-8000-000000000006',
    '91000000-0000-4000-8000-000000000006',
    'Mengambil Keputusan Pembelian dengan Bijak',
    $lesson06$Kategori: Financial Decisions | Estimasi membaca: 3–5 menit | Tingkat: Menengah

TUJUAN PEMBELAJARAN
Kamu mampu mengevaluasi keputusan pembelian berdasarkan kebutuhan, kemampuan, dan dampaknya terhadap kondisi keuangan.

MATERI
Keputusan pembelian yang baik tidak hanya ditentukan oleh harga murah atau keinginan sesaat. Kita perlu mempertimbangkan manfaat barang, kemampuan keuangan, dan konsekuensi setelah pembelian.

Sebelum membeli, gunakan pendekatan berikut:
1. Identifikasi kebutuhan atau alasan pembelian.
2. Periksa apakah uang yang tersedia mencukupi.
3. Pertimbangkan pengeluaran lain yang sudah direncanakan.
4. Bandingkan manfaat dan harga.
5. Pertimbangkan untuk menunda jika keputusan belum diperlukan.

Salah satu kebiasaan yang dapat membantu adalah memberikan jeda sebelum membeli barang yang tidak mendesak.

Jeda tersebut memberikan waktu untuk mengevaluasi apakah keputusan didorong oleh kebutuhan atau hanya keinginan sesaat.

STUDI KASUS
Nadia memiliki anggaran hiburan Rp100.000. Ia melihat sebuah tas seharga Rp180.000 yang sedang diskon.

Meskipun harganya sedang turun, pembelian tersebut tetap melebihi anggaran yang telah dibuat.

Diskon tidak otomatis membuat sebuah barang menjadi kebutuhan atau membuat pembelian menjadi keputusan yang tepat.

REFLEKSI
• Apakah kamu pernah membeli sesuatu hanya karena sedang diskon?
• Apa yang akan kamu pertimbangkan sebelum melakukan pembelian berikutnya?

PRAKTIK DI SAKUVA
Gunakan What If? untuk mengevaluasi kemungkinan dampak keputusan keuangan dan Scenario Lab untuk membandingkan skenario yang tersedia, lalu tinjau pola belanjamu di Insight.$lesson06$,
    1,
    'INSIGHTS'
  ),
  (
    'a1000000-0000-4000-8000-000000000007',
    '91000000-0000-4000-8000-000000000007',
    'Memahami Risiko Utang dan Bunga',
    $lesson07$Kategori: Debt Awareness | Estimasi membaca: 3–5 menit | Tingkat: Menengah

TUJUAN PEMBELAJARAN
Kamu mampu memahami kewajiban pembayaran utang, bunga, dan risiko mengambil pinjaman tanpa perencanaan.

MATERI
Utang merupakan kewajiban untuk mengembalikan sejumlah uang atau memenuhi pembayaran sesuai kesepakatan.

Dalam beberapa kondisi, pinjaman dapat membantu memenuhi kebutuhan tertentu. Namun, mengambil utang juga berarti menambah kewajiban keuangan pada masa mendatang.

Sebelum mengambil pinjaman, pahami beberapa hal:
• Jumlah pokok pinjaman.
• Suku bunga atau biaya lainnya.
• Total pembayaran.
• Jangka waktu pembayaran.
• Konsekuensi keterlambatan.
• Kemampuan membayar tanpa mengorbankan kebutuhan utama.

Sebagai contoh sederhana, seseorang meminjam Rp1.000.000 dengan bunga tetap 2% dari pokok pinjaman untuk satu periode.

Bunganya adalah:
Rp1.000.000 × 2% = Rp20.000.

Total pokok dan bunga menjadi Rp1.020.000, belum termasuk biaya lain jika ada.

Perhitungan aktual dapat berbeda bergantung pada metode bunga, biaya, dan ketentuan produk pinjaman. Karena itu, selalu baca perjanjian sebelum menyetujui pinjaman.

STUDI KASUS
Rian ingin membeli ponsel baru dengan menggunakan layanan pembayaran cicilan.

Sebelum menyetujui, ia perlu menghitung total pembayaran, memeriksa biaya tambahan, dan memastikan cicilan tidak mengganggu kebutuhan bulanannya.

Harga cicilan yang terlihat kecil belum tentu berarti total biaya yang harus dibayar juga kecil.

REFLEKSI
• Apakah kamu memahami perbedaan jumlah pinjaman dan total pembayaran?
• Informasi apa yang wajib diperiksa sebelum menyetujui pinjaman?

PRAKTIK DI SAKUVA
Gunakan fitur Anggaran untuk memahami kemampuan alokasi bulanan. Pertimbangkan dampak kewajiban pembayaran terhadap pengeluaran lainnya.$lesson07$,
    1,
    'BUDGETS'
  ),
  (
    'a1000000-0000-4000-8000-000000000008',
    '91000000-0000-4000-8000-000000000008',
    'Mengevaluasi Kesehatan Keuangan Pribadi',
    $lesson08$Kategori: Financial Evaluation | Estimasi membaca: 3–5 menit | Tingkat: Menengah

TUJUAN PEMBELAJARAN
Kamu mampu mengevaluasi kebiasaan keuangan berdasarkan catatan transaksi, anggaran, dan tujuan yang telah dibuat.

MATERI
Kesehatan keuangan pribadi bukan hanya tentang seberapa banyak uang yang dimiliki. Hal ini juga berkaitan dengan kemampuan mengelola pemasukan, mengendalikan pengeluaran, memenuhi kebutuhan, dan mempersiapkan tujuan keuangan.

Evaluasi keuangan dapat dilakukan dengan memperhatikan beberapa aspek:
1. Pemasukan: Apakah sumber pemasukan cukup jelas dan dapat diperkirakan?
2. Pengeluaran: Apakah pengeluaran tercatat dan dapat dipahami?
3. Anggaran: Apakah penggunaan uang sesuai dengan rencana?
4. Cadangan dana: Apakah tersedia dana untuk kebutuhan mendesak?
5. Tujuan: Apakah terdapat kemajuan menuju target keuangan?

Evaluasi tidak bertujuan menyalahkan diri sendiri atas pengeluaran yang telah terjadi. Tujuannya adalah memahami pola dan menentukan perbaikan yang dapat dilakukan.

Kita juga perlu memperhatikan kelengkapan data. Jika sebagian transaksi belum dicatat, hasil evaluasi belum tentu menggambarkan kondisi keuangan secara utuh.

STUDI KASUS
Maya merasa uang bulanannya selalu habis sebelum akhir bulan.

Setelah mencatat pengeluaran selama beberapa minggu, ia menemukan bahwa pembelian makanan ringan dan layanan hiburan menjadi pengeluaran yang cukup sering terjadi.

Maya kemudian mengevaluasi anggarannya dan menetapkan batas pengeluaran yang lebih realistis.

Perubahan tersebut tidak harus langsung sempurna. Perbaikan kecil yang dilakukan secara konsisten dapat membantu membangun kebiasaan keuangan yang lebih baik.

REFLEKSI
• Apa kebiasaan keuangan yang paling ingin kamu perbaiki?
• Apa satu tindakan sederhana yang dapat kamu mulai minggu ini?
• Apakah catatan transaksi yang kamu miliki sudah cukup lengkap untuk mengevaluasi kondisi keuangan?

PRAKTIK DI SAKUVA
Manfaatkan Insight untuk memahami pola pengeluaran, Financial Health Check untuk mengevaluasi kondisi keuangan, serta Anggaran untuk merencanakan perbaikan.

PENUTUP — PERJALANAN FINANSIAL DIMULAI DARI KEBIASAAN KECIL
Mengelola keuangan bukan berarti harus memiliki banyak uang. Hal terpenting adalah memahami kondisi keuangan, menentukan prioritas, dan mengambil keputusan dengan lebih sadar.

Mulailah dari langkah sederhana: mencatat transaksi, menyusun anggaran, dan mengevaluasi pengeluaran. SAKUVA membantu kamu memahami dan mengarahkan penggunaan uang agar setiap keputusan menjadi lebih terencana. Uangmu, Lebih Terarah.$lesson08$,
    1,
    'INSIGHTS'
  )
on conflict (id) do nothing;

-- 3. Seed contextual guidance mappings (allowlisted context_type & context_key only)
insert into public.guidance_context_mappings(id, lesson_id, context_type, context_key)
values
  (
    'd1000000-0000-4000-8000-000000000001',
    'a1000000-0000-4000-8000-000000000001',
    'BEHAVIOR_RULE',
    'CATEGORY_SPENDING_SPIKE'
  ),
  (
    'd1000000-0000-4000-8000-000000000002',
    'a1000000-0000-4000-8000-000000000002',
    'BEHAVIOR_RULE',
    'BUDGET_EXCEEDED'
  ),
  (
    'd1000000-0000-4000-8000-000000000003',
    'a1000000-0000-4000-8000-000000000002',
    'FORECAST_QUALITY',
    'OVER_BUDGET_PROJECTION'
  ),
  (
    'd1000000-0000-4000-8000-000000000004',
    'a1000000-0000-4000-8000-000000000003',
    'FORECAST_QUALITY',
    'INSUFFICIENT'
  ),
  (
    'd1000000-0000-4000-8000-000000000005',
    'a1000000-0000-4000-8000-000000000003',
    'FORECAST_QUALITY',
    'LOW'
  ),
  (
    'd1000000-0000-4000-8000-000000000006',
    'a1000000-0000-4000-8000-000000000006',
    'BEHAVIOR_RULE',
    'HIGH_SPENDING_PACE'
  ),
  (
    'd1000000-0000-4000-8000-000000000007',
    'a1000000-0000-4000-8000-000000000008',
    'BEHAVIOR_RULE',
    'HIGH_SPENDING_PACE'
  ),
  (
    'd1000000-0000-4000-8000-000000000008',
    'a1000000-0000-4000-8000-000000000008',
    'FORECAST_QUALITY',
    'LOW'
  )
on conflict (lesson_id, context_type, context_key) do nothing;

alter table public.guidance_context_mappings enable trigger guidance_context_mappings_admin_audit;
alter table public.lessons enable trigger lessons_admin_audit;
alter table public.learning_modules enable trigger learning_modules_admin_audit;

commit;
