import 'package:flutter_test/flutter_test.dart';
import 'package:sakuva/features/scenario_lab/scenario_lab_catalog.dart';
import 'package:sakuva/features/scenario_lab/scenario_lab_controller.dart';
import 'package:sakuva/features/scenario_lab/scenario_lab_models.dart';

void main() {
  test('Q1 & F-SL-M02: starts every category at Rp0 (U == M) and opt-in applyNeutralExample populates cleanly', () {
    final ctrl = ScenarioLabController();
    addTearDown(ctrl.dispose);

    expect(ctrl.step, ScenarioLabStep.intro);
    expect(ctrl.output.isValid, isTrue);
    expect(ctrl.output.result!.initialAllocatedTotal, 0);
    expect(ctrl.output.result!.initialUnallocated, 500000);
    for (final cat in ctrl.scenario.categories) {
      expect(ctrl.initialRaw(cat.id), '0');
    }

    ctrl.startAllocation();
    expect(ctrl.step, ScenarioLabStep.allocation);

    ctrl.applyNeutralExample();
    expect(ctrl.output.isValid, isTrue);
    expect(ctrl.output.result!.initialAllocatedTotal, 475000);
    expect(ctrl.output.result!.initialUnallocated, 25000);
    expect(ctrl.initialRaw('tabungan_cadangan'), '100000');
  });

  test('F-SL-M02: quick-step chips clamp at Rp0 and respect initial budget ceiling', () {
    final ctrl = ScenarioLabController();
    addTearDown(ctrl.dispose);

    ctrl.startAllocation();
    ctrl.stepInitialAllocation('makan', -25000);
    expect(ctrl.initialRaw('makan'), '0');

    ctrl.stepInitialAllocation('makan', 25000);
    expect(ctrl.initialRaw('makan'), '25000');
    expect(ctrl.output.result!.initialUnallocated, 475000);

    // Stepping beyond remaining unallocated clamps to remaining U
    ctrl.updateInitialField('makan', '490000');
    ctrl.stepInitialAllocation('transportasi', 25000);
    expect(ctrl.initialRaw('transportasi'), '10000');
    expect(ctrl.output.result!.initialUnallocated, 0);
  });

  test('Step 2 -> Step 4 carry-over, multiple adjustments idempotence, and resetAdjustmentsToInitial', () {
    final ctrl = ScenarioLabController();
    addTearDown(ctrl.dispose);

    ctrl.startAllocation();
    ctrl.applyNeutralExample();
    ctrl.proceedFromAllocation();
    expect(ctrl.step, ScenarioLabStep.event);

    // Carried over from Step 2
    expect(ctrl.finalRaw('tabungan_cadangan'), '100000');

    ctrl.proceedToAdjustment();
    // Edit multiple times (5+ ops) and confirm snapshot determinism (no drift)
    ctrl.stepFinalAllocation('tabungan_cadangan', -25000); // 75k
    ctrl.stepFinalAllocation('tabungan_cadangan', -25000); // 50k
    ctrl.stepFinalAllocation('tabungan_cadangan', 25000); // 75k
    ctrl.stepFinalAllocation('tabungan_cadangan', -25000); // 50k
    ctrl.stepFinalAllocation('hiburan_jajan', -25000); // 50k

    // Initial U=25k + freed 50k (tabungan) + freed 25k (hiburan) = 100k vs E=95k -> U'=5k, D=0
    expect(ctrl.output.result!.finalUnallocated, 5000);
    expect(ctrl.output.result!.shortfall, 0);

    ctrl.resetAdjustmentsToInitial();
    expect(ctrl.finalRaw('tabungan_cadangan'), '100000');
    expect(ctrl.finalRaw('hiburan_jajan'), '75000');
    expect(ctrl.output.result!.shortfall, 70000);
  });

  test('Q2: SL-02 strictly binary optional decision toggle updates O between Rp0 and Rp180.000', () {
    final ctrl = ScenarioLabController(
      initialScenario: ScenarioLabCatalog.sl02,
    );
    addTearDown(ctrl.dispose);

    ctrl.startAllocation();
    ctrl.applyNeutralExample(); // sum=850k, U=50k
    ctrl.proceedFromAllocation();
    ctrl.proceedToAdjustment();

    expect(ctrl.acceptOptionalDecision, isFalse);
    expect(ctrl.output.result!.optionalDecisionAmount, 0);
    expect(ctrl.output.result!.mandatoryEventAmount, 110000);
    expect(ctrl.output.result!.shortfall, 60000);

    ctrl.setAcceptOptionalDecision(true);
    expect(ctrl.acceptOptionalDecision, isTrue);
    expect(ctrl.output.result!.optionalDecisionAmount, 180000);
    expect(ctrl.output.result!.shortfall, 240000);

    ctrl.setAcceptOptionalDecision(false);
    expect(ctrl.output.result!.optionalDecisionAmount, 0);
    expect(ctrl.output.result!.shortfall, 60000);
  });

  test('rejects invalid decimal, negative, and empty integer Rupiah inputs cleanly', () {
    final ctrl = ScenarioLabController();
    addTearDown(ctrl.dispose);

    ctrl.startAllocation();
    ctrl.updateInitialField('makan', '12.5');
    expect(ctrl.output.isValid, isFalse);
    expect(ctrl.canProceedFromAllocation, isFalse);
    expect(ctrl.initialErrorFor('makan'), isNotNull);

    ctrl.updateInitialField('makan', '-5000');
    expect(ctrl.output.isValid, isFalse);

    ctrl.updateInitialField('makan', '');
    expect(ctrl.output.isValid, isFalse);

    ctrl.updateInitialField('makan', '100000');
    expect(ctrl.output.isValid, isTrue);
    expect(ctrl.canProceedFromAllocation, isTrue);
    expect(ctrl.initialErrorFor('makan'), isNull);
  });

  test('supports custom scenario parameters, multi-variation comparison snapshots, and resilient steppers', () {
    final ctrl = ScenarioLabController();
    addTearDown(ctrl.dispose);

    // Invalid custom draft fails validation cleanly
    final invalidOk = ctrl.applyCustomScenario(
      const CustomScenarioDraft(
        title: 'Invalid',
        durationDays: 0,
        initialFunds: 0,
        mandatoryEventTitle: 'Event',
        mandatoryEventAmount: -1,
      ),
    );
    expect(invalidOk, isFalse);
    expect(ctrl.customScenarioErrors.containsKey('durationDays'), isTrue);

    // Valid custom draft activates SL-CUSTOM with custom provenance
    final ok = ctrl.applyCustomScenario(
      const CustomScenarioDraft(
        title: 'Latihan 10 Hari',
        durationDays: 10,
        initialFunds: 700000,
        mandatoryEventTitle: 'Biaya Buku',
        mandatoryEventAmount: 100000,
        includeOptionalDecision: true,
        optionalDecisionAmount: 120000,
        savingsGoalTarget: 150000,
      ),
    );
    expect(ok, isTrue);
    expect(ctrl.scenario.id, 'SL-CUSTOM');
    expect(ctrl.output.provenance.usesPredefinedParametersOnly, isFalse);

    // Resilient Step 2 stepper even when another unrelated field has a parse error
    ctrl.startAllocation();
    ctrl.updateInitialField('transportasi', 'abc');
    ctrl.stepInitialAllocation('makan', 25000);
    expect(ctrl.initialRaw('makan'), '25000');

    // Fix parse error, proceed, and save 2 variations for side-by-side comparison
    ctrl.applyNeutralExample();
    ctrl.proceedFromAllocation();
    ctrl.proceedToAdjustment();
    expect(ctrl.saveCurrentToComparison(), isTrue);

    ctrl.setAcceptOptionalDecision(true);
    expect(ctrl.saveCurrentToComparison(), isTrue);
    expect(ctrl.savedSnapshots.length, 2);
    expect(ctrl.savedSnapshots[0].result.totalCommittedOutflows, 100000);
    expect(ctrl.savedSnapshots[1].result.totalCommittedOutflows, 220000);

    ctrl.clearComparisonSnapshots();
    expect(ctrl.savedSnapshots, isEmpty);
  });
}
