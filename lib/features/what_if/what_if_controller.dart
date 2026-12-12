import 'package:flutter/foundation.dart';

import '../../core/format/rupiah_formatter.dart';
import '../../core/network/api_error.dart';
import '../financial/data/sakuva_financial_api.dart';
import '../financial/models/financial_models.dart';
import 'what_if_simulation_engine.dart';

/// Plain ChangeNotifier managing What If? read-only actual snapshot hydration,
/// user-provided assumptions, and live deterministic simulation results.
///
/// Strictly read-only: never invokes write endpoints or modifies actual data.
class WhatIfController extends ChangeNotifier {
  WhatIfController({required this._api, this.initialPeriodId}) {
    _recompute();
  }

  final SakuvaFinancialApi _api;
  final String? initialPeriodId;

  bool _hasInitialized = false;
  bool _disposed = false;
  bool _isLoadingActual = false;
  int _loadId = 0;
  String? _loadErrorMessage;
  List<FinancialPeriod> _periods = const <FinancialPeriod>[];
  String? _selectedPeriodId;

  ActualFinancialSnapshot _actual =
      const ActualFinancialSnapshot.noActivePeriod();

  WhatIfMode _mode = WhatIfMode.purchase;
  WhatIfPeriodUnit _periodUnit = WhatIfPeriodUnit.monthly;
  bool _useActualBalanceAsStarting = false;
  bool _allocateReductionToSavings = false;

  final Map<String, String> _rawFields = <String, String>{
    'manualStartingBalance': '800000',
    'periodicIncome': '0',
    'recurringExpense': '300000',
    'expenseReduction': '75000',
    'plannedPurchase': '250000',
    'unexpectedExpense': '0',
    'currentSavings': '300000',
    'savingsTarget': '1200000',
    'baseSavingsContribution': '150000',
  };
  final Map<String, String> _rawCategoryReductions = <String, String>{};

  Map<String, String> _fieldErrors = const <String, String>{};
  late WhatIfSimulationOutput _output;

  bool get hasInitialized => _hasInitialized;
  bool get isLoadingActual => _isLoadingActual;
  String? get loadErrorMessage => _loadErrorMessage;
  List<FinancialPeriod> get periods => _periods;
  String? get selectedPeriodId => _selectedPeriodId;
  ActualFinancialSnapshot get actual => _actual;
  WhatIfMode get mode => _mode;
  WhatIfPeriodUnit get periodUnit => _periodUnit;

  /// Enforces E-01: actual balance toggle is usable only when API succeeded
  /// AND tracking status permits reliable actual-balance usage.
  bool get canUseActualStartingBalance => _actual.canUseActualStartingBalance;
  bool get useActualBalanceAsStarting =>
      _useActualBalanceAsStarting && canUseActualStartingBalance;
  bool get allocateReductionToSavings => _allocateReductionToSavings;

  String rawField(String key) => _rawFields[key] ?? '';
  String rawCategoryReduction(String categoryId) =>
      _rawCategoryReductions[categoryId] ?? '0';
  String? errorForField(String key) => _fieldErrors[key];
  Map<String, String> get fieldErrors => _fieldErrors;
  WhatIfSimulationOutput get output => _output;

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

  Future<void> loadInitial() async {
    _hasInitialized = true;
    await refreshActualSnapshot();
  }

  /// Fetches read-only active/selected period, dashboard summary, and
  /// category breakdown (fail-soft). Never fabricates Rp0 actual data (E-01 / C-04).
  Future<void> refreshActualSnapshot({String? periodId}) async {
    final requestId = ++_loadId;
    _isLoadingActual = true;
    _loadErrorMessage = null;
    _safeNotify();

    try {
      final periods = await _api.listPeriods(page: 1, pageSize: 100);
      if (_disposed || requestId != _loadId) {
        return;
      }

      _periods = List<FinancialPeriod>.unmodifiable(periods);
      if (periods.isEmpty) {
        _selectedPeriodId = null;
        _actual = const ActualFinancialSnapshot.noActivePeriod();
        _useActualBalanceAsStarting = false;
        _rawCategoryReductions.clear();
        _isLoadingActual = false;
        _recompute();
        _safeNotify();
        return;
      }

      final String? requestedId =
          periodId ?? _selectedPeriodId ?? initialPeriodId;
      FinancialPeriod selected = periods.first;
      bool matchedExplicit = false;
      if (requestedId != null && requestedId.trim().isNotEmpty) {
        for (final p in periods) {
          if (p.id == requestedId.trim()) {
            selected = p;
            matchedExplicit = true;
            break;
          }
        }
      }
      if (!matchedExplicit) {
        for (final p in periods) {
          if (p.status.toUpperCase() == 'ACTIVE') {
            selected = p;
            break;
          }
        }
      }
      _selectedPeriodId = selected.id;

      final summary = await _api.getDashboardSummary(periodId: selected.id);
      if (_disposed || requestId != _loadId) {
        return;
      }

      List<WhatIfCategoryBaseline> categories =
          const <WhatIfCategoryBaseline>[];
      try {
        final rawCategories = await _api.listDashboardCategories(
          periodId: selected.id,
          page: 1,
          pageSize: 100,
        );
        if (_disposed || requestId != _loadId) {
          return;
        }
        final int totalCatAmount = rawCategories.fold<int>(
          0,
          (sum, item) => sum + item.totalAmount,
        );
        categories = rawCategories
            .map(
              (c) => WhatIfCategoryBaseline(
                categoryId: c.categoryId,
                categoryName: c.categoryName,
                actualAmount: c.totalAmount,
                sharePercentage: totalCatAmount > 0
                    ? (((c.totalAmount * 100) + (totalCatAmount ~/ 2)) ~/
                              totalCatAmount)
                          .toDouble()
                    : 0.0,
              ),
            )
            .toList(growable: false);
      } catch (_) {
        // Fail-soft: category breakdown stays empty if unavailable.
      }

      _actual = ActualFinancialSnapshot(
        availability: ActualDataAvailability.loaded,
        periodId: summary.periodId ?? selected.id,
        periodName: selected.name,
        availableBalance: summary.availableBalance,
        totalIncome: summary.totalIncome,
        totalExpense: summary.totalExpense,
        trackingStatus: summary.trackingStatus,
        categories: List<WhatIfCategoryBaseline>.unmodifiable(categories),
      );
      _rawCategoryReductions.removeWhere(
        (key, _) => !categories.any((c) => c.categoryId == key),
      );

      // E-01: Automatically enable actual balance ONLY if tracking is reliable.
      _useActualBalanceAsStarting = _actual.canUseActualStartingBalance;
      _isLoadingActual = false;
      _recompute();
      _safeNotify();
    } on SakuvaApiException catch (e) {
      if (_disposed || requestId != _loadId) {
        return;
      }
      _actual = const ActualFinancialSnapshot.apiUnavailable();
      _useActualBalanceAsStarting = false;
      _loadErrorMessage = e.message;
      _isLoadingActual = false;
      _recompute();
      _safeNotify();
    } catch (_) {
      if (_disposed || requestId != _loadId) {
        return;
      }
      _actual = const ActualFinancialSnapshot.apiUnavailable();
      _useActualBalanceAsStarting = false;
      _loadErrorMessage = 'Data aktual belum dapat dimuat. Kamu tetap bisa menjalankan simulasi dengan Asumsi Pengguna.';
      _isLoadingActual = false;
      _recompute();
      _safeNotify();
    }
  }

  Future<void> selectPeriod(String periodId) async {
    if (periodId == _selectedPeriodId) {
      return;
    }
    _selectedPeriodId = periodId;
    _rawCategoryReductions.clear();
    await refreshActualSnapshot(periodId: periodId);
  }

  void setMode(WhatIfMode next) {
    if (_mode == next) {
      return;
    }
    _mode = next;
    _recompute();
    _safeNotify();
  }

  void setPeriodUnit(WhatIfPeriodUnit next) {
    if (_periodUnit == next) {
      return;
    }
    _periodUnit = next;
    _recompute();
    _safeNotify();
  }

  void setUseActualBalance(bool value) {
    if (!canUseActualStartingBalance) {
      _useActualBalanceAsStarting = false;
    } else {
      _useActualBalanceAsStarting = value;
    }
    _recompute();
    _safeNotify();
  }

  void setAllocateReductionToSavings(bool value) {
    if (_allocateReductionToSavings == value) {
      return;
    }
    _allocateReductionToSavings = value;
    _recompute();
    _safeNotify();
  }

  void updateField(String key, String rawValue) {
    _rawFields[key] = rawValue;
    _recompute();
    _safeNotify();
  }

  void applyQuickAmount(String key, int amount) {
    _rawFields[key] = amount.toString();
    _recompute();
    _safeNotify();
  }

  void updateCategoryReduction(String categoryId, String rawValue) {
    _rawCategoryReductions[categoryId] = rawValue;
    _recompute();
    _safeNotify();
  }

  void applyCategoryTotalToReduction() {
    final res = _output.result;
    if (res == null) {
      return;
    }
    if (_mode != WhatIfMode.combined) {
      _mode = WhatIfMode.reduction;
    }
    _rawFields['recurringExpense'] = res.categoryBreakdown.totalActualExpense
        .toString();
    _rawFields['expenseReduction'] = res
        .categoryBreakdown
        .totalCategoryReduction
        .toString();
    _recompute();
    _safeNotify();
  }

  void resetAssumptions() {
    _rawFields
      ..['manualStartingBalance'] = '800000'
      ..['periodicIncome'] = '0'
      ..['recurringExpense'] = '300000'
      ..['expenseReduction'] = '75000'
      ..['plannedPurchase'] = '250000'
      ..['unexpectedExpense'] = '0'
      ..['currentSavings'] = '300000'
      ..['savingsTarget'] = '1200000'
      ..['baseSavingsContribution'] = '150000';
    _rawCategoryReductions.clear();
    _periodUnit = WhatIfPeriodUnit.monthly;
    _allocateReductionToSavings = false;
    _useActualBalanceAsStarting = canUseActualStartingBalance;
    _recompute();
    _safeNotify();
  }

  int _parseOrError(
    String key,
    String label,
    Map<String, String> parseErrors, {
    required bool active,
  }) {
    if (!active) {
      return 0;
    }
    final raw = (_rawFields[key] ?? '').trim();
    if (raw.isEmpty) {
      parseErrors[key] = '$label wajib diisi dengan angka bulat (minimal Rp0).';
      return 0;
    }
    final parsed = RupiahFormatter.parse(
      raw,
      allowZero: true,
      allowNegative: false,
    );
    if (parsed == null) {
      parseErrors[key] =
          '$label harus berupa integer Rupiah bulat minimal Rp0 (tanpa desimal).';
      return 0;
    }
    return parsed;
  }

  void _recompute() {
    final parseErrors = <String, String>{};
    final isPurchase = _mode == WhatIfMode.purchase;
    final isTarget = _mode == WhatIfMode.target;
    final isReduction = _mode == WhatIfMode.reduction;
    final isCombined = _mode == WhatIfMode.combined;

    final bool useActual = useActualBalanceAsStarting;
    final int manualStarting = _parseOrError(
      'manualStartingBalance',
      'Saldo simulasi awal',
      parseErrors,
      active: !useActual && (isPurchase || isReduction || isCombined),
    );
    final int periodicIncome = _parseOrError(
      'periodicIncome',
      'Pemasukan per periode',
      parseErrors,
      active: isCombined,
    );
    final int recurringExpense = _parseOrError(
      'recurringExpense',
      'Pengeluaran rutin',
      parseErrors,
      active: isReduction || isCombined,
    );
    final int expenseReduction = _parseOrError(
      'expenseReduction',
      'Pengurangan pengeluaran',
      parseErrors,
      active: isReduction || isCombined,
    );
    final int plannedPurchase = _parseOrError(
      'plannedPurchase',
      'Nominal pembelian terencana',
      parseErrors,
      active: isPurchase || isCombined,
    );
    final int unexpectedExpense = _parseOrError(
      'unexpectedExpense',
      'Pengeluaran tak terduga',
      parseErrors,
      active: isCombined,
    );
    final int currentSavings = _parseOrError(
      'currentSavings',
      'Tabungan saat ini',
      parseErrors,
      active: isTarget || isReduction || isCombined,
    );
    final int savingsTarget = _parseOrError(
      'savingsTarget',
      'Target tabungan',
      parseErrors,
      active: isTarget || isReduction || isCombined,
    );
    final int baseContribution = _parseOrError(
      'baseSavingsContribution',
      'Kontribusi tabungan rutin',
      parseErrors,
      active: isTarget || isReduction || isCombined,
    );

    final parsedCategoryReductions = <String, int>{};
    for (final cat in _actual.categories) {
      final rawCut = (_rawCategoryReductions[cat.categoryId] ?? '0').trim();
      final fieldKey = 'categoryReduction:${cat.categoryId}';
      if (rawCut.isEmpty) {
        parsedCategoryReductions[cat.categoryId] = 0;
        continue;
      }
      final parsedCut = RupiahFormatter.parse(
        rawCut,
        allowZero: true,
        allowNegative: false,
      );
      if (parsedCut == null) {
        parseErrors[fieldKey] =
            'Pengurangan ${cat.categoryName} harus berupa integer Rupiah bulat minimal Rp0.';
        parsedCategoryReductions[cat.categoryId] = 0;
      } else {
        parsedCategoryReductions[cat.categoryId] = parsedCut;
      }
    }

    final assumptions = WhatIfUserAssumptions(
      periodUnit: _periodUnit,
      useActualBalanceAsStarting: useActual,
      manualStartingBalance: manualStarting,
      periodicIncome: periodicIncome,
      recurringExpense: recurringExpense,
      expenseReduction: expenseReduction,
      plannedPurchase: plannedPurchase,
      unexpectedExpense: unexpectedExpense,
      currentSavings: currentSavings,
      savingsTarget: savingsTarget,
      baseSavingsContribution: baseContribution,
      allocateReductionToSavings:
          (isReduction || isCombined) && _allocateReductionToSavings,
      categoryReductions: parsedCategoryReductions,
    );

    final engineOut = WhatIfSimulationEngine.run(
      actual: _actual,
      assumptions: assumptions,
    );

    final combinedErrors = <String, String>{
      ...engineOut.errors,
      ...parseErrors,
    };
    _fieldErrors = Map<String, String>.unmodifiable(combinedErrors);

    if (parseErrors.isNotEmpty) {
      _output = WhatIfSimulationOutput(
        isValid: false,
        errors: _fieldErrors,
        notices: engineOut.notices,
        actual: engineOut.actual,
        assumptions: engineOut.assumptions,
        provenance: engineOut.provenance,
        result: null,
      );
    } else {
      _output = engineOut;
    }
  }
}
