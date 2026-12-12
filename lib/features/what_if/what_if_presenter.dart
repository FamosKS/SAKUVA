import '../../core/format/rupiah_formatter.dart';
import '../financial/models/financial_models.dart';
import 'what_if_simulation_engine.dart';

/// Pure Indonesian copy & explanation helpers for What If? MVP.
abstract final class WhatIfPresenter {
  static String modeLabel(WhatIfMode mode) {
    return switch (mode) {
      WhatIfMode.purchase => 'Pembelian',
      WhatIfMode.target => 'Target Tabungan',
      WhatIfMode.reduction => 'Kurangi Pengeluaran',
      WhatIfMode.combined => 'Semua Asumsi',
    };
  }

  static String unitLabel(WhatIfPeriodUnit unit) {
    return switch (unit) {
      WhatIfPeriodUnit.monthly => 'bulan',
      WhatIfPeriodUnit.weekly => 'minggu',
    };
  }

  static String trackingStatusLabel(TrackingStatus? status) {
    return switch (status) {
      TrackingStatus.complete => 'COMPLETE (Lengkap)',
      TrackingStatus.noSpending => 'NO_SPENDING (Terkonfirmasi Rp0)',
      TrackingStatus.dailySummary => 'DAILY_SUMMARY (Ringkasan Baca-Saja)',
      TrackingStatus.incomplete => 'INCOMPLETE (Belum Lengkap)',
      TrackingStatus.unknown => 'UNKNOWN (Belum Diketahui)',
      null => 'Tidak Tersedia',
    };
  }

  static String actualAvailabilityLabel(ActualFinancialSnapshot actual) {
    return switch (actual.availability) {
      ActualDataAvailability.loaded =>
        actual.periodName != null
            ? 'Data Aktual: ${actual.periodName}'
            : 'Data Aktual Tersedia',
      ActualDataAvailability.noActivePeriod =>
        'Data Aktual Tidak Tersedia (Belum Ada Periode Aktif)',
      ActualDataAvailability.apiUnavailable =>
        'Data Aktual Tidak Tersedia (Gagal Memuat API)',
    };
  }

  /// C-01: Explicit explanation for unavailable, normal, and >100% purchase shares.
  static String purchaseShareValueText(WhatIfSimulationResult result) {
    return switch (result.purchaseShareStatus) {
      WhatIfPurchaseShareStatus.unavailableNonPositiveFunds =>
        'Belum dapat dihitung',
      WhatIfPurchaseShareStatus.normal => '${result.purchaseSharePct}%',
      WhatIfPurchaseShareStatus.exceedsAvailableFunds =>
        '${result.purchaseSharePct}% (melebihi dana)',
    };
  }

  static String purchaseShareExplanation(WhatIfSimulationResult result) {
    return switch (result.purchaseShareStatus) {
      WhatIfPurchaseShareStatus.unavailableNonPositiveFunds => 'Persentase terhadap dana belum dapat dihitung karena dana simulasi tidak positif (≤ Rp0).',
      WhatIfPurchaseShareStatus.normal =>
        'Estimasi porsi pembelian terhadap dana simulasi ${RupiahFormatter.format(result.availableFunds)}.',
      WhatIfPurchaseShareStatus.exceedsAvailableFunds =>
        'Nominal pembelian setara ${result.purchaseSharePct}% dari dana simulasi (melebihi dana tersedia sebesar ${RupiahFormatter.format(result.purchaseExceedsFundsBy)}).',
    };
  }

  static String targetEstimateText(WhatIfSimulationResult result) {
    final unit = unitLabel(result.periodUnit);
    return switch (result.targetStatus) {
      WhatIfTargetStatus.noTarget => 'Target belum diatur',
      WhatIfTargetStatus.alreadyReached => 'Target terpenuhi (0 $unit tersisa)',
      WhatIfTargetStatus.unreachableZeroContribution =>
        'Belum dapat diperkirakan (kontribusi Rp0/$unit)',
      WhatIfTargetStatus.estimated =>
        'Estimasi ${result.periodsToTarget} $unit',
    };
  }

  /// C-02 & E-02: Explicitly distinguishes allocated savings vs unallocated cashflow headroom.
  static String savingsAllocationExplanation(WhatIfSimulationResult result) {
    final unit = unitLabel(result.periodUnit);
    if (result.totalExpenseReduction == 0) {
      return 'Tidak ada pengurangan pengeluaran yang disimulasikan; kontribusi tabungan murni berasal dari kontribusi rutin ${RupiahFormatter.format(result.effectiveSavingsContribution)}/$unit.';
    }
    if (result.allocatedReductionToSavings > 0) {
      return 'Total pengurangan pengeluaran ${RupiahFormatter.format(result.totalExpenseReduction)}/$unit dialokasikan ke tabungan (ruang kas bebas Rp0), sehingga kontribusi tabungan efektif menjadi ${RupiahFormatter.format(result.effectiveSavingsContribution)}/$unit.';
    }
    return 'Total pengurangan pengeluaran ${RupiahFormatter.format(result.totalExpenseReduction)}/$unit TIDAK dialokasikan otomatis ke tabungan—dana ini tetap menjadi ruang sisa kas sebesar ${RupiahFormatter.format(result.unallocatedExpenseReduction)}/$unit, sementara kontribusi tabungan tetap ${RupiahFormatter.format(result.effectiveSavingsContribution)}/$unit.';
  }

  /// C-04: Discloses all three provenance categories and active assumptions.
  static List<String> buildDisclosureLines(WhatIfSimulationOutput output) {
    final lines = <String>[];
    final p = output.provenance;
    final actual = output.actual;

    // 1. Actual Financial Data provenance
    if (actual.availability == ActualDataAvailability.loaded) {
      final balStr = actual.availableBalance != null
          ? RupiahFormatter.format(actual.availableBalance!)
          : 'tidak tersedia';
      lines.add(
        'Data Aktual (baca-saja): ${actual.periodName ?? 'Periode aktif'} · Saldo aktual $balStr · Status ${trackingStatusLabel(actual.trackingStatus)}.',
      );
    } else {
      lines.add(
        'Data Aktual: ${actualAvailabilityLabel(actual)} (tidak dianggap Rp0).',
      );
    }

    // 2. User-Provided Assumptions provenance
    final startOrigin =
        p.startingBalanceProvenance == StartingBalanceProvenance.actualSnapshot
        ? 'Saldo aktual (baca-saja)'
        : 'Asumsi Pengguna (input manual)';
    lines.add('Sumber saldo awal simulasi: $startOrigin.');

    // 3. Simulation Results & Allocation assumption
    final res = output.result;
    if (res != null) {
      lines.add(savingsAllocationExplanation(res));
      if (res.periodsSavedByReduction > 0) {
        lines.add(
          'Percepatan target dari penghematan yang dialokasikan: lebih cepat ${res.periodsSavedByReduction} ${unitLabel(res.periodUnit)}.',
        );
      }
    }

    lines.add(
      'Hasil simulasi berupa estimasi integer Rupiah dan tidak pernah membuat transaksi aktual atau mengubah saldo SAKUVA.',
    );
    return lines;
  }
}
