/* ==========================================================================
   SAKUVA Isolated Clickable Prototype — Blueprint v1.1 + Design System v1.0
   Pure In-Memory State | Zero Production Persistence | Zero Network Calls
   Zero Bank/Provider Integration | Zero Quiz Functionality (FR-19 REMOVED)
   ========================================================================== */

(function () {
  "use strict";

  const IDR = new Intl.NumberFormat("id-ID", {
    style: "currency",
    currency: "IDR",
    maximumFractionDigits: 0,
  });

  function rp(val) {
    const n = Number.isFinite(val) ? Math.trunc(val) : 0;
    return IDR.format(n).replace(/\s+/g, "");
  }

  function esc(str) {
    return String(str)
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;")
      .replace(/'/g, "&#39;");
  }

  /* ---------- Static Illustrative Data (Strictly Non-Production) ---------- */
  const DEMO_TXS = [
    { id: "tx1", title: "Kopi Kampus", category: "Makanan", date: "Hari ini, 14:10", type: "EXPENSE", amount: 25000, source: "Manual" },
    { id: "tx2", title: "Transportasi Bus & Ojek", category: "Transportasi", date: "Hari ini, 08:15", type: "EXPENSE", amount: 14000, source: "Manual" },
    { id: "tx3", title: "Uang Saku Bulanan", category: "Uang Saku", date: "30 Nov, 09:00", type: "INCOME", amount: 1500000, source: "Manual" },
    { id: "tx4", title: "Makan Siang Kantin", category: "Makanan", date: "30 Nov, 12:40", type: "EXPENSE", amount: 25000, source: "Manual" },
    { id: "tx5", title: "Cetak Modul Praktikum", category: "Kebutuhan Kuliah", date: "29 Nov, 16:05", type: "EXPENSE", amount: 32000, source: "Manual" },
  ];

  const DEMO_BUDGETS = [
    { name: "Makanan", actual: 480000, limit: 800000, pct: 60 },
    { name: "Transportasi", actual: 210000, limit: 400000, pct: 53 },
    { name: "Hiburan", actual: 216000, limit: 300000, pct: 72 },
    { name: "Kebutuhan Kuliah", actual: 132000, limit: 350000, pct: 38 },
  ];

  const FH_INDICATORS = [
    {
      key: "spending_awareness",
      name: "Spending Awareness",
      idLabel: "Pemahaman terhadap pengeluaran",
      status: "Baik (Ilustrasi)",
      badge: "badge-success",
      pct: 82,
      definition: "Mengukur seberapa rutin kamu mencatat dan mengenali kategori pengeluaran terbesar pada periode berjalan.",
      basis: "14 hari terkonfirmasi (COMPLETE / NO_SPENDING / DAILY_SUMMARY) dalam 14 hari terakhir.",
      limitation: "Model bobot skor belum divalidasi secara resmi; angka di atas adalah ilustrasi konsep.",
    },
    {
      key: "budget_discipline",
      name: "Budget Discipline",
      idLabel: "Pengelolaan anggaran",
      status: "Cukup (Ilustrasi)",
      badge: "badge-primary",
      pct: 74,
      definition: "Membandingkan realisasi pengeluaran terhadap batas anggaran yang kamu tetapkan sendiri.",
      basis: "Total anggaran periode Rp2.300.000; pemakaian aktual Rp919.250 (40%). Pos Hiburan di 72%.",
      limitation: "Anggaran kategori yang belum diatur tidak dianggap pelanggaran.",
    },
    {
      key: "saving_habit",
      name: "Saving Habit",
      idLabel: "Kebiasaan menyisihkan uang",
      status: "Data Terbatas",
      badge: "badge-warning",
      pct: 55,
      definition: "Melihat kebiasaan menyisihkan sebagian uang saku secara konsisten, berapa pun nominalnya.",
      basis: "Diestimasi dari selisih pemasukan terhadap pengeluaran periode berjalan; pos tabungan khusus belum dikonfigurasi.",
      limitation: "Uang saku kecil tidak pernah diberi penalti; indikator ini membutuhkan sumber data tabungan yang lebih jelas.",
    },
    {
      key: "financial_consistency",
      name: "Financial Consistency",
      idLabel: "Konsistensi pengelolaan dan pencatatan",
      status: "Baik (Ilustrasi)",
      badge: "badge-success",
      pct: 86,
      definition: "Menilai keteraturan check-in harian termasuk menandai hari tanpa pengeluaran (NO_SPENDING).",
      basis: "12 dari 14 hari tercatat lengkap; 2 hari bertanda NO_SPENDING.",
      limitation: "Hari UNKNOWN atau INCOMPLETE tidak pernah dianggap Rp0.",
    },
    {
      key: "emergency_readiness",
      name: "Emergency Readiness",
      idLabel: "Persiapan pengeluaran tidak terduga",
      status: "Belum Terukur Penuh",
      badge: "badge-muted",
      pct: 40,
      definition: "Menggambarkan kesiapan cadangan sederhana untuk kebutuhan mendadak (mis. tugas, transport, kesehatan ringan).",
      basis: "Belum ada akun/pos dana darurat terpisah di MVP saat ini; hanya estimasi ruang sisa anggaran.",
      limitation: "Tidak menghasilkan klaim kelayakan kredit atau kesehatan finansial absolut.",
    },
  ];

  const SCENARIO_CATS = [
    { key: "makanan", label: "Makanan", tag: "Kebutuhan Pokok", step: 25000 },
    { key: "transportasi", label: "Transportasi", tag: "Kebutuhan Pokok", step: 25000 },
    { key: "kuliah", label: "Kebutuhan Kuliah", tag: "Prioritas Studi", step: 25000 },
    { key: "hiburan", label: "Hiburan", tag: "Fleksibel", step: 25000 },
    { key: "tabungan", label: "Tabungan / Cadangan", tag: "Cadangan", step: 25000 },
  ];

  const LEARNING_CATEGORIES = [
    "Semua",
    "Financial Fundamentals",
    "Needs vs Wants",
    "Budgeting",
    "Saving Habits",
    "Financial Planning",
    "Responsible Spending",
    "Financial Decision Making",
  ];

  const LESSONS = [
    {
      id: "les-priority",
      category: "Financial Decision Making",
      title: "Bagaimana Menentukan Prioritas Pengeluaran?",
      duration: "3 menit baca",
      triggerTag: "Direkomendasikan setelah Scenario Lab",
      summary: "Langkah sederhana memilah kebutuhan pokok, kewajiban studi, dan pos fleksibel saat dana terbatas atau muncul biaya tak terduga.",
      body: [
        "Ketika muncul pengeluaran mendadak seperti cetak tugas atau perbaikan alat kuliah, keputusan paling tenang dimulai dari membedakan pos yang tidak bisa ditunda (makan pokok, transport ke kampus, kebutuhan kuliah) dengan pos yang bisa digeser sementara.",
        "Tidak ada satu rasio anggaran yang cocok untuk semua pelajar. Kuncinya adalah mengetahui ruang penyesuaianmu terlebih dahulu agar perubahan kecil tidak mengganggu kebutuhan utama sampai akhir minggu.",
      ],
      example: "Contoh ilustrasi: Dengan uang saku mingguan Rp500.000, menyisihkan Rp50.000–Rp75.000 sebagai cadangan membuat biaya tak terduga Rp75.000 dapat ditutup tanpa memotong anggaran makan pokok.",
      checklist: [
        "Tandai 2–3 kebutuhan wajib minggu ini sebelum mengalokasikan hiburan.",
        "Sisakan ruang cadangan kecil meski nominalnya bertahap.",
        "Jika harus menyesuaikan anggaran, kurangi pos fleksibel lebih dulu sebelum pos pokok.",
      ],
      nextAction: { label: "Uji Pembelian di What If?", route: "WF-01" },
    },
    {
      id: "les-needs-wants",
      category: "Needs vs Wants",
      title: "Jeda 24 Jam: Membedakan Kebutuhan dan Keinginan",
      duration: "3 menit baca",
      triggerTag: "Direkomendasikan setelah simulasi What If?",
      summary: "Cara ramah menguji keinginan belanja sebelum membayar tanpa merasa bersalah atau terlalu ketat.",
      body: [
        "Keinginan bukan hal yang salah. Yang sering membuat uang saku terasa cepat habis adalah keputusan spontan tanpa melihat dampaknya pada sisa hari dalam periode berjalan.",
        "Menggunakan simulasi What If? selama 15 detik membantumu melihat sisa saldo hipotetis dan membandingkan apakah lebih nyaman membeli sekarang, mencari alternatif lebih hemat, atau menunda 7 hari.",
      ],
      example: "Contoh ilustrasi: Pada saldo simulasi Rp800.000, pembelian Rp250.000 memakai 31% saldo. Membandingkan opsi alternatif Rp150.000 langsung memberi ruang tambahan Rp100.000.",
      checklist: [
        "Tanyakan: apakah barang ini dibutuhkan minggu ini atau masih nyaman ditunda?",
        "Cek sisa hari menuju jadwal uang saku berikutnya.",
        "Bandingkan minimal 2 alternatif sebelum memutuskan.",
      ],
      nextAction: { label: "Buka Simulasi What If?", route: "WF-02" },
    },
    {
      id: "les-budgeting",
      category: "Budgeting",
      title: "Menyusun Anggaran Realistis untuk Uang Saku Pelajar",
      duration: "4 menit baca",
      triggerTag: "Direkomendasikan dari Financial Health Check",
      summary: "Membangun batas anggaran kategori yang sesuai ritme mingguanmu dan mudah dievaluasi.",
      body: [
        "Anggaran yang terlalu ketat sering membuat catatan berhenti di tengah jalan. Mulailah dari pola pengeluaran 7–14 hari terakhirmu agar batas anggaran terasa masuk akal.",
        "Evaluasi persentase pemakaian di pertengahan periode jauh lebih efektif dibanding menunggu saldo menipis di akhir bulan.",
      ],
      example: "Contoh ilustrasi: Jika rata-rata makan harian Rp25.000, anggaran 30 hari sekitar Rp750.000–Rp800.000 memberi patokan yang jujur dan mudah dipantau.",
      checklist: [
        "Tetapkan anggaran utama untuk 3 kategori tersering lebih dulu.",
        "Tinjau pemakaian saat menyentuh 80% batas kategori.",
        "Lakukan penyesuaian ringan di periode berikutnya jika pola berubah.",
      ],
      nextAction: { label: "Tinjau Anggaran", route: "CORE-03" },
    },
    {
      id: "les-fundamentals",
      category: "Financial Fundamentals",
      title: "Kenapa Catatan Harian & Hari Tanpa Pengeluaran Sama Pentingnya?",
      duration: "2 menit baca",
      triggerTag: "Dasar Kualitas Data SAKUVA",
      summary: "Memahami perbedaan hari kosong (UNKNOWN) dengan hari benar-benar tanpa pengeluaran (NO_SPENDING).",
      body: [
        "Di SAKUVA, hari yang lupa dicatat tidak pernah dianggap Rp0. Jika kamu tidak berbelanja hari ini, menandai 'Tidak Ada Pengeluaran' membantu Prediksi Saku dan Financial Health Check membaca polamu dengan akurat.",
      ],
      example: "Contoh ilustrasi: 5 hari terkonfirmasi (termasuk hari NO_SPENDING) adalah syarat minimum agar estimasi SMA-7 bisa dihitung secara bertanggung jawab.",
      checklist: [
        "Luangkan 30 detik setiap malam untuk check-in harian.",
        "Gunakan status NO_SPENDING saat memang tidak ada transaksi.",
        "Jangan biarkan satu hari terlewat menghentikan kebiasaan mencatatmu.",
      ],
      nextAction: { label: "Cek Status di Transaksi", route: "CORE-02" },
    },
    {
      id: "les-saving",
      category: "Saving Habits",
      title: "Menyisihkan di Awal, Bukan Menunggu Sisa",
      duration: "3 menit baca",
      triggerTag: "Kebiasaan Menabung Bertahap",
      summary: "Membangun konsistensi menabung dari nominal kecil sesuai kemampuan uang saku.",
      body: [
        "Kebiasaan menabung dinilai dari konsistensi, bukan besarnya uang saku. Menyisihkan Rp10.000–Rp25.000 di awal minggu melatih otot keputusan yang sama pentingnya dengan menabung dalam jumlah besar.",
      ],
      example: "Contoh ilustrasi: Menyisihkan Rp25.000 per minggu dari Rp500.000 menghasilkan Rp100.000 cadangan ringan dalam 1 bulan.",
      checklist: [
        "Tentukan nominal kecil yang terasa ringan dan konsisten.",
        "Pisahkan tujuan cadangan darurat ringan dari dana jajan.",
        "Rayakan konsistensi tanpa membandingkan nominal dengan orang lain.",
      ],
      nextAction: { label: "Latihan di Scenario Lab", route: "SL-01" },
    },
    {
      id: "les-planning",
      category: "Financial Planning",
      title: "Merencanakan Pengeluaran Musiman (Ujian, Buku, & Kegiatan)",
      duration: "3 menit baca",
      triggerTag: "Perencanaan Periode",
      summary: "Mengantisipasi biaya kuliah atau sekolah yang tidak muncul setiap hari.",
      body: [
        "Banyak kebocoran anggaran pelajar berasal dari biaya yang sebenarnya bisa diperkirakan—seperti cetak makalah, iuran praktikum, atau kuota internet bulanan.",
      ],
      example: "Contoh ilustrasi: Menandai 1–2 biaya musiman di awal bulan membuat estimasi kas harian tetap tenang.",
      checklist: [
        "Catat 2 jadwal pengeluaran tidak rutin di awal periode.",
        "Sisihkan sebagian kecil setiap minggu sebelum tenggat tiba.",
        "Gunakan Prediksi Saku sebagai alarm dini, bukan vonis pasti.",
      ],
      nextAction: { label: "Lihat Prediksi di Insight", route: "CORE-04" },
    },
    {
      id: "les-responsible",
      category: "Responsible Spending",
      title: "Belanja Sadar di Era Promo dan Pembayaran Digital",
      duration: "3 menit baca",
      triggerTag: "Pengeluaran Bertanggung Jawab",
      summary: "Menjaga kesadaran nilai uang saat bertransaksi cepat lewat QRIS atau dompet digital.",
      body: [
        "Pembayaran serba cepat mengurangi rasa 'mengeluarkan uang'. Mencatat transaksi dalam 10 detik atau meninjau ringkasan harian mengembalikan kendali penuh atas pengeluaran kecil yang menumpuk.",
      ],
      example: "Contoh ilustrasi: Tiga jajan kecil Rp15.000 per hari terasa ringan, namun berjumlah Rp315.000 dalam 7 hari.",
      checklist: [
        "Cek apakah promo memang untuk barang yang sudah direncanakan.",
        "Catat transaksi kecil segera atau gunakan Ringkasan Harian.",
        "Evaluasi kategori tercepat setiap akhir pekan.",
      ],
      nextAction: { label: "Uji Keputusan di What If?", route: "WF-01" },
    },
  ];

  const CA_ACCOUNTS = [
    {
      id: "ca-bank",
      institution: "Bank Nusantara Ilustrasi",
      ref: "BNI-ILU-••4821",
      type: "Bank Account",
      state: "Connected Account",
      badge: "badge-success",
      source: "Otomatis (Konsep)",
      consent: "Aktif — Baca Saja (Ilustrasi)",
      balance: 1500000,
      balanceLabel: "Saldo Ilustrasi",
      lastSuccess: "2 Des 2026, 09:15 WIB",
      lastAttempt: "2 Des 2026, 09:15 WIB",
      freshness: "Segar (Ilustrasi)",
      note: "Simulasi tampilan akun terhubung baca-saja. Koneksi nyata belum diaktifkan.",
    },
    {
      id: "ca-manual",
      institution: "Kas Tunai Pribadi",
      ref: "CASH-MAN-01",
      type: "Cash",
      state: "Manual Account",
      badge: "badge-primary",
      source: "Manual (Aktif di MVP)",
      consent: "Tidak memerlukan otorisasi mitra",
      balance: 300000,
      balanceLabel: "Saldo Manual Ilustrasi",
      lastSuccess: "Input manual 1 Des 2026",
      lastAttempt: "—",
      freshness: "Sesuai input pengguna",
      note: "Sumber dana manual tetap menjadi jalur utama SAKUVA tanpa ketergantungan pihak ketiga.",
    },
    {
      id: "ca-import",
      institution: "Dompet Saku Ilustrasi",
      ref: "DSI-CSV-••1094",
      type: "E-Wallet Account",
      state: "Import-Based Account",
      badge: "badge-info",
      source: "Import Mutasi (Konsep)",
      consent: "Dikonfirmasi manual per file (Konsep)",
      balance: 350000,
      balanceLabel: "Saldo Import Ilustrasi",
      lastSuccess: "Import ilustrasi 30 Nov 2026",
      lastAttempt: "30 Nov 2026",
      freshness: "Per tanggal mutasi terakhir",
      note: "Memerlukan pratinjau transaksi, pemetaan kategori, deteksi duplikat, dan konfirmasi pengguna.",
    },
    {
      id: "ca-disconnected",
      institution: "Tabungan Kampus Ilustrasi",
      ref: "TKI-ILU-••7730",
      type: "Other Financial Source",
      state: "Disconnected Account",
      badge: "badge-muted",
      source: "Otomatis (Diputus — Konsep)",
      consent: "Dicabut oleh pengguna (Ilustrasi)",
      balance: 500000,
      balanceLabel: "Saldo Historis Terakhir",
      lastSuccess: "25 Nov 2026, 18:00 WIB",
      lastAttempt: "Sinkronisasi dihentikan",
      freshness: "Tidak lagi diperbarui otomatis",
      note: "Riwayat sebelumnya tetap berlabel sumber asal tanpa menarik data baru.",
    },
    {
      id: "ca-failed",
      institution: "E-Wallet Cepat Ilustrasi",
      ref: "ECI-ILU-••9912",
      type: "E-Wallet Account",
      state: "Sync Failed",
      badge: "badge-danger",
      source: "Otomatis (Gagal Sinkronisasi — Konsep)",
      consent: "Aktif (Ilustrasi)",
      balance: null,
      lastKnownBalance: 120000,
      balanceLabel: "Gagal Sinkronisasi (Tidak Diubah ke Rp0)",
      lastSuccess: "29 Nov 2026, 20:10 WIB",
      lastAttempt: "2 Des 2026, 09:16 WIB (Timeout mitra)",
      freshness: "Kedaluwarsa (3 hari lalu)",
      note: "Aturan integritas SAKUVA: kegagalan sinkronisasi tidak boleh menampilkan saldo Rp0. Nilai terakhir diketahui tetap dipisahkan.",
    },
    {
      id: "ca-expired",
      institution: "Bank Pelajar Ilustrasi",
      ref: "BPI-ILU-••3305",
      type: "Bank Account",
      state: "Authorization Expired",
      badge: "badge-warning",
      source: "Otomatis (Otorisasi Kedaluwarsa — Konsep)",
      consent: "Kedaluwarsa — Perlu persetujuan ulang",
      balance: null,
      lastKnownBalance: 410000,
      balanceLabel: "Menunggu Otorisasi Ulang (Konsep)",
      lastSuccess: "20 Nov 2026, 11:05 WIB",
      lastAttempt: "2 Des 2026, 09:16 WIB (Token berakhir)",
      freshness: "Berhenti sampai diotorisasi ulang",
      note: "Pengguna memegang kendali penuh untuk memperbarui izin baca-saja atau beralih ke pencatatan manual.",
    },
  ];

  /* ---------- Mutable In-Memory Prototype State ---------- */
  function createInitialState() {
    return {
      route: "CORE-01",
      history: [],
      viewport: "mobile",
      theme: "light",
      txFilter: "ALL",

      // Pillar 01
      fhReadiness: "SUFFICIENT", // SUFFICIENT | LIMITED | INSUFFICIENT | UNKNOWN
      fhPlanChecked: { step1: false, step2: true, step3: false },

      // Pillar 02 (Scenario Lab: Rp500.000 / 7 Hari)
      slCapital: 500000,
      slAlloc: { makanan: 200000, transportasi: 100000, kuliah: 75000, hiburan: 50000, tabungan: 75000 },
      slEventCost: 75000,
      slAdjust: { makanan: 0, transportasi: 0, kuliah: 0, hiburan: 25000, tabungan: 50000 },
      slReflection: null,
      slCompleted: false,

      // Pillar 03 (What If?: Rp800.000 - Rp250.000 = Rp550.000)
      wfBalance: 800000,
      wfItem: "Headphone Belajar / Keinginan",
      wfCategory: "Hiburan",
      wfAmount: 250000,
      wfHasSavingsGoal: true,
      wfSavingsGoalTarget: 300000,
      wfError: "",
      wfReflection: null,
      wfCompleted: false,

      // Pillar 04 (Learning Companion — Zero Quiz)
      lcCategory: "Semua",
      lcSelectedLessonId: "les-priority",
      lcCompletedIds: ["les-fundamentals"],
      lcReflections: {},

      // Pillar 05 (Connected Accounts — Visual-Only Mockup)
      caSelectedId: "ca-bank",
    };
  }

  let state = createInitialState();

  /* ---------- Navigation Helpers ---------- */
  const TAB_ROUTES = ["CORE-01", "CORE-02", "CORE-03", "CORE-04", "CORE-05"];

  function activePrimaryTab(route) {
    if (route === "CORE-01" || route === "CORE-00") return "CORE-01";
    if (route === "CORE-02") return "CORE-02";
    if (route === "CORE-03") return "CORE-03";
    if (route === "CORE-04" || route.startsWith("FH-") || route === "FP-01" || route.startsWith("SL-") || route.startsWith("WF-") || route.startsWith("LC-")) {
      return route === "CORE-01" ? "CORE-01" : "CORE-04";
    }
    if (route === "CORE-05" || route.startsWith("CA-")) return "CORE-05";
    return "CORE-01";
  }

  function routeMeta(route) {
    const map = {
      "CORE-00": { title: "Selamat Datang di SAKUVA", sub: "Uangmu, Lebih Terarah.", isRoot: true },
      "CORE-01": { title: "Beranda", sub: "Periode Des 2026 · Data Ilustrasi", isRoot: true },
      "CORE-02": { title: "Transaksi", sub: "Catatan & Tracking Harian", isRoot: true },
      "CORE-03": { title: "Anggaran Bulanan", sub: "Desember 2026", isRoot: true },
      "CORE-04": { title: "Insight & Prediksi", sub: "Ritme Saku · Prediksi Saku · Health", isRoot: true },
      "CORE-05": { title: "Profil", sub: "Akun, Privasi & Konsep Sumber Dana", isRoot: true },
      "FH-01": { title: "Financial Health Check", sub: "FH-01 · Pilar 01 (Ilustrasi)", isRoot: false },
      "FH-02": { title: "Penjelasan Skor Kesehatan", sub: "FH-02 · Dasar & Keterbatasan", isRoot: false },
      "FH-03": { title: "Indikator Keuangan", sub: "FH-03 · 5 Indikator Kebiasaan", isRoot: false },
      "FH-04": { title: "Rekomendasi & Rencana", sub: "FH-04 · Langkah Perbaikan", isRoot: false },
      "FP-01": { title: "Financial Playground", sub: "FP-01 · Ruang Simulasi & Belajar", isRoot: false },
      "SL-01": { title: "Scenario Lab", sub: "SL-01 · Pilih Skenario", isRoot: false },
      "SL-02": { title: "Tantangan 7 Hari", sub: "SL-02 · Pengantar Skenario", isRoot: false },
      "SL-03": { title: "Alokasi Uang Saku", sub: "SL-03 · Modal Rp500.000", isRoot: false },
      "SL-04": { title: "Kejadian Tak Terduga", sub: "SL-04 · Penyesuaian Keputusan", isRoot: false },
      "SL-05": { title: "Hasil & Refleksi Skenario", sub: "SL-05 · Evaluasi Non-Judgmental", isRoot: false },
      "WF-01": { title: "What If?", sub: "WF-01 · Simulasi Sebelum Membeli", isRoot: false },
      "WF-02": { title: "Input Pembelian Hipotetis", sub: "WF-02 · Simulasi Integer Rupiah", isRoot: false },
      "WF-03": { title: "Analisis Dampak Simulasi", sub: "WF-03 · Sisa Saldo & Anggaran", isRoot: false },
      "WF-04": { title: "Perbandingan Alternatif", sub: "WF-04 · Opsi & Refleksi", isRoot: false },
      "LC-01": { title: "Financial Learning Companion", sub: "LC-01 · 7 Kategori (Tanpa Kuis)", isRoot: false },
      "LC-02": { title: "Detail Materi Belajar", sub: "LC-02 · Bacaan & Refleksi", isRoot: false },
      "CA-01": { title: "Connected Accounts (Konsep)", sub: "CA-01 · Visual Prototype Only", isRoot: false },
      "CA-02": { title: "Tambah Sumber Dana (Konsep)", sub: "CA-02 · Model Hybrid", isRoot: false },
      "CA-03": { title: "Persetujuan Koneksi (Konsep)", sub: "CA-03 · Mockup Read-Only", isRoot: false },
      "CA-04": { title: "Otorisasi Akun (Konsep)", sub: "CA-04 · Zero PIN / OTP", isRoot: false },
      "CA-05": { title: "Status Sinkronisasi (Konsep)", sub: "CA-05 · Mockup Log", isRoot: false },
      "CA-06": { title: "Detail Sumber Dana (Konsep)", sub: "CA-06 · Provenance & Rekonsiliasi", isRoot: false },
      "CA-07": { title: "Putuskan Koneksi (Konsep)", sub: "CA-07 · Pratinjau Non-Operasional", isRoot: false },
      "CA-08": { title: "Import Mutasi (Konsep)", sub: "CA-08 · Pratinjau CSV Statis", isRoot: false },
    };
    return map[route] || { title: "SAKUVA", sub: "", isRoot: true };
  }

  function navigate(nextRoute, opts) {
    const pushHistory = !opts || opts.push !== false;
    if (pushHistory && state.route !== nextRoute) {
      state.history.push(state.route);
      if (state.history.length > 30) state.history.shift();
    }
    state.route = nextRoute;
    render();
    const main = document.getElementById("main-content");
    if (main) {
      main.scrollTop = 0;
      window.scrollTo({ top: 0, behavior: "auto" });
      main.focus({ preventScroll: true });
    }
  }

  function goBack() {
    if (state.history.length > 0) {
      const prev = state.history.pop();
      state.route = prev;
      render();
      return;
    }
    // Safe fallback parent when history is empty
    const r = state.route;
    if (r.startsWith("FH-")) navigate(r === "FH-01" ? "CORE-04" : "FH-01", { push: false });
    else if (r.startsWith("SL-")) navigate(r === "SL-01" ? "FP-01" : "SL-01", { push: false });
    else if (r.startsWith("WF-")) navigate(r === "WF-01" ? "FP-01" : "WF-01", { push: false });
    else if (r.startsWith("LC-")) navigate(r === "LC-01" ? "FP-01" : "LC-01", { push: false });
    else if (r === "FP-01") navigate("CORE-01", { push: false });
    else if (r.startsWith("CA-")) navigate(r === "CA-01" ? "CORE-05" : "CA-01", { push: false });
    else navigate("CORE-01", { push: false });
  }

  let toastTimer = null;
  function showToast(msg) {
    const el = document.getElementById("live-toast");
    if (!el) return;
    el.textContent = msg;
    el.hidden = false;
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => {
      el.hidden = true;
    }, 3200);
  }

  /* ---------- Icons (Minimal Inline SVGs, aria-hidden) ---------- */
  const ICONS = {
    home: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><path d="M3 10.5 12 3l9 7.5"/><path d="M5 9.5V20h14V9.5"/></svg>',
    tx: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><path d="M7 7h10M7 12h10M7 17h6"/><rect x="3" y="3" width="18" height="18" rx="3"/></svg>',
    budget: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 3"/></svg>',
    insight: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><path d="M4 19h16"/><path d="M7 15v-4M12 15V7M17 15v-6"/></svg>',
    profile: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><circle cx="12" cy="8" r="4"/><path d="M4 20c1.5-4 5-6 8-6s6.5 2 8 6"/></svg>',
  };

  /* ---------- Reusable Banner Snippets ---------- */
  function conceptBannerHtml() {
    return `
      <div class="banner banner-concept" role="note" aria-label="Pemberitahuan konsep belum tersedia">
        <div class="banner-title">Konsep — Belum Tersedia · Prototype Visual · Koneksi Belum Diaktifkan</div>
        <div>Layar ini menampilkan <strong>Data Ilustrasi</strong> dengan institusi fiktif untuk keperluan discovery &amp; review UX. Tidak ada koneksi bank/e-wallet, OAuth, input PIN/OTP, upload file, atau sinkronisasi nyata.</div>
      </div>
    `;
  }

  function simulationBannerHtml(label) {
    return `
      <div class="banner banner-sim" role="note">
        <div class="banner-title">Simulasi Hipotetis · Saldo Aktual Tidak Berubah</div>
        <div>${esc(label || "Angka di layar ini hanya untuk latihan keputusan dan tidak menciptakan atau mengubah transaksi aktual SAKUVA.")}</div>
      </div>
    `;
  }

  /* ---------- Screen Renderers ---------- */
  function renderWelcome() {
    return `
      <section class="screen-stack">
        <div class="card welcome-wrap">
          <div class="badge-row">
            <span class="badge badge-primary">SAKUVA · Uangmu, Lebih Terarah.</span>
            <span class="badge badge-accent">Prototype Blueprint v1.1</span>
          </div>
          <div class="welcome-graphic" aria-hidden="true">
            <svg width="88" height="88" viewBox="0 0 88 88" fill="none">
              <rect x="10" y="16" width="68" height="56" rx="14" fill="#143D35"/>
              <rect x="20" y="30" width="24" height="6" rx="3" fill="#64D8A3"/>
              <rect x="20" y="42" width="44" height="6" rx="3" fill="#FFFFFF" fill-opacity="0.85"/>
              <circle cx="62" cy="54" r="8" fill="#F2B95E"/>
            </svg>
          </div>
          <h1 class="h1">Saku tenang.<br/>Masa depan terencana.</h1>
          <p class="body-sm muted-text prose-body">Catat pengeluaran, pahami kebiasaan uang sakumu, uji keputusan finansial dengan aman di Financial Playground, dan belajar dari langkah kecil.</p>
          <button type="button" class="btn btn-primary btn-full" data-nav="CORE-01">Mulai Jelajahi Prototype</button>
          <p class="caption-text">Menggunakan data ilustrasi in-memory. Tidak terhubung ke akun pribadi atau layanan perbankan.</p>
        </div>
      </section>
    `;
  }

  function renderBeranda() {
    const fhBadge = state.fhReadiness === "SUFFICIENT" ? "Data cukup" : state.fhReadiness === "LIMITED" ? "Data terbatas" : state.fhReadiness === "INSUFFICIENT" ? "Data belum cukup" : "Status tidak diketahui";
    return `
      <section class="screen-stack">
        <div class="grid-split">
          <div class="screen-stack">
            <div class="hero-card">
              <div class="badge-row" style="justify-content: space-between;">
                <span class="badge" style="background: rgb(100 216 163 / 20%); color: #64D8A3;">Data Aktual (Ilustrasi Demo)</span>
                <span class="caption-text" style="color: rgb(255 255 255 / 80%);">Periode Des 2026</span>
              </div>
              <p class="caption-text" style="color: rgb(255 255 255 / 82%); margin-top: 10px;">Saldo tersedia</p>
              <p class="hero-amount tabular">${rp(2580750)}</p>
              <p class="caption-text" style="color: rgb(255 255 255 / 85%);">Sisa aman dari catatan periode berjalan · Asia/Jakarta</p>
              <div class="hero-subgrid">
                <div class="hero-mini">
                  <div class="hero-mini-label">Pemasukan aktual</div>
                  <div class="hero-mini-val tabular">+${rp(3500000)}</div>
                </div>
                <div class="hero-mini">
                  <div class="hero-mini-label">Pengeluaran aktual</div>
                  <div class="hero-mini-val tabular">-${rp(919250)}</div>
                </div>
              </div>
              <div style="margin-top: 12px;">
                <button type="button" class="btn btn-secondary btn-full" data-nav="CA-01" style="background: rgb(255 255 255 / 12%); color: #FFFFFF; border-color: rgb(255 255 255 / 24%);">
                  Ringkasan Sumber Dana · Konsep (Belum Tersedia)
                </button>
              </div>
            </div>

            <!-- 2x2 Quick Actions (No 6th Tab) -->
            <div class="quick-grid" aria-label="Aksi cepat beranda">
              <button type="button" class="quick-btn" data-toast="Aksi Catat Keluar ada di aplikasi produksi SAKUVA. Prototype ini fokus pada 5 pilar inovasi Blueprint v1.1." data-nav="CORE-02">
                <span class="quick-icon" aria-hidden="true">-</span>
                <span>Catat Keluar</span>
              </button>
              <button type="button" class="quick-btn" data-toast="Aksi Catat Masuk menggunakan integer Rupiah di aplikasi produksi SAKUVA." data-nav="CORE-02">
                <span class="quick-icon" aria-hidden="true">+</span>
                <span>Catat Masuk</span>
              </button>
              <button type="button" class="quick-btn" data-nav="WF-01">
                <span class="quick-icon" aria-hidden="true">?</span>
                <span>Simulasi What If?</span>
              </button>
              <button type="button" class="quick-btn" data-nav="FP-01">
                <span class="quick-icon" aria-hidden="true">★</span>
                <span>Financial Playground</span>
              </button>
            </div>
          </div>

          <!-- Innovation Entry Cards -->
          <div class="screen-stack">
            <article class="card card-interactive">
              <div class="badge-row">
                <span class="badge badge-primary">Pilar 01 · P1</span>
                <span class="badge badge-accent">Data Ilustrasi</span>
                <span class="badge badge-info">${esc(fhBadge)}</span>
              </div>
              <h2 class="h3" style="margin-top: 10px;">Financial Health Check</h2>
              <p class="body-sm muted-text" style="margin-top: 4px;">Evaluasi kebiasaan keuanganmu secara transparan lengkap dengan kesiapan data, 5 indikator, dan langkah perbaikan ramah.</p>
              <div style="margin-top: 12px;">
                <button type="button" class="btn btn-primary btn-full" data-nav="FH-01">Lihat Financial Health Check</button>
              </div>
            </article>

            <article class="card card-interactive">
              <div class="badge-row">
                <span class="badge badge-info">Hub Inovasi · FP-01</span>
                <span class="badge badge-muted">Saldo Aktual Aman</span>
              </div>
              <h2 class="h3" style="margin-top: 10px;">Financial Playground</h2>
              <p class="body-sm muted-text" style="margin-top: 4px;">Latih keputusan 7 hari di <strong>Scenario Lab (Rp500.000)</strong>, uji belanja di <strong>What If?</strong>, dan pelajari 7 kategori materi mikro kontekstual.</p>
              <div style="margin-top: 12px;">
                <button type="button" class="btn btn-secondary btn-full" data-nav="FP-01">Buka Financial Playground</button>
              </div>
            </article>
          </div>
        </div>

        <!-- Ritme Saku Bar Summary + Recent Transactions -->
        <div class="grid-2">
          <article class="card">
            <div class="badge-row" style="justify-content: space-between;">
              <div>
                <h2 class="h3">Ritme Saku (7 Hari Terakhir)</h2>
                <p class="caption-text">Data aktual ilustrasi · Total 7 hari: <strong class="tabular">${rp(385000)}</strong></p>
              </div>
              <span class="badge badge-primary">Data Aktual</span>
            </div>
            <div class="chart-box" style="margin-top: 12px;">
              <svg viewBox="0 0 320 110" width="100%" height="110" role="img" aria-labelledby="ritme-chart-title ritme-chart-desc">
                <title id="ritme-chart-title">Grafik pengeluaran 7 hari terakhir (ilustrasi)</title>
                <desc id="ritme-chart-desc">Sen Rp65.000, Sel Rp50.000, Rab Rp75.000, Kam Rp40.000, Jum Rp65.000, Sab Rp55.000, Min Rp35.000.</desc>
                <rect x="14" y="34" width="28" height="54" rx="6" fill="var(--chart-actual)" />
                <rect x="58" y="46" width="28" height="42" rx="6" fill="var(--chart-actual)" opacity="0.82" />
                <rect x="102" y="24" width="28" height="64" rx="6" fill="var(--chart-actual)" />
                <rect x="146" y="54" width="28" height="34" rx="6" fill="var(--chart-actual)" opacity="0.72" />
                <rect x="190" y="34" width="28" height="54" rx="6" fill="var(--chart-actual)" opacity="0.9" />
                <rect x="234" y="42" width="28" height="46" rx="6" fill="var(--chart-actual)" opacity="0.82" />
                <rect x="278" y="58" width="28" height="30" rx="6" fill="var(--chart-actual)" opacity="0.7" />
                <g font-size="11" fill="var(--muted-fg)" text-anchor="middle">
                  <text x="28" y="104">Sen</text><text x="72" y="104">Sel</text><text x="116" y="104">Rab</text>
                  <text x="160" y="104">Kam</text><text x="204" y="104">Jum</text><text x="248" y="104">Sab</text><text x="292" y="104">Min</text>
                </g>
              </svg>
            </div>
            <details class="disclosure" style="margin-top: 8px;">
              <summary>Ringkasan tabel data (aksesibilitas)</summary>
              <div class="disclosure-body">
                <p class="caption-text">Sen Rp65.000 · Sel Rp50.000 · Rab Rp75.000 · Kam Rp40.000 · Jum Rp65.000 · Sab Rp55.000 · Min Rp35.000 (Total Rp385.000).</p>
              </div>
            </details>
          </article>

          <article class="card">
            <div class="badge-row" style="justify-content: space-between; margin-bottom: 10px;">
              <h2 class="h3">Transaksi Terbaru</h2>
              <button type="button" class="btn btn-ghost" style="min-height: 36px; padding: 4px 10px;" data-nav="CORE-02">Lihat semua</button>
            </div>
            <div class="list-stack">
              ${DEMO_TXS.slice(0, 3).map((t) => `
                <div class="row-item">
                  <div class="row-meta">
                    <span class="row-title">${esc(t.title)}</span>
                    <span class="caption-text">${esc(t.category)} · ${esc(t.date)} · ${esc(t.source)}</span>
                  </div>
                  <div class="row-right tabular" style="font-weight: 700; color: ${t.type === "INCOME" ? "var(--success)" : "var(--fg)"};">
                    ${t.type === "INCOME" ? "+" : "-"}${rp(t.amount)}
                  </div>
                </div>
              `).join("")}
            </div>
          </article>
        </div>
      </section>
    `;
  }

  function renderTransaksi() {
    const filtered = DEMO_TXS.filter((t) => state.txFilter === "ALL" || t.type === state.txFilter);
    return `
      <section class="screen-stack">
        <div class="card">
          <div class="badge-row" style="justify-content: space-between;">
            <span class="badge badge-primary">Data Aktual (Ilustrasi)</span>
            <span class="caption-text">20 Nov – 2 Des 2026</span>
          </div>
          <div class="grid-2" style="margin-top: 12px;">
            <div class="card-muted">
              <p class="caption-text">Pemasukan periode</p>
              <p class="h2 tabular" style="color: var(--success);">${rp(3500000)}</p>
            </div>
            <div class="card-muted">
              <p class="caption-text">Pengeluaran periode</p>
              <p class="h2 tabular">${rp(919250)}</p>
            </div>
          </div>
          <div class="chip-bar" style="margin-top: 14px;" role="group" aria-label="Filter jenis transaksi">
            ${[
              ["ALL", "Semua"],
              ["INCOME", "Pemasukan"],
              ["EXPENSE", "Pengeluaran"],
            ].map(([k, lbl]) => `
              <button type="button" class="chip ${state.txFilter === k ? "is-active" : ""}" data-tx-filter="${k}" aria-pressed="${state.txFilter === k}">${lbl}</button>
            `).join("")}
          </div>
        </div>

        <div class="card">
          <h2 class="h3">Status Check-In Harian (Anti-Double-Count)</h2>
          <p class="caption-text" style="margin-top: 4px;">Hari UNKNOWN/INCOMPLETE tidak pernah dianggap Rp0. Ringkasan harian terpisah dari transaksi rinci.</p>
          <div class="badge-row" style="margin-top: 10px;">
            <span class="badge badge-success">COMPLETE: 10 hari</span>
            <span class="badge badge-primary">NO_SPENDING: 2 hari</span>
            <span class="badge badge-info">DAILY_SUMMARY: 2 hari</span>
            <span class="badge badge-muted">UNKNOWN: 0 hari</span>
          </div>
        </div>

        <div class="card">
          <div class="badge-row" style="justify-content: space-between; margin-bottom: 10px;">
            <h2 class="h3">Daftar Transaksi (${filtered.length})</h2>
            <button type="button" class="btn btn-outline" style="min-height: 40px;" data-nav="CA-08">Import Mutasi (Konsep)</button>
          </div>
          <div class="list-stack">
            ${filtered.map((t) => `
              <div class="row-item">
                <div class="row-meta">
                  <span class="row-title">${esc(t.title)}</span>
                  <span class="caption-text">${esc(t.category)} · ${esc(t.date)} · Sumber: ${esc(t.source)}</span>
                </div>
                <div class="row-right tabular" style="font-weight: 700; color: ${t.type === "INCOME" ? "var(--success)" : "var(--fg)"};">
                  ${t.type === "INCOME" ? "+" : "-"}${rp(t.amount)}
                </div>
              </div>
            `).join("")}
          </div>
        </div>
      </section>
    `;
  }

  function renderAnggaran() {
    return `
      <section class="screen-stack">
        <div class="card">
          <div class="badge-row" style="justify-content: space-between;">
            <span class="badge badge-success">Terkendali</span>
            <span class="caption-text">Periode Desember 2026</span>
          </div>
          <p class="caption-text" style="margin-top: 8px;">Total pemakaian anggaran aktual</p>
          <p class="h1 tabular" style="margin-top: 2px;">${rp(919250)} <span class="body-sm muted-text" style="font-weight: 500;">dari ${rp(2300000)}</span></p>
          <div class="progress-track" style="margin-top: 10px;" aria-label="Pemakaian total anggaran 40 persen">
            <div class="progress-fill" style="width: 40%;"></div>
          </div>
          <div class="badge-row" style="justify-content: space-between; margin-top: 8px;">
            <span class="caption-text"><strong class="tabular">40%</strong> terpakai</span>
            <span class="caption-text">Sisa 15 hari periode</span>
          </div>
        </div>

        <div class="card">
          <h2 class="h3" style="margin-bottom: 12px;">Anggaran per Kategori</h2>
          <div class="list-stack">
            ${DEMO_BUDGETS.map((b) => `
              <div class="alloc-row">
                <div class="alloc-top">
                  <strong>${esc(b.name)}</strong>
                  <span class="badge ${b.pct >= 80 ? "badge-warning" : "badge-primary"} tabular">${b.pct}% terpakai</span>
                </div>
                <div class="progress-track">
                  <div class="progress-fill ${b.pct >= 80 ? "is-warning" : ""}" style="width: ${Math.min(b.pct, 100)}%;"></div>
                </div>
                <p class="caption-text tabular">Aktual <strong>${rp(b.actual)}</strong> dari batas ${rp(b.limit)} · Sisa ${rp(b.limit - b.actual)}</p>
              </div>
            `).join("")}
          </div>
        </div>

        <div class="card card-sim">
          <div class="badge-row">
            <span class="badge badge-info">Pilar 03 · Simulasi Hipotetis</span>
          </div>
          <h2 class="h3" style="margin-top: 8px;">Mau belanja tapi ragu mengganggu anggaran?</h2>
          <p class="body-sm muted-text" style="margin-top: 4px;">Uji dampaknya dulu lewat <strong>What If?</strong> tanpa mengubah catatan atau saldo aktualmu.</p>
          <div style="margin-top: 12px;">
            <button type="button" class="btn btn-primary btn-full" data-nav="WF-01">Uji Pembelian di What If?</button>
          </div>
        </div>
      </section>
    `;
  }

  function renderInsight() {
    return `
      <section class="screen-stack">
        <!-- Flagship Pillar 01 Entry Inside Insight -->
        <article class="card card-interactive">
          <div class="badge-row">
            <span class="badge badge-primary">Pilar 01 · Financial Health Check</span>
            <span class="badge badge-accent">Model Ilustrasi</span>
          </div>
          <h2 class="h2" style="margin-top: 8px;">Cek Kesehatan Kebiasaan Keuanganmu</h2>
          <p class="body-sm muted-text" style="margin-top: 4px;">Lihat evaluasi 5 indikator kebiasaan, kelengkapan data, dan rencana perbaikan yang ramah tanpa menghakimi besar uang saku.</p>
          <div class="btn-row" style="margin-top: 12px;">
            <button type="button" class="btn btn-primary" data-nav="FH-01">Buka Financial Health Check</button>
            <button type="button" class="btn btn-outline" data-nav="FH-03">Lihat 5 Indikator</button>
          </div>
        </article>

        <div class="grid-2">
          <!-- Prediksi Saku (Actual vs Dashed Projection) -->
          <article class="card">
            <div class="badge-row" style="justify-content: space-between;">
              <span class="badge badge-warning">Proyeksi · Estimasi SMA-7</span>
              <span class="badge badge-success">Data cukup</span>
            </div>
            <h2 class="h3" style="margin-top: 8px;">Estimasi Pengeluaran Desember</h2>
            <p class="h1 tabular" style="margin-top: 4px;">${rp(1850000)}</p>
            <p class="caption-text">Berdasarkan data tercatat per <strong>2 Des 2026</strong> · Berpotensi tetap di bawah anggaran Rp2.300.000 (estimasi, bukan kepastian).</p>
            <div class="chart-box" style="margin-top: 12px;">
              <svg viewBox="0 0 320 110" width="100%" height="110" role="img" aria-labelledby="fc-title fc-desc">
                <title id="fc-title">Grafik pengeluaran aktual dibanding proyeksi SMA-7</title>
                <desc id="fc-desc">Garis padat hijau menunjukkan pengeluaran aktual 20 Nov hingga 1 Des; garis putus-putus amber menunjukkan proyeksi estimasi hingga 17 Des.</desc>
                <line x1="16" y1="92" x2="304" y2="92" stroke="var(--border-strong)" stroke-width="1"/>
                <polyline fill="none" stroke="var(--chart-actual)" stroke-width="3" points="20,76 68,62 116,70 164,52 204,64"/>
                <polyline fill="none" stroke="var(--chart-projection)" stroke-width="3" stroke-dasharray="6 5" points="204,64 252,50 300,38"/>
                <circle cx="204" cy="64" r="4" fill="var(--chart-actual)"/>
                <g font-size="11" fill="var(--muted-fg)">
                  <text x="20" y="106">20 Nov</text><text x="190" y="106">As-of 2 Des</text><text x="268" y="106">17 Des</text>
                </g>
              </svg>
              <div class="chart-legend">
                <span class="legend-item"><span class="legend-line"></span>Data Aktual (garis padat)</span>
                <span class="legend-item"><span class="legend-line is-dashed"></span>Proyeksi Estimasi (garis putus-putus)</span>
              </div>
            </div>
          </article>

          <!-- Ritme Saku Explainable Insight -->
          <article class="card">
            <div class="badge-row">
              <span class="badge badge-warning">Ritme Saku · Perlu Perhatian</span>
              <span class="badge badge-muted">Aturan Terukur</span>
            </div>
            <h2 class="h3" style="margin-top: 8px;">Laju Pengeluaran Kategori Hiburan Meningkat</h2>
            <p class="body-sm muted-text" style="margin-top: 6px;">Pengeluaran hiburan mencapai <strong class="tabular">72%</strong> dari batas anggaran saat periode baru berjalan <strong class="tabular">50%</strong> (ambang pantau: +20% di atas laju waktu).</p>
            <p class="caption-text" style="margin-top: 8px;">Satu transaksi besar tidak diartikan sebagai perubahan kebiasaan permanen. Coba uji pembelian berikutnya sebelum membayar.</p>
            <div class="btn-row" style="margin-top: 12px;">
              <button type="button" class="btn btn-secondary" data-nav="WF-01">Uji di What If?</button>
              <button type="button" class="btn btn-outline" data-nav="LC-01">Baca Panduan</button>
            </div>
          </article>
        </div>

        <!-- Contextual Financial Playground Strip -->
        <article class="card card-muted">
          <div class="badge-row" style="justify-content: space-between; align-items: center;">
            <div>
              <h2 class="h3">Belajar Lewat Simulasi di Financial Playground</h2>
              <p class="body-sm muted-text">Latih skenario 7 hari Rp500.000, simulasi pembelian What If?, dan 7 kategori materi mikro.</p>
            </div>
            <button type="button" class="btn btn-primary" data-nav="FP-01">Buka Playground</button>
          </div>
        </article>
      </section>
    `;
  }

  function renderProfil() {
    return `
      <section class="screen-stack">
        <div class="card">
          <div class="badge-row" style="justify-content: space-between;">
            <div style="display: flex; align-items: center; gap: 12px;">
              <div class="brand-mark" aria-hidden="true">PD</div>
              <div>
                <h2 class="h3">Pengguna Demo SAKUVA</h2>
                <p class="caption-text">demo.mahasiswa@example.invalid · Mahasiswa S1 (18–20 tahun)</p>
              </div>
            </div>
            <span class="badge badge-success">Persetujuan Aktif</span>
          </div>
          <p class="caption-text" style="margin-top: 10px;">Data profil ini sintetis untuk kebutuhan review prototype. Pengaturan persetujuan dan pengakuan wali (untuk usia di bawah 18 tahun) tetap mengikat.</p>
        </div>

        <div class="card">
          <h2 class="h3" style="margin-bottom: 10px;">Sumber Dana &amp; Konektivitas</h2>
          <button type="button" class="row-item row-btn" data-nav="CA-01">
            <div class="row-meta">
              <span class="row-title">Connected Financial Accounts</span>
              <span class="caption-text">Pratinjau konsep Hybrid Connection (Manual, Import CSV, Koneksi Otomatis)</span>
            </div>
            <div class="row-right">
              <span class="badge badge-accent">Konsep — Belum Tersedia</span>
            </div>
          </button>
        </div>

        <div class="card">
          <h2 class="h3" style="margin-bottom: 10px;">Privasi, Persetujuan &amp; Preferensi</h2>
          <div class="list-stack">
            <div class="row-item">
              <div class="row-meta">
                <span class="row-title">Perlindungan Data &amp; RLS</span>
                <span class="caption-text">Admin tidak pernah memiliki akses ke saldo atau transaksi individual pengguna.</span>
              </div>
              <span class="badge badge-primary">Aktif</span>
            </div>
            <div class="row-item">
              <div class="row-meta">
                <span class="row-title">Kepatuhan Usia 17–20 Tahun</span>
                <span class="caption-text">Pengguna di bawah 18 tahun memerlukan pengakuan wali; kelayakan 18+ mitra tidak boleh dilewati.</span>
              </div>
              <span class="badge badge-info">Kebijakan</span>
            </div>
            <button type="button" class="row-item row-btn" data-nav="CORE-00">
              <div class="row-meta">
                <span class="row-title">Lihat Layar Welcome (Referensi #1)</span>
                <span class="caption-text">Tampilkan layar perkenalan SAKUVA</span>
              </div>
              <span class="caption-text">Buka →</span>
            </button>
          </div>
        </div>
      </section>
    `;
  }

  /* ---------- PILLAR 01: Financial Health Check (FH-01..FH-04) ---------- */
  function renderFH01() {
    const r = state.fhReadiness;
    const isWithheld = r === "INSUFFICIENT" || r === "UNKNOWN";
    const metaByState = {
      SUFFICIENT: {
        badge: "badge-success",
        label: "SUFFICIENT · Data cukup",
        score: "76 / 100",
        completeness: "14 dari 14 hari terkonfirmasi (100%)",
        summary: "Pengelolaan anggaranmu cukup konsisten selama periode evaluasi. Menyisihkan cadangan rutin bisa menjadi langkah kecil berikutnya.",
      },
      LIMITED: {
        badge: "badge-warning",
        label: "LIMITED · Data terbatas",
        score: "71 / 100 (Terbatas)",
        completeness: "7 dari 14 hari terkonfirmasi (50%)",
        summary: "Pengelolaan anggaranmu cukup konsisten selama periode evaluasi. Namun, pencatatan pengeluaran masih belum lengkap sehingga hasil ini memiliki keterbatasan.",
      },
      INSUFFICIENT: {
        badge: "badge-danger",
        label: "INSUFFICIENT · Data belum cukup",
        score: null,
        completeness: "3 dari 14 hari terkonfirmasi (< 5 hari minimum)",
        summary: "Skor total tidak dipaksakan karena catatan terkonfirmasi masih kurang dari syarat minimum. Ini bukan penilaian buruk—lengkapi check-in harian terlebih dahulu.",
      },
      UNKNOWN: {
        badge: "badge-muted",
        label: "UNKNOWN · Status data belum terverifikasi",
        score: null,
        completeness: "Validitas periode belum diketahui",
        summary: "Status atau validitas data belum diketahui. SAKUVA tidak pernah menganggap data yang belum tersedia sebagai Rp0 atau kegagalan finansial.",
      },
    }[r];

    return `
      <section class="screen-stack">
        <div class="banner banner-concept" role="note">
          <div class="banner-title">Data Ilustrasi · Model Skor Belum Divalidasi</div>
          <div>Sesuai Blueprint v1.1 §6, model dan bobot skor Financial Health Check memerlukan validasi terpisah sebelum implementasi produksi. Nilai di bawah hanya untuk pratinjau UX.</div>
        </div>

        <!-- Interactive Data Readiness Switcher for Review -->
        <div class="card">
          <h2 class="h4">Uji Status Kesiapan Data (Data Readiness Gate)</h2>
          <p class="caption-text" style="margin-top: 2px;">Pilih status untuk memverifikasi perilaku fail-closed ketika data tidak cukup:</p>
          <div class="chip-bar" style="margin-top: 10px;" role="group" aria-label="Pilih status kesiapan data">
            ${["SUFFICIENT", "LIMITED", "INSUFFICIENT", "UNKNOWN"].map((st) => `
              <button type="button" class="chip ${r === st ? "is-active" : ""}" data-fh-readiness="${st}" aria-pressed="${r === st}">${st}</button>
            `).join("")}
          </div>
        </div>

        <div class="grid-split-5-7">
          <article class="card">
            <div class="badge-row" style="justify-content: space-between;">
              <span class="badge ${metaByState.badge}">${esc(metaByState.label)}</span>
              <span class="caption-text">18 Nov – 1 Des 2026</span>
            </div>
            ${isWithheld ? `
              <div class="banner banner-warn" style="margin-top: 14px;">
                <div class="banner-title">Skor Total Ditahan (Belum Dapat Ditampilkan)</div>
                <div>${esc(metaByState.summary)}</div>
              </div>
              <p class="caption-text" style="margin-top: 10px;">Kelengkapan data: <strong>${esc(metaByState.completeness)}</strong></p>
              <div class="btn-row" style="margin-top: 14px;">
                <button type="button" class="btn btn-primary btn-full" data-nav="CORE-02">Lengkapi Tracking Harian</button>
                <button type="button" class="btn btn-outline btn-full" data-nav="FH-02">Pelajari Prinsip Evaluasi (FH-02)</button>
              </div>
            ` : `
              <div style="margin-top: 14px;">
                <p class="caption-text">Skor Kesehatan Kebiasaan (Ilustrasi)</p>
                <p class="h1 tabular" style="color: var(--primary); margin-top: 4px;">${esc(metaByState.score)}</p>
                <div class="progress-track" style="margin-top: 10px;">
                  <div class="progress-fill ${r === "LIMITED" ? "is-warning" : ""}" style="width: ${r === "LIMITED" ? 71 : 76}%;"></div>
                </div>
                <p class="caption-text" style="margin-top: 8px;">Kelengkapan data: <strong>${esc(metaByState.completeness)}</strong></p>
                <p class="body-sm" style="margin-top: 10px;">${esc(metaByState.summary)}</p>
              </div>
              <div class="btn-row" style="margin-top: 16px;">
                <button type="button" class="btn btn-primary" data-nav="FH-02">Penjelasan Skor (FH-02)</button>
                <button type="button" class="btn btn-secondary" data-nav="FH-03">5 Indikator (FH-03)</button>
                <button type="button" class="btn btn-outline" data-nav="FH-04">Rencana Perbaikan (FH-04)</button>
              </div>
            `}
          </article>

          <article class="card">
            <h2 class="h3">Ringkasan 5 Indikator Kebiasaan</h2>
            <p class="caption-text" style="margin-top: 4px;">${isWithheld ? "Indikator membutuhkan data terkonfirmasi minimum; tidak ada indikator yang diubah menjadi Rp0." : "Klik FH-03 untuk definisi lengkap, dasar data, dan keterbatasan tiap indikator."}</p>
            <div class="list-stack" style="margin-top: 12px;">
              ${FH_INDICATORS.map((ind) => `
                <div class="row-item">
                  <div class="row-meta">
                    <span class="row-title">${esc(ind.name)}</span>
                    <span class="caption-text">${esc(ind.idLabel)}</span>
                  </div>
                  <span class="badge ${isWithheld ? "badge-muted" : ind.badge}">${isWithheld ? "Menunggu data" : esc(ind.status)}</span>
                </div>
              `).join("")}
            </div>
          </article>
        </div>
      </section>
    `;
  }

  function renderFH02() {
    return `
      <section class="screen-stack">
        <div class="banner banner-concept">
          <div class="banner-title">FH-02 · Transparansi &amp; Keterbatasan (Model Ilustrasi)</div>
          <div>Setiap evaluasi wajib menjelaskan periode, kelengkapan data, dasar perhitungan, dan batasannya.</div>
        </div>
        <div class="grid-2">
          <article class="card">
            <h2 class="h3">Dasar Evaluasi Periode</h2>
            <div class="list-stack" style="margin-top: 12px;">
              <div class="row-item"><span>Periode Evaluasi</span><strong>18 Nov – 1 Des 2026 (14 hari)</strong></div>
              <div class="row-item"><span>Status Data Readiness</span><span class="badge badge-info">${esc(state.fhReadiness)}</span></div>
              <div class="row-item"><span>Sumber Data</span><strong>Catatan Manual &amp; Anggaran</strong></div>
              <div class="row-item"><span>Status Validasi Model</span><span class="badge badge-accent">Belum Divalidasi (Ilustrasi)</span></div>
            </div>
          </article>
          <article class="card">
            <h2 class="h3">7 Prinsip Evaluasi Adil SAKUVA</h2>
            <ul class="body-sm" style="margin: 10px 0 0; padding-left: 18px; display: flex; flex-direction: column; gap: 6px;">
              <li>Tidak menganggap saldo rendah sebagai kebiasaan buruk.</li>
              <li>Tidak memberi penalti karena uang saku kecil.</li>
              <li>Tidak menganggap data kosong (UNKNOWN/INCOMPLETE) sebagai Rp0.</li>
              <li>Tidak menganggap nihil transaksi sebagai bukti kesehatan finansial.</li>
              <li>Bukan penilaian kredit atau kelayakan pinjaman.</li>
              <li>Tidak membuat klaim kesehatan finansial absolut.</li>
              <li>Menggunakan indikator yang dapat dijelaskan dan diuji.</li>
            </ul>
          </article>
        </div>
        <div class="btn-row">
          <button type="button" class="btn btn-primary" data-nav="FH-03">Lihat Detail 5 Indikator (FH-03)</button>
          <button type="button" class="btn btn-secondary" data-nav="FH-04">Buka Rencana Perbaikan (FH-04)</button>
        </div>
      </section>
    `;
  }

  function renderFH03() {
    const isWithheld = state.fhReadiness === "INSUFFICIENT" || state.fhReadiness === "UNKNOWN";
    return `
      <section class="screen-stack">
        <div class="card">
          <div class="badge-row" style="justify-content: space-between;">
            <h2 class="h2">5 Indikator Financial Health (FH-03)</h2>
            <span class="badge badge-accent">Data Ilustrasi</span>
          </div>
          <p class="body-sm muted-text" style="margin-top: 6px;">Buka tiap indikator untuk melihat definisi, data yang digunakan, dan keterbatasannya.</p>
        </div>
        <div class="list-stack">
          ${FH_INDICATORS.map((ind) => `
            <details class="disclosure" open>
              <summary>
                <div>
                  <div>${esc(ind.name)}</div>
                  <div class="caption-text">${esc(ind.idLabel)}</div>
                </div>
                <span class="badge ${isWithheld ? "badge-muted" : ind.badge} tabular">${isWithheld ? "Belum dapat dihitung" : `${ind.pct}% · ${ind.status}`}</span>
              </summary>
              <div class="disclosure-body">
                <div class="progress-track">
                  <div class="progress-fill ${isWithheld ? "is-muted" : ind.pct < 60 ? "is-warning" : ""}" style="width: ${isWithheld ? 0 : ind.pct}%;"></div>
                </div>
                <p class="body-sm"><strong>Definisi:</strong> ${esc(ind.definition)}</p>
                <p class="body-sm"><strong>Dasar data:</strong> ${esc(ind.basis)}</p>
                <p class="caption-text"><strong>Keterbatasan:</strong> ${esc(ind.limitation)}</p>
              </div>
            </details>
          `).join("")}
        </div>
        <div class="btn-row">
          <button type="button" class="btn btn-primary" data-nav="FH-04">Lanjut ke Rekomendasi &amp; Rencana (FH-04)</button>
        </div>
      </section>
    `;
  }

  function renderFH04() {
    const steps = [
      { key: "step1", title: "Lakukan check-in harian minimal 5 hari berturut-turut (termasuk tandai NO_SPENDING)", action: "Buka Transaksi", route: "CORE-02" },
      { key: "step2", title: "Tinjau batas pos Hiburan yang sudah mencapai 72% sebelum membeli keinginan baru", action: "Uji di What If?", route: "WF-01" },
      { key: "step3", title: "Latih penyesuaian dana darurat ringan lewat Scenario Lab 7 hari", action: "Buka Scenario Lab", route: "SL-01" },
    ];
    return `
      <section class="screen-stack">
        <div class="card">
          <div class="badge-row">
            <span class="badge badge-primary">FH-04 · Rencana Perbaikan</span>
            <span class="badge badge-muted">Langkah Kecil &amp; Ramah</span>
          </div>
          <h2 class="h2" style="margin-top: 8px;">Rekomendasi Praktis Minggu Ini</h2>
          <p class="body-sm muted-text" style="margin-top: 4px;">Pilih satu langkah yang paling realistis untukmu. Tandai progres hanya tersimpan sementara di memori prototype.</p>
          <div class="list-stack" style="margin-top: 14px;">
            ${steps.map((s) => `
              <div class="alloc-row">
                <label style="display: flex; align-items: flex-start; gap: 10px; cursor: pointer; min-height: 44px;">
                  <input type="checkbox" data-fh-check="${s.key}" ${state.fhPlanChecked[s.key] ? "checked" : ""} style="width: 20px; height: 20px; margin-top: 2px; flex-shrink: 0;" />
                  <span class="body-sm" style="${state.fhPlanChecked[s.key] ? "text-decoration: line-through; color: var(--muted-fg);" : ""}">${esc(s.title)}</span>
                </label>
                <div>
                  <button type="button" class="btn btn-secondary" data-nav="${s.route}">${esc(s.action)}</button>
                </div>
              </div>
            `).join("")}
          </div>
        </div>
        <div class="card card-muted">
          <h3 class="h4">Materi Kontekstual Terkait</h3>
          <p class="body-sm muted-text" style="margin-top: 4px;">Pelajari cara menyusun anggaran yang realistis sesuai pola uang sakumu.</p>
          <div style="margin-top: 10px;">
            <button type="button" class="btn btn-outline" data-open-lesson="les-budgeting">Baca: Menyusun Anggaran Realistis (LC-02)</button>
          </div>
        </div>
      </section>
    `;
  }

  /* ---------- HUB: Financial Playground (FP-01) ---------- */
  function renderFP01() {
    return `
      <section class="screen-stack">
        ${simulationBannerHtml("Financial Playground menyatukan Scenario Lab, What If?, dan Financial Learning Companion dalam satu ruang latihan aman.")}
        <div class="grid-3">
          <article class="card card-interactive">
            <div class="badge-row">
              <span class="badge badge-primary">Pilar 02 · P1 Flagship</span>
              <span class="badge badge-info">7 Hari · Rp500.000</span>
            </div>
            <h2 class="h3" style="margin-top: 10px;">Scenario Lab</h2>
            <p class="body-sm muted-text" style="margin-top: 6px;">Atur uang saku Rp500.000 untuk 7 hari, hadapi pengeluaran tak terduga, dan pelajari konsekuensi keputusanmu.</p>
            <div style="margin-top: 14px;">
              <button type="button" class="btn btn-primary btn-full" data-nav="SL-01">Mulai Scenario Lab</button>
            </div>
          </article>

          <article class="card card-interactive">
            <div class="badge-row">
              <span class="badge badge-primary">Pilar 03 · P1 Flagship</span>
              <span class="badge badge-info">Cepat &lt;15 detik</span>
            </div>
            <h2 class="h3" style="margin-top: 10px;">What If?</h2>
            <p class="body-sm muted-text" style="margin-top: 6px;">Uji pembelian hipotetis (mis. Rp250.000 dari saldo simulasi Rp800.000) dan bandingkan alternatif sebelum membayar.</p>
            <div style="margin-top: 14px;">
              <button type="button" class="btn btn-primary btn-full" data-nav="WF-01">Coba What If?</button>
            </div>
          </article>

          <article class="card card-interactive">
            <div class="badge-row">
              <span class="badge badge-secondary badge-primary">Pilar 04 · P2</span>
              <span class="badge badge-muted">7 Kategori · Tanpa Kuis</span>
            </div>
            <h2 class="h3" style="margin-top: 10px;">Learning Companion</h2>
            <p class="body-sm muted-text" style="margin-top: 6px;">Materi mikro kontekstual yang terhubung dengan hasil simulasi dan ritme keuanganmu—dilengkapi refleksi ramah.</p>
            <div style="margin-top: 14px;">
              <button type="button" class="btn btn-secondary btn-full" data-nav="LC-01">Jelajahi Materi</button>
            </div>
          </article>
        </div>
      </section>
    `;
  }

  /* ---------- PILLAR 02: Scenario Lab (SL-01..SL-05) ---------- */
  function renderSL01() {
    return `
      <section class="screen-stack">
        ${simulationBannerHtml("Seluruh modal dan transaksi di Scenario Lab bersifat simulasi terisolasi.")}
        <article class="card card-interactive">
          <div class="badge-row">
            <span class="badge badge-success">Tersedia di Prototype</span>
            <span class="badge badge-info">Modal Simulasi Rp500.000 · 7 Hari</span>
          </div>
          <h2 class="h2" style="margin-top: 10px;">Atur Uang Sakumu Selama 7 Hari</h2>
          <p class="body-sm muted-text" style="margin-top: 6px;">Alokasikan Rp500.000 ke 5 pos kebutuhan pelajar, lalu sesuaikan keputusanmu saat muncul pengeluaran mendadak di tengah minggu.</p>
          <div style="margin-top: 14px;">
            <button type="button" class="btn btn-primary btn-full" data-nav="SL-02">Pilih Skenario Ini</button>
          </div>
        </article>

        <div class="grid-2">
          <article class="card card-muted">
            <span class="badge badge-muted">Konsep Skenario Berikutnya</span>
            <h3 class="h4" style="margin-top: 8px;">Minggu Ujian &amp; Tugas Kelompok</h3>
            <p class="caption-text" style="margin-top: 4px;">Mengelola biaya cetak, kuota tambahan, dan makan cepat saat jadwal padat.</p>
          </article>
          <article class="card card-muted">
            <span class="badge badge-muted">Konsep Skenario Berikutnya</span>
            <h3 class="h4" style="margin-top: 8px;">Rencana Liburan Akhir Semester</h3>
            <p class="caption-text" style="margin-top: 4px;">Menabung bertahap 4 minggu tanpa mengorbankan kebutuhan harian.</p>
          </article>
        </div>
      </section>
    `;
  }

  function renderSL02() {
    return `
      <section class="screen-stack">
        ${simulationBannerHtml("Tidak ada satu pola alokasi yang dianggap paling benar untuk semua orang.")}
        <article class="card">
          <span class="badge badge-primary">SL-02 · Tantangan Keuangan</span>
          <h2 class="h2" style="margin-top: 8px;">Atur Uang Sakumu Selama 7 Hari</h2>
          <div class="hero-card" style="margin-top: 14px;">
            <p class="caption-text" style="color: rgb(255 255 255 / 82%);">Modal Simulasi 7 Hari</p>
            <p class="hero-amount tabular">${rp(state.slCapital)}</p>
            <p class="caption-text" style="color: rgb(255 255 255 / 84%);">Bagikan ke 5 kategori: Makanan, Transportasi, Kebutuhan Kuliah, Hiburan, dan Tabungan.</p>
          </div>
          <ul class="body-sm" style="margin: 14px 0 0; padding-left: 18px; display: flex; flex-direction: column; gap: 6px;">
            <li>Pastikan total alokasi tepat <strong>${rp(state.slCapital)}</strong>.</li>
            <li>Di Hari ke-4, kamu akan menghadapi <strong>kejadian tak terduga</strong> dan menyesuaikan keputusanmu.</li>
            <li>Di akhir, kamu menerima evaluasi ramah dan rekomendasi materi kontekstual.</li>
          </ul>
          <div style="margin-top: 16px;">
            <button type="button" class="btn btn-primary btn-full" data-nav="SL-03">Mulai Alokasi Anggaran (SL-03)</button>
          </div>
        </article>
      </section>
    `;
  }

  function renderSL03() {
    const total = Object.values(state.slAlloc).reduce((a, b) => a + b, 0);
    const diff = state.slCapital - total;
    const isExact = diff === 0;
    const statusBanner = isExact
      ? `<div class="banner banner-success" role="status"><div class="banner-title">Total alokasi pas ${rp(state.slCapital)}</div><div>Siap menghadapi simulasi Hari ke-4.</div></div>`
      : diff > 0
      ? `<div class="banner banner-warn" role="status"><div class="banner-title">Masih tersisa ${rp(diff)} belum dialokasikan</div><div>Tambahkan ke pos Tabungan atau kategori lain hingga total tepat ${rp(state.slCapital)}.</div></div>`
      : `<div class="banner banner-danger" role="alert"><div class="banner-title">Melebihi modal simulasi sebesar ${rp(Math.abs(diff))}</div><div>Kurangi alokasi pada salah satu kategori agar sesuai modal ${rp(state.slCapital)}.</div></div>`;

    return `
      <section class="screen-stack">
        ${simulationBannerHtml("SL-03 · Atur sendiri alokasi 7 harimu dalam integer Rupiah.")}
        <div class="grid-split">
          <div class="card">
            <div class="badge-row" style="justify-content: space-between; margin-bottom: 10px;">
              <h2 class="h3">Alokasi 5 Kategori</h2>
              <div class="btn-row">
                <button type="button" class="btn btn-outline" style="min-height: 36px; padding: 4px 10px; font-size: 12px;" data-sl-preset="balanced">Contoh Seimbang</button>
                <button type="button" class="btn btn-outline" style="min-height: 36px; padding: 4px 10px; font-size: 12px;" data-sl-preset="saving">Contoh Fokus Cadangan</button>
              </div>
            </div>
            <p class="caption-text" style="margin-bottom: 12px;">Tombol contoh hanya titik awal opsional—bukan satu-satunya pola yang benar.</p>
            <div class="list-stack">
              ${SCENARIO_CATS.map((cat) => {
                const val = state.slAlloc[cat.key];
                const pct = Math.round((val / state.slCapital) * 100);
                return `
                  <div class="alloc-row">
                    <div class="alloc-top">
                      <div>
                        <label class="field-label" for="sl-input-${cat.key}">${esc(cat.label)}</label>
                        <span class="badge badge-muted" style="margin-left: 6px;">${esc(cat.tag)}</span>
                      </div>
                      <span class="caption-text tabular"><strong>${pct}%</strong> (${rp(val)})</span>
                    </div>
                    <div class="stepper-group">
                      <button type="button" class="stepper-btn" data-sl-step="${cat.key}" data-delta="-25000" aria-label="Kurangi ${esc(cat.label)} Rp25.000" ${val <= 0 ? "disabled" : ""}>−</button>
                      <div class="input-wrap">
                        <span class="input-prefix">Rp</span>
                        <input id="sl-input-${cat.key}" class="text-input tabular" type="number" inputmode="numeric" min="0" step="5000" value="${val}" data-sl-input="${cat.key}" />
                      </div>
                      <button type="button" class="stepper-btn" data-sl-step="${cat.key}" data-delta="25000" aria-label="Tambah ${esc(cat.label)} Rp25.000">+</button>
                    </div>
                  </div>
                `;
              }).join("")}
            </div>
          </div>

          <div class="screen-stack">
            <div class="card">
              <h3 class="h3">Ringkasan Alokasi</h3>
              <div class="list-stack" style="margin-top: 10px;">
                <div class="row-item"><span>Modal Simulasi</span><strong class="tabular">${rp(state.slCapital)}</strong></div>
                <div class="row-item"><span>Total Dialokasikan</span><strong class="tabular">${rp(total)}</strong></div>
                <div class="row-item"><span>Sisa / Selisih</span><strong class="tabular">${diff >= 0 ? rp(diff) : "-" + rp(Math.abs(diff))}</strong></div>
              </div>
              <div style="margin-top: 12px;">${statusBanner}</div>
              <div style="margin-top: 14px;">
                <button type="button" class="btn btn-primary btn-full" data-nav="SL-04" ${isExact ? "" : "disabled"}>
                  Lanjut ke Hari ke-4 (Kejadian Tak Terduga)
                </button>
              </div>
            </div>
          </div>
        </div>
      </section>
    `;
  }

  function renderSL04() {
    // Clamp adjustments so they never exceed current allocation
    SCENARIO_CATS.forEach((c) => {
      if (state.slAdjust[c.key] > state.slAlloc[c.key]) state.slAdjust[c.key] = state.slAlloc[c.key];
      if (state.slAdjust[c.key] < 0) state.slAdjust[c.key] = 0;
    });
    const covered = Object.values(state.slAdjust).reduce((a, b) => a + b, 0);
    const remainingGap = state.slEventCost - covered;
    const isCovered = remainingGap === 0;

    return `
      <section class="screen-stack">
        ${simulationBannerHtml("SL-04 · Latih kemampuan menyesuaikan alokasi tanpa panik.")}
        <div class="banner banner-warn" role="alert">
          <div class="banner-title">Kejadian Tak Terduga · Hari ke-4: ${rp(state.slEventCost)}</div>
          <div>Printer kos rusak menjelang pengumpulan tugas kuliah. Kamu perlu mencetak &amp; menjilid di luar seharga <strong>${rp(state.slEventCost)}</strong>. Pilih pos mana yang ingin kamu sesuaikan.</div>
        </div>

        <div class="grid-split">
          <div class="card">
            <h2 class="h3" style="margin-bottom: 10px;">Sumber Penyesuaian Dana</h2>
            <div class="list-stack">
              ${SCENARIO_CATS.map((cat) => {
                const orig = state.slAlloc[cat.key];
                const cut = state.slAdjust[cat.key];
                const after = orig - cut;
                return `
                  <div class="alloc-row">
                    <div class="alloc-top">
                      <div>
                        <strong>${esc(cat.label)}</strong>
                        <span class="caption-text"> · Awal ${rp(orig)}</span>
                      </div>
                      <span class="badge ${cut > 0 ? "badge-warning" : "badge-muted"} tabular">Ambil ${rp(cut)} → Sisa ${rp(after)}</span>
                    </div>
                    <div class="stepper-group">
                      <button type="button" class="stepper-btn" data-sl-adj="${cat.key}" data-delta="-25000" aria-label="Kurangi potongan ${esc(cat.label)}" ${cut <= 0 ? "disabled" : ""}>−</button>
                      <div class="card-muted" style="padding: 10px 12px; text-align: center; font-weight: 700;" class="tabular">${rp(cut)}</div>
                      <button type="button" class="stepper-btn" data-sl-adj="${cat.key}" data-delta="25000" aria-label="Tambah potongan ${esc(cat.label)}" ${cut + 25000 > orig ? "disabled" : ""}>+</button>
                    </div>
                  </div>
                `;
              }).join("")}
            </div>
          </div>

          <div class="card">
            <h3 class="h3">Status Penyesuaian</h3>
            <div class="list-stack" style="margin-top: 10px;">
              <div class="row-item"><span>Biaya Tak Terduga</span><strong class="tabular">${rp(state.slEventCost)}</strong></div>
              <div class="row-item"><span>Sudah Ditutup</span><strong class="tabular">${rp(covered)}</strong></div>
              <div class="row-item"><span>Sisa Kekurangan</span><strong class="tabular">${remainingGap >= 0 ? rp(remainingGap) : "Kelebihan " + rp(Math.abs(remainingGap))}</strong></div>
            </div>
            <div style="margin-top: 12px;">
              ${isCovered
                ? `<div class="banner banner-success"><div class="banner-title">Biaya ${rp(state.slEventCost)} berhasil ditutup!</div><div>Lihat evaluasi dan refleksi keputusanmu.</div></div>`
                : `<div class="banner banner-warn"><div class="banner-title">${remainingGap > 0 ? `Masih perlu menutup ${rp(remainingGap)}` : `Kelebihan penyesuaian ${rp(Math.abs(remainingGap))}`}</div><div>Atur potongan hingga tepat ${rp(state.slEventCost)}.</div></div>`}
            </div>
            <div style="margin-top: 14px;">
              <button type="button" class="btn btn-primary btn-full" id="btn-sl-finish" ${isCovered ? "" : "disabled"}>Lihat Hasil &amp; Refleksi (SL-05)</button>
            </div>
          </div>
        </div>
      </section>
    `;
  }

  function renderSL05() {
    const afterFood = state.slAlloc.makanan - state.slAdjust.makanan;
    const afterTrans = state.slAlloc.transportasi - state.slAdjust.transportasi;
    const afterSave = state.slAlloc.tabungan - state.slAdjust.tabungan;
    const usedFlexible = state.slAdjust.hiburan + state.slAdjust.tabungan;
    const needsProtected = afterFood >= 125000 && afterTrans >= 50000;

    return `
      <section class="screen-stack">
        ${simulationBannerHtml("SL-05 · Evaluasi ini membantu memahami konsekuensi—bukan menghakimi pilihanmu.")}
        <article class="card">
          <div class="badge-row">
            <span class="badge badge-success">Skenario Selesai</span>
            <span class="badge badge-info">Atur Uang Sakumu Selama 7 Hari</span>
          </div>
          <h2 class="h2" style="margin-top: 8px;">Ringkasan Keputusanmu</h2>
          <p class="body-sm muted-text" style="margin-top: 6px;">
            ${usedFlexible >= state.slEventCost
              ? "Kamu berhasil menutup biaya mendadak Rp75.000 dari pos cadangan dan hiburan sehingga kebutuhan pokok harian tetap terjaga."
              : "Kamu menyesuaikan sebagian pos harian untuk menutup biaya mendadak Rp75.000. Ini menunjukkan pentingnya menyisakan ruang cadangan kecil sejak awal minggu."}
          </p>

          <div class="list-stack" style="margin-top: 14px;">
            <div class="row-item"><span>1. Kesesuaian Total Anggaran</span><span class="badge badge-success">Terpenuhi (${rp(state.slCapital)})</span></div>
            <div class="row-item"><span>2. Pemenuhan Kebutuhan Pokok</span><span class="badge ${needsProtected ? "badge-success" : "badge-warning"}">${needsProtected ? "Terjaga baik" : "Perlu penyesuaian ketat"}</span></div>
            <div class="row-item"><span>3. Kemampuan Menyesuaikan Alokasi</span><span class="badge badge-primary">Berhasil menutup ${rp(state.slEventCost)}</span></div>
            <div class="row-item"><span>4. Sisa Tabungan / Cadangan</span><strong class="tabular">${rp(afterSave)}</strong></div>
          </div>

          <h3 class="h4" style="margin-top: 16px;">Perbandingan Sebelum vs Sesudah Kejadian</h3>
          <table class="data-table" style="margin-top: 6px;">
            <thead><tr><th>Kategori</th><th class="num">Awal</th><th class="num">Penyesuaian</th><th class="num">Akhir</th></tr></thead>
            <tbody>
              ${SCENARIO_CATS.map((c) => `
                <tr>
                  <td>${esc(c.label)}</td>
                  <td class="num tabular">${rp(state.slAlloc[c.key])}</td>
                  <td class="num tabular">${state.slAdjust[c.key] > 0 ? "-" + rp(state.slAdjust[c.key]) : "Rp0"}</td>
                  <td class="num tabular"><strong>${rp(state.slAlloc[c.key] - state.slAdjust[c.key])}</strong></td>
                </tr>
              `).join("")}
            </tbody>
          </table>
        </article>

        <article class="card">
          <h3 class="h3">Refleksi Singkat (In-Memory)</h3>
          <p class="body-sm muted-text" style="margin-top: 4px;">Apa pelajaran utama yang terasa paling relevan untuk minggu depan?</p>
          <div class="chip-bar" style="margin-top: 10px;">
            ${[
              "Menyiapkan pos cadangan kecil sejak awal minggu",
              "Menjaga pos makan & transport sebelum hiburan",
              "Melakukan simulasi sebelum belanja keinginan",
            ].map((opt) => `
              <button type="button" class="chip ${state.slReflection === opt ? "is-active" : ""}" data-sl-reflect="${esc(opt)}">${esc(opt)}</button>
            `).join("")}
          </div>
          ${state.slReflection ? `<p class="caption-text" style="margin-top: 8px; color: var(--success);">Refleksi dicatat sementara di sesi demo: "${esc(state.slReflection)}"</p>` : ""}
        </article>

        <!-- Contextual Bridge to Pillar 04 (Blueprint §3 Example) -->
        <article class="card card-muted">
          <div class="badge-row">
            <span class="badge badge-primary">Rekomendasi Kontekstual · Pilar 04</span>
          </div>
          <h3 class="h3" style="margin-top: 8px;">Bagaimana Menentukan Prioritas Pengeluaran?</h3>
          <p class="body-sm muted-text" style="margin-top: 4px;">Lanjutkan latihanmu dengan materi mikro 3 menit mengenai cara memprioritaskan pos saat muncul pengeluaran tak terduga.</p>
          <div class="btn-row" style="margin-top: 12px;">
            <button type="button" class="btn btn-primary" data-open-lesson="les-priority">Pelajari Materi Ini (LC-02)</button>
            <button type="button" class="btn btn-outline" data-sl-reset="1">Coba Skenario Lagi</button>
          </div>
        </article>
      </section>
    `;
  }

  /* ---------- PILLAR 03: What If? (WF-01..WF-04) ---------- */
  function renderWF01() {
    return `
      <section class="screen-stack">
        ${simulationBannerHtml("What If? menghitung dampak pembelian hipotetis secara instan tanpa menyentuh saldo atau catatan aktual.")}
        <article class="card">
          <span class="badge badge-info">WF-01 · Pilar 03 (P1)</span>
          <h2 class="h2" style="margin-top: 8px;">Uji Keputusan Sebelum Membayar</h2>
          <p class="body-sm muted-text" style="margin-top: 6px;">Masukkan rencana pembelianmu dan lihat perubahan saldo simulasi, dampak ke anggaran kategori, serta alternatif yang lebih tenang.</p>
          <div class="card-sim" style="margin-top: 14px;">
            <p class="caption-text">Contoh Ilustrasi Blueprint v1.1:</p>
            <p class="body-sm" style="margin-top: 4px;">Saldo simulasi <strong class="tabular">Rp800.000</strong> − Harga barang <strong class="tabular">Rp250.000</strong> = Saldo setelah simulasi <strong class="tabular">Rp550.000</strong>.</p>
          </div>
          <div style="margin-top: 16px;">
            <button type="button" class="btn btn-primary btn-full" data-nav="WF-02">Mulai Simulasi Pembelian (WF-02)</button>
          </div>
        </article>
      </section>
    `;
  }

  function renderWF02() {
    return `
      <section class="screen-stack">
        ${simulationBannerHtml("WF-02 · Semua angka menggunakan integer Rupiah dan tidak disimpan sebagai transaksi.")}
        <form id="wf-form" class="card screen-stack" novalidate>
          <div class="field">
            <label class="field-label" for="wf-balance">Saldo Simulasi (Rp)</label>
            <div class="input-wrap">
              <span class="input-prefix">Rp</span>
              <input id="wf-balance" name="balance" type="number" inputmode="numeric" min="0" step="10000" class="text-input tabular" value="${state.wfBalance}" />
            </div>
            <span class="caption-text">Default ilustrasi Blueprint: Rp800.000 (terpisah dari saldo aktual).</span>
          </div>

          <div class="field">
            <label class="field-label" for="wf-item">Rencana Pembelian Hipotetis</label>
            <div class="input-wrap">
              <input id="wf-item" name="item" type="text" class="text-input" value="${esc(state.wfItem)}" placeholder="Contoh: Headphone / Tiket Konser" />
            </div>
          </div>

          <div class="field">
            <label class="field-label" for="wf-category">Kategori</label>
            <select id="wf-category" name="category" class="select-box">
              ${["Hiburan", "Makanan", "Kebutuhan Kuliah", "Transportasi", "Lainnya"].map((c) => `
                <option value="${esc(c)}" ${state.wfCategory === c ? "selected" : ""}>${esc(c)}</option>
              `).join("")}
            </select>
          </div>

          <div class="field">
            <label class="field-label" for="wf-amount">Harga Barang (Integer Rupiah)</label>
            <div class="input-wrap">
              <span class="input-prefix">Rp</span>
              <input id="wf-amount" name="amount" type="number" inputmode="numeric" min="1" step="5000" class="text-input tabular" value="${state.wfAmount}" aria-describedby="wf-amount-err" />
            </div>
            <div class="chip-bar" style="margin-top: 6px;">
              ${[50000, 150000, 250000, 400000].map((v) => `
                <button type="button" class="chip ${state.wfAmount === v ? "is-active" : ""}" data-wf-quick="${v}">${rp(v)}</button>
              `).join("")}
            </div>
            <p id="wf-amount-err" class="field-error" role="alert">${esc(state.wfError)}</p>
          </div>

          <label style="display: flex; align-items: center; gap: 10px; min-height: 44px; cursor: pointer;">
            <input type="checkbox" id="wf-toggle-goal" ${state.wfHasSavingsGoal ? "checked" : ""} style="width: 20px; height: 20px;" />
            <span class="body-sm">Sertakan ilustrasi target tabungan (${rp(state.wfSavingsGoalTarget)}) dalam analisis</span>
          </label>

          <button type="submit" class="btn btn-primary btn-full">Lihat Analisis Dampak (WF-03)</button>
        </form>
      </section>
    `;
  }

  function renderWF03() {
    const remaining = state.wfBalance - state.wfAmount;
    const pctUsed = state.wfBalance > 0 ? Math.round((state.wfAmount / state.wfBalance) * 100) : 100;
    const remPct = Math.max(0, Math.min(100, state.wfBalance > 0 ? Math.round((remaining / state.wfBalance) * 100) : 0));
    const isDeficit = remaining < 0;

    // Illustrative category budget lookup
    const catBudget = DEMO_BUDGETS.find((b) => b.name === state.wfCategory) || { name: state.wfCategory, actual: 100000, limit: 300000 };
    const simCatTotal = catBudget.actual + state.wfAmount;
    const simCatPct = Math.round((simCatTotal / catBudget.limit) * 100);

    return `
      <section class="screen-stack">
        ${simulationBannerHtml("WF-03 · Nilai di bawah adalah hasil simulasi hipotetis. Saldo aktualmu tetap tidak berubah.")}
        ${isDeficit ? `
          <div class="banner banner-danger" role="alert">
            <div class="banner-title">Melebihi Saldo Simulasi Sebesar ${rp(Math.abs(remaining))}</div>
            <div>Pembelian hipotetis ini lebih besar dari saldo simulasi ${rp(state.wfBalance)}. Pertimbangkan opsi lebih hemat atau tunda di langkah berikutnya.</div>
          </div>
        ` : ""}

        <div class="grid-split-5-7">
          <article class="card card-sim">
            <span class="badge badge-info">Hasil Simulasi · ${esc(state.wfItem || "Rencana Pembelian")}</span>
            <div class="list-stack" style="margin-top: 12px;">
              <div class="row-item"><span>Saldo Simulasi Awal</span><strong class="tabular">${rp(state.wfBalance)}</strong></div>
              <div class="row-item"><span>Harga Pembelian Hipotetis</span><strong class="tabular" style="color: var(--danger);">-${rp(state.wfAmount)} (${pctUsed}%)</strong></div>
              <div class="row-item" style="background: var(--info-soft);">
                <span><strong>Saldo Setelah Simulasi</strong></span>
                <strong class="h2 tabular" style="color: ${isDeficit ? "var(--danger)" : "var(--info-soft-fg)"};">${remaining >= 0 ? rp(remaining) : "-" + rp(Math.abs(remaining))}</strong>
              </div>
            </div>
            <div class="chart-box" style="margin-top: 14px;">
              <svg viewBox="0 0 300 72" width="100%" height="72" role="img" aria-labelledby="wf-bar-title wf-bar-desc">
                <title id="wf-bar-title">Perbandingan saldo simulasi sebelum dan sesudah pembelian</title>
                <desc id="wf-bar-desc">Saldo simulasi awal ${rp(state.wfBalance)}, saldo setelah simulasi ${rp(Math.max(0, remaining))} (${remPct}% tersisa).</desc>
                <text x="0" y="14" font-size="11" fill="var(--muted-fg)">Sebelum (${rp(state.wfBalance)})</text>
                <rect x="0" y="20" width="300" height="14" rx="7" fill="var(--chart-actual)"/>
                <text x="0" y="50" font-size="11" fill="var(--muted-fg)">Sesudah Simulasi (${remaining >= 0 ? rp(remaining) : "Defisit " + rp(Math.abs(remaining))})</text>
                <rect x="0" y="56" width="300" height="14" rx="7" fill="var(--surface-muted)" stroke="var(--info)" stroke-dasharray="4 3"/>
                <rect x="0" y="56" width="${Math.round(remPct * 3)}" height="14" rx="7" fill="var(--info)"/>
              </svg>
            </div>
          </article>

          <article class="card">
            <h2 class="h3">Dampak pada Anggaran &amp; Target</h2>
            <div class="list-stack" style="margin-top: 12px;">
              <div class="alloc-row">
                <div class="alloc-top">
                  <strong>Dampak Anggaran ${esc(catBudget.name)} (Simulasi)</strong>
                  <span class="badge ${simCatPct >= 100 ? "badge-danger" : simCatPct >= 80 ? "badge-warning" : "badge-primary"} tabular">${simCatPct}% terpakai</span>
                </div>
                <p class="caption-text tabular">Dari aktual ${rp(catBudget.actual)} menjadi simulasi ${rp(simCatTotal)} (batas ${rp(catBudget.limit)}).</p>
              </div>
              <div class="alloc-row">
                <div class="alloc-top">
                  <strong>Dampak Target Tabungan</strong>
                  <span class="badge ${state.wfHasSavingsGoal ? "badge-info" : "badge-muted"}">${state.wfHasSavingsGoal ? "Data Ilustrasi Tersedia" : "Belum Dikonfigurasi"}</span>
                </div>
                <p class="caption-text">
                  ${state.wfHasSavingsGoal
                    ? `Jika menyisihkan ${rp(state.wfSavingsGoalTarget)} untuk target tabungan, ruang sisa simulasi menjadi ${remaining - state.wfSavingsGoalTarget >= 0 ? rp(remaining - state.wfSavingsGoalTarget) : "kurang " + rp(Math.abs(remaining - state.wfSavingsGoalTarget))}.`
                    : "Target tabungan belum diatur; dampak tabungan tidak dihitung agar tidak membuat asumsi sepihak."}
                </p>
              </div>
            </div>
            <div class="btn-row" style="margin-top: 16px;">
              <button type="button" class="btn btn-primary" data-nav="WF-04">Bandingkan Alternatif (WF-04)</button>
              <button type="button" class="btn btn-outline" data-nav="WF-02">Ubah Nominal</button>
            </div>
          </article>
        </div>
      </section>
    `;
  }

  function renderWF04() {
    const cheaper = Math.max(25000, Math.round((state.wfAmount * 0.6) / 5000) * 5000);
    const saveDiff = Math.max(0, state.wfAmount - cheaper);
    const alts = [
      {
        title: "Opsi A · Beli Sekarang",
        cost: state.wfAmount,
        rem: state.wfBalance - state.wfAmount,
        badge: "badge-warning",
        note: "Kebutuhan langsung terpenuhi, namun ruang sisa simulasi langsung berkurang.",
      },
      {
        title: "Opsi B · Alternatif Lebih Hemat",
        cost: cheaper,
        rem: state.wfBalance - cheaper,
        badge: "badge-info",
        note: `Menghemat sekitar ${rp(saveDiff)} sambil tetap memenuhi fungsi utama.`,
      },
      {
        title: "Opsi C · Tunda 7 Hari",
        cost: 0,
        rem: state.wfBalance,
        badge: "badge-success",
        note: "Memberi waktu mengecek prioritas minggu ini dan menjaga saldo simulasi utuh.",
      },
    ];

    return `
      <section class="screen-stack">
        ${simulationBannerHtml("WF-04 · Pilih keputusan yang paling nyaman untukmu. Tidak ada transaksi aktual yang dibuat.")}
        <div class="grid-3">
          ${alts.map((a) => `
            <article class="card">
              <span class="badge ${a.badge}">${esc(a.title)}</span>
              <p class="caption-text" style="margin-top: 10px;">Nominal simulasi</p>
              <p class="h2 tabular">${rp(a.cost)}</p>
              <p class="caption-text" style="margin-top: 6px;">Sisa simulasi: <strong class="tabular">${a.rem >= 0 ? rp(a.rem) : "-" + rp(Math.abs(a.rem))}</strong></p>
              <p class="body-sm muted-text" style="margin-top: 8px;">${esc(a.note)}</p>
            </article>
          `).join("")}
        </div>

        <article class="card">
          <h2 class="h3">Refleksi Keputusan (Tidak Disimpan ke Transaksi Aktual)</h2>
          <div class="chip-bar" style="margin-top: 10px;">
            ${[
              "Aku mau tunda 7 hari dulu",
              "Aku cari alternatif lebih hemat",
              "Tetap lanjut karena sudah sesuai anggaran",
            ].map((choice) => `
              <button type="button" class="chip ${state.wfReflection === choice ? "is-active" : ""}" data-wf-reflect="${esc(choice)}">${esc(choice)}</button>
            `).join("")}
          </div>
          ${state.wfReflection ? `<p class="caption-text" style="margin-top: 10px; color: var(--success);">Refleksi tercatat di memori sesi: "${esc(state.wfReflection)}" · Saldo aktual tetap utuh.</p>` : ""}
          <div class="btn-row" style="margin-top: 14px;">
            <button type="button" class="btn btn-primary" data-open-lesson="les-needs-wants">Baca Materi: Jeda 24 Jam (LC-02)</button>
            <button type="button" class="btn btn-outline" data-nav="FP-01">Kembali ke Playground</button>
          </div>
        </article>
      </section>
    `;
  }

  /* ---------- PILLAR 04: Financial Learning Companion (LC-01..LC-02, ZERO QUIZ) ---------- */
  function renderLC01() {
    const recLesson = state.slCompleted
      ? LESSONS[0]
      : state.wfCompleted
      ? LESSONS[1]
      : LESSONS[2];

    const visibleLessons = LESSONS.filter((l) => state.lcCategory === "Semua" || l.category === state.lcCategory);

    return `
      <section class="screen-stack">
        <div class="card card-muted">
          <div class="badge-row" style="justify-content: space-between;">
            <span class="badge badge-primary">Rekomendasi Kontekstual Untukmu</span>
            <span class="badge badge-success tabular">${state.lcCompletedIds.length}/${LESSONS.length} materi selesai</span>
          </div>
          <h2 class="h3" style="margin-top: 8px;">${esc(recLesson.title)}</h2>
          <p class="body-sm muted-text" style="margin-top: 4px;">${esc(recLesson.triggerTag)} · ${esc(recLesson.summary)}</p>
          <div style="margin-top: 12px;">
            <button type="button" class="btn btn-primary" data-open-lesson="${recLesson.id}">Pelajari Sekarang (LC-02)</button>
          </div>
        </div>

        <div class="card">
          <h2 class="h3">7 Kategori Materi Blueprint v1.1</h2>
          <p class="caption-text" style="margin-top: 4px;">Edukasi mikro berbasis konteks &amp; refleksi. Kuis interaktif (LC-03/LC-04) tidak diimplementasikan sesuai pembatasan FR-19.</p>
          <div class="chip-bar" style="margin-top: 10px;" role="group" aria-label="Filter kategori belajar">
            ${LEARNING_CATEGORIES.map((cat) => `
              <button type="button" class="chip ${state.lcCategory === cat ? "is-active" : ""}" data-lc-cat="${esc(cat)}" aria-pressed="${state.lcCategory === cat}">${esc(cat)}</button>
            `).join("")}
          </div>
        </div>

        <div class="grid-2">
          ${visibleLessons.map((les) => {
            const done = state.lcCompletedIds.includes(les.id);
            return `
              <article class="card card-interactive">
                <div class="badge-row" style="justify-content: space-between;">
                  <span class="badge badge-info">${esc(les.category)}</span>
                  <span class="badge ${done ? "badge-success" : "badge-muted"}">${done ? "Selesai" : esc(les.duration)}</span>
                </div>
                <h3 class="h3" style="margin-top: 10px;">${esc(les.title)}</h3>
                <p class="body-sm muted-text" style="margin-top: 6px;">${esc(les.summary)}</p>
                <div style="margin-top: 12px;">
                  <button type="button" class="btn btn-secondary" data-open-lesson="${les.id}">Pelajari</button>
                </div>
              </article>
            `;
          }).join("")}
        </div>
      </section>
    `;
  }

  function renderLC02() {
    const les = LESSONS.find((l) => l.id === state.lcSelectedLessonId) || LESSONS[0];
    const done = state.lcCompletedIds.includes(les.id);
    const savedRef = state.lcReflections[les.id] || "";

    return `
      <section class="screen-stack">
        <div class="grid-split">
          <article class="card">
            <div class="badge-row">
              <span class="badge badge-info">${esc(les.category)}</span>
              <span class="badge badge-muted">${esc(les.duration)}</span>
              <span class="badge ${done ? "badge-success" : "badge-primary"}">${done ? "Status: Selesai" : "Status: Dibaca"}</span>
            </div>
            <h2 class="h2" style="margin-top: 10px;">${esc(les.title)}</h2>
            <div class="prose-body" style="margin-top: 12px; display: flex; flex-direction: column; gap: 10px;">
              ${les.body.map((p) => `<p style="margin: 0;">${esc(p)}</p>`).join("")}
            </div>

            <div class="card-muted" style="margin-top: 16px;">
              <h3 class="h4">Ilustrasi Contoh Pelajar</h3>
              <p class="body-sm" style="margin-top: 6px;">${esc(les.example)}</p>
            </div>

            <h3 class="h4" style="margin-top: 16px;">Checklist Langkah Praktis</h3>
            <ul class="body-sm" style="margin: 8px 0 0; padding-left: 18px; display: flex; flex-direction: column; gap: 6px;">
              ${les.checklist.map((item) => `<li>${esc(item)}</li>`).join("")}
            </ul>
          </article>

          <div class="screen-stack">
            <article class="card">
              <span class="badge badge-primary">Refleksi Mandiri (Tanpa Kuis / Tanpa Nilai)</span>
              <h3 class="h3" style="margin-top: 8px;">Langkah apa yang ingin kamu coba?</h3>
              <div class="chip-bar" style="margin-top: 10px;">
                ${[
                  "Mulai minggu ini secara bertahap",
                  "Coba dulu lewat simulasi Playground",
                  "Evaluasi kategori pengeluaran terbesarku",
                ].map((opt) => `
                  <button type="button" class="chip ${savedRef === opt ? "is-active" : ""}" data-lc-reflect="${esc(les.id)}||${esc(opt)}">${esc(opt)}</button>
                `).join("")}
              </div>
              <div class="btn-row" style="margin-top: 14px;">
                <button type="button" class="btn btn-primary btn-full" data-lc-toggle-done="${esc(les.id)}">
                  ${done ? "Sudah Ditandai Selesai ✓" : "Tandai Selesai (read → completed)"}
                </button>
                <button type="button" class="btn btn-secondary btn-full" data-nav="${esc(les.nextAction.route)}">${esc(les.nextAction.label)}</button>
              </div>
            </article>

            <div class="banner banner-concept">
              <div class="banner-title">Catatan Tata Kelola (FR-19 REMOVED)</div>
              <div>Layar <code>LC-03 Interactive Quiz</code> dan <code>LC-04 Learning Result</code> dari Blueprint v1.1 sengaja tidak diimplementasikan sesuai larangan kuis dari Project Owner.</div>
            </div>
          </div>
        </div>
      </section>
    `;
  }

  /* ---------- PILLAR 05: Connected Financial Accounts (CA-01..CA-08 VISUAL-ONLY) ---------- */
  function renderCA01() {
    return `
      <section class="screen-stack">
        ${conceptBannerHtml()}

        <div class="grid-split-5-7">
          <article class="card">
            <div class="badge-row" style="justify-content: space-between;">
              <span class="badge badge-accent">Unified Financial Overview (Ilustrasi)</span>
              <span class="badge badge-warning">Data Parsial</span>
            </div>
            <p class="caption-text" style="margin-top: 10px;">Total ilustrasi sumber aktif terpilih</p>
            <p class="h1 tabular" style="margin-top: 2px;">${rp(2650000)}</p>
            <p class="caption-text" style="margin-top: 4px;">Bank Rp1.500.000 · E-Wallet Rp350.000 · Cash Rp300.000 · Tabungan Lain Rp500.000.</p>
            <div class="banner banner-warn" style="margin-top: 12px;">
              <div class="banner-title">Peringatan Data Parsial</div>
              <div>Akun dengan status <strong>Sync Failed</strong> &amp; <strong>Authorization Expired</strong> tidak digabung dan tidak diubah menjadi Rp0. Total ini bukan posisi finansial penuh pengguna.</div>
            </div>
            <div class="btn-row" style="margin-top: 14px;">
              <button type="button" class="btn btn-primary" data-nav="CA-02">Tambah Sumber (Konsep · CA-02)</button>
              <button type="button" class="btn btn-outline" data-nav="CA-05">Status Sinkronisasi (CA-05)</button>
              <button type="button" class="btn btn-outline" data-nav="CA-08">Import Mutasi (CA-08)</button>
            </div>
          </article>

          <article class="card">
            <h2 class="h3">6 Status Sumber Dana (Demonstrasi Visual)</h2>
            <p class="caption-text" style="margin-top: 4px;">Klik salah satu akun fiktif di bawah untuk melihat detail provenance &amp; aturan rekonsiliasi (CA-06).</p>
            <div class="list-stack" style="margin-top: 12px;">
              ${CA_ACCOUNTS.map((acc) => `
                <button type="button" class="row-item row-btn" data-open-ca="${esc(acc.id)}">
                  <div class="row-meta">
                    <span class="row-title">${esc(acc.institution)}</span>
                    <span class="caption-text">${esc(acc.type)} · ${esc(acc.source)}</span>
                    <div class="badge-row" style="margin-top: 4px;">
                      <span class="badge ${acc.badge}">${esc(acc.state)}</span>
                    </div>
                  </div>
                  <div class="row-right">
                    <div class="tabular" style="font-weight: 700;">
                      ${acc.balance !== null ? rp(acc.balance) : `Terakhir ${rp(acc.lastKnownBalance)}`}
                    </div>
                    <div class="caption-text">${acc.balance !== null ? "Ilustrasi" : "Gagal / Kedaluwarsa"}</div>
                  </div>
                </button>
              `).join("")}
            </div>
          </article>
        </div>
      </section>
    `;
  }

  function renderCA02() {
    return `
      <section class="screen-stack">
        ${conceptBannerHtml()}
        <div class="card">
          <span class="badge badge-accent">CA-02 · Hybrid Connection Concept</span>
          <h2 class="h2" style="margin-top: 8px;">Pilih Metode Pencatatan Sumber Dana</h2>
          <p class="body-sm muted-text" style="margin-top: 4px;">SAKUVA menempatkan pencatatan manual sebagai fondasi utama. Metode import dan agregasi otomatis di bawah hanya pratinjau konsep.</p>
          <div class="list-stack" style="margin-top: 14px;">
            <div class="alloc-row">
              <div class="alloc-top"><strong>A. Catat Manual (Aktif di SAKUVA MVP)</strong><span class="badge badge-success">Tersedia</span></div>
              <p class="caption-text">Input saldo dan transaksi secara mandiri tanpa berbagi akses ke pihak ketiga.</p>
              <div><button type="button" class="btn btn-primary" data-nav="CORE-02">Gunakan Pencatatan Manual</button></div>
            </div>
            <div class="alloc-row">
              <div class="alloc-top"><strong>B. Import Mutasi CSV</strong><span class="badge badge-accent">Konsep — Belum Tersedia</span></div>
              <p class="caption-text">Pratinjau transaksi, pemetaan kategori, deteksi duplikat, dan konfirmasi pengguna sebelum disimpan.</p>
              <div><button type="button" class="btn btn-outline" data-nav="CA-08">Lihat Mockup Import (CA-08)</button></div>
            </div>
            <div class="alloc-row">
              <div class="alloc-top"><strong>C. Koneksi Otomatis via Mitra Berizin</strong><span class="badge badge-accent">Konsep — Discovery Only</span></div>
              <p class="caption-text">Memerlukan kajian hukum OJK POJK 4/2025 (PAJK), BI SNAP, kelayakan usia 18+, dan due diligence mitra. Belum diaktifkan.</p>
              <div><button type="button" class="btn btn-outline" data-nav="CA-03">Lihat Mockup Persetujuan (CA-03)</button></div>
            </div>
          </div>
        </div>
      </section>
    `;
  }

  function renderCA03() {
    return `
      <section class="screen-stack">
        ${conceptBannerHtml()}
        <article class="card">
          <span class="badge badge-accent">CA-03 · Mockup Persetujuan Koneksi</span>
          <h2 class="h2" style="margin-top: 8px;">Pratinjau Persetujuan Akses Baca-Saja</h2>
          <ul class="body-sm" style="margin: 12px 0 0; padding-left: 18px; display: flex; flex-direction: column; gap: 6px;">
            <li><strong>Cakupan baca-saja (konsep):</strong> hanya membaca saldo dan riwayat transaksi; SAKUVA tidak pernah dapat melakukan transfer atau pembayaran.</li>
            <li><strong>Tanpa PIN / Password / OTP:</strong> SAKUVA tidak pernah meminta atau menyimpan kredensial perbankan pengguna.</li>
            <li><strong>Dapat dicabut kapan saja:</strong> pengguna dapat memutus koneksi kapan saja dari layar detail akun.</li>
            <li><strong>Kelayakan Usia &amp; Wali:</strong> pengguna di bawah 18 tahun tunduk pada perlindungan data anak dan persyaratan kelayakan 18+ penyedia jasa keuangan.</li>
          </ul>
          <div class="btn-row" style="margin-top: 16px;">
            <button type="button" class="btn btn-primary" data-nav="CA-04">Lihat Pratinjau Otorisasi (CA-04 · Non-Aktif)</button>
            <button type="button" class="btn btn-outline" data-nav="CA-01">Kembali ke Daftar Sumber</button>
          </div>
        </article>
      </section>
    `;
  }

  function renderCA04() {
    return `
      <section class="screen-stack">
        ${conceptBannerHtml()}
        <article class="card">
          <span class="badge badge-accent">CA-04 · Mockup Otorisasi Akun (Non-Operasional)</span>
          <h2 class="h2" style="margin-top: 8px;">Simulasi Alur Otorisasi Mitra Eksternal</h2>
          <p class="body-sm muted-text" style="margin-top: 6px;">Dalam konsep masa depan, otorisasi hanya berlangsung melalui mekanisme resmi mitra agregasi yang sah dan terverifikasi—bukan di dalam form SAKUVA.</p>
          <div class="card-muted" style="margin-top: 14px;">
            <p class="h4">Institusi Fiktif: Bank Nusantara Ilustrasi</p>
            <p class="caption-text" style="margin-top: 4px;">Tidak ada kolom password, PIN, OTP, atau tombol OAuth aktif pada layar ini. Koneksi nyata belum diaktifkan dan tidak diotorisasi.</p>
          </div>
          <div class="btn-row" style="margin-top: 16px;">
            <button type="button" class="btn btn-primary" disabled>Hubungkan Akun (Non-Aktif di Prototype)</button>
            <button type="button" class="btn btn-outline" data-nav="CA-01">Kembali ke CA-01</button>
          </div>
        </article>
      </section>
    `;
  }

  function renderCA05() {
    return `
      <section class="screen-stack">
        ${conceptBannerHtml()}
        <article class="card">
          <span class="badge badge-accent">CA-05 · Mockup Status Sinkronisasi</span>
          <h2 class="h2" style="margin-top: 8px;">Riwayat Sinkronisasi (Data Ilustrasi)</h2>
          <p class="caption-text" style="margin-top: 4px;">Kegagalan sinkronisasi ditampilkan secara terbuka dan tidak pernah mengubah saldo menjadi Rp0.</p>
          <div class="list-stack" style="margin-top: 12px;">
            ${CA_ACCOUNTS.map((acc) => `
              <div class="alloc-row">
                <div class="alloc-top">
                  <strong>${esc(acc.institution)}</strong>
                  <span class="badge ${acc.badge}">${esc(acc.state)}</span>
                </div>
                <p class="caption-text">Sukses terakhir: ${esc(acc.lastSuccess)} · Percobaan terakhir: ${esc(acc.lastAttempt)}</p>
                <p class="caption-text">Kesegaran data: ${esc(acc.freshness)}</p>
              </div>
            `).join("")}
          </div>
          <div style="margin-top: 14px;">
            <button type="button" class="btn btn-outline" data-nav="CA-01">Kembali ke CA-01</button>
          </div>
        </article>
      </section>
    `;
  }

  function renderCA06() {
    const acc = CA_ACCOUNTS.find((a) => a.id === state.caSelectedId) || CA_ACCOUNTS[0];
    return `
      <section class="screen-stack">
        ${conceptBannerHtml()}
        <article class="card">
          <div class="badge-row" style="justify-content: space-between;">
            <span class="badge ${acc.badge}">${esc(acc.state)}</span>
            <span class="badge badge-accent">CA-06 · Data Ilustrasi</span>
          </div>
          <h2 class="h2" style="margin-top: 10px;">${esc(acc.institution)}</h2>
          <p class="body-sm muted-text" style="margin-top: 4px;">${esc(acc.note)}</p>

          <div class="list-stack" style="margin-top: 14px;">
            <div class="row-item"><span>Account Reference</span><strong class="tabular">${esc(acc.ref)}</strong></div>
            <div class="row-item"><span>Account Type</span><strong>${esc(acc.type)}</strong></div>
            <div class="row-item"><span>Data Source</span><strong>${esc(acc.source)}</strong></div>
            <div class="row-item"><span>Consent Status</span><strong>${esc(acc.consent)}</strong></div>
            <div class="row-item"><span>Last Successful Sync</span><strong>${esc(acc.lastSuccess)}</strong></div>
            <div class="row-item"><span>Balance Availability</span><strong class="tabular">${acc.balance !== null ? rp(acc.balance) : `Terakhir ${rp(acc.lastKnownBalance)} (Tidak diubah ke Rp0)`}</strong></div>
          </div>

          <div class="banner banner-sim" style="margin-top: 14px;">
            <div class="banner-title">Aturan Rekonsiliasi Transfer Antar-Akun</div>
            <div>Transfer antara dua akun milik pengguna yang sama (mis. Bank → E-Wallet) tidak boleh dihitung sebagai pemasukan atau pengeluaran baru.</div>
          </div>

          <div class="btn-row" style="margin-top: 16px;">
            <button type="button" class="btn btn-outline" data-nav="CA-07">Lihat Pratinjau Putuskan Koneksi (CA-07)</button>
            <button type="button" class="btn btn-secondary" data-nav="CA-01">Kembali ke CA-01</button>
          </div>
        </article>
      </section>
    `;
  }

  function renderCA07() {
    const acc = CA_ACCOUNTS.find((a) => a.id === state.caSelectedId) || CA_ACCOUNTS[0];
    return `
      <section class="screen-stack">
        ${conceptBannerHtml()}
        <article class="card">
          <span class="badge badge-danger">CA-07 · Pratinjau Putuskan Koneksi (Non-Operasional)</span>
          <h2 class="h2" style="margin-top: 8px;">Putuskan Koneksi ${esc(acc.institution)}?</h2>
          <p class="body-sm muted-text" style="margin-top: 6px;">Pada rancangan masa depan, pemutusan koneksi akan segera menghentikan penarikan data dan mencabut persetujuan aktif, sementara catatan historis tetap ditandai sumber asalnya.</p>
          <div class="btn-row" style="margin-top: 16px;">
            <button type="button" class="btn btn-danger" disabled>Putuskan Koneksi (Non-Aktif di Prototype)</button>
            <button type="button" class="btn btn-outline" data-nav="CA-06">Kembali ke Detail Akun</button>
          </div>
        </article>
      </section>
    `;
  }

  function renderCA08() {
    const sampleRows = [
      { date: "01 Des 2026", desc: "Kantin Kampus Ilustrasi", cat: "Makanan", amount: 22000, status: "Siap dipetakan", badge: "badge-success" },
      { date: "30 Nov 2026", desc: "Isi Saldo E-Wallet Sendiri", cat: "Transfer Internal", amount: 100000, status: "Bukan pengeluaran baru", badge: "badge-info" },
      { date: "30 Nov 2026", desc: "Makan Siang Kantin (Manual)", cat: "Makanan", amount: 25000, status: "Duplikat terdeteksi — dilewati", badge: "badge-warning" },
    ];
    return `
      <section class="screen-stack">
        ${conceptBannerHtml()}
        <article class="card">
          <span class="badge badge-accent">CA-08 · Pratinjau Import Mutasi (Zero File Upload)</span>
          <h2 class="h2" style="margin-top: 8px;">Konsep Import Mutasi CSV</h2>
          <p class="body-sm muted-text" style="margin-top: 4px;">Menampilkan contoh pratinjau pemetaan kategori, deteksi transfer internal, dan perlindungan duplikat. Tidak ada upload atau parsing file nyata di prototype ini.</p>

          <div class="chart-box" style="margin-top: 14px;">
            <table class="data-table">
              <thead><tr><th>Tanggal</th><th>Keterangan Ilustrasi</th><th>Kategori</th><th class="num">Nominal</th><th>Status Validasi</th></tr></thead>
              <tbody>
                ${sampleRows.map((row) => `
                  <tr>
                    <td>${esc(row.date)}</td>
                    <td>${esc(row.desc)}</td>
                    <td>${esc(row.cat)}</td>
                    <td class="num tabular">${rp(row.amount)}</td>
                    <td><span class="badge ${row.badge}">${esc(row.status)}</span></td>
                  </tr>
                `).join("")}
              </tbody>
            </table>
          </div>

          <div class="btn-row" style="margin-top: 16px;">
            <button type="button" class="btn btn-primary" disabled>Konfirmasi Import (Non-Aktif di Prototype)</button>
            <button type="button" class="btn btn-outline" data-nav="CA-01">Kembali ke CA-01</button>
          </div>
        </article>
      </section>
    `;
  }

  /* ---------- Shell Renderers ---------- */
  function renderSidebar() {
    const nav = document.getElementById("sidebar-nav");
    if (!nav) return;
    const groups = [
      {
        title: "Keuangan Utama",
        items: [
          { route: "CORE-01", label: "Beranda" },
          { route: "CORE-02", label: "Transaksi" },
          { route: "CORE-03", label: "Anggaran" },
          { route: "CORE-04", label: "Insight & Prediksi" },
        ],
      },
      {
        title: "Inovasi & Belajar",
        items: [
          { route: "FH-01", label: "Financial Health", matchPrefix: "FH-" },
          { route: "FP-01", label: "Financial Playground", matchPrefix: "FP-" },
          { route: "SL-01", label: "Scenario Lab", matchPrefix: "SL-" },
          { route: "WF-01", label: "What If?", matchPrefix: "WF-" },
          { route: "LC-01", label: "Learning Companion", matchPrefix: "LC-" },
        ],
      },
      {
        title: "Akun & Sumber Dana",
        items: [
          { route: "CORE-05", label: "Profil" },
          { route: "CA-01", label: "Connected Accounts", matchPrefix: "CA-", pill: "Konsep" },
        ],
      },
    ];

    nav.innerHTML = groups.map((g) => `
      <div>
        <div class="sidebar-group-title">${esc(g.title)}</div>
        <div class="sidebar-list">
          ${g.items.map((it) => {
            const active = state.route === it.route || (it.matchPrefix && state.route.startsWith(it.matchPrefix));
            return `
              <button type="button" class="sidebar-item ${active ? "is-active" : ""}" data-nav="${it.route}" ${active ? 'aria-current="page"' : ""}>
                <span class="sidebar-item-left">${esc(it.label)}</span>
                ${it.pill ? `<span class="badge badge-accent" style="font-size: 11px; min-height: 20px; padding: 1px 7px;">${esc(it.pill)}</span>` : ""}
              </button>
            `;
          }).join("")}
        </div>
      </div>
    `).join("");
  }

  function renderTopBar() {
    const bar = document.getElementById("app-topbar");
    if (!bar) return;
    const meta = routeMeta(state.route);
    const showBack = !meta.isRoot;
    const modeChip = state.route.startsWith("CA-")
      ? `<span class="badge badge-accent">Konsep — Belum Tersedia</span>`
      : state.route.startsWith("SL-") || state.route.startsWith("WF-") || state.route === "FP-01"
      ? `<span class="badge badge-info">Simulasi</span>`
      : state.route.startsWith("FH-")
      ? `<span class="badge badge-accent">Ilustrasi</span>`
      : `<span class="badge badge-primary">Des 2026</span>`;

    bar.innerHTML = `
      <div class="topbar-left">
        ${showBack ? `<button type="button" class="back-btn" id="btn-back" aria-label="Kembali ke layar sebelumnya">← Kembali</button>` : `<div class="brand-mark" style="width: 32px; height: 32px; font-size: 15px;" aria-hidden="true">S</div>`}
        <div style="min-width: 0;">
          <h1 class="topbar-title">${esc(meta.title)}</h1>
          <div class="topbar-sub">${esc(meta.sub)}</div>
        </div>
      </div>
      <div>${modeChip}</div>
    `;
  }

  function renderBottomNav() {
    const nav = document.getElementById("mobile-bottom-nav");
    if (!nav) return;
    if (state.route === "CORE-00") {
      nav.innerHTML = "";
      nav.style.display = "none";
      return;
    }
    nav.style.display = "";
    const activeTab = activePrimaryTab(state.route);
    const tabs = [
      { route: "CORE-01", label: "Beranda", icon: ICONS.home },
      { route: "CORE-02", label: "Transaksi", icon: ICONS.tx },
      { route: "CORE-03", label: "Anggaran", icon: ICONS.budget },
      { route: "CORE-04", label: "Insight", icon: ICONS.insight },
      { route: "CORE-05", label: "Profil", icon: ICONS.profile },
    ];
    nav.innerHTML = tabs.map((t) => `
      <button type="button" class="nav-tab ${activeTab === t.route ? "is-active" : ""}" data-tab="${t.route}" ${activeTab === t.route ? 'aria-current="page"' : ""}>
        ${t.icon}
        <span>${t.label}</span>
      </button>
    `).join("");
  }

  function renderMain() {
    const main = document.getElementById("main-content");
    if (!main) return;
    const renderers = {
      "CORE-00": renderWelcome,
      "CORE-01": renderBeranda,
      "CORE-02": renderTransaksi,
      "CORE-03": renderAnggaran,
      "CORE-04": renderInsight,
      "CORE-05": renderProfil,
      "FH-01": renderFH01,
      "FH-02": renderFH02,
      "FH-03": renderFH03,
      "FH-04": renderFH04,
      "FP-01": renderFP01,
      "SL-01": renderSL01,
      "SL-02": renderSL02,
      "SL-03": renderSL03,
      "SL-04": renderSL04,
      "SL-05": renderSL05,
      "WF-01": renderWF01,
      "WF-02": renderWF02,
      "WF-03": renderWF03,
      "WF-04": renderWF04,
      "LC-01": renderLC01,
      "LC-02": renderLC02,
      "CA-01": renderCA01,
      "CA-02": renderCA02,
      "CA-03": renderCA03,
      "CA-04": renderCA04,
      "CA-05": renderCA05,
      "CA-06": renderCA06,
      "CA-07": renderCA07,
      "CA-08": renderCA08,
    };
    const fn = renderers[state.route] || renderBeranda;
    main.innerHTML = fn();
  }

  function render() {
    document.documentElement.setAttribute("data-viewport", state.viewport);
    document.documentElement.setAttribute("data-theme", state.theme);
    renderSidebar();
    renderTopBar();
    renderMain();
    renderBottomNav();
  }

  /* ---------- Event Delegation ---------- */
  document.addEventListener("click", (e) => {
    const target = e.target.closest("button");
    if (!target) return;

    if (target.id === "btn-back") {
      goBack();
      return;
    }

    if (target.id === "btn-vp-mobile") {
      state.viewport = "mobile";
      target.classList.add("is-active");
      target.setAttribute("aria-pressed", "true");
      const other = document.getElementById("btn-vp-desktop");
      other.classList.remove("is-active");
      other.setAttribute("aria-pressed", "false");
      render();
      return;
    }

    if (target.id === "btn-vp-desktop") {
      state.viewport = "desktop";
      target.classList.add("is-active");
      target.setAttribute("aria-pressed", "true");
      const other = document.getElementById("btn-vp-mobile");
      other.classList.remove("is-active");
      other.setAttribute("aria-pressed", "false");
      render();
      return;
    }

    if (target.id === "btn-theme-light") {
      state.theme = "light";
      target.classList.add("is-active");
      target.setAttribute("aria-pressed", "true");
      const other = document.getElementById("btn-theme-dark");
      other.classList.remove("is-active");
      other.setAttribute("aria-pressed", "false");
      render();
      return;
    }

    if (target.id === "btn-theme-dark") {
      state.theme = "dark";
      target.classList.add("is-active");
      target.setAttribute("aria-pressed", "true");
      const other = document.getElementById("btn-theme-light");
      other.classList.remove("is-active");
      other.setAttribute("aria-pressed", "false");
      render();
      return;
    }

    if (target.id === "btn-welcome-preview") {
      navigate("CORE-00");
      return;
    }

    if (target.id === "btn-reset-demo") {
      const vp = state.viewport;
      const th = state.theme;
      state = createInitialState();
      state.viewport = vp;
      state.theme = th;
      render();
      showToast("Data ilustrasi prototype di-reset ke kondisi awal.");
      return;
    }

    if (target.dataset.toast) {
      showToast(target.dataset.toast);
    }

    if (target.dataset.tab) {
      state.history = [];
      navigate(target.dataset.tab, { push: false });
      return;
    }

    if (target.dataset.nav) {
      navigate(target.dataset.nav);
      return;
    }

    if (target.dataset.txFilter) {
      state.txFilter = target.dataset.txFilter;
      render();
      return;
    }

    if (target.dataset.fhReadiness) {
      state.fhReadiness = target.dataset.fhReadiness;
      render();
      return;
    }

    if (target.dataset.slPreset) {
      if (target.dataset.slPreset === "balanced") {
        state.slAlloc = { makanan: 200000, transportasi: 100000, kuliah: 75000, hiburan: 50000, tabungan: 75000 };
      } else {
        state.slAlloc = { makanan: 175000, transportasi: 75000, kuliah: 75000, hiburan: 50000, tabungan: 125000 };
      }
      render();
      return;
    }

    if (target.dataset.slStep) {
      const k = target.dataset.slStep;
      const d = parseInt(target.dataset.delta, 10) || 0;
      state.slAlloc[k] = Math.max(0, state.slAlloc[k] + d);
      render();
      return;
    }

    if (target.dataset.slAdj) {
      const k = target.dataset.slAdj;
      const d = parseInt(target.dataset.delta, 10) || 0;
      const next = state.slAdjust[k] + d;
      if (next >= 0 && next <= state.slAlloc[k]) {
        state.slAdjust[k] = next;
        render();
      }
      return;
    }

    if (target.id === "btn-sl-finish") {
      state.slCompleted = true;
      navigate("SL-05");
      return;
    }

    if (target.dataset.slReflect) {
      state.slReflection = target.dataset.slReflect;
      render();
      showToast("Refleksi Scenario Lab dicatat di sesi demo.");
      return;
    }

    if (target.dataset.slReset) {
      state.slAlloc = { makanan: 200000, transportasi: 100000, kuliah: 75000, hiburan: 50000, tabungan: 75000 };
      state.slAdjust = { makanan: 0, transportasi: 0, kuliah: 0, hiburan: 25000, tabungan: 50000 };
      state.slReflection = null;
      navigate("SL-03");
      return;
    }

    if (target.dataset.wfQuick) {
      state.wfAmount = parseInt(target.dataset.wfQuick, 10) || 250000;
      state.wfError = "";
      render();
      return;
    }

    if (target.dataset.wfReflect) {
      state.wfReflection = target.dataset.wfReflect;
      state.wfCompleted = true;
      render();
      showToast("Refleksi What If? dicatat (saldo aktual tidak berubah).");
      return;
    }

    if (target.dataset.lcCat) {
      state.lcCategory = target.dataset.lcCat;
      render();
      return;
    }

    if (target.dataset.openLesson) {
      state.lcSelectedLessonId = target.dataset.openLesson;
      navigate("LC-02");
      return;
    }

    if (target.dataset.lcToggleDone) {
      const id = target.dataset.lcToggleDone;
      if (state.lcCompletedIds.includes(id)) {
        state.lcCompletedIds = state.lcCompletedIds.filter((x) => x !== id);
        showToast("Status materi dikembalikan ke Dibaca.");
      } else {
        state.lcCompletedIds.push(id);
        showToast("Materi ditandai Selesai (in-memory demo).");
      }
      render();
      return;
    }

    if (target.dataset.lcReflect) {
      const parts = target.dataset.lcReflect.split("||");
      state.lcReflections[parts[0]] = parts[1];
      render();
      showToast("Refleksi belajar disimpan di sesi demo.");
      return;
    }

    if (target.dataset.openCa) {
      state.caSelectedId = target.dataset.openCa;
      navigate("CA-06");
      return;
    }
  });

  document.addEventListener("change", (e) => {
    const el = e.target;
    if (el.dataset && el.dataset.fhCheck) {
      state.fhPlanChecked[el.dataset.fhCheck] = Boolean(el.checked);
      render();
      return;
    }
    if (el.dataset && el.dataset.slInput) {
      const parsed = Math.max(0, Math.trunc(Number(el.value) || 0));
      state.slAlloc[el.dataset.slInput] = parsed;
      render();
      return;
    }
    if (el.id === "wf-toggle-goal") {
      state.wfHasSavingsGoal = Boolean(el.checked);
      return;
    }
  });

  document.addEventListener("submit", (e) => {
    if (e.target.id === "wf-form") {
      e.preventDefault();
      const bal = Math.max(0, Math.trunc(Number(document.getElementById("wf-balance").value) || 0));
      const amtRaw = Number(document.getElementById("wf-amount").value);
      const item = document.getElementById("wf-item").value.trim() || "Rencana Pembelian";
      const cat = document.getElementById("wf-category").value;

      state.wfBalance = bal;
      state.wfItem = item;
      state.wfCategory = cat;

      if (!Number.isFinite(amtRaw) || amtRaw <= 0 || !Number.isInteger(amtRaw)) {
        state.wfError = "Masukkan nominal integer Rupiah yang lebih besar dari Rp0.";
        render();
        return;
      }
      state.wfAmount = Math.trunc(amtRaw);
      state.wfError = "";
      state.wfCompleted = true;
      navigate("WF-03");
    }
  });

  // Initial mount
  render();
})();
