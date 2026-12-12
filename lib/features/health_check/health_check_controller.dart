import 'package:flutter/foundation.dart';

import '../../core/network/api_error.dart';
import '../financial/data/sakuva_financial_api.dart';
import '../financial/models/financial_models.dart';
import 'health_check_models.dart';

/// Stateless, read-only `ChangeNotifier` orchestrating `/app/health-check`.
///
/// Reuses generation guards to discard stale in-flight API responses when the
/// user switches periods or reloads rapidly. Performs zero local score math.
class HealthCheckController extends ChangeNotifier {
  HealthCheckController({required this._api});

  final SakuvaFinancialApi _api;

  bool _disposed = false;
  int _periodsLoadId = 0;
  int _healthLoadId = 0;
  int _periodSelectionGeneration = 0;

  bool _hasInitialized = false;
  bool _isLoadingPeriods = false;
  bool _isLoadingHealthCheck = false;

  List<FinancialPeriod> _periods = const <FinancialPeriod>[];
  String? _selectedPeriodId;
  HealthCheckResult? _result;

  String? _periodsErrorMessage;
  String? _healthErrorMessage;

  bool get hasInitialized => _hasInitialized;
  bool get isLoadingPeriods => _isLoadingPeriods;
  bool get isLoadingHealthCheck => _isLoadingHealthCheck;
  bool get isLoading => _isLoadingPeriods || _isLoadingHealthCheck;

  List<FinancialPeriod> get periods => _periods;
  String? get selectedPeriodId => _selectedPeriodId;
  HealthCheckResult? get result => _result;
  String? get periodsErrorMessage => _periodsErrorMessage;
  String? get healthErrorMessage => _healthErrorMessage;
  String? get errorMessage => _periodsErrorMessage ?? _healthErrorMessage;

  bool get hasNoPeriod =>
      !_isLoadingPeriods && _periodsErrorMessage == null && _periods.isEmpty;

  FinancialPeriod? get selectedPeriod {
    final String? id = _selectedPeriodId;
    if (id == null) {
      return null;
    }
    for (final FinancialPeriod period in _periods) {
      if (period.id == id) {
        return period;
      }
    }
    return null;
  }

  FinancialPeriod _resolveSelectedPeriod(
    List<FinancialPeriod> fetchedPeriods, {
    String? preferredPeriodId,
  }) {
    if (preferredPeriodId != null) {
      for (final FinancialPeriod period in fetchedPeriods) {
        if (period.id == preferredPeriodId) {
          return period;
        }
      }
    }
    for (final FinancialPeriod period in fetchedPeriods) {
      if (period.status.toUpperCase() == 'ACTIVE') {
        return period;
      }
    }
    return fetchedPeriods.first;
  }

  Future<void> loadInitial({String? initialPeriodId}) async {
    if (_disposed) {
      return;
    }
    _hasInitialized = true;
    final int periodsReqId = ++_periodsLoadId;
    _isLoadingPeriods = true;
    _periodsErrorMessage = null;
    _healthErrorMessage = null;
    _safeNotify();

    try {
      final List<FinancialPeriod> fetchedPeriods = await _api.listPeriods(
        page: 1,
        pageSize: 100,
      );
      if (_disposed || periodsReqId != _periodsLoadId) {
        return;
      }

      _periods = List<FinancialPeriod>.unmodifiable(fetchedPeriods);
      _isLoadingPeriods = false;
      _periodsErrorMessage = null;

      final int capturedGen = ++_periodSelectionGeneration;
      if (_periods.isEmpty) {
        _selectedPeriodId = null;
        _result = null;
        _safeNotify();
        await _loadHealthCheck(null, capturedGen);
        return;
      }

      final FinancialPeriod chosen = _resolveSelectedPeriod(
        _periods,
        preferredPeriodId: initialPeriodId ?? _selectedPeriodId,
      );
      _selectedPeriodId = chosen.id;
      _safeNotify();

      await _loadHealthCheck(chosen.id, capturedGen);
    } catch (error) {
      if (_disposed || periodsReqId != _periodsLoadId) {
        return;
      }
      _isLoadingPeriods = false;
      _periodsErrorMessage = formatApiErrorMessage(error);
      _safeNotify();
    }
  }

  Future<void> selectPeriod(String periodId) async {
    if (_disposed || periodId == _selectedPeriodId) {
      return;
    }
    final bool exists = _periods.any((FinancialPeriod p) => p.id == periodId);
    if (!exists) {
      return;
    }
    final int capturedGen = ++_periodSelectionGeneration;
    _selectedPeriodId = periodId;
    _healthErrorMessage = null;
    _safeNotify();
    await _loadHealthCheck(periodId, capturedGen);
  }

  Future<void> refresh() async {
    if (_disposed) {
      return;
    }
    if (_periodsErrorMessage != null || _periods.isEmpty) {
      await loadInitial(initialPeriodId: _selectedPeriodId);
      return;
    }
    final int capturedGen = _periodSelectionGeneration;
    await _loadHealthCheck(_selectedPeriodId, capturedGen);
  }

  Future<void> _loadHealthCheck(String? periodId, int capturedGen) async {
    if (_disposed) {
      return;
    }
    final int loadId = ++_healthLoadId;
    _isLoadingHealthCheck = true;
    _healthErrorMessage = null;
    _safeNotify();

    try {
      final HealthCheckResult fetched = await _api.getHealthCheck(
        periodId: periodId,
      );
      if (_disposed ||
          loadId != _healthLoadId ||
          capturedGen != _periodSelectionGeneration) {
        return;
      }
      _isLoadingHealthCheck = false;
      _result = fetched;
      _healthErrorMessage = null;
      _safeNotify();
    } catch (error) {
      if (_disposed ||
          loadId != _healthLoadId ||
          capturedGen != _periodSelectionGeneration) {
        return;
      }
      _isLoadingHealthCheck = false;
      _healthErrorMessage = formatApiErrorMessage(error);
      _safeNotify();
    }
  }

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
}
