import type { TrackingStatus } from "../../schemas/financial";

/**
 * Safe upper bound for integer Rupiah inputs (Rp999.999.999.999, < 2^40).
 * Keeps 3x projections, 100x percentage numerators, and ceiling divisions
 * exact within JS safe integer range (Number.MAX_SAFE_INTEGER = 2^53 - 1)
 * and aligned 1:1 with Flutter's kMaxSimulationRupiah.
 */
export const MAX_SIMULATION_RUPIAH = 999_999_999_999;

export type WhatIfPeriodUnit = "monthly" | "weekly";
export type WhatIfMode = "purchase" | "target" | "reduction" | "combined";
export type ActualDataAvailability =
  | "loaded"
  | "noActivePeriod"
  | "apiUnavailable";
export type StartingBalanceProvenance = "actualSnapshot" | "userAssumption";
export type WhatIfPurchaseShareStatus =
  | "normal"
  | "exceedsAvailableFunds"
  | "unavailableNonPositiveFunds";
export type WhatIfTargetStatus =
  | "noTarget"
  | "alreadyReached"
  | "unreachableZeroContribution"
  | "estimated";

export type WhatIfNoticeCode =
  | "actualUnavailableApiError"
  | "actualUnavailableNoPeriod"
  | "incompleteOrUnknownNotZero"
  | "dailySummaryReadOnly"
  | "actualNegativeBalanceBaseline";

export type WhatIfNotice = {
  code: WhatIfNoticeCode;
  message: string;
};

export type WhatIfCategoryBaseline = {
  categoryId: string;
  categoryName: string;
  actualAmount: number;
  sharePercentage: number;
};

export type WhatIfCategoryBreakdownItem = {
  categoryId: string;
  categoryName: string;
  actualAmount: number;
  simulatedReduction: number;
  simulatedAmount: number;
  delta: number;
  actualSharePct: number;
  simulatedSharePct: number;
};

export type WhatIfCategoryBreakdownSummary = {
  items: WhatIfCategoryBreakdownItem[];
  totalActualExpense: number;
  totalCategoryReduction: number;
  totalSimulatedExpense: number;
  totalDelta: number;
};

export type ActualFinancialSnapshot = {
  availability: ActualDataAvailability;
  periodId: string | null;
  periodName: string | null;
  availableBalance: number | null;
  totalIncome: number | null;
  totalExpense: number | null;
  trackingStatus: TrackingStatus | null;
  categories: WhatIfCategoryBaseline[];
};

export type WhatIfUserAssumptions = {
  periodUnit: WhatIfPeriodUnit;
  useActualBalanceAsStarting: boolean;
  manualStartingBalance: number;
  periodicIncome: number;
  recurringExpense: number;
  expenseReduction: number;
  plannedPurchase: number;
  unexpectedExpense: number;
  currentSavings: number;
  savingsTarget: number;
  baseSavingsContribution: number;
  allocateReductionToSavings: boolean;
  categoryReductions?: Record<string, number>;
};

export type WhatIfProvenanceSummary = {
  actualAvailability: ActualDataAvailability;
  trackingStatus: TrackingStatus | null;
  startingBalanceProvenance: StartingBalanceProvenance;
  requiresManualAssumptions: boolean;
  summaryOnlyReadOnly: boolean;
  allocateReductionToSavings: boolean;
  isEstimate: true;
  modifiesActualRecords: false;
};

export type WhatIfBeforeAfterComparison = {
  baselineExpense: number;
  simulatedExpense: number;
  expenseDelta: number;
  baselineRemainingBalance: number;
  simulatedRemainingBalance: number;
  remainingBalanceDelta: number;
  baselineSavingsContribution: number;
  simulatedSavingsContribution: number;
  savingsContributionDelta: number;
  baselinePeriodsToTarget: number | null;
  simulatedPeriodsToTarget: number | null;
  periodsSaved: number;
};

export type WhatIfSimulationResult = {
  periodUnit: WhatIfPeriodUnit;
  resolvedStartingBalance: number;
  availableFunds: number;
  adjustedRecurringExpense: number;
  totalSimulatedExpense: number;
  remainingBalance: number;
  isDeficit: boolean;
  deficitAmount: number;
  purchaseSharePct: number | null;
  purchaseShareStatus: WhatIfPurchaseShareStatus;
  purchaseExceedsFundsBy: number;
  totalExpenseReduction: number;
  allocatedReductionToSavings: number;
  unallocatedExpenseReduction: number;
  effectiveSavingsContribution: number;
  savingsGap: number;
  targetStatus: WhatIfTargetStatus;
  periodsToTarget: number | null;
  baselinePeriodsToTarget: number | null;
  periodsSavedByReduction: number;
  projectedSavings3Periods: number;
  totalExpenseReduction3Periods: number;
  unallocatedCashflowHeadroom3Periods: number;
  beforeAfter: WhatIfBeforeAfterComparison;
  categoryBreakdown: WhatIfCategoryBreakdownSummary;
};

export type WhatIfSimulationOutput = {
  isValid: boolean;
  errors: Record<string, string>;
  notices: WhatIfNotice[];
  actual: ActualFinancialSnapshot;
  assumptions: WhatIfUserAssumptions;
  provenance: WhatIfProvenanceSummary;
  result: WhatIfSimulationResult | null;
};

export function createNoActivePeriodSnapshot(): ActualFinancialSnapshot {
  return {
    availability: "noActivePeriod",
    periodId: null,
    periodName: null,
    availableBalance: null,
    totalIncome: null,
    totalExpense: null,
    trackingStatus: null,
    categories: [],
  };
}

export function createApiUnavailableSnapshot(): ActualFinancialSnapshot {
  return {
    availability: "apiUnavailable",
    periodId: null,
    periodName: null,
    availableBalance: null,
    totalIncome: null,
    totalExpense: null,
    trackingStatus: null,
    categories: [],
  };
}

export function isTrackingReliableForActualBalance(
  status: TrackingStatus | null,
): boolean {
  return (
    status === "COMPLETE" ||
    status === "NO_SPENDING" ||
    status === "DAILY_SUMMARY"
  );
}

export function canUseActualStartingBalance(
  actual: ActualFinancialSnapshot,
): boolean {
  return (
    actual.availability === "loaded" &&
    actual.availableBalance !== null &&
    Number.isSafeInteger(actual.availableBalance) &&
    isTrackingReliableForActualBalance(actual.trackingStatus)
  );
}

function ceilDivPositive(numerator: number, denominator: number): number {
  return Math.floor((numerator + denominator - 1) / denominator);
}

function roundHalfUpPercent(part: number, total: number): number {
  if (total <= 0 || part <= 0) {
    return 0;
  }
  return Math.floor((part * 100 + Math.floor(total / 2)) / total);
}

export function runWhatIfSimulation(
  actual: ActualFinancialSnapshot,
  assumptions: WhatIfUserAssumptions,
): WhatIfSimulationOutput {
  const errors: Record<string, string> = {};
  const notices: WhatIfNotice[] = [];

  const checkRange = (key: string, label: string, value: number) => {
    if (!Number.isSafeInteger(value)) {
      errors[key] = `${label} harus berupa integer Rupiah bulat.`;
    } else if (value < 0) {
      errors[key] = `${label} tidak boleh bernilai negatif.`;
    } else if (value > MAX_SIMULATION_RUPIAH) {
      errors[key] = `${label} melebihi batas simulasi maksimum.`;
    }
  };

  checkRange(
    "manualStartingBalance",
    "Saldo simulasi awal",
    assumptions.manualStartingBalance,
  );
  checkRange(
    "periodicIncome",
    "Pemasukan per periode",
    assumptions.periodicIncome,
  );
  checkRange(
    "recurringExpense",
    "Pengeluaran rutin",
    assumptions.recurringExpense,
  );
  checkRange(
    "expenseReduction",
    "Pengurangan pengeluaran",
    assumptions.expenseReduction,
  );
  checkRange(
    "plannedPurchase",
    "Nominal pembelian terencana",
    assumptions.plannedPurchase,
  );
  checkRange(
    "unexpectedExpense",
    "Pengeluaran tak terduga",
    assumptions.unexpectedExpense,
  );
  checkRange("currentSavings", "Tabungan saat ini", assumptions.currentSavings);
  checkRange("savingsTarget", "Target tabungan", assumptions.savingsTarget);
  checkRange(
    "baseSavingsContribution",
    "Kontribusi tabungan rutin",
    assumptions.baseSavingsContribution,
  );

  if (
    !errors.expenseReduction &&
    !errors.recurringExpense &&
    assumptions.expenseReduction > assumptions.recurringExpense
  ) {
    errors.expenseReduction =
      "Pengurangan pengeluaran tidak boleh melebihi pengeluaran rutin.";
  }

  const categoryReductions = assumptions.categoryReductions ?? {};
  for (const cat of actual.categories) {
    const rawCut = categoryReductions[cat.categoryId] ?? 0;
    const fieldKey = `categoryReduction:${cat.categoryId}`;
    if (!Number.isSafeInteger(rawCut) || rawCut < 0) {
      errors[fieldKey] =
        `Pengurangan kategori ${cat.categoryName} tidak boleh bernilai negatif.`;
    } else if (rawCut > MAX_SIMULATION_RUPIAH) {
      errors[fieldKey] =
        `Pengurangan kategori ${cat.categoryName} melebihi batas simulasi maksimum.`;
    } else if (rawCut > cat.actualAmount) {
      errors[fieldKey] =
        `Pengurangan kategori ${cat.categoryName} tidak boleh melebihi pengeluaran aktual kategorinya.`;
    }
  }

  const canUseActual = canUseActualStartingBalance(actual);
  const useActualNow = assumptions.useActualBalanceAsStarting && canUseActual;
  const startingProvenance: StartingBalanceProvenance = useActualNow
    ? "actualSnapshot"
    : "userAssumption";

  const resolvedStartingBalance = useActualNow
    ? (actual.availableBalance as number)
    : assumptions.manualStartingBalance;

  if (
    useActualNow &&
    (resolvedStartingBalance < -MAX_SIMULATION_RUPIAH ||
      resolvedStartingBalance > MAX_SIMULATION_RUPIAH)
  ) {
    errors.actualStartingBalance =
      "Saldo aktual berada di luar batas simulasi aman.";
  }

  const isIncompleteOrUnknown =
    actual.trackingStatus === "INCOMPLETE" ||
    actual.trackingStatus === "UNKNOWN";
  const isDailySummary = actual.trackingStatus === "DAILY_SUMMARY";

  if (actual.availability === "apiUnavailable") {
    notices.push({
      code: "actualUnavailableApiError",
      message:
        "Data aktual belum dapat dimuat saat ini. Simulasi tetap dapat dijalankan memakai Asumsi Pengguna tanpa menganggap saldo aktual Rp0.",
    });
  } else if (actual.availability === "noActivePeriod") {
    notices.push({
      code: "actualUnavailableNoPeriod",
      message:
        "Belum ada periode keuangan aktif. Simulasi menggunakan Asumsi Pengguna secara eksplisit.",
    });
  } else if (isIncompleteOrUnknown) {
    notices.push({
      code: "incompleteOrUnknownNotZero",
      message:
        "Catatan periode berstatus INCOMPLETE/UNKNOWN. Hari tanpa catatan tidak pernah dianggap Rp0—gunakan Asumsi Pengguna untuk saldo awal.",
    });
  } else if (isDailySummary) {
    notices.push({
      code: "dailySummaryReadOnly",
      message:
        "Periode memuat Ringkasan Harian (DAILY_SUMMARY, baca-saja). Total periode dipakai sebagai acuan saldo; rincian pengurangan kategori menggunakan Asumsi Pengguna.",
    });
  }

  if (useActualNow && resolvedStartingBalance < 0) {
    notices.push({
      code: "actualNegativeBalanceBaseline",
      message:
        "Saldo aktual periode saat ini berada di bawah Rp0. Hasil estimasi tetap dihitung secara transparan dari kondisi tersebut.",
    });
  }

  const provenance: WhatIfProvenanceSummary = {
    actualAvailability: actual.availability,
    trackingStatus: actual.trackingStatus,
    startingBalanceProvenance: startingProvenance,
    requiresManualAssumptions: !canUseActual,
    summaryOnlyReadOnly: isDailySummary,
    allocateReductionToSavings: assumptions.allocateReductionToSavings,
    isEstimate: true,
    modifiesActualRecords: false,
  };

  if (Object.keys(errors).length > 0) {
    return {
      isValid: false,
      errors,
      notices,
      actual,
      assumptions,
      provenance,
      result: null,
    };
  }

  const adjustedRecurringExpense =
    assumptions.recurringExpense - assumptions.expenseReduction;
  const totalSimulatedExpense =
    adjustedRecurringExpense +
    assumptions.plannedPurchase +
    assumptions.unexpectedExpense;
  const availableFunds = resolvedStartingBalance + assumptions.periodicIncome;
  const remainingBalance = availableFunds - totalSimulatedExpense;
  const isDeficit = remainingBalance < 0;
  const deficitAmount = isDeficit ? -remainingBalance : 0;

  let purchaseSharePct: number | null;
  let purchaseShareStatus: WhatIfPurchaseShareStatus;
  let purchaseExceedsFundsBy: number;

  if (availableFunds <= 0) {
    purchaseSharePct = null;
    purchaseShareStatus = "unavailableNonPositiveFunds";
    purchaseExceedsFundsBy = assumptions.plannedPurchase;
  } else if (assumptions.plannedPurchase === 0) {
    purchaseSharePct = 0;
    purchaseShareStatus = "normal";
    purchaseExceedsFundsBy = 0;
  } else {
    purchaseSharePct = Math.floor(
      (assumptions.plannedPurchase * 100 + Math.floor(availableFunds / 2)) /
        availableFunds,
    );
    if (assumptions.plannedPurchase > availableFunds) {
      purchaseShareStatus = "exceedsAvailableFunds";
      purchaseExceedsFundsBy = assumptions.plannedPurchase - availableFunds;
    } else {
      purchaseShareStatus = "normal";
      purchaseExceedsFundsBy = 0;
    }
  }

  const totalExpenseReduction = assumptions.expenseReduction;
  const allocatedReductionToSavings = assumptions.allocateReductionToSavings
    ? totalExpenseReduction
    : 0;
  const unallocatedExpenseReduction = assumptions.allocateReductionToSavings
    ? 0
    : totalExpenseReduction;
  const effectiveSavingsContribution =
    assumptions.baseSavingsContribution + allocatedReductionToSavings;

  const savingsGap =
    assumptions.savingsTarget > assumptions.currentSavings
      ? assumptions.savingsTarget - assumptions.currentSavings
      : 0;

  let targetStatus: WhatIfTargetStatus;
  let periodsToTarget: number | null;

  if (assumptions.savingsTarget === 0) {
    targetStatus = "noTarget";
    periodsToTarget = null;
  } else if (savingsGap === 0) {
    targetStatus = "alreadyReached";
    periodsToTarget = 0;
  } else if (effectiveSavingsContribution <= 0) {
    targetStatus = "unreachableZeroContribution";
    periodsToTarget = null;
  } else {
    targetStatus = "estimated";
    periodsToTarget = ceilDivPositive(savingsGap, effectiveSavingsContribution);
  }

  const baselinePeriodsToTarget =
    assumptions.savingsTarget > 0 &&
    savingsGap > 0 &&
    assumptions.baseSavingsContribution > 0
      ? ceilDivPositive(savingsGap, assumptions.baseSavingsContribution)
      : null;

  const periodsSavedByReduction =
    assumptions.allocateReductionToSavings &&
    baselinePeriodsToTarget !== null &&
    periodsToTarget !== null &&
    baselinePeriodsToTarget > periodsToTarget
      ? baselinePeriodsToTarget - periodsToTarget
      : 0;

  // Before vs. After comparison (baseline = before planned purchase, unexpected expense, and reduction).
  const baselineExpense = assumptions.recurringExpense;
  const baselineRemainingBalance = availableFunds - baselineExpense;
  const beforeAfter: WhatIfBeforeAfterComparison = {
    baselineExpense,
    simulatedExpense: totalSimulatedExpense,
    expenseDelta: totalSimulatedExpense - baselineExpense,
    baselineRemainingBalance,
    simulatedRemainingBalance: remainingBalance,
    remainingBalanceDelta: remainingBalance - baselineRemainingBalance,
    baselineSavingsContribution: assumptions.baseSavingsContribution,
    simulatedSavingsContribution: effectiveSavingsContribution,
    savingsContributionDelta:
      effectiveSavingsContribution - assumptions.baseSavingsContribution,
    baselinePeriodsToTarget,
    simulatedPeriodsToTarget: periodsToTarget,
    periodsSaved: periodsSavedByReduction,
  };

  // Expense category breakdown (read-only actual category totals vs. user-assumed reductions).
  const totalActualCategoryExpense = actual.categories.reduce(
    (sum, item) => sum + item.actualAmount,
    0,
  );
  const categoryItemsWithoutShare = actual.categories.map((cat) => {
    const simulatedReduction = categoryReductions[cat.categoryId] ?? 0;
    const simulatedAmount = cat.actualAmount - simulatedReduction;
    return {
      categoryId: cat.categoryId,
      categoryName: cat.categoryName,
      actualAmount: cat.actualAmount,
      simulatedReduction,
      simulatedAmount,
      delta: -simulatedReduction,
      actualSharePct: roundHalfUpPercent(
        cat.actualAmount,
        totalActualCategoryExpense,
      ),
    };
  });
  const totalCategoryReduction = categoryItemsWithoutShare.reduce(
    (sum, item) => sum + item.simulatedReduction,
    0,
  );
  const totalSimulatedCategoryExpense =
    totalActualCategoryExpense - totalCategoryReduction;
  const categoryBreakdown: WhatIfCategoryBreakdownSummary = {
    items: categoryItemsWithoutShare.map((item) => ({
      ...item,
      simulatedSharePct: roundHalfUpPercent(
        item.simulatedAmount,
        totalSimulatedCategoryExpense,
      ),
    })),
    totalActualExpense: totalActualCategoryExpense,
    totalCategoryReduction,
    totalSimulatedExpense: totalSimulatedCategoryExpense,
    totalDelta: -totalCategoryReduction,
  };

  return {
    isValid: true,
    errors: {},
    notices,
    actual,
    assumptions,
    provenance,
    result: {
      periodUnit: assumptions.periodUnit,
      resolvedStartingBalance,
      availableFunds,
      adjustedRecurringExpense,
      totalSimulatedExpense,
      remainingBalance,
      isDeficit,
      deficitAmount,
      purchaseSharePct,
      purchaseShareStatus,
      purchaseExceedsFundsBy,
      totalExpenseReduction,
      allocatedReductionToSavings,
      unallocatedExpenseReduction,
      effectiveSavingsContribution,
      savingsGap,
      targetStatus,
      periodsToTarget,
      baselinePeriodsToTarget,
      periodsSavedByReduction,
      projectedSavings3Periods:
        assumptions.currentSavings + effectiveSavingsContribution * 3,
      totalExpenseReduction3Periods: totalExpenseReduction * 3,
      unallocatedCashflowHeadroom3Periods: unallocatedExpenseReduction * 3,
      beforeAfter,
      categoryBreakdown,
    },
  };
}
