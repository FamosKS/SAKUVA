import '../../core/format/rupiah_formatter.dart';
import 'scenario_lab_models.dart';

/// Pure static Indonesian copy and explanation helpers for Scenario Lab MVP.
///
/// Enforces exact Q1 wording ("Isi Contoh Netral — Bukan Patokan"), F-SL-H01
/// neutral Step 3 adjustment phrasing, F-SL-H02 non-grading SL-03 wording,
/// F-SL-M01 allocation-vs-outflow labels, F-SL-M03 neutral SL-02 copy, and
/// transparent shortfall communication (D > 0) without shaming.
abstract final class ScenarioLabPresenter {
  /// REM-02 / Q1: Exact approved label for the optional neutral starter helper.
  static const String neutralExampleButtonLabel =
      'Isi Contoh Netral — Bukan Patokan';

  static String stepTitle(ScenarioLabStep step) {
    return switch (step) {
      ScenarioLabStep.intro => '1. Konteks Skenario',
      ScenarioLabStep.allocation => '2. Rencana Alokasi Awal',
      ScenarioLabStep.event => '3. Kejadian Tak Terduga',
      ScenarioLabStep.adjustment => '4. Penyesuaian Keputusan',
      ScenarioLabStep.comparison => '5. Perbandingan Sebelum & Sesudah',
      ScenarioLabStep.reflection => '6. Refleksi Mandiri',
    };
  }

  static int stepNumber(ScenarioLabStep step) => step.index + 1;

  static String roleLabel(ScenarioCategoryRole role) {
    return switch (role) {
      ScenarioCategoryRole.essential => 'Kebutuhan Pokok',
      ScenarioCategoryRole.flexible => 'Pos Fleksibel',
      ScenarioCategoryRole.savings => 'Tabungan / Cadangan',
    };
  }

  /// F-SL-H01: Neutral Step 3 summary before adjustment — NEVER calls E - U > 0
  /// a "defisit" or failure when user allocated funds into planned buckets.
  static String step3EventImpactCopy(ScenarioLabResult res) {
    if (res.unallocatedCoversMandatoryEvent) {
      return 'Sisa belum dialokasikan (${RupiahFormatter.format(res.initialUnallocated)}) cukup untuk menutup biaya tak terduga ${RupiahFormatter.format(res.mandatoryEventAmount)} tanpa harus mengurangi pos rencanamu. Kamu tetap bisa meninjau ulang alokasi di langkah berikutnya.';
    }
    return 'Perlu Penyesuaian ${RupiahFormatter.format(res.rawAdjustmentNeededBeforeStep4)} dari Pos Alokasi. Sisa belum dialokasikan saat ini ${RupiahFormatter.format(res.initialUnallocated)}, sehingga kamu bisa menyesuaikan sebagian pos rencana (misalnya Tabungan / Cadangan atau Pos Fleksibel) pada langkah berikutnya.';
  }

  /// Live sticky-bar status for Step 4 adjustment.
  static String step4BalanceStatusCopy(ScenarioLabResult res) {
    if (res.hasShortfall) {
      return 'Perlu penyesuaian ${RupiahFormatter.format(res.shortfall)} lagi agar rencana seimbang.';
    }
    if (res.finalUnallocated == 0) {
      return 'Seluruh dana simulasi (${RupiahFormatter.format(res.initialFunds)}) terbagi pas tanpa kekurangan.';
    }
    return 'Rencana tercukupi · Sisa belum dialokasikan ${RupiahFormatter.format(res.finalUnallocated)}.';
  }

  /// Section 3.3: Transparent, neutral Indonesian explanation when D > 0.
  static String shortfallExplanationCopy(ScenarioLabResult res) {
    return 'Masih terdapat kekurangan dana simulasi sebesar ${RupiahFormatter.format(res.shortfall)}. SAKUVA tidak menutup kekurangan ini secara otomatis—kamu bisa menyesuaikan pos fleksibel, tabungan, atau meninjau pilihan tambahan untuk melihat perbedaannya.';
  }

  /// F-SL-M03: Neutral SL-02 optional decision explanation without moralizing.
  static String optionalDecisionSummaryCopy(
    ScenarioDefinition scenario,
    ScenarioLabResult res,
  ) {
    final opt = scenario.optionalDecision;
    if (opt == null) {
      return '';
    }
    if (res.optionalDecisionAccepted) {
      if (res.hasShortfall) {
        return 'Kamu memilih ${opt.acceptLabel}. Bersama biaya wajib ${RupiahFormatter.format(res.mandatoryEventAmount)}, total pengeluaran simulasi menjadi ${RupiahFormatter.format(res.totalCommittedOutflows)} sehingga masih terdapat kekurangan dana simulasi ${RupiahFormatter.format(res.shortfall)}.';
      }
      return 'Kamu memilih ${opt.acceptLabel} dan menyesuaikannya dari pos lain sehingga biaya wajib ${RupiahFormatter.format(res.mandatoryEventAmount)} dan pilihan tambahan tercukupi tanpa kekurangan dana.';
    }
    return 'Kamu memilih ${opt.declineLabel}, sehingga pengeluaran simulasi hanya mencakup kebutuhan wajib ${RupiahFormatter.format(res.mandatoryEventAmount)} dan lebih banyak ruang tersisa untuk pos rencanamu.';
  }

  /// F-SL-H02: Strictly non-grading SL-03 savings-intent summary.
  static String savingsIntentSummaryCopy(ScenarioLabResult res) {
    final target = res.savingsGoalTarget;
    if (target == null) {
      return '';
    }
    final int delta = res.savingsGoalDelta ?? 0;
    if (delta >= 0) {
      return 'Niat tabungan awal (${RupiahFormatter.format(target)}) tetap terjaga dengan alokasi akhir ${RupiahFormatter.format(res.finalSavingsTotal)}.';
    }
    return 'Niat tabungan awal (${RupiahFormatter.format(target)}) disesuaikan sementara sebesar ${RupiahFormatter.format(delta, showPlus: true)} menjadi ${RupiahFormatter.format(res.finalSavingsTotal)} untuk memberi ruang bagi kebutuhan lain.';
  }

  static List<String> buildDisclosureLines(
    ScenarioDefinition scenario,
    ScenarioLabResult res,
  ) {
    final lines = <String>[
      'Skenario ${scenario.id} (${scenario.title}) menggunakan parameter simulasi hipotetis tetap (Modal ${RupiahFormatter.format(res.initialFunds)}, durasi ${scenario.durationDays} hari).',
      'Rencana Alokasi (${RupiahFormatter.format(res.finalAllocatedTotal)}) dipisahkan dari Pengeluaran Simulasi (${RupiahFormatter.format(res.totalCommittedOutflows)}: biaya tak terduga ${RupiahFormatter.format(res.mandatoryEventAmount)}${res.optionalDecisionAmount > 0 ? ' + pilihan tambahan ${RupiahFormatter.format(res.optionalDecisionAmount)}' : ''}).',
      'Keseimbangan integer Rupiah: Modal ${RupiahFormatter.format(res.initialFunds)}${res.hasShortfall ? ' + Kekurangan ${RupiahFormatter.format(res.shortfall)}' : ''} = Alokasi ${RupiahFormatter.format(res.finalAllocatedTotal)} + Pengeluaran Simulasi ${RupiahFormatter.format(res.totalCommittedOutflows)} + Sisa Bebas ${RupiahFormatter.format(res.finalUnallocated)}.',
      'Tidak ada transaksi aktual yang dibuat, saldo SAKUVA tidak berubah, dan refleksi tidak dinilai maupun disimpan ke server.',
    ];
    return lines;
  }
}
