import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import { resolve } from "node:path";
import test from "node:test";

import {
  canUseActualStartingBalance,
  createApiUnavailableSnapshot,
  createNoActivePeriodSnapshot,
  MAX_SIMULATION_RUPIAH,
  runWhatIfSimulation,
} from "../lib/portal/what-if-engine.ts";
import { loadWhatIfPageDataCore } from "../lib/portal/what-if-loader-core.ts";

const frontendRoot = resolve(import.meta.dirname, "..");

function loadedSnapshot(overrides = {}) {
  return {
    availability: "loaded",
    periodId: "p-1",
    periodName: "Desember 2026",
    availableBalance: 800_000,
    totalIncome: 1_500_000,
    totalExpense: 900_000,
    trackingStatus: "COMPLETE",
    categories: [
      {
        categoryId: "cat-food",
        categoryName: "Makan",
        actualAmount: 400_000,
        sharePercentage: 80,
      },
      {
        categoryId: "cat-snack",
        categoryName: "Jajan",
        actualAmount: 100_000,
        sharePercentage: 20,
      },
    ],
    ...overrides,
  };
}

function baseAssumptions(overrides = {}) {
  return {
    periodUnit: "monthly",
    useActualBalanceAsStarting: true,
    manualStartingBalance: 800_000,
    periodicIncome: 0,
    recurringExpense: 300_000,
    expenseReduction: 75_000,
    plannedPurchase: 250_000,
    unexpectedExpense: 0,
    currentSavings: 300_000,
    savingsTarget: 1_200_000,
    baseSavingsContribution: 150_000,
    allocateReductionToSavings: false,
    categoryReductions: {},
    ...overrides,
  };
}

test("What If engine enforces integer Rupiah parity, C-01 purchase share guards, and before/after deltas", () => {
  const out = runWhatIfSimulation(
    loadedSnapshot(),
    baseAssumptions({ recurringExpense: 0, expenseReduction: 0 }),
  );
  assert.equal(out.isValid, true);
  assert.equal(out.provenance.isEstimate, true);
  assert.equal(out.provenance.modifiesActualRecords, false);
  assert.equal(out.result.remainingBalance, 550_000);
  assert.equal(out.result.purchaseSharePct, 31);
  assert.equal(out.result.purchaseShareStatus, "normal");
  assert.equal(out.result.beforeAfter.baselineRemainingBalance, 800_000);
  assert.equal(out.result.beforeAfter.simulatedRemainingBalance, 550_000);
  assert.equal(out.result.beforeAfter.remainingBalanceDelta, -250_000);

  // C-01 negative funds guard -> null percentage, never fabricated 100%
  const neg = runWhatIfSimulation(
    loadedSnapshot({ availableBalance: -100_000 }),
    baseAssumptions({ recurringExpense: 0, expenseReduction: 0 }),
  );
  assert.equal(neg.isValid, true);
  assert.equal(neg.result.purchaseSharePct, null);
  assert.equal(
    neg.result.purchaseShareStatus,
    "unavailableNonPositiveFunds",
  );
  assert.equal(neg.result.isDeficit, true);

  // C-01 > 100% purchase exceeds positive funds
  const over = runWhatIfSimulation(
    loadedSnapshot({ availableBalance: 800_000 }),
    baseAssumptions({
      recurringExpense: 0,
      expenseReduction: 0,
      plannedPurchase: 1_000_000,
    }),
  );
  assert.equal(over.isValid, true);
  assert.equal(over.result.purchaseSharePct, 125);
  assert.equal(over.result.purchaseShareStatus, "exceedsAvailableFunds");
  assert.equal(over.result.purchaseExceedsFundsBy, 200_000);
});

test("What If engine enforces C-02/E-02 reduction allocation, E-01 tracking guards, and category breakdown", () => {
  const unalloc = runWhatIfSimulation(
    loadedSnapshot(),
    baseAssumptions({
      plannedPurchase: 0,
      allocateReductionToSavings: false,
      categoryReductions: { "cat-food": 100_000, "cat-snack": 50_000 },
    }),
  );
  assert.equal(unalloc.isValid, true);
  assert.equal(unalloc.result.allocatedReductionToSavings, 0);
  assert.equal(unalloc.result.unallocatedExpenseReduction, 75_000);
  assert.equal(unalloc.result.effectiveSavingsContribution, 150_000);
  assert.equal(unalloc.result.periodsToTarget, 6);
  assert.equal(unalloc.result.categoryBreakdown.totalActualExpense, 500_000);
  assert.equal(unalloc.result.categoryBreakdown.totalCategoryReduction, 150_000);
  assert.equal(unalloc.result.categoryBreakdown.totalSimulatedExpense, 350_000);
  assert.equal(unalloc.result.categoryBreakdown.items[0].simulatedAmount, 300_000);
  assert.equal(unalloc.result.categoryBreakdown.items[1].simulatedAmount, 50_000);

  const alloc = runWhatIfSimulation(
    loadedSnapshot(),
    baseAssumptions({
      plannedPurchase: 0,
      allocateReductionToSavings: true,
    }),
  );
  assert.equal(alloc.result.allocatedReductionToSavings, 75_000);
  assert.equal(alloc.result.unallocatedExpenseReduction, 0);
  assert.equal(alloc.result.effectiveSavingsContribution, 225_000);
  assert.equal(alloc.result.periodsToTarget, 4);
  assert.equal(alloc.result.periodsSavedByReduction, 2);

  // Category reduction exceeding actual category amount fails validation
  const badCat = runWhatIfSimulation(
    loadedSnapshot(),
    baseAssumptions({ categoryReductions: { "cat-snack": 150_000 } }),
  );
  assert.equal(badCat.isValid, false);
  assert.ok(badCat.errors["categoryReduction:cat-snack"]);

  // E-01 UNKNOWN/INCOMPLETE disables actual balance and emits notice
  const unknownSnap = loadedSnapshot({ trackingStatus: "UNKNOWN" });
  assert.equal(canUseActualStartingBalance(unknownSnap), false);
  const unknownOut = runWhatIfSimulation(unknownSnap, baseAssumptions());
  assert.equal(
    unknownOut.provenance.startingBalanceProvenance,
    "userAssumption",
  );
  assert.equal(
    unknownOut.notices.some((n) => n.code === "incompleteOrUnknownNotZero"),
    true,
  );

  // Max safe integer guard
  const overflow = runWhatIfSimulation(
    createNoActivePeriodSnapshot(),
    baseAssumptions({ plannedPurchase: MAX_SIMULATION_RUPIAH + 1 }),
  );
  assert.equal(overflow.isValid, false);
  assert.ok(overflow.errors.plannedPurchase);
});

test("loadWhatIfPageDataCore performs strictly read-only GET calls and preserves server-only boundaries", async () => {
  const calls = [];
  const data = await loadWhatIfPageDataCore(
    {
      async listPeriods() {
        calls.push("listPeriods");
        return [
          {
            id: "p-1",
            name: "Desember 2026",
            start_date: "2026-11-18",
            end_date: "2026-12-17",
            opening_balance: 200_000,
            status: "ACTIVE",
          },
        ];
      },
      async getDashboardSummary(periodId) {
        calls.push(`getDashboardSummary:${periodId}`);
        return {
          period_id: periodId,
          opening_balance: 200_000,
          total_income: 1_500_000,
          total_expense: 340_000,
          available_balance: 1_360_000,
          budget_status: [],
          tracking_status: "COMPLETE",
        };
      },
      async listDashboardCategories(params) {
        calls.push(`listDashboardCategories:${params.periodId}`);
        return [
          {
            category_id: "cat-1",
            category_name: "Makan",
            total_amount: 120_000,
            share_percentage: 42.86,
          },
        ];
      },
      formatError(err) {
        return String(err);
      },
    },
    null,
  );

  assert.deepEqual(calls, [
    "listPeriods",
    "getDashboardSummary:p-1",
    "listDashboardCategories:p-1",
  ]);
  assert.equal(data.actual.availability, "loaded");
  assert.equal(data.actual.availableBalance, 1_360_000);
  assert.equal(data.actual.categories.length, 1);

  // API failure never fabricates Rp0
  const failed = await loadWhatIfPageDataCore({
    async listPeriods() {
      throw new Error("network down");
    },
    async getDashboardSummary() {
      throw new Error("unused");
    },
    async listDashboardCategories() {
      return [];
    },
    formatError(err) {
      return String(err);
    },
  });
  assert.equal(failed.actual.availability, createApiUnavailableSnapshot().availability);
  assert.equal(failed.actual.availableBalance, null);

  // Security & server-only boundaries
  const loaderSrc = readFileSync(
    resolve(frontendRoot, "lib/portal/what-if-loader.ts"),
    "utf8",
  );
  const pageSrc = readFileSync(
    resolve(frontendRoot, "app/(user)/what-if/page.tsx"),
    "utf8",
  );
  assert.equal(loaderSrc.includes('import "server-only"'), true);
  assert.equal(pageSrc.includes('dynamic = "force-dynamic"'), true);
  assert.equal(pageSrc.includes("requireOnboardingComplete"), true);
  assert.equal(existsSync(resolve(frontendRoot, "app/(user)/what-if/actions.ts")), false);
});
