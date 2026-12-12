import type { ScenarioCategory, ScenarioDefinition } from "./scenario-lab-models";

export const DEFAULT_CUSTOM_CATEGORIES: readonly ScenarioCategory[] = [
  {
    id: "makan",
    label: "Makan",
    role: "essential",
    helperHint: "Kebutuhan makan dan minum harian selama periode simulasi.",
  },
  {
    id: "transportasi",
    label: "Transportasi",
    role: "essential",
    helperHint: "Ongkos harian berangkat-pulang sekolah/kampus.",
  },
  {
    id: "kebutuhan_belajar",
    label: "Kebutuhan Belajar",
    role: "essential",
    helperHint: "Alat tulis, cetak materi, atau paket data belajar.",
  },
  {
    id: "hiburan_jajan",
    label: "Hiburan & Jajan",
    role: "flexible",
    helperHint: "Camilan, kopi, atau hiburan fleksibel.",
  },
  {
    id: "tabungan_cadangan",
    label: "Tabungan / Cadangan",
    role: "savings",
    helperHint: "Dana yang disisihkan untuk cadangan atau tabungan.",
  },
];

export const SCENARIO_SL01: ScenarioDefinition = {
  id: "SL-01",
  title: "Atur Uang Saku 7 Hari",
  shortSummary:
    "Bagi uang saku Rp500.000 untuk 7 hari, lalu hadapi biaya tugas mendadak Rp95.000.",
  contextNote:
    "Kamu memulai minggu ini dengan uang saku simulasi Rp500.000 untuk 7 hari. Tentukan rencana pembagian ke 5 pos sebelum kejutan biaya muncul.",
  durationDays: 7,
  initialFunds: 500_000,
  categories: [
    {
      id: "makan",
      label: "Makan",
      role: "essential",
      helperHint: "Kebutuhan makan dan minum harian selama 7 hari.",
    },
    {
      id: "transportasi",
      label: "Transportasi",
      role: "essential",
      helperHint: "Ongkos berangkat-pulang sekolah/kampus.",
    },
    {
      id: "kebutuhan_belajar",
      label: "Kebutuhan Belajar",
      role: "essential",
      helperHint: "Alat tulis, cetak materi, atau paket data belajar.",
    },
    {
      id: "hiburan_jajan",
      label: "Hiburan & Jajan",
      role: "flexible",
      helperHint: "Camilan, kopi, atau hiburan santai.",
    },
    {
      id: "tabungan_cadangan",
      label: "Tabungan / Cadangan",
      role: "savings",
      helperHint: "Dana yang disisihkan untuk cadangan atau tabungan.",
    },
  ],
  mandatoryEvent: {
    title: "Biaya Tugas & Ongkos Tambahan",
    description:
      "Di hari ke-4, ada kebutuhan fotokopi, cetak tugas kelompok mendadak, dan tambahan ongkos sebesar Rp95.000.",
    amount: 95_000,
  },
  optionalDecision: null,
  savingsGoalTarget: null,
  neutralExampleAllocations: {
    makan: 175_000,
    transportasi: 75_000,
    kebutuhan_belajar: 50_000,
    hiburan_jajan: 75_000,
    tabungan_cadangan: 100_000,
  },
  reflectionPrompts: [
    "Pos mana yang paling realistis kamu kurangi jika biaya mendadak seperti ini terjadi minggu depan?",
    "Seberapa besar sisa bebas atau pos cadangan yang terasa nyaman untuk uang sakumu sendiri?",
    "Bagaimana perasaanmu setelah membandingkan rencana awal dengan rencana yang sudah disesuaikan?",
  ],
};

export const SCENARIO_SL02: ScenarioDefinition = {
  id: "SL-02",
  title: "Kebutuhan vs. Keinginan",
  shortSummary:
    "Kelola sisa uang saku Rp900.000 untuk 14 hari saat perbaikan charger Rp110.000 dan pilihan acara/diskon Rp180.000 datang bersamaan.",
  contextNote:
    "Di pertengahan bulan, kamu memiliki sisa dana simulasi Rp900.000 untuk 14 hari. Susun rencana alokasinya terlebih dahulu.",
  durationDays: 14,
  initialFunds: 900_000,
  categories: [
    {
      id: "makan_harian",
      label: "Makan Harian",
      role: "essential",
      helperHint: "Kebutuhan makan selama 14 hari ke depan.",
    },
    {
      id: "transportasi",
      label: "Transportasi",
      role: "essential",
      helperHint: "Ongkos harian kampus atau aktivitas rutin.",
    },
    {
      id: "kebutuhan_kos_kuliah",
      label: "Kebutuhan Kos & Kuliah",
      role: "essential",
      helperHint: "Kebutuhan harian kos, fotokopi, atau perlengkapan kuliah.",
    },
    {
      id: "hiburan_hangout",
      label: "Hiburan / Hangout",
      role: "flexible",
      helperHint: "Nongkrong, jajan tambahan, atau hobi.",
    },
    {
      id: "tabungan",
      label: "Tabungan",
      role: "savings",
      helperHint: "Dana yang ingin disisihkan pada paruh bulan ini.",
    },
  ],
  mandatoryEvent: {
    title: "Perbaikan Charger (Wajib Ditangani)",
    description:
      "Charger perangkat belajarmu rusak mendadak dan harus segera diperbaiki/diganti dengan biaya Rp110.000.",
    amount: 110_000,
  },
  optionalDecision: {
    title: "Acara Sosial / Promo Diskon (Pilihan Opsional)",
    description:
      "Di minggu yang sama, ada ajakan acara sosial atau barang diskon seharga Rp180.000. Keputusan ini sepenuhnya opsional.",
    amount: 180_000,
    acceptLabel: "Ikut / Beli (Rp180.000)",
    declineLabel: "Tunda / Lewati (Rp0)",
  },
  savingsGoalTarget: null,
  neutralExampleAllocations: {
    makan_harian: 325_000,
    transportasi: 125_000,
    kebutuhan_kos_kuliah: 150_000,
    hiburan_hangout: 150_000,
    tabungan: 100_000,
  },
  reflectionPrompts: [
    "Apa perbedaan utama antara biaya perbaikan Rp110.000 yang tidak bisa ditunda dengan pilihan Rp180.000 yang bisa kamu pilih?",
    "Jika kamu memilih tetap ikut/membeli Rp180.000, pos mana yang bersedia kamu sesuaikan agar kebutuhan pokok tetap aman?",
    "Keputusan mana yang paling sesuai dengan prioritasmu saat menghadapi situasi serupa di kehidupan nyata?",
  ],
};

export const SCENARIO_SL03: ScenarioDefinition = {
  id: "SL-03",
  title: "Menjaga Target Tabungan",
  shortSummary:
    "Atur uang saku Rp600.000 untuk 7 hari dengan niat menabung Rp120.000 saat muncul biaya kegiatan kelas Rp100.000.",
  contextNote:
    "Kamu memulai minggu ini dengan dana simulasi Rp600.000 dan niat awal menyisihkan Rp120.000 ke tabungan. Niat tabungan ini fleksibel dan boleh disesuaikan sesuai kebutuhan.",
  durationDays: 7,
  initialFunds: 600_000,
  categories: [
    {
      id: "makan",
      label: "Makan",
      role: "essential",
      helperHint: "Kebutuhan makan dan minum selama 7 hari.",
    },
    {
      id: "transportasi",
      label: "Transportasi",
      role: "essential",
      helperHint: "Ongkos harian yang perlu dijaga.",
    },
    {
      id: "kebutuhan_akademik",
      label: "Kebutuhan Akademik",
      role: "essential",
      helperHint: "Materi belajar, cetak tugas, atau kebutuhan kelas.",
    },
    {
      id: "jajan_fleksibel",
      label: "Jajan Fleksibel",
      role: "flexible",
      helperHint: "Pengeluaran ringan yang lebih mudah disesuaikan.",
    },
    {
      id: "alokasi_tabungan",
      label: "Alokasi Tabungan",
      role: "savings",
      helperHint: "Niat tabungan awal Rp120.000 (bukan kewajiban kaku).",
    },
  ],
  mandatoryEvent: {
    title: "Iuran / Kegiatan Kelas Mendadak",
    description:
      "Di hari ke-3, muncul kebutuhan iuran dan perlengkapan kegiatan kelas sebesar Rp100.000.",
    amount: 100_000,
  },
  optionalDecision: null,
  savingsGoalTarget: 120_000,
  neutralExampleAllocations: {
    makan: 200_000,
    transportasi: 75_000,
    kebutuhan_akademik: 75_000,
    jajan_fleksibel: 100_000,
    alokasi_tabungan: 125_000,
  },
  reflectionPrompts: [
    "Dalam kondisimu, apakah lebih realistis memangkas jajan fleksibel demi menjaga tabungan Rp120.000, atau menyesuaikan tabungan sementara?",
    "Mengapa menyesuaikan niat tabungan sementara saat ada biaya mendadak tetap merupakan keputusan keuangan yang wajar?",
    "Apa satu kebiasaan kecil yang bisa membantumu menjaga kebutuhan pokok sekaligus tetap menabung secara bertahap?",
  ],
};

export const SCENARIO_LAB_PRESETS: readonly ScenarioDefinition[] = [
  SCENARIO_SL01,
  SCENARIO_SL02,
  SCENARIO_SL03,
] as const;

export function getScenarioPresetById(id: string): ScenarioDefinition {
  return SCENARIO_LAB_PRESETS.find((s) => s.id === id) ?? SCENARIO_SL01;
}
