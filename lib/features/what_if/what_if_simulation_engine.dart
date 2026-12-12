import '../financial/models/financial_models.dart';

/// Safe upper bound for integer Rupiah inputs (Rp999.999.999.999, < 2^40).
///
/// Keeps all intermediate sums, 3x projections, 100x percentage numerators,
/// and ceiling divisions free from signed-integer overflow across both 64-bit
/// Android VM and 53-bit Web JS runtimes.
const int kMaxSimulationRupiah = 999999999999;

enum WhatIfPeriodUnit { monthly, weekly }

enum WhatIfMode { purchase, target, reduction, combined }

/// Explicitly distinguishes API communication outcome from financial validity (E-01 / C-04).
enum ActualDataAvailability { loaded, noActivePeriod, apiUnavailable }

/// Provenance of the starting balance used by a simulation run (C-04).
enum StartingBalanceProvenance { actualSnapshot, userAssumption }

/// Purchase share calculation state (C-01).
enum WhatIfPurchaseShareStatus {
  normal,
  exceedsAvailableFunds,
  unavailableNonPositiveFunds,
}

/// Time-to-target estimation state.
enum WhatIfTargetStatus {
  noTarget,
  alreadyReached,
  unreachableZeroContribution,
  estimated,
}

enum WhatIfNoticeCode {
  actualUnavailableApiError,
  actualUnavailableNoPeriod,
  incompleteOrUnknownNotZero,
  dailySummaryReadOnly,
  actualNegativeBalanceBaseline,
}

class WhatIfNotice {
  const WhatIfNotice({required this.code, required this.message});

  final WhatIfNoticeCode code;
  final String message;
}

class WhatIfCategoryBaseline {
  const WhatIfCategoryBaseline({
    required this.categoryId,
    required this.categoryName,
    required this.actualAmount,
    required this.sharePercentage,
  });

  final String categoryId;
  final String categoryName;
  final int actualAmount;
  final double sharePercentage;
}

class WhatIfCategoryBreakdownItem {
  const WhatIfCategoryBreakdownItem({
    required this.categoryId,
    required this.categoryName,
    required this.actualAmount,
    required this.simulatedReduction,
    required this.simulatedAmount,
    required this.delta,
    required this.actualSharePct,
    required this.simulatedSharePct,
  });

  final String categoryId;
  final String categoryName;
  final int actualAmount;
  final int simulatedReduction;
  final int simulatedAmount;
  final int delta;
  final int actualSharePct;
  final int simulatedSharePct;
}

class WhatIfCategoryBreakdownSummary {
  const WhatIfCategoryBreakdownSummary({
    required this.items,
    required this.totalActualExpense,
    required this.totalCategoryReduction,
    required this.totalSimulatedExpense,
    required this.totalDelta,
  });

  final List<WhatIfCategoryBreakdownItem> items;
  final int totalActualExpense;
  final int totalCategoryReduction;
  final int totalSimulatedExpense;
  final int totalDelta;
}

class WhatIfBeforeAfterComparison {
  const WhatIfBeforeAfterComparison({
    required this.baselineExpense,
    required this.simulatedExpense,
    required this.expenseDelta,
    required this.baselineRemainingBalance,
    required this.simulatedRemainingBalance,
    required this.remainingBalanceDelta,
    required this.baselineSavingsContribution,
    required this.simulatedSavingsContribution,
    required this.savingsContributionDelta,
    required this.baselinePeriodsToTarget,
    required this.simulatedPeriodsToTarget,
    required this.periodsSaved,
  });

  final int baselineExpense;
  final int simulatedExpense;
  final int expenseDelta;
  final int baselineRemainingBalance;
  final int simulatedRemainingBalance;
  final int remainingBalanceDelta;
  final int baselineSavingsContribution;
  final int simulatedSavingsContribution;
  final int savingsContributionDelta;
  final int? baselinePeriodsToTarget;
  final int? simulatedPeriodsToTarget;
  final int periodsSaved;
}

/// Category 1 (C-04 / E-01): Actual financial data strictly from a successful
/// authorized read-only API response. Unavailable/invalid values remain null.
class ActualFinancialSnapshot {
  const ActualFinancialSnapshot({
    required this.availability,
    this.periodId,
    this.periodName,
    this.availableBalance,
    this.totalIncome,
    this.totalExpense,
    this.trackingStatus,
    this.categories = const <WhatIfCategoryBaseline>[],
  });

  const ActualFinancialSnapshot.noActivePeriod()
    : availability = ActualDataAvailability.noActivePeriod,
      periodId = null,
      periodName = null,
      availableBalance = null,
      totalIncome = null,
      totalExpense = null,
      trackingStatus = null,
      categories = const <WhatIfCategoryBaseline>[];

  const ActualFinancialSnapshot.apiUnavailable()
    : availability = ActualDataAvailability.apiUnavailable,
      periodId = null,
      periodName = null,
      availableBalance = null,
      totalIncome = null,
      totalExpense = null,
      trackingStatus = null,
      categories = const <WhatIfCategoryBaseline>[];

  final ActualDataAvailability availability;
  final String? periodId;
  final String? periodName;

  /// Signed integer Rupiah from DashboardSummary; null if unavailable or invalid.
  final int? availableBalance;
  final int? totalIncome;
  final int? totalExpense;
  final TrackingStatus? trackingStatus;
  final List<WhatIfCategoryBaseline> categories;

  /// True only when an authorized API response succeeded AND the tracking
  /// status permits reliable actual-balance usage (E-01).
  bool get isTrackingReliableForActualBalance {
    final status = trackingStatus;
    if (status == null) {
      return false;
    }
    return status == TrackingStatus.complete ||
        status == TrackingStatus.noSpending ||
        status == TrackingStatus.dailySummary;
  }

  /// True only when actual balance can safely serve as starting balance (E-01).
  bool get canUseActualStartingBalance =>
      availability == ActualDataAvailability.loaded &&
      availableBalance != null &&
      isTrackingReliableForActualBalance;

  bool get isIncompleteOrUnknown =>
      trackingStatus == TrackingStatus.incomplete ||
      trackingStatus == TrackingStatus.unknown;

  bool get isDailySummary => trackingStatus == TrackingStatus.dailySummary;
}

/// Category 2 (C-04): User-provided simulation assumptions.
class WhatIfUserAssumptions {
  const WhatIfUserAssumptions({
    this.periodUnit = WhatIfPeriodUnit.monthly,
    this.useActualBalanceAsStarting = true,
    this.manualStartingBalance = 800000,
    this.periodicIncome = 0,
    this.recurringExpense = 0,
    this.expenseReduction = 0,
    this.plannedPurchase = 250000,
    this.unexpectedExpense = 0,
    this.currentSavings = 300000,
    this.savingsTarget = 1200000,
    this.baseSavingsContribution = 150000,
    this.allocateReductionToSavings = false,
    this.categoryReductions = const <String, int>{},
  });

  final WhatIfPeriodUnit periodUnit;

  /// Honored only when [ActualFinancialSnapshot.canUseActualStartingBalance] is true (E-01).
  final bool useActualBalanceAsStarting;
  final int manualStartingBalance;
  final int periodicIncome;
  final int recurringExpense;

  /// Total simulated expense reduction per period (E-02).
  final int expenseReduction;
  final int plannedPurchase;
  final int unexpectedExpense;
  final int currentSavings;
  final int savingsTarget;

  /// Standalone periodic savings contribution before any allocated reduction (C-02).
  final int baseSavingsContribution;

  /// Explicit user choice to allocate [expenseReduction] toward savings (C-02 / E-02).
  final bool allocateReductionToSavings;

  /// Optional per-category simulated expense reductions (integer Rupiah).
  final Map<String, int> categoryReductions;
}

/// Explicit provenance summary attached to every simulation output (C-04).
class WhatIfProvenanceSummary {
  const WhatIfProvenanceSummary({
    required this.actualAvailability,
    required this.trackingStatus,
    required this.startingBalanceProvenance,
    required this.requiresManualAssumptions,
    required this.summaryOnlyReadOnly,
    required this.allocateReductionToSavings,
  });

  final ActualDataAvailability actualAvailability;
  final TrackingStatus? trackingStatus;
  final StartingBalanceProvenance startingBalanceProvenance;
  final bool requiresManualAssumptions;
  final bool summaryOnlyReadOnly;
  final bool allocateReductionToSavings;
  bool get isEstimate => true;
  bool get modifiesActualRecords => false;
}

/// Category 3 (C-04): Calculated simulation estimate (read-only, integer Rupiah only).
class WhatIfSimulationResult {
  const WhatIfSimulationResult({
    required this.periodUnit,
    required this.resolvedStartingBalance,
    required this.availableFunds,
    required this.adjustedRecurringExpense,
    required this.totalSimulatedExpense,
    required this.remainingBalance,
    required this.isDeficit,
    required this.deficitAmount,
    required this.purchaseSharePct,
    required this.purchaseShareStatus,
    required this.purchaseExceedsFundsBy,
    required this.totalExpenseReduction,
    required this.allocatedReductionToSavings,
    required this.unallocatedExpenseReduction,
    required this.effectiveSavingsContribution,
    required this.savingsGap,
    required this.targetStatus,
    required this.periodsToTarget,
    required this.baselinePeriodsToTarget,
    required this.periodsSavedByReduction,
    required this.projectedSavings3Periods,
    required this.totalExpenseReduction3Periods,
    required this.unallocatedCashflowHeadroom3Periods,
    required this.beforeAfter,
    required this.categoryBreakdown,
  });

  final WhatIfPeriodUnit periodUnit;
  final int resolvedStartingBalance;
  final int availableFunds;
  final int adjustedRecurringExpense;
  final int totalSimulatedExpense;
  final int remainingBalance;
  final bool isDeficit;
  final int deficitAmount;

  /// Null whenever [availableFunds] <= 0 (C-01). May exceed 100 when purchase > availableFunds.
  final int? purchaseSharePct;
  final WhatIfPurchaseShareStatus purchaseShareStatus;
  final int purchaseExceedsFundsBy;

  /// Total simulated expense reduction (E-02).
  final int totalExpenseReduction;

  /// Portion explicitly allocated to savings (0 when allocateReductionToSavings == false).
  final int allocatedReductionToSavings;

  /// Freed cashflow headroom NOT allocated to savings (0 when allocateReductionToSavings == true).
  final int unallocatedExpenseReduction;

  /// baseSavingsContribution + allocatedReductionToSavings (C-02).
  final int effectiveSavingsContribution;
  final int savingsGap;
  final WhatIfTargetStatus targetStatus;
  final int? periodsToTarget;
  final int? baselinePeriodsToTarget;
  final int periodsSavedByReduction;
  final int projectedSavings3Periods;
  final int totalExpenseReduction3Periods;
  final int unallocatedCashflowHeadroom3Periods;
  final WhatIfBeforeAfterComparison beforeAfter;
  final WhatIfCategoryBreakdownSummary categoryBreakdown;
}

class WhatIfSimulationOutput {
  const WhatIfSimulationOutput({
    required this.isValid,
    required this.errors,
    required this.notices,
    required this.actual,
    required this.assumptions,
    required this.provenance,
    required this.result,
  });

  final bool isValid;
  final Map<String, String> errors;
  final List<WhatIfNotice> notices;
  final ActualFinancialSnapshot actual;
  final WhatIfUserAssumptions assumptions;
  final WhatIfProvenanceSummary provenance;
  final WhatIfSimulationResult? result;
}

/// Shared deterministic integer-Rupiah simulation engine.
///
/// Pipeline: Input (Actual + Assumptions) -> Validation -> Simulation -> Result.
abstract final class WhatIfSimulationEngine {
  static int _ceilDivPositive(int numerator, int denominator) {
    return (numerator + denominator - 1) ~/ denominator;
  }

  static int _roundHalfUpPercent(int part, int total) {
    if (total <= 0 || part <= 0) {
      return 0;
    }
    return ((part * 100) + (total ~/ 2)) ~/ total;
  }

  static WhatIfSimulationOutput run({
    required ActualFinancialSnapshot actual,
    required WhatIfUserAssumptions assumptions,
  }) {
    final errors = <String, String>{};
    final notices = <WhatIfNotice>[];

    void checkRange(String key, String label, int value) {
      if (value < 0) {
        errors[key] = '$label tidak boleh bernilai negatif.';
      } else if (value > kMaxSimulationRupiah) {
        errors[key] = '$label melebihi batas simulasi maksimum.';
      }
    }

    checkRange(
      'manualStartingBalance',
      'Saldo simulasi awal',
      assumptions.manualStartingBalance,
    );
    checkRange(
      'periodicIncome',
      'Pemasukan per periode',
      assumptions.periodicIncome,
    );
    checkRange(
      'recurringExpense',
      'Pengeluaran rutin',
      assumptions.recurringExpense,
    );
    checkRange(
      'expenseReduction',
      'Pengurangan pengeluaran',
      assumptions.expenseReduction,
    );
    checkRange(
      'plannedPurchase',
      'Nominal pembelian terencana',
      assumptions.plannedPurchase,
    );
    checkRange(
      'unexpectedExpense',
      'Pengeluaran tak terduga',
      assumptions.unexpectedExpense,
    );
    checkRange(
      'currentSavings',
      'Tabungan saat ini',
      assumptions.currentSavings,
    );
    checkRange('savingsTarget', 'Target tabungan', assumptions.savingsTarget);
    checkRange(
      'baseSavingsContribution',
      'Kontribusi tabungan rutin',
      assumptions.baseSavingsContribution,
    );

    if (!errors.containsKey('expenseReduction') &&
        !errors.containsKey('recurringExpense') &&
        assumptions.expenseReduction > assumptions.recurringExpense) {
      errors['expenseReduction'] =
          'Pengurangan pengeluaran tidak boleh melebihi pengeluaran rutin.';
    }

    for (final cat in actual.categories) {
      final int cut = assumptions.categoryReductions[cat.categoryId] ?? 0;
      final String fieldKey = 'categoryReduction:${cat.categoryId}';
      if (cut < 0) {
        errors[fieldKey] =
            'Pengurangan kategori ${cat.categoryName} tidak boleh bernilai negatif.';
      } else if (cut > kMaxSimulationRupiah) {
        errors[fieldKey] =
            'Pengurangan kategori ${cat.categoryName} melebihi batas simulasi maksimum.';
      } else if (cut > cat.actualAmount) {
        errors[fieldKey] =
            'Pengurangan kategori ${cat.categoryName} tidak boleh melebihi pengeluaran aktual kategorinya.';
      }
    }

    // E-01 & C-04: Explicit separation of actual data availability vs validity.
    final bool canUseActual = actual.canUseActualStartingBalance;
    final bool useActualNow =
        assumptions.useActualBalanceAsStarting && canUseActual;
    final StartingBalanceProvenance startingProvenance = useActualNow
        ? StartingBalanceProvenance.actualSnapshot
        : StartingBalanceProvenance.userAssumption;

    final int resolvedStartingBalance = useActualNow
        ? actual.availableBalance!
        : assumptions.manualStartingBalance;

    if (useActualNow &&
        (resolvedStartingBalance < -kMaxSimulationRupiah ||
            resolvedStartingBalance > kMaxSimulationRupiah)) {
      errors['actualStartingBalance'] =
          'Saldo aktual berada di luar batas simulasi aman.';
    }

    if (actual.availability == ActualDataAvailability.apiUnavailable) {
      notices.add(
        const WhatIfNotice(
          code: WhatIfNoticeCode.actualUnavailableApiError,
          message: 'Data aktual belum dapat dimuat saat ini. Simulasi tetap dapat dijalankan memakai Asumsi Pengguna tanpa menganggap saldo aktual Rp0.',
        ),
      );
    } else if (actual.availability == ActualDataAvailability.noActivePeriod) {
      notices.add(
        const WhatIfNotice(
          code: WhatIfNoticeCode.actualUnavailableNoPeriod,
          message: 'Belum ada periode keuangan aktif. Simulasi menggunakan Asumsi Pengguna secara eksplisit.',
        ),
      );
    } else if (actual.isIncompleteOrUnknown) {
      notices.add(
        const WhatIfNotice(
          code: WhatIfNoticeCode.incompleteOrUnknownNotZero,
          message: 'Catatan periode berstatus INCOMPLETE/UNKNOWN. Hari tanpa catatan tidak pernah dianggap Rp0—gunakan Asumsi Pengguna untuk saldo awal.',
        ),
      );
    } else if (actual.isDailySummary) {
      notices.add(
        const WhatIfNotice(
          code: WhatIfNoticeCode.dailySummaryReadOnly,
          message: 'Periode memuat Ringkasan Harian (DAILY_SUMMARY, baca-saja). Total periode dipakai sebagai acuan saldo; rincian pengurangan kategori menggunakan Asumsi Pengguna.',
        ),
      );
    }

    if (useActualNow && resolvedStartingBalance < 0) {
      notices.add(
        const WhatIfNotice(
          code: WhatIfNoticeCode.actualNegativeBalanceBaseline,
          message: 'Saldo aktual periode saat ini berada di bawah Rp0. Hasil estimasi tetap dihitung secara transparan dari kondisi tersebut.',
        ),
      );
    }

    final provenance = WhatIfProvenanceSummary(
      actualAvailability: actual.availability,
      trackingStatus: actual.trackingStatus,
      startingBalanceProvenance: startingProvenance,
      requiresManualAssumptions: !canUseActual,
      summaryOnlyReadOnly: actual.isDailySummary,
      allocateReductionToSavings: assumptions.allocateReductionToSavings,
    );

    if (errors.isNotEmpty) {
      return WhatIfSimulationOutput(
        isValid: false,
        errors: Map<String, String>.unmodifiable(errors),
        notices: List<WhatIfNotice>.unmodifiable(notices),
        actual: actual,
        assumptions: assumptions,
        provenance: provenance,
        result: null,
      );
    }

    // Deterministic integer-only calculations
    final int adjustedRecurringExpense =
        assumptions.recurringExpense - assumptions.expenseReduction;
    final int totalSimulatedExpense =
        adjustedRecurringExpense +
        assumptions.plannedPurchase +
        assumptions.unexpectedExpense;
    final int availableFunds =
        resolvedStartingBalance + assumptions.periodicIncome;
    final int remainingBalance = availableFunds - totalSimulatedExpense;
    final bool isDeficit = remainingBalance < 0;
    final int deficitAmount = isDeficit ? -remainingBalance : 0;

    // C-01: Purchase share percentage (null when availableFunds <= 0; >100 allowed)
    final int? purchaseSharePct;
    final WhatIfPurchaseShareStatus purchaseShareStatus;
    final int purchaseExceedsFundsBy;

    if (availableFunds <= 0) {
      purchaseSharePct = null;
      purchaseShareStatus =
          WhatIfPurchaseShareStatus.unavailableNonPositiveFunds;
      purchaseExceedsFundsBy = assumptions.plannedPurchase;
    } else if (assumptions.plannedPurchase == 0) {
      purchaseSharePct = 0;
      purchaseShareStatus = WhatIfPurchaseShareStatus.normal;
      purchaseExceedsFundsBy = 0;
    } else {
      purchaseSharePct =
          ((assumptions.plannedPurchase * 100) + (availableFunds ~/ 2)) ~/
          availableFunds;
      if (assumptions.plannedPurchase > availableFunds) {
        purchaseShareStatus = WhatIfPurchaseShareStatus.exceedsAvailableFunds;
        purchaseExceedsFundsBy = assumptions.plannedPurchase - availableFunds;
      } else {
        purchaseShareStatus = WhatIfPurchaseShareStatus.normal;
        purchaseExceedsFundsBy = 0;
      }
    }

    // C-02 & E-02: Explicit separation of savings allocation vs unallocated cashflow headroom
    final int totalExpenseReduction = assumptions.expenseReduction;
    final int allocatedReductionToSavings =
        assumptions.allocateReductionToSavings ? totalExpenseReduction : 0;
    final int unallocatedExpenseReduction =
        assumptions.allocateReductionToSavings ? 0 : totalExpenseReduction;
    final int effectiveSavingsContribution =
        assumptions.baseSavingsContribution + allocatedReductionToSavings;

    final int savingsGap =
        assumptions.savingsTarget > assumptions.currentSavings
        ? assumptions.savingsTarget - assumptions.currentSavings
        : 0;

    final WhatIfTargetStatus targetStatus;
    final int? periodsToTarget;

    if (assumptions.savingsTarget == 0) {
      targetStatus = WhatIfTargetStatus.noTarget;
      periodsToTarget = null;
    } else if (savingsGap == 0) {
      targetStatus = WhatIfTargetStatus.alreadyReached;
      periodsToTarget = 0;
    } else if (effectiveSavingsContribution <= 0) {
      targetStatus = WhatIfTargetStatus.unreachableZeroContribution;
      periodsToTarget = null;
    } else {
      targetStatus = WhatIfTargetStatus.estimated;
      periodsToTarget = _ceilDivPositive(
        savingsGap,
        effectiveSavingsContribution,
      );
    }

    final int? baselinePeriodsToTarget =
        assumptions.savingsTarget > 0 &&
            savingsGap > 0 &&
            assumptions.baseSavingsContribution > 0
        ? _ceilDivPositive(savingsGap, assumptions.baseSavingsContribution)
        : null;

    final int periodsSavedByReduction =
        assumptions.allocateReductionToSavings &&
            baselinePeriodsToTarget != null &&
            periodsToTarget != null &&
            baselinePeriodsToTarget > periodsToTarget
        ? baselinePeriodsToTarget - periodsToTarget
        : 0;

    final int baselineExpense = assumptions.recurringExpense;
    final int baselineRemainingBalance = availableFunds - baselineExpense;
    final beforeAfter = WhatIfBeforeAfterComparison(
      baselineExpense: baselineExpense,
      simulatedExpense: totalSimulatedExpense,
      expenseDelta: totalSimulatedExpense - baselineExpense,
      baselineRemainingBalance: baselineRemainingBalance,
      simulatedRemainingBalance: remainingBalance,
      remainingBalanceDelta: remainingBalance - baselineRemainingBalance,
      baselineSavingsContribution: assumptions.baseSavingsContribution,
      simulatedSavingsContribution: effectiveSavingsContribution,
      savingsContributionDelta:
          effectiveSavingsContribution - assumptions.baseSavingsContribution,
      baselinePeriodsToTarget: baselinePeriodsToTarget,
      simulatedPeriodsToTarget: periodsToTarget,
      periodsSaved: periodsSavedByReduction,
    );

    int totalActualCategoryExpense = 0;
    int totalCategoryReduction = 0;
    for (final cat in actual.categories) {
      totalActualCategoryExpense += cat.actualAmount;
      totalCategoryReduction +=
          assumptions.categoryReductions[cat.categoryId] ?? 0;
    }
    final int totalSimulatedCategoryExpense =
        totalActualCategoryExpense - totalCategoryReduction;
    final breakdownItems = actual.categories
        .map((cat) {
          final int cut = assumptions.categoryReductions[cat.categoryId] ?? 0;
          final int simulated = cat.actualAmount - cut;
          return WhatIfCategoryBreakdownItem(
            categoryId: cat.categoryId,
            categoryName: cat.categoryName,
            actualAmount: cat.actualAmount,
            simulatedReduction: cut,
            simulatedAmount: simulated,
            delta: -cut,
            actualSharePct: _roundHalfUpPercent(
              cat.actualAmount,
              totalActualCategoryExpense,
            ),
            simulatedSharePct: _roundHalfUpPercent(
              simulated,
              totalSimulatedCategoryExpense,
            ),
          );
        })
        .toList(growable: false);

    final categoryBreakdown = WhatIfCategoryBreakdownSummary(
      items: List<WhatIfCategoryBreakdownItem>.unmodifiable(breakdownItems),
      totalActualExpense: totalActualCategoryExpense,
      totalCategoryReduction: totalCategoryReduction,
      totalSimulatedExpense: totalSimulatedCategoryExpense,
      totalDelta: -totalCategoryReduction,
    );

    return WhatIfSimulationOutput(
      isValid: true,
      errors: const <String, String>{},
      notices: List<WhatIfNotice>.unmodifiable(notices),
      actual: actual,
      assumptions: assumptions,
      provenance: provenance,
      result: WhatIfSimulationResult(
        periodUnit: assumptions.periodUnit,
        resolvedStartingBalance: resolvedStartingBalance,
        availableFunds: availableFunds,
        adjustedRecurringExpense: adjustedRecurringExpense,
        totalSimulatedExpense: totalSimulatedExpense,
        remainingBalance: remainingBalance,
        isDeficit: isDeficit,
        deficitAmount: deficitAmount,
        purchaseSharePct: purchaseSharePct,
        purchaseShareStatus: purchaseShareStatus,
        purchaseExceedsFundsBy: purchaseExceedsFundsBy,
        totalExpenseReduction: totalExpenseReduction,
        allocatedReductionToSavings: allocatedReductionToSavings,
        unallocatedExpenseReduction: unallocatedExpenseReduction,
        effectiveSavingsContribution: effectiveSavingsContribution,
        savingsGap: savingsGap,
        targetStatus: targetStatus,
        periodsToTarget: periodsToTarget,
        baselinePeriodsToTarget: baselinePeriodsToTarget,
        periodsSavedByReduction: periodsSavedByReduction,
        projectedSavings3Periods:
            assumptions.currentSavings + (effectiveSavingsContribution * 3),
        totalExpenseReduction3Periods: totalExpenseReduction * 3,
        unallocatedCashflowHeadroom3Periods: unallocatedExpenseReduction * 3,
        beforeAfter: beforeAfter,
        categoryBreakdown: categoryBreakdown,
      ),
    );
  }
}
