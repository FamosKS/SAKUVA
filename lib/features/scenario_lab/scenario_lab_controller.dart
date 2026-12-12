import 'package:flutter/foundation.dart';

import '../../core/format/rupiah_formatter.dart';
import '../what_if/what_if_simulation_engine.dart' show kMaxSimulationRupiah;
import 'scenario_lab_catalog.dart';
import 'scenario_lab_engine.dart';
import 'scenario_lab_models.dart';

/// Plain Flutter ChangeNotifier managing temporary in-memory Scenario Lab state.
///
/// Stateless with respect to persistence and backend: executes locally with
/// predefined parameters, zero API writes, zero database mutations, and zero
/// persisted reflection data.
class ScenarioLabController extends ChangeNotifier {
  ScenarioLabController({ScenarioDefinition? initialScenario})
    : _scenario = initialScenario ?? ScenarioLabCatalog.sl01 {
    _initFieldsForCurrentScenario();
    _recompute();
  }

  static const int quickStepRupiah = 25000;
  static const int maxSavedSnapshots = 4;

  ScenarioDefinition _scenario;
  ScenarioLabStep _step = ScenarioLabStep.intro;
  bool _acceptOptionalDecision = false;
  bool _disposed = false;
  int _snapshotCounter = 0;

  final Map<String, String> _initialRaw = <String, String>{};
  final Map<String, String> _finalRaw = <String, String>{};
  final List<ScenarioComparisonSnapshot> _savedSnapshots =
      <ScenarioComparisonSnapshot>[];

  Map<String, String> _initialFieldErrors = const <String, String>{};
  Map<String, String> _finalFieldErrors = const <String, String>{};
  Map<String, String> _customScenarioErrors = const <String, String>{};
  late ScenarioLabOutput _output;

  ScenarioDefinition get scenario => _scenario;
  ScenarioLabStep get step => _step;
  bool get acceptOptionalDecision => _acceptOptionalDecision;
  ScenarioLabOutput get output => _output;
  List<ScenarioComparisonSnapshot> get savedSnapshots =>
      List<ScenarioComparisonSnapshot>.unmodifiable(_savedSnapshots);
  Map<String, String> get customScenarioErrors => _customScenarioErrors;

  String initialRaw(String categoryId) => _initialRaw[categoryId] ?? '0';
  String finalRaw(String categoryId) => _finalRaw[categoryId] ?? '0';

  String? initialErrorFor(String key) => _initialFieldErrors[key];
  String? finalErrorFor(String key) => _finalFieldErrors[key];
  Map<String, String> get initialFieldErrors => _initialFieldErrors;
  Map<String, String> get finalFieldErrors => _finalFieldErrors;

  bool get canProceedFromAllocation => _output.initialValid;
  bool get canProceedFromAdjustment => _output.isValid;

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Q1 / F-SL-M02: Always initializes every category to Rp0 (U = M).
  void _initFieldsForCurrentScenario() {
    _initialRaw.clear();
    _finalRaw.clear();
    for (final cat in _scenario.categories) {
      _initialRaw[cat.id] = '0';
      _finalRaw[cat.id] = '0';
    }
    _acceptOptionalDecision = false;
  }

  void selectScenario(ScenarioDefinition next) {
    _scenario = next;
    _step = ScenarioLabStep.intro;
    _customScenarioErrors = const <String, String>{};
    _initFieldsForCurrentScenario();
    _recompute();
    _safeNotify();
  }

  /// Creates and activates a validated custom hypothetical scenario (in-memory only).
  bool applyCustomScenario(CustomScenarioDraft draft) {
    final outcome = ScenarioLabEngine.buildCustomScenario(draft);
    if (!outcome.isValid || outcome.definition == null) {
      _customScenarioErrors = outcome.errors;
      _safeNotify();
      return false;
    }
    _customScenarioErrors = const <String, String>{};
    selectScenario(outcome.definition!);
    return true;
  }

  /// Pins the current valid simulation result into temporary in-memory comparison.
  bool saveCurrentToComparison() {
    final res = _output.result;
    if (!_output.isValid || res == null) {
      return false;
    }
    _snapshotCounter += 1;
    final optionTag = _scenario.optionalDecision != null
        ? (res.optionalDecisionAccepted
              ? ' · Ikut Opsional'
              : ' · Tunda Opsional')
        : '';
    final snap = ScenarioComparisonSnapshot(
      snapshotId: '${_scenario.id}-$_snapshotCounter',
      label: '${_scenario.id} · Variasi #$_snapshotCounter$optionTag',
      scenarioId: _scenario.id,
      scenarioTitle: _scenario.title,
      durationDays: _scenario.durationDays,
      result: res,
    );
    if (_savedSnapshots.length >= maxSavedSnapshots) {
      _savedSnapshots.removeAt(0);
    }
    _savedSnapshots.add(snap);
    _safeNotify();
    return true;
  }

  void removeComparisonSnapshot(String snapshotId) {
    _savedSnapshots.removeWhere((item) => item.snapshotId == snapshotId);
    _safeNotify();
  }

  void clearComparisonSnapshots() {
    _savedSnapshots.clear();
    _safeNotify();
  }

  void startAllocation() {
    _step = ScenarioLabStep.allocation;
    _recompute();
    _safeNotify();
  }

  void goToStep(ScenarioLabStep next) {
    if (next == ScenarioLabStep.event ||
        next == ScenarioLabStep.adjustment ||
        next == ScenarioLabStep.comparison ||
        next == ScenarioLabStep.reflection) {
      if (!_output.initialValid) {
        return;
      }
    }
    if ((next == ScenarioLabStep.comparison ||
            next == ScenarioLabStep.reflection) &&
        !_output.isValid) {
      return;
    }
    _step = next;
    _safeNotify();
  }

  void proceedFromAllocation() {
    if (!_output.initialValid) {
      return;
    }
    // Carry Step 2 planned allocations into Step 4 for in-place adjustment.
    for (final cat in _scenario.categories) {
      _finalRaw[cat.id] = _initialRaw[cat.id] ?? '0';
    }
    _acceptOptionalDecision = false;
    _step = ScenarioLabStep.event;
    _recompute();
    _safeNotify();
  }

  void proceedToAdjustment() {
    if (!_output.initialValid) {
      return;
    }
    _step = ScenarioLabStep.adjustment;
    _safeNotify();
  }

  void proceedToComparison() {
    if (!_output.isValid) {
      return;
    }
    _step = ScenarioLabStep.comparison;
    _safeNotify();
  }

  void proceedToReflection() {
    if (!_output.isValid) {
      return;
    }
    _step = ScenarioLabStep.reflection;
    _safeNotify();
  }

  /// Q1 / F-SL-M02: Explicit opt-in helper ("Isi Contoh Netral — Bukan Patokan").
  void applyNeutralExample() {
    for (final cat in _scenario.categories) {
      final int exampleVal = _scenario.neutralExampleAllocations[cat.id] ?? 0;
      _initialRaw[cat.id] = exampleVal.toString();
      if (_step == ScenarioLabStep.intro ||
          _step == ScenarioLabStep.allocation) {
        _finalRaw[cat.id] = exampleVal.toString();
      }
    }
    _recompute();
    _safeNotify();
  }

  void updateInitialField(String categoryId, String rawValue) {
    _initialRaw[categoryId] = rawValue;
    if (_step == ScenarioLabStep.intro || _step == ScenarioLabStep.allocation) {
      _finalRaw[categoryId] = rawValue;
    }
    _recompute();
    _safeNotify();
  }

  void updateFinalField(String categoryId, String rawValue) {
    _finalRaw[categoryId] = rawValue;
    _recompute();
    _safeNotify();
  }

  /// Bounded quick-step helper (+Rp25.000 / -Rp25.000) for Step 2 (F-SL-M02).
  void stepInitialAllocation(String categoryId, int delta) {
    final int current =
        RupiahFormatter.parse(
          _initialRaw[categoryId] ?? '0',
          allowZero: true,
          allowNegative: false,
        ) ??
        0;
    int next = current + delta;
    if (next < 0) {
      next = 0;
    }
    if (delta > 0) {
      int otherValidSum = 0;
      for (final cat in _scenario.categories) {
        if (cat.id == categoryId) {
          continue;
        }
        final int? parsed = RupiahFormatter.parse(
          _initialRaw[cat.id] ?? '0',
          allowZero: true,
          allowNegative: false,
        );
        if (parsed != null) {
          otherValidSum += parsed;
        }
      }
      final int maxAllowed = _scenario.initialFunds > otherValidSum
          ? _scenario.initialFunds - otherValidSum
          : 0;
      if (next > maxAllowed) {
        next = maxAllowed;
      }
    }
    if (next > kMaxSimulationRupiah) {
      next = kMaxSimulationRupiah;
    }
    updateInitialField(categoryId, next.toString());
  }

  /// Bounded quick-step helper (+Rp25.000 / -Rp25.000) for Step 4 (F-SL-M02).
  void stepFinalAllocation(String categoryId, int delta) {
    final int current =
        RupiahFormatter.parse(
          _finalRaw[categoryId] ?? '0',
          allowZero: true,
          allowNegative: false,
        ) ??
        0;
    int next = current + delta;
    if (next < 0) {
      next = 0;
    }
    if (next > _scenario.initialFunds) {
      next = _scenario.initialFunds;
    }
    if (next > kMaxSimulationRupiah) {
      next = kMaxSimulationRupiah;
    }
    updateFinalField(categoryId, next.toString());
  }

  /// Q2: Strictly binary optional decision toggle for SL-02.
  void setAcceptOptionalDecision(bool accepted) {
    if (_scenario.optionalDecision == null) {
      _acceptOptionalDecision = false;
      return;
    }
    if (_acceptOptionalDecision == accepted) {
      return;
    }
    _acceptOptionalDecision = accepted;
    _recompute();
    _safeNotify();
  }

  void resetAdjustmentsToInitial() {
    for (final cat in _scenario.categories) {
      _finalRaw[cat.id] = _initialRaw[cat.id] ?? '0';
    }
    _acceptOptionalDecision = false;
    _recompute();
    _safeNotify();
  }

  void tryAnotherVariation() {
    _step = ScenarioLabStep.adjustment;
    _safeNotify();
  }

  void resetScenario() {
    _step = ScenarioLabStep.intro;
    _initFieldsForCurrentScenario();
    _recompute();
    _safeNotify();
  }

  int _parseField(
    String raw,
    String key,
    String label,
    Map<String, String> targetErrors,
  ) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      targetErrors[key] = '$label wajib diisi dengan angka bulat minimal Rp0.';
      return 0;
    }
    final parsed = RupiahFormatter.parse(
      trimmed,
      allowZero: true,
      allowNegative: false,
    );
    if (parsed == null) {
      targetErrors[key] =
          '$label harus berupa integer Rupiah bulat minimal Rp0 (tanpa desimal).';
      return 0;
    }
    return parsed;
  }

  void _recompute() {
    final initialParseErrors = <String, String>{};
    final finalParseErrors = <String, String>{};
    final parsedInitial = <String, int>{};
    final parsedFinal = <String, int>{};

    for (final cat in _scenario.categories) {
      parsedInitial[cat.id] = _parseField(
        _initialRaw[cat.id] ?? '',
        cat.id,
        cat.label,
        initialParseErrors,
      );
      parsedFinal[cat.id] = _parseField(
        _finalRaw[cat.id] ?? '',
        cat.id,
        cat.label,
        finalParseErrors,
      );
    }

    final engineOut = ScenarioLabEngine.evaluate(
      definition: _scenario,
      initialAllocations: parsedInitial,
      finalAllocations: parsedFinal,
      acceptOptionalDecision: _acceptOptionalDecision,
    );

    final mergedInitialErrors = <String, String>{
      ...engineOut.initialErrors,
      ...initialParseErrors,
    };
    final mergedFinalErrors = <String, String>{
      ...engineOut.finalErrors,
      ...finalParseErrors,
    };

    _initialFieldErrors = Map<String, String>.unmodifiable(mergedInitialErrors);
    _finalFieldErrors = Map<String, String>.unmodifiable(mergedFinalErrors);

    if (initialParseErrors.isNotEmpty || finalParseErrors.isNotEmpty) {
      _output = ScenarioLabOutput(
        isValid: false,
        initialValid: _initialFieldErrors.isEmpty,
        finalValid: _finalFieldErrors.isEmpty,
        initialErrors: _initialFieldErrors,
        finalErrors: _finalFieldErrors,
        provenance: engineOut.provenance,
        result: null,
      );
    } else {
      _output = engineOut;
    }
  }
}
