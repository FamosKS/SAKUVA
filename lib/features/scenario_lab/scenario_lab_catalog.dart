import 'scenario_lab_models.dart';

/// Declarative starter catalog for Scenario Lab MVP (SL-01, SL-02, SL-03).
///
/// Predefined, stateless integer-Rupiah parameters with zero quiz or scoring
/// mechanics (FR-19 REMOVED). Neutral example splits back the opt-in Q1 helper
/// ("Isi Contoh Netral — Bukan Patokan") and are never auto-applied on entry.
abstract final class ScenarioLabCatalog {
  static const ScenarioDefinition sl01 = ScenarioDefinition(
    id: 'SL-01',
    title: 'Atur Uang Saku 7 Hari',
    shortSummary: 'Bagi uang saku Rp500.000 untuk 7 hari, lalu hadapi biaya tugas mendadak Rp95.000.',
    contextNote: 'Kamu memulai minggu ini dengan uang saku simulasi Rp500.000 untuk 7 hari. Tentukan rencana pembagian ke 5 pos sebelum kejutan biaya muncul.',
    durationDays: 7,
    initialFunds: 500000,
    categories: <ScenarioCategory>[
      ScenarioCategory(
        id: 'makan',
        label: 'Makan',
        role: ScenarioCategoryRole.essential,
        helperHint: 'Kebutuhan makan dan minum harian selama 7 hari.',
      ),
      ScenarioCategory(
        id: 'transportasi',
        label: 'Transportasi',
        role: ScenarioCategoryRole.essential,
        helperHint: 'Ongkos berangkat-pulang sekolah/kampus.',
      ),
      ScenarioCategory(
        id: 'kebutuhan_belajar',
        label: 'Kebutuhan Belajar',
        role: ScenarioCategoryRole.essential,
        helperHint: 'Alat tulis, cetak materi, atau paket data belajar.',
      ),
      ScenarioCategory(
        id: 'hiburan_jajan',
        label: 'Hiburan & Jajan',
        role: ScenarioCategoryRole.flexible,
        helperHint: 'Camilan, kopi, atau hiburan santai.',
      ),
      ScenarioCategory(
        id: 'tabungan_cadangan',
        label: 'Tabungan / Cadangan',
        role: ScenarioCategoryRole.savings,
        helperHint: 'Dana yang disisihkan untuk cadangan atau tabungan.',
      ),
    ],
    mandatoryEvent: ScenarioMandatoryEvent(
      title: 'Biaya Tugas & Ongkos Tambahan',
      description: 'Di hari ke-4, ada kebutuhan fotokopi, cetak tugas kelompok mendadak, dan tambahan ongkos sebesar Rp95.000.',
      amount: 95000,
    ),
    neutralExampleAllocations: <String, int>{
      'makan': 175000,
      'transportasi': 75000,
      'kebutuhan_belajar': 50000,
      'hiburan_jajan': 75000,
      'tabungan_cadangan': 100000,
    },
    reflectionPrompts: <String>[
      'Pos mana yang paling realistis kamu kurangi jika biaya mendadak seperti ini terjadi minggu depan?',
      'Seberapa besar sisa bebas atau pos cadangan yang terasa nyaman untuk uang sakumu sendiri?',
      'Bagaimana perasaanmu setelah membandingkan rencana awal dengan rencana yang sudah disesuaikan?',
    ],
  );

  static const ScenarioDefinition sl02 = ScenarioDefinition(
    id: 'SL-02',
    title: 'Kebutuhan vs. Keinginan',
    shortSummary: 'Kelola sisa uang saku Rp900.000 untuk 14 hari saat perbaikan charger Rp110.000 dan pilihan acara/diskon Rp180.000 datang bersamaan.',
    contextNote: 'Di pertengahan bulan, kamu memiliki sisa dana simulasi Rp900.000 untuk 14 hari. Susun rencana alokasinya terlebih dahulu.',
    durationDays: 14,
    initialFunds: 900000,
    categories: <ScenarioCategory>[
      ScenarioCategory(
        id: 'makan_harian',
        label: 'Makan Harian',
        role: ScenarioCategoryRole.essential,
        helperHint: 'Kebutuhan makan selama 14 hari ke depan.',
      ),
      ScenarioCategory(
        id: 'transportasi',
        label: 'Transportasi',
        role: ScenarioCategoryRole.essential,
        helperHint: 'Ongkos harian kampus atau aktivitas rutin.',
      ),
      ScenarioCategory(
        id: 'kebutuhan_kos_kuliah',
        label: 'Kebutuhan Kos & Kuliah',
        role: ScenarioCategoryRole.essential,
        helperHint: 'Kebutuhan harian kos, fotokopi, atau perlengkapan kuliah.',
      ),
      ScenarioCategory(
        id: 'hiburan_hangout',
        label: 'Hiburan / Hangout',
        role: ScenarioCategoryRole.flexible,
        helperHint: 'Nongkrong, jajan tambahan, atau hobi.',
      ),
      ScenarioCategory(
        id: 'tabungan',
        label: 'Tabungan',
        role: ScenarioCategoryRole.savings,
        helperHint: 'Dana yang ingin disisihkan pada paruh bulan ini.',
      ),
    ],
    mandatoryEvent: ScenarioMandatoryEvent(
      title: 'Perbaikan Charger (Wajib Ditangani)',
      description: 'Charger perangkat belajarmu rusak mendadak dan harus segera diperbaiki/diganti dengan biaya Rp110.000.',
      amount: 110000,
    ),
    optionalDecision: ScenarioOptionalDecision(
      title: 'Acara Sosial / Promo Diskon (Pilihan Opsional)',
      description: 'Di minggu yang sama, ada ajakan acara sosial atau barang diskon seharga Rp180.000. Keputusan ini sepenuhnya opsional.',
      amount: 180000,
      acceptLabel: 'Ikut / Beli (Rp180.000)',
      declineLabel: 'Tunda / Lewati (Rp0)',
    ),
    neutralExampleAllocations: <String, int>{
      'makan_harian': 325000,
      'transportasi': 125000,
      'kebutuhan_kos_kuliah': 150000,
      'hiburan_hangout': 150000,
      'tabungan': 100000,
    },
    reflectionPrompts: <String>[
      'Apa perbedaan utama antara biaya perbaikan Rp110.000 yang tidak bisa ditunda dengan pilihan Rp180.000 yang bisa kamu pilih?',
      'Jika kamu memilih tetap ikut/membeli Rp180.000, pos mana yang bersedia kamu sesuaikan agar kebutuhan pokok tetap aman?',
      'Keputusan mana yang paling sesuai dengan prioritasmu saat menghadapi situasi serupa di kehidupan nyata?',
    ],
  );

  static const ScenarioDefinition sl03 = ScenarioDefinition(
    id: 'SL-03',
    title: 'Menjaga Target Tabungan',
    shortSummary: 'Atur uang saku Rp600.000 untuk 7 hari dengan niat menabung Rp120.000 saat muncul biaya kegiatan kelas Rp100.000.',
    contextNote: 'Kamu memulai minggu ini dengan dana simulasi Rp600.000 dan niat awal menyisihkan Rp120.000 ke tabungan. Niat tabungan ini fleksibel dan boleh disesuaikan sesuai kebutuhan.',
    durationDays: 7,
    initialFunds: 600000,
    categories: <ScenarioCategory>[
      ScenarioCategory(
        id: 'makan',
        label: 'Makan',
        role: ScenarioCategoryRole.essential,
        helperHint: 'Kebutuhan makan dan minum selama 7 hari.',
      ),
      ScenarioCategory(
        id: 'transportasi',
        label: 'Transportasi',
        role: ScenarioCategoryRole.essential,
        helperHint: 'Ongkos harian yang perlu dijaga.',
      ),
      ScenarioCategory(
        id: 'kebutuhan_akademik',
        label: 'Kebutuhan Akademik',
        role: ScenarioCategoryRole.essential,
        helperHint: 'Materi belajar, cetak tugas, atau kebutuhan kelas.',
      ),
      ScenarioCategory(
        id: 'jajan_fleksibel',
        label: 'Jajan Fleksibel',
        role: ScenarioCategoryRole.flexible,
        helperHint: 'Pengeluaran ringan yang lebih mudah disesuaikan.',
      ),
      ScenarioCategory(
        id: 'alokasi_tabungan',
        label: 'Alokasi Tabungan',
        role: ScenarioCategoryRole.savings,
        helperHint: 'Niat tabungan awal Rp120.000 (bukan kewajiban kaku).',
      ),
    ],
    mandatoryEvent: ScenarioMandatoryEvent(
      title: 'Iuran / Kegiatan Kelas Mendadak',
      description: 'Di hari ke-3, muncul kebutuhan iuran dan perlengkapan kegiatan kelas sebesar Rp100.000.',
      amount: 100000,
    ),
    savingsGoalTarget: 120000,
    neutralExampleAllocations: <String, int>{
      'makan': 200000,
      'transportasi': 75000,
      'kebutuhan_akademik': 75000,
      'jajan_fleksibel': 100000,
      'alokasi_tabungan': 125000,
    },
    reflectionPrompts: <String>[
      'Dalam kondisimu, apakah lebih realistis memangkas jajan fleksibel demi menjaga tabungan Rp120.000, atau menyesuaikan tabungan sementara?',
      'Mengapa menyesuaikan niat tabungan sementara saat ada biaya mendadak tetap merupakan keputusan keuangan yang wajar?',
      'Apa satu kebiasaan kecil yang bisa membantumu menjaga kebutuhan pokok sekaligus tetap menabung secara bertahap?',
    ],
  );

  static const List<ScenarioDefinition> all = <ScenarioDefinition>[
    sl01,
    sl02,
    sl03,
  ];

  static ScenarioDefinition byId(String id) {
    for (final scenario in all) {
      if (scenario.id == id) {
        return scenario;
      }
    }
    return sl01;
  }
}
