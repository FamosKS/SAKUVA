import 'package:flutter_test/flutter_test.dart';
import 'package:sakuva/features/financial/models/financial_models.dart';
import 'package:sakuva/features/what_if/what_if_simulation_engine.dart';

ActualFinancialSnapshot _loadedActual({
  int availableBalance = 800000,
  TrackingStatus trackingStatus = TrackingStatus.complete,
}) {
  return ActualFinancialSnapshot(
    availability: ActualDataAvailability.loaded,
    periodId: 'period-1',
    periodName: 'Desember 2026',
    availableBalance: availableBalance,
    totalIncome: 1500000,
    totalExpense: 700000,
    trackingStatus: trackingStatus,
  );
}

void main() {
  group('C-01: Purchase percentage fixtures (integer-only)', () {
    test('normal positive available funds: Rp250.000 / Rp800.000 = 31%', () {
      final out = WhatIfSimulationEngine.run(
        actual: _loadedActual(availableBalance: 800000),
        assumptions: const WhatIfUserAssumptions(
          useActualBalanceAsStarting: true,
          plannedPurchase: 250000,
          recurringExpense: 0,
          expenseReduction: 0,
        ),
      );

      expect(out.isValid, isTrue);
      expect(out.result!.remainingBalance, 550000);
      expect(out.result!.purchaseSharePct, 31);
      expect(out.result!.purchaseShareStatus, WhatIfPurchaseShareStatus.normal);
      expect(out.result!.purchaseExceedsFundsBy, 0);
      expect(out.provenance.isEstimate, isTrue);
      expect(out.provenance.modifiesActualRecords, isFalse);
    });

    test('zero purchase on positive available funds produces 0%', () {
      final out = WhatIfSimulationEngine.run(
        actual: _loadedActual(availableBalance: 800000),
        assumptions: const WhatIfUserAssumptions(
          useActualBalanceAsStarting: true,
          plannedPurchase: 0,
        ),
      );

      expect(out.isValid, isTrue);
      expect(out.result!.purchaseSharePct, 0);
      expect(out.result!.purchaseShareStatus, WhatIfPurchaseShareStatus.normal);
    });

    test(
      'purchase exceeding positive available funds produces > 100% (125%)',
      () {
        final out = WhatIfSimulationEngine.run(
          actual: _loadedActual(availableBalance: 800000),
          assumptions: const WhatIfUserAssumptions(
            useActualBalanceAsStarting: true,
            plannedPurchase: 1000000,
          ),
        );

        expect(out.isValid, isTrue);
        expect(out.result!.remainingBalance, -200000);
        expect(out.result!.isDeficit, isTrue);
        expect(out.result!.deficitAmount, 200000);
        expect(out.result!.purchaseSharePct, 125);
        expect(
          out.result!.purchaseShareStatus,
          WhatIfPurchaseShareStatus.exceedsAvailableFunds,
        );
        expect(out.result!.purchaseExceedsFundsBy, 200000);
      },
    );

    test(
      'zero available funds produces unavailable percentage (null, never 100%)',
      () {
        final out = WhatIfSimulationEngine.run(
          actual: const ActualFinancialSnapshot.noActivePeriod(),
          assumptions: const WhatIfUserAssumptions(
            useActualBalanceAsStarting: false,
            manualStartingBalance: 0,
            periodicIncome: 0,
            plannedPurchase: 250000,
          ),
        );

        expect(out.isValid, isTrue);
        expect(out.result!.availableFunds, 0);
        expect(out.result!.purchaseSharePct, isNull);
        expect(
          out.result!.purchaseShareStatus,
          WhatIfPurchaseShareStatus.unavailableNonPositiveFunds,
        );
      },
    );

    test('negative actual available funds produces unavailable percentage (null, never 100%)', () {
      final out = WhatIfSimulationEngine.run(
        actual: _loadedActual(availableBalance: -150000),
        assumptions: const WhatIfUserAssumptions(
          useActualBalanceAsStarting: true,
          periodicIncome: 0,
          plannedPurchase: 250000,
        ),
      );

      expect(out.isValid, isTrue);
      expect(out.result!.availableFunds, -150000);
      expect(out.result!.remainingBalance, -400000);
      expect(out.result!.purchaseSharePct, isNull);
      expect(
        out.result!.purchaseShareStatus,
        WhatIfPurchaseShareStatus.unavailableNonPositiveFunds,
      );
      expect(
        out.notices.any(
          (n) => n.code == WhatIfNoticeCode.actualNegativeBalanceBaseline,
        ),
        isTrue,
      );
    });
  });

  group('C-02 & E-02: Savings contribution vs cashflow headroom semantics', () {
    test('allocateReductionToSavings == false keeps reduction as unallocated cashflow headroom (no double counting)', () {
      final out = WhatIfSimulationEngine.run(
        actual: _loadedActual(),
        assumptions: const WhatIfUserAssumptions(
          recurringExpense: 300000,
          expenseReduction: 75000,
          plannedPurchase: 0,
          currentSavings: 300000,
          savingsTarget: 1200000,
          baseSavingsContribution: 150000,
          allocateReductionToSavings: false,
        ),
      );

      expect(out.isValid, isTrue);
      final res = out.result!;
      expect(res.totalExpenseReduction, 75000);
      expect(res.allocatedReductionToSavings, 0);
      expect(res.unallocatedExpenseReduction, 75000);
      expect(res.effectiveSavingsContribution, 150000);
      expect(res.periodsToTarget, 6);
      expect(res.periodsSavedByReduction, 0);
      expect(res.projectedSavings3Periods, 750000);
      expect(res.unallocatedCashflowHeadroom3Periods, 225000);
      expect(out.provenance.allocateReductionToSavings, isFalse);
    });

    test('allocateReductionToSavings == true adds reduction to savings and sets unallocated headroom to 0', () {
      final out = WhatIfSimulationEngine.run(
        actual: _loadedActual(),
        assumptions: const WhatIfUserAssumptions(
          recurringExpense: 300000,
          expenseReduction: 75000,
          plannedPurchase: 0,
          currentSavings: 300000,
          savingsTarget: 1200000,
          baseSavingsContribution: 150000,
          allocateReductionToSavings: true,
        ),
      );

      expect(out.isValid, isTrue);
      final res = out.result!;
      expect(res.totalExpenseReduction, 75000);
      expect(res.allocatedReductionToSavings, 75000);
      expect(res.unallocatedExpenseReduction, 0);
      expect(res.effectiveSavingsContribution, 225000);
      expect(res.periodsToTarget, 4);
      expect(res.baselinePeriodsToTarget, 6);
      expect(res.periodsSavedByReduction, 2);
      expect(res.projectedSavings3Periods, 975000);
      expect(res.unallocatedCashflowHeadroom3Periods, 0);
      expect(out.provenance.allocateReductionToSavings, isTrue);
    });
  });

  group('Savings target edge cases & ceiling math', () {
    test(
      'zero contribution returns unreachableZeroContribution without throw',
      () {
        final out = WhatIfSimulationEngine.run(
          actual: _loadedActual(),
          assumptions: const WhatIfUserAssumptions(
            currentSavings: 200000,
            savingsTarget: 1000000,
            baseSavingsContribution: 0,
            expenseReduction: 0,
          ),
        );

        expect(out.isValid, isTrue);
        expect(
          out.result!.targetStatus,
          WhatIfTargetStatus.unreachableZeroContribution,
        );
        expect(out.result!.periodsToTarget, isNull);
      },
    );

    test('target already met returns alreadyReached with 0 periods', () {
      final out = WhatIfSimulationEngine.run(
        actual: _loadedActual(),
        assumptions: const WhatIfUserAssumptions(
          currentSavings: 1200000,
          savingsTarget: 1000000,
          baseSavingsContribution: 100000,
        ),
      );

      expect(out.isValid, isTrue);
      expect(out.result!.targetStatus, WhatIfTargetStatus.alreadyReached);
      expect(out.result!.periodsToTarget, 0);
      expect(out.result!.savingsGap, 0);
    });

    test('non-exact division rounds up via integer ceiling', () {
      final out = WhatIfSimulationEngine.run(
        actual: _loadedActual(),
        assumptions: const WhatIfUserAssumptions(
          currentSavings: 0,
          savingsTarget: 500001,
          baseSavingsContribution: 100000,
        ),
      );

      expect(out.isValid, isTrue);
      expect(out.result!.periodsToTarget, 6);
    });
  });

  group('C-04 & E-01: Data provenance, tracking statuses & validation', () {
    test('INCOMPLETE and UNKNOWN disable actual starting balance and never coerce to Rp0', () {
      for (final status in <TrackingStatus>[
        TrackingStatus.incomplete,
        TrackingStatus.unknown,
      ]) {
        final actual = _loadedActual(
          availableBalance: 900000,
          trackingStatus: status,
        );
        expect(actual.canUseActualStartingBalance, isFalse);

        final out = WhatIfSimulationEngine.run(
          actual: actual,
          assumptions: const WhatIfUserAssumptions(
            useActualBalanceAsStarting: true,
            manualStartingBalance: 450000,
            plannedPurchase: 50000,
          ),
        );

        expect(out.isValid, isTrue);
        expect(
          out.provenance.startingBalanceProvenance,
          StartingBalanceProvenance.userAssumption,
        );
        expect(out.provenance.requiresManualAssumptions, isTrue);
        expect(out.result!.resolvedStartingBalance, 450000);
        expect(
          out.notices.any(
            (n) => n.code == WhatIfNoticeCode.incompleteOrUnknownNotZero,
          ),
          isTrue,
        );
      }
    });

    test('NO_SPENDING allows actual snapshot as confirmed-zero tracking', () {
      final actual = _loadedActual(
        availableBalance: 600000,
        trackingStatus: TrackingStatus.noSpending,
      );
      expect(actual.canUseActualStartingBalance, isTrue);

      final out = WhatIfSimulationEngine.run(
        actual: actual,
        assumptions: const WhatIfUserAssumptions(
          useActualBalanceAsStarting: true,
          plannedPurchase: 100000,
        ),
      );
      expect(
        out.provenance.startingBalanceProvenance,
        StartingBalanceProvenance.actualSnapshot,
      );
      expect(out.result!.resolvedStartingBalance, 600000);
    });

    test('DAILY_SUMMARY flags summaryOnlyReadOnly while keeping actual total read-only', () {
      final out = WhatIfSimulationEngine.run(
        actual: _loadedActual(
          availableBalance: 700000,
          trackingStatus: TrackingStatus.dailySummary,
        ),
        assumptions: const WhatIfUserAssumptions(
          useActualBalanceAsStarting: true,
          plannedPurchase: 100000,
        ),
      );

      expect(out.isValid, isTrue);
      expect(out.provenance.summaryOnlyReadOnly, isTrue);
      expect(
        out.notices.any((n) => n.code == WhatIfNoticeCode.dailySummaryReadOnly),
        isTrue,
      );
    });

    test('apiUnavailable preserves null actual balance and discloses manual assumption fallback', () {
      final out = WhatIfSimulationEngine.run(
        actual: const ActualFinancialSnapshot.apiUnavailable(),
        assumptions: const WhatIfUserAssumptions(
          useActualBalanceAsStarting: true,
          manualStartingBalance: 500000,
          plannedPurchase: 100000,
        ),
      );

      expect(out.isValid, isTrue);
      expect(out.actual.availableBalance, isNull);
      expect(
        out.provenance.actualAvailability,
        ActualDataAvailability.apiUnavailable,
      );
      expect(
        out.provenance.startingBalanceProvenance,
        StartingBalanceProvenance.userAssumption,
      );
      expect(
        out.notices.any(
          (n) => n.code == WhatIfNoticeCode.actualUnavailableApiError,
        ),
        isTrue,
      );
    });

    test(
      'validation rejects negative, overflow, and reduction > recurringExpense',
      () {
        final neg = WhatIfSimulationEngine.run(
          actual: _loadedActual(),
          assumptions: const WhatIfUserAssumptions(plannedPurchase: -1),
        );
        expect(neg.isValid, isFalse);
        expect(neg.errors.containsKey('plannedPurchase'), isTrue);

        final overflow = WhatIfSimulationEngine.run(
          actual: _loadedActual(),
          assumptions: const WhatIfUserAssumptions(
            plannedPurchase: kMaxSimulationRupiah + 1,
          ),
        );
        expect(overflow.isValid, isFalse);
        expect(overflow.errors.containsKey('plannedPurchase'), isTrue);

        final overRed = WhatIfSimulationEngine.run(
          actual: _loadedActual(),
          assumptions: const WhatIfUserAssumptions(
            recurringExpense: 100000,
            expenseReduction: 150000,
          ),
        );
        expect(overRed.isValid, isFalse);
        expect(overRed.errors.containsKey('expenseReduction'), isTrue);
      },
    );

    test(
      'maximum boundary kMaxSimulationRupiah executes cleanly without overflow',
      () {
        final out = WhatIfSimulationEngine.run(
          actual: const ActualFinancialSnapshot.noActivePeriod(),
          assumptions: const WhatIfUserAssumptions(
            useActualBalanceAsStarting: false,
            manualStartingBalance: kMaxSimulationRupiah,
            periodicIncome: 0,
            plannedPurchase: kMaxSimulationRupiah,
            savingsTarget: kMaxSimulationRupiah,
            currentSavings: 0,
            baseSavingsContribution: kMaxSimulationRupiah,
          ),
        );

        expect(out.isValid, isTrue);
        expect(out.result!.remainingBalance, 0);
        expect(out.result!.purchaseSharePct, 100);
        expect(out.result!.periodsToTarget, 1);
      },
    );
  });
}
