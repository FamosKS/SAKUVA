import '../../core/format/rupiah_formatter.dart';
import '../what_if/what_if_simulation_engine.dart' show kMaxSimulationRupiah;
import 'scenario_lab_catalog.dart';
import 'scenario_lab_models.dart';

class CustomScenarioBuildOutcome {
  const CustomScenarioBuildOutcome({
    required this.isValid,
    required this.errors,
    required this.definition,
  });

  final bool isValid;
  final Map<String, String> errors;
  final ScenarioDefinition? definition;
}

/// Pure, stateless, deterministic integer-Rupiah engine for Scenario Lab MVP.
///
/// Enforces exact conservation invariants:
/// - Initial allocation: M = sum(A_i) + U  (with sum(A_i) <= M, U >= 0)
/// - Post-event & adjustment: M + D = sum(F_i) + E + O + U'
///   where U' >= 0, D >= 0, and U' * D == 0.
///
/// Always computes from full state snapshots (M, A_i, F_i, E, O) so repeated
/// adjustments never double-count or accumulate drift.
abstract final class ScenarioLabEngine {
  static const int maxCustomScenarioDays = 365;

  static CustomScenarioBuildOutcome buildCustomScenario(
    CustomScenarioDraft draft,
  ) {
    final errors = <String, String>{};
    final title = draft.title.trim().isEmpty
        ? 'Skenario Kustom'
        : draft.title.trim();
    final eventTitle = draft.mandatoryEventTitle.trim().isEmpty
        ? 'Biaya Tak Terduga'
        : draft.mandatoryEventTitle.trim();
    final optionalTitle = draft.optionalDecisionTitle.trim().isEmpty
        ? 'Pilihan Tambahan Opsional'
        : draft.optionalDecisionTitle.trim();

    if (draft.durationDays < 1 || draft.durationDays > maxCustomScenarioDays) {
      errors['durationDays'] =
          'Durasi skenario harus antara 1 hingga $maxCustomScenarioDays hari.';
    }
    if (draft.initialFunds < 1 || draft.initialFunds > kMaxSimulationRupiah) {
      errors['initialFunds'] = 'Modal skenario kustom harus minimal Rp1 dan dalam batas simulasi aman.';
    }
    if (draft.mandatoryEventAmount < 0 ||
        draft.mandatoryEventAmount > kMaxSimulationRupiah) {
      errors['mandatoryEventAmount'] =
          'Biaya tak terduga harus berupa integer Rupiah bulat minimal Rp0.';
    }
    if (draft.includeOptionalDecision &&
        (draft.optionalDecisionAmount < 0 ||
            draft.optionalDecisionAmount > kMaxSimulationRupiah)) {
      errors['optionalDecisionAmount'] =
          'Pilihan opsional harus berupa integer Rupiah bulat minimal Rp0.';
    }
    if (draft.savingsGoalTarget != null &&
        (draft.savingsGoalTarget! < 0 ||
            draft.savingsGoalTarget! > kMaxSimulationRupiah)) {
      errors['savingsGoalTarget'] =
          'Niat tabungan harus berupa integer Rupiah bulat minimal Rp0.';
    }

    if (errors.isNotEmpty) {
      return CustomScenarioBuildOutcome(
        isValid: false,
        errors: Map<String, String>.unmodifiable(errors),
        definition: null,
      );
    }

    final int m = draft.initialFunds;
    final int e = draft.mandatoryEventAmount;
    final int o = draft.includeOptionalDecision
        ? draft.optionalDecisionAmount
        : 0;
    final int? target =
        draft.savingsGoalTarget != null && draft.savingsGoalTarget! > 0
        ? draft.savingsGoalTarget
        : null;

    return CustomScenarioBuildOutcome(
      isValid: true,
      errors: const <String, String>{},
      definition: ScenarioDefinition(
        id: 'SL-CUSTOM',
        title: title,
        shortSummary:
            'Simulasi kustom ${RupiahFormatter.format(m)} untuk ${draft.durationDays} hari dengan biaya tak terduga ${RupiahFormatter.format(e)}.',
        contextNote:
            'Kamu mengatur sendiri parameter skenario hipotetis dengan modal ${RupiahFormatter.format(m)} untuk ${draft.durationDays} hari.',
        durationDays: draft.durationDays,
        initialFunds: m,
        categories: ScenarioLabCatalog.sl01.categories,
        mandatoryEvent: ScenarioMandatoryEvent(
          title: eventTitle,
          description:
              'Biaya tak terduga simulasi sebesar ${RupiahFormatter.format(e)} dalam periode ${draft.durationDays} hari.',
          amount: e,
        ),
        optionalDecision: draft.includeOptionalDecision
            ? ScenarioOptionalDecision(
                title: optionalTitle,
                description:
                    'Pilihan pengeluaran opsional sebesar ${RupiahFormatter.format(o)} yang bisa kamu pilih atau tunda.',
                amount: o,
                acceptLabel: 'Ikut / Beli (${RupiahFormatter.format(o)})',
                declineLabel: 'Tunda / Lewati (Rp0)',
              )
            : null,
        savingsGoalTarget: target,
        neutralExampleAllocations: <String, int>{
          'makan': (m * 35) ~/ 100,
          'transportasi': (m * 15) ~/ 100,
          'kebutuhan_belajar': (m * 15) ~/ 100,
          'hiburan_jajan': (m * 15) ~/ 100,
          'tabungan_cadangan': (m * 15) ~/ 100,
        },
        reflectionPrompts: const <String>[
          'Pos mana yang paling realistis kamu sesuaikan dalam skenario kustom yang kamu buat sendiri ini?',
          'Apakah sisa dana bebas atau pos tabungan pada skenario ini terasa cukup nyaman untuk menghadapi biaya mendadak?',
          'Apa pelajaran utama dari membandingkan rencana awal dengan hasil penyesuaian keputusanmu?',
        ],
        isCustom: true,
      ),
    );
  }

  static ScenarioLabOutput evaluate({
    required ScenarioDefinition definition,
    required Map<String, int> initialAllocations,
    required Map<String, int> finalAllocations,
    bool acceptOptionalDecision = false,
  }) {
    final initialErrors = <String, String>{};
    final finalErrors = <String, String>{};

    final provenance = ScenarioLabProvenance(
      scenarioId: definition.id,
      usesPredefinedParametersOnly: !definition.isCustom,
    );

    final int m = definition.initialFunds;
    final int e = definition.mandatoryEvent.amount;
    final int o = acceptOptionalDecision && definition.optionalDecision != null
        ? definition.optionalDecision!.amount
        : 0;

    if (m < 0 || m > kMaxSimulationRupiah) {
      initialErrors['initialFunds'] =
          'Modal skenario berada di luar batas simulasi aman.';
    }
    if (e < 0 || e > kMaxSimulationRupiah) {
      finalErrors['mandatoryEvent'] =
          'Biaya tak terduga berada di luar batas simulasi aman.';
    }
    if (o < 0 || o > kMaxSimulationRupiah) {
      finalErrors['optionalDecision'] =
          'Nominal pilihan tambahan berada di luar batas simulasi aman.';
    }

    int initialAllocatedTotal = 0;
    int finalAllocatedTotal = 0;

    int initEssential = 0;
    int initFlexible = 0;
    int initSavings = 0;

    int finalEssential = 0;
    int finalFlexible = 0;
    int finalSavings = 0;

    final comparisons = <ScenarioCategoryComparison>[];

    for (final cat in definition.categories) {
      final int initVal = initialAllocations[cat.id] ?? 0;
      final int finalVal = finalAllocations[cat.id] ?? 0;

      if (initVal < 0) {
        initialErrors[cat.id] = '${cat.label} tidak boleh bernilai negatif.';
      } else if (initVal > kMaxSimulationRupiah) {
        initialErrors[cat.id] =
            '${cat.label} melebihi batas simulasi maksimum.';
      } else {
        initialAllocatedTotal += initVal;
      }

      if (finalVal < 0) {
        finalErrors[cat.id] = '${cat.label} tidak boleh bernilai negatif.';
      } else if (finalVal > kMaxSimulationRupiah) {
        finalErrors[cat.id] = '${cat.label} melebihi batas simulasi maksimum.';
      } else {
        finalAllocatedTotal += finalVal;
      }

      switch (cat.role) {
        case ScenarioCategoryRole.essential:
          initEssential += initVal;
          finalEssential += finalVal;
        case ScenarioCategoryRole.flexible:
          initFlexible += initVal;
          finalFlexible += finalVal;
        case ScenarioCategoryRole.savings:
          initSavings += initVal;
          finalSavings += finalVal;
      }

      comparisons.add(
        ScenarioCategoryComparison(
          category: cat,
          initialAmount: initVal,
          finalAmount: finalVal,
        ),
      );
    }

    if (initialErrors.isEmpty && initialAllocatedTotal > m) {
      initialErrors['_total'] = 'Total alokasi awal melebihi dana skenario. Kurangi sebagian pos agar sisa bebas minimal Rp0.';
    }

    final bool initialValid = initialErrors.isEmpty;
    final bool finalValid = finalErrors.isEmpty;
    final bool isValid = initialValid && finalValid;

    if (!isValid) {
      return ScenarioLabOutput(
        isValid: false,
        initialValid: initialValid,
        finalValid: finalValid,
        initialErrors: Map<String, String>.unmodifiable(initialErrors),
        finalErrors: Map<String, String>.unmodifiable(finalErrors),
        provenance: provenance,
        result: null,
      );
    }

    // Initial conservation: M = sum(A_i) + U  (U >= 0 guaranteed by check above)
    final int initialUnallocated = m - initialAllocatedTotal;
    final int rawAdjustmentNeeded = e > initialUnallocated
        ? e - initialUnallocated
        : 0;
    final bool unallocatedCoversMandatory = initialUnallocated >= e;

    // Post-event & adjustment conservation:
    // M + D = sum(F_i) + E + O + U'  with U' >= 0, D >= 0, U' * D == 0
    final int totalCommittedOutflows = e + o;
    final int netBalance = m - finalAllocatedTotal - totalCommittedOutflows;
    final int finalUnallocated = netBalance > 0 ? netBalance : 0;
    final int shortfall = netBalance < 0 ? -netBalance : 0;

    final int? target = definition.savingsGoalTarget;
    final int? savingsGoalDelta = target != null ? finalSavings - target : null;

    return ScenarioLabOutput(
      isValid: true,
      initialValid: true,
      finalValid: true,
      initialErrors: const <String, String>{},
      finalErrors: const <String, String>{},
      provenance: provenance,
      result: ScenarioLabResult(
        initialFunds: m,
        initialAllocatedTotal: initialAllocatedTotal,
        initialUnallocated: initialUnallocated,
        mandatoryEventAmount: e,
        rawAdjustmentNeededBeforeStep4: rawAdjustmentNeeded,
        unallocatedCoversMandatoryEvent: unallocatedCoversMandatory,
        optionalDecisionAccepted:
            acceptOptionalDecision && definition.optionalDecision != null,
        optionalDecisionAmount: o,
        finalAllocatedTotal: finalAllocatedTotal,
        finalUnallocated: finalUnallocated,
        shortfall: shortfall,
        totalCommittedOutflows: totalCommittedOutflows,
        initialRoleTotals: ScenarioRoleTotals(
          essential: initEssential,
          flexible: initFlexible,
          savings: initSavings,
        ),
        finalRoleTotals: ScenarioRoleTotals(
          essential: finalEssential,
          flexible: finalFlexible,
          savings: finalSavings,
        ),
        categoryComparisons: List<ScenarioCategoryComparison>.unmodifiable(
          comparisons,
        ),
        savingsGoalTarget: target,
        initialSavingsTotal: initSavings,
        finalSavingsTotal: finalSavings,
        savingsGoalDelta: savingsGoalDelta,
      ),
    );
  }
}
