import type {
  CategoryExpenseTotal,
  DashboardSummary,
  Period,
} from "../../schemas/financial";
import {
  createApiUnavailableSnapshot,
  createNoActivePeriodSnapshot,
  type ActualFinancialSnapshot,
  type WhatIfCategoryBaseline,
} from "./what-if-engine";

export type WhatIfLoaderDeps = {
  listPeriods: () => Promise<Period[]>;
  getDashboardSummary: (periodId?: string) => Promise<DashboardSummary>;
  listDashboardCategories: (params?: {
    periodId?: string;
    page?: number;
    pageSize?: number;
  }) => Promise<CategoryExpenseTotal[]>;
  formatError: (error: unknown) => string;
};

export type WhatIfPageData = {
  periods: Period[];
  selectedPeriod: Period | null;
  actual: ActualFinancialSnapshot;
  loadError: string | null;
};

function selectTargetPeriod(
  periods: Period[],
  requestedPeriodId?: string | null,
): Period | null {
  if (periods.length === 0) {
    return null;
  }
  const normalized = requestedPeriodId?.trim();
  if (normalized) {
    const matched = periods.find((p) => p.id === normalized);
    if (matched) {
      return matched;
    }
  }
  return (
    periods.find((p) => p.status.toUpperCase() === "ACTIVE") ?? periods[0]
  );
}

/**
 * Pure DI loader for the What If? page. Strictly read-only: only invokes GET
 * periods, GET dashboard summary, and GET dashboard category breakdown.
 * Never fabricates Rp0 actual data when periods are absent or API calls fail.
 */
export async function loadWhatIfPageDataCore(
  deps: WhatIfLoaderDeps,
  requestedPeriodId?: string | null,
): Promise<WhatIfPageData> {
  let periods: Period[];
  try {
    periods = await deps.listPeriods();
  } catch (error) {
    return {
      periods: [],
      selectedPeriod: null,
      actual: createApiUnavailableSnapshot(),
      loadError: deps.formatError(error),
    };
  }

  const selectedPeriod = selectTargetPeriod(periods, requestedPeriodId);
  if (!selectedPeriod) {
    return {
      periods: [],
      selectedPeriod: null,
      actual: createNoActivePeriodSnapshot(),
      loadError: null,
    };
  }

  const [summaryResult, categoriesResult] = await Promise.allSettled([
    deps.getDashboardSummary(selectedPeriod.id),
    deps.listDashboardCategories({
      periodId: selectedPeriod.id,
      page: 1,
      pageSize: 100,
    }),
  ]);

  if (summaryResult.status === "rejected") {
    return {
      periods,
      selectedPeriod,
      actual: createApiUnavailableSnapshot(),
      loadError: deps.formatError(summaryResult.reason),
    };
  }

  const summary = summaryResult.value;
  const rawCategories =
    categoriesResult.status === "fulfilled" ? categoriesResult.value : [];
  const totalCatExpense = rawCategories.reduce(
    (sum, item) => sum + item.total_amount,
    0,
  );
  const categories: WhatIfCategoryBaseline[] = rawCategories.map((item) => ({
    categoryId: item.category_id,
    categoryName: item.category_name,
    actualAmount: item.total_amount,
    sharePercentage:
      totalCatExpense > 0
        ? Math.floor(
            (item.total_amount * 100 + Math.floor(totalCatExpense / 2)) /
              totalCatExpense,
          )
        : 0,
  }));

  return {
    periods,
    selectedPeriod,
    actual: {
      availability: "loaded",
      periodId: summary.period_id ?? selectedPeriod.id,
      periodName: selectedPeriod.name,
      availableBalance: summary.available_balance,
      totalIncome: summary.total_income,
      totalExpense: summary.total_expense,
      trackingStatus: summary.tracking_status,
      categories,
    },
    loadError: null,
  };
}
