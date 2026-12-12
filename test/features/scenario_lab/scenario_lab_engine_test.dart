import 'package:flutter_test/flutter_test.dart';
import 'package:sakuva/features/scenario_lab/scenario_lab_catalog.dart';
import 'package:sakuva/features/scenario_lab/scenario_lab_engine.dart';
import 'package:sakuva/features/scenario_lab/scenario_lab_models.dart';
import 'package:sakuva/features/what_if/what_if_simulation_engine.dart'
    show kMaxSimulationRupiah;

void _expectConservation(ScenarioLabResult res) {
  // Initial invariant: M == sum(A_i) + U with U >= 0
  expect(res.initialUnallocated, greaterThanOrEqualTo(0));
  expect(res.initialAllocatedTotal + res.initialUnallocated, res.initialFunds);

  // Post-event invariant: M + D == sum(F_i) + E + O + U'
  expect(res.finalUnallocated, greaterThanOrEqualTo(0));
  expect(res.shortfall, greaterThanOrEqualTo(0));
  expect(res.finalUnallocated * res.shortfall, 0);
  expect(
    res.finalAllocatedTotal +
        res.mandatoryEventAmount +
        res.optionalDecisionAmount +
        res.finalUnallocated,
    res.initialFunds + res.shortfall,
  );
}

void main() {
  group('SL-01 — Atur Uang Saku 7 Hari (M=Rp500.000, E=Rp95.000)', () {
    test('full initial allocation (U=0) adjusted via Tabungan/Cadangan conserves Rp500.000 without double deduction', () {
      const initial = <String, int>{
        'makan': 200000,
        'transportasi': 80000,
        'kebutuhan_belajar': 40000,
        'hiburan_jajan': 80000,
        'tabungan_cadangan': 100000,
      };
      // Reduce Tabungan/Cadangan from 100.000 -> 5.000 to cover E=95.000 once
      const adjusted = <String, int>{
        'makan': 200000,
        'transportasi': 80000,
        'kebutuhan_belajar': 40000,
        'hiburan_jajan': 80000,
        'tabungan_cadangan': 5000,
      };

      final out = ScenarioLabEngine.evaluate(
        definition: ScenarioLabCatalog.sl01,
        initialAllocations: initial,
        finalAllocations: adjusted,
      );

      expect(out.isValid, isTrue);
      final res = out.result!;
      _expectConservation(res);
      expect(res.initialUnallocated, 0);
      expect(res.rawAdjustmentNeededBeforeStep4, 95000);
      expect(res.unallocatedCoversMandatoryEvent, isFalse);
      expect(res.mandatoryEventAmount, 95000);
      expect(res.optionalDecisionAmount, 0);
      expect(res.finalAllocatedTotal, 405000);
      expect(res.finalUnallocated, 0);
      expect(res.shortfall, 0);
      expect(res.initialRoleTotals.essential, 320000);
      expect(res.finalRoleTotals.essential, 320000);
      expect(res.finalRoleTotals.savings, 5000);
      expect(out.provenance.isHypotheticalEstimate, isTrue);
      expect(out.provenance.modifiesActualRecords, isFalse);
      expect(out.provenance.persistsUserData, isFalse);
    });

    test('sufficient unallocated buffer U >= E covers Rp95.000 cleanly', () {
      const initial = <String, int>{
        'makan': 175000,
        'transportasi': 75000,
        'kebutuhan_belajar': 50000,
        'hiburan_jajan': 50000,
        'tabungan_cadangan': 50000,
      }; // sum = 400.000, U = 100.000

      final out = ScenarioLabEngine.evaluate(
        definition: ScenarioLabCatalog.sl01,
        initialAllocations: initial,
        finalAllocations: initial,
      );

      expect(out.isValid, isTrue);
      final res = out.result!;
      _expectConservation(res);
      expect(res.initialUnallocated, 100000);
      expect(res.unallocatedCoversMandatoryEvent, isTrue);
      expect(res.rawAdjustmentNeededBeforeStep4, 0);
      expect(res.finalUnallocated, 5000);
      expect(res.shortfall, 0);
    });

    test(
      'unfunded shortfall D > 0 is exposed accurately without inventing money',
      () {
        const initial = <String, int>{
          'makan': 200000,
          'transportasi': 80000,
          'kebutuhan_belajar': 40000,
          'hiburan_jajan': 80000,
          'tabungan_cadangan': 100000,
        };
        // User trims only Rp50.000 from hiburan -> Rp45.000 shortfall remains
        const partialAdjust = <String, int>{
          'makan': 200000,
          'transportasi': 80000,
          'kebutuhan_belajar': 40000,
          'hiburan_jajan': 30000,
          'tabungan_cadangan': 100000,
        };

        final out = ScenarioLabEngine.evaluate(
          definition: ScenarioLabCatalog.sl01,
          initialAllocations: initial,
          finalAllocations: partialAdjust,
        );

        expect(out.isValid, isTrue);
        final res = out.result!;
        _expectConservation(res);
        expect(res.hasShortfall, isTrue);
        expect(res.shortfall, 45000);
        expect(res.finalUnallocated, 0);
      },
    );
  });

  group('SL-02 — Kebutuhan vs. Keinginan (M=Rp900.000, E=Rp110.000, O=Rp180.000)', () {
    const baseAlloc = <String, int>{
      'makan_harian': 325000,
      'transportasi': 125000,
      'kebutuhan_kos_kuliah': 150000,
      'hiburan_hangout': 150000,
      'tabungan': 100000,
    }; // sum = 850.000, U = 50.000

    test(
      'declining optional O=Rp180.000 accounts only for mandatory E=Rp110.000',
      () {
        const adjusted = <String, int>{
          'makan_harian': 325000,
          'transportasi': 125000,
          'kebutuhan_kos_kuliah': 150000,
          'hiburan_hangout': 90000, // -60.000 + U=50.000 covers E=110.000
          'tabungan': 100000,
        };

        final out = ScenarioLabEngine.evaluate(
          definition: ScenarioLabCatalog.sl02,
          initialAllocations: baseAlloc,
          finalAllocations: adjusted,
          acceptOptionalDecision: false,
        );

        expect(out.isValid, isTrue);
        final res = out.result!;
        _expectConservation(res);
        expect(res.mandatoryEventAmount, 110000);
        expect(res.optionalDecisionAccepted, isFalse);
        expect(res.optionalDecisionAmount, 0);
        expect(res.totalCommittedOutflows, 110000);
        expect(res.shortfall, 0);
        expect(res.finalUnallocated, 0);
      },
    );

    test('accepting optional O=Rp180.000 accounts for E=110.000 + O=180.000 separately', () {
      const adjusted = <String, int>{
        'makan_harian': 325000,
        'transportasi': 125000,
        'kebutuhan_kos_kuliah': 150000,
        'hiburan_hangout': 0, // -150.000
        'tabungan':
            10000, // -90.000 -> total freed 240.000 + U=50.000 = 290.000
      };

      final out = ScenarioLabEngine.evaluate(
        definition: ScenarioLabCatalog.sl02,
        initialAllocations: baseAlloc,
        finalAllocations: adjusted,
        acceptOptionalDecision: true,
      );

      expect(out.isValid, isTrue);
      final res = out.result!;
      _expectConservation(res);
      expect(res.mandatoryEventAmount, 110000);
      expect(res.optionalDecisionAccepted, isTrue);
      expect(res.optionalDecisionAmount, 180000);
      expect(res.totalCommittedOutflows, 290000);
      expect(res.shortfall, 0);
      expect(res.finalUnallocated, 0);
    });

    test('accepting optional O=Rp180.000 without enough adjustment surfaces exact shortfall D', () {
      final out = ScenarioLabEngine.evaluate(
        definition: ScenarioLabCatalog.sl02,
        initialAllocations: baseAlloc,
        finalAllocations: baseAlloc,
        acceptOptionalDecision: true,
      );

      expect(out.isValid, isTrue);
      final res = out.result!;
      _expectConservation(res);
      // 900.000 - 850.000 - 110.000 - 180.000 = -240.000 -> D = 240.000
      expect(res.shortfall, 240000);
      expect(res.finalUnallocated, 0);
    });
  });

  group('SL-03 — Menjaga Target Tabungan (M=Rp600.000, E=Rp100.000, intent=Rp120.000)', () {
    const baseAlloc = <String, int>{
      'makan': 200000,
      'transportasi': 75000,
      'kebutuhan_akademik': 75000,
      'jajan_fleksibel': 120000,
      'alokasi_tabungan': 120000,
    }; // sum = 590.000, U = 10.000

    test(
      'protecting Rp120.000 savings intent by trimming flexible spending',
      () {
        const adjusted = <String, int>{
          'makan': 200000,
          'transportasi': 75000,
          'kebutuhan_akademik': 75000,
          'jajan_fleksibel': 30000, // -90.000 + U=10.000 = 100.000
          'alokasi_tabungan': 120000,
        };

        final out = ScenarioLabEngine.evaluate(
          definition: ScenarioLabCatalog.sl03,
          initialAllocations: baseAlloc,
          finalAllocations: adjusted,
        );

        expect(out.isValid, isTrue);
        final res = out.result!;
        _expectConservation(res);
        expect(res.savingsGoalTarget, 120000);
        expect(res.finalSavingsTotal, 120000);
        expect(res.savingsGoalDelta, 0);
        expect(res.shortfall, 0);
      },
    );

    test('temporarily adjusting savings below Rp120.000 remains valid and non-failing', () {
      const adjusted = <String, int>{
        'makan': 200000,
        'transportasi': 75000,
        'kebutuhan_akademik': 75000,
        'jajan_fleksibel': 90000, // -30.000
        'alokasi_tabungan':
            60000, // -60.000 -> total freed 90.000 + U=10.000 = 100.000
      };

      final out = ScenarioLabEngine.evaluate(
        definition: ScenarioLabCatalog.sl03,
        initialAllocations: baseAlloc,
        finalAllocations: adjusted,
      );

      expect(out.isValid, isTrue);
      final res = out.result!;
      _expectConservation(res);
      expect(res.savingsGoalTarget, 120000);
      expect(res.finalSavingsTotal, 60000);
      expect(res.savingsGoalDelta, -60000);
      expect(res.shortfall, 0);
    });
  });

  group('Validation, Bounds & Catalog Invariants', () {
    test(
      'all starter catalog neutral example splits are strictly valid and <= M',
      () {
        for (final scenario in ScenarioLabCatalog.all) {
          final out = ScenarioLabEngine.evaluate(
            definition: scenario,
            initialAllocations: scenario.neutralExampleAllocations,
            finalAllocations: scenario.neutralExampleAllocations,
          );
          expect(out.isValid, isTrue, reason: '${scenario.id} neutral split');
          _expectConservation(out.result!);
          expect(scenario.reflectionPrompts.length, greaterThanOrEqualTo(2));
        }
      },
    );

    test('rejects negative values, overflow > kMaxSimulationRupiah, and initial sum > M', () {
      final neg = ScenarioLabEngine.evaluate(
        definition: ScenarioLabCatalog.sl01,
        initialAllocations: const <String, int>{'makan': -1},
        finalAllocations: const <String, int>{'makan': 0},
      );
      expect(neg.isValid, isFalse);
      expect(neg.initialValid, isFalse);
      expect(neg.initialErrors.containsKey('makan'), isTrue);

      final overflow = ScenarioLabEngine.evaluate(
        definition: ScenarioLabCatalog.sl01,
        initialAllocations: const <String, int>{'makan': 0},
        finalAllocations: const <String, int>{
          'makan': kMaxSimulationRupiah + 1,
        },
      );
      expect(overflow.isValid, isFalse);
      expect(overflow.finalValid, isFalse);
      expect(overflow.finalErrors.containsKey('makan'), isTrue);

      final overModal = ScenarioLabEngine.evaluate(
        definition: ScenarioLabCatalog.sl01,
        initialAllocations: const <String, int>{
          'makan': 300000,
          'transportasi': 250000,
        },
        finalAllocations: const <String, int>{},
      );
      expect(overModal.isValid, isFalse);
      expect(overModal.initialErrors.containsKey('_total'), isTrue);
    });

    test(
      'maximum boundary kMaxSimulationRupiah executes cleanly without overflow',
      () {
        const boundaryScenario = ScenarioDefinition(
          id: 'BOUNDARY',
          title: 'Boundary',
          shortSummary: 'Boundary',
          contextNote: 'Boundary',
          durationDays: 7,
          initialFunds: kMaxSimulationRupiah,
          categories: <ScenarioCategory>[
            ScenarioCategory(
              id: 'a',
              label: 'Pos A',
              role: ScenarioCategoryRole.essential,
              helperHint: '',
            ),
          ],
          mandatoryEvent: ScenarioMandatoryEvent(
            title: 'E',
            description: 'E',
            amount: kMaxSimulationRupiah,
          ),
          neutralExampleAllocations: <String, int>{'a': 0},
          reflectionPrompts: <String>['Prompt'],
        );

        final out = ScenarioLabEngine.evaluate(
          definition: boundaryScenario,
          initialAllocations: const <String, int>{'a': kMaxSimulationRupiah},
          finalAllocations: const <String, int>{'a': 0},
        );

        expect(out.isValid, isTrue);
        _expectConservation(out.result!);
        expect(out.result!.finalUnallocated, 0);
        expect(out.result!.shortfall, 0);
      },
    );
  });
}
