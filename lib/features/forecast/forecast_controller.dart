import 'package:flutter/foundation.dart';

import '../../core/network/api_error.dart';
import '../financial/data/sakuva_financial_api.dart';
import '../financial/models/financial_models.dart';
import 'forecast_presenter.dart';

/// Page size sent to `GET /api/v1/forecast/history`.
const int kForecastHistoryPageSize = 20;

/// Race-safe `ChangeNotifier` managing the Prediksi Saku screen state.
///
/// Uses monotonic load, period-selection, and execution generation tokens
/// modeled on `InsightsController` so switching periods during an in-flight
/// `runForecast` or initial fetch never allows stale responses to overwrite
/// current period state or strand loading spinners.
class ForecastController extends ChangeNotifier {
  ForecastController({required this._api, String Function()? todayIsoProvider})
    : _todayIsoProvider = todayIsoProvider ?? jakartaTodayIso;

  final SakuvaFinancialApi _api;
  final String Function() _todayIsoProvider;

  bool _disposed = false;
  int _periodsLoadId = 0;
  int _forecastLoadId = 0;
  int _periodSelectionGeneration = 0;
  int _runGeneration = 0;
  int? _activeRunToken;

  bool _hasInitialized = false;
  bool _isLoadingPeriods = false;
  bool _isLoadingForecast = false;
  bool _isRunningForecast = false;

  List<FinancialPeriod> _periods = const <FinancialPeriod>[];
  String? _selectedPeriodId;
  String _asOfDate = '';
  ForecastResult? _latestForecast;
  List<ForecastResult> _history = const <ForecastResult>[];

  String? _periodsErrorMessage;
  String? _forecastErrorMessage;
  String? _runErrorMessage;
  String? _feedbackMessage;

  bool get hasInitialized => _hasInitialized;
  bool get isLoadingPeriods => _isLoadingPeriods;
  bool get isLoadingForecast => _isLoadingForecast;
  bool get isRunningForecast => _isRunningForecast;

  List<FinancialPeriod> get periods => _periods;
  String? get selectedPeriodId => _selectedPeriodId;
  String get asOfDate => _asOfDate;
  ForecastResult? get latestForecast => _latestForecast;
  List<ForecastResult> get history => _history;

  String? get periodsErrorMessage => _periodsErrorMessage;
  String? get forecastErrorMessage => _forecastErrorMessage;
  String? get runErrorMessage => _runErrorMessage;
  String? get feedbackMessage => _feedbackMessage;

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

  bool _isStaleLoad(int loadId, int periodGen) =>
      _disposed ||
      loadId != _forecastLoadId ||
      periodGen != _periodSelectionGeneration;

  bool _isStaleRun(int periodGen, int runGen) =>
      _disposed ||
      periodGen != _periodSelectionGeneration ||
      runGen != _runGeneration;

  bool _clearActiveRunToken(int capturedPeriodGen, int capturedRunGen) {
    if (_disposed || capturedPeriodGen != _periodSelectionGeneration) {
      return false;
    }
    if (_activeRunToken != capturedRunGen) {
      return false;
    }
    _activeRunToken = null;
    _isRunningForecast = false;
    return true;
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

      if (_periods.isEmpty) {
        _periodSelectionGeneration += 1;
        _forecastLoadId += 1;
        _runGeneration += 1;
        _activeRunToken = null;
        _isRunningForecast = false;
        _isLoadingForecast = false;
        _selectedPeriodId = null;
        _asOfDate = _todayIsoProvider();
        _latestForecast = null;
        _history = const <ForecastResult>[];
        _forecastErrorMessage = null;
        _runErrorMessage = null;
        _feedbackMessage = null;
        _safeNotify();
        return;
      }

      final FinancialPeriod chosen = _resolveSelectedPeriod(
        _periods,
        preferredPeriodId: initialPeriodId ?? _selectedPeriodId,
      );
      final int capturedPeriodGen = ++_periodSelectionGeneration;
      _runGeneration += 1;
      _activeRunToken = null;
      _isRunningForecast = false;
      _selectedPeriodId = chosen.id;
      _asOfDate = defaultAsOfDateForPeriod(
        chosen,
        todayIso: _todayIsoProvider(),
      );
      _latestForecast = null;
      _history = const <ForecastResult>[];
      _runErrorMessage = null;
      _feedbackMessage = null;
      _safeNotify();

      await _loadForecastForPeriod(chosen.id, capturedPeriodGen);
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
    FinancialPeriod? matched;
    for (final FinancialPeriod period in _periods) {
      if (period.id == periodId) {
        matched = period;
        break;
      }
    }
    if (matched == null) {
      return;
    }

    final int capturedPeriodGen = ++_periodSelectionGeneration;
    _forecastLoadId += 1;
    _runGeneration += 1;
    _activeRunToken = null;
    _isRunningForecast = false;

    _selectedPeriodId = matched.id;
    _asOfDate = defaultAsOfDateForPeriod(
      matched,
      todayIso: _todayIsoProvider(),
    );
    _latestForecast = null;
    _history = const <ForecastResult>[];
    _forecastErrorMessage = null;
    _runErrorMessage = null;
    _feedbackMessage = null;
    _safeNotify();

    await _loadForecastForPeriod(matched.id, capturedPeriodGen);
  }

  void setAsOfDate(String isoDate) {
    if (_disposed) {
      return;
    }
    final String trimmed = isoDate.trim();
    if (!isValidIsoDateString(trimmed) || trimmed == _asOfDate) {
      return;
    }
    _asOfDate = trimmed;
    _runErrorMessage = null;
    _feedbackMessage = null;
    _safeNotify();
  }

  Future<void> refresh() async {
    if (_disposed) {
      return;
    }
    final String? periodId = _selectedPeriodId;
    if (periodId == null || _periods.isEmpty) {
      await loadInitial();
      return;
    }
    await _loadForecastForPeriod(periodId, _periodSelectionGeneration);
  }

  Future<void> _loadForecastForPeriod(
    String periodId,
    int capturedPeriodGen,
  ) async {
    final int loadId = ++_forecastLoadId;
    _isLoadingForecast = true;
    _forecastErrorMessage = null;
    _safeNotify();

    try {
      final Future<ForecastResult?> latestFuture = _api
          .getLatestForecast(periodId: periodId)
          .then<ForecastResult?>((value) => value)
          .catchError((Object error) {
            if (error is SakuvaApiException && error.statusCode == 404) {
              return null;
            }
            throw error;
          });

      final Future<List<ForecastResult>> historyFuture = _api
          .listForecastHistory(
            periodId: periodId,
            page: 1,
            pageSize: kForecastHistoryPageSize,
          );

      final (ForecastResult? latest, List<ForecastResult> history) = await (
        latestFuture,
        historyFuture,
      ).wait;

      if (_isStaleLoad(loadId, capturedPeriodGen)) {
        return;
      }

      _latestForecast = latest;
      _history = List<ForecastResult>.unmodifiable(history);
      _isLoadingForecast = false;
      _forecastErrorMessage = null;
      _safeNotify();
    } catch (error) {
      if (_isStaleLoad(loadId, capturedPeriodGen)) {
        return;
      }
      _isLoadingForecast = false;
      _forecastErrorMessage = formatApiErrorMessage(error);
      _safeNotify();
    }
  }

  Future<void> runForecast() async {
    final FinancialPeriod? period = selectedPeriod;
    if (_disposed || period == null || _isRunningForecast) {
      return;
    }

    if (!isValidIsoDateString(_asOfDate)) {
      _runErrorMessage =
          'Tanggal acuan prediksi (as_of_date) wajib valid (YYYY-MM-DD).';
      _feedbackMessage = null;
      _safeNotify();
      return;
    }

    final int capturedPeriodGen = _periodSelectionGeneration;
    final int capturedRunGen = ++_runGeneration;
    _activeRunToken = capturedRunGen;
    _isRunningForecast = true;
    _runErrorMessage = null;
    _feedbackMessage = null;
    _safeNotify();

    try {
      final ForecastResult result = await _api.runForecast(
        periodId: period.id,
        asOfDate: _asOfDate,
      );
      if (_isStaleRun(capturedPeriodGen, capturedRunGen)) {
        if (_clearActiveRunToken(capturedPeriodGen, capturedRunGen)) {
          _safeNotify();
        }
        return;
      }

      _clearActiveRunToken(capturedPeriodGen, capturedRunGen);
      _latestForecast = result;
      _forecastErrorMessage = null;
      _runErrorMessage = null;
      _feedbackMessage = hasEligibleProjections(result)
          ? 'Prediksi Saku berhasil dihitung. Tinjau estimasi beserta kualitas data dan asumsinya.'
          : 'Perhitungan Prediksi Saku selesai. Proyeksi angka belum dapat ditampilkan karena syarat data terkonfirmasi atau baseline belum terpenuhi.';
      _safeNotify();

      // Refresh persisted history without discarding the freshly computed result.
      try {
        final List<ForecastResult> updatedHistory = await _api
            .listForecastHistory(
              periodId: period.id,
              page: 1,
              pageSize: kForecastHistoryPageSize,
            );
        if (!_isStaleRun(capturedPeriodGen, capturedRunGen)) {
          _history = List<ForecastResult>.unmodifiable(updatedHistory);
          _safeNotify();
        }
      } catch (_) {
        // Keep fresh result displayed even if secondary history reload fails.
      }
    } catch (error) {
      if (_isStaleRun(capturedPeriodGen, capturedRunGen)) {
        if (_clearActiveRunToken(capturedPeriodGen, capturedRunGen)) {
          _safeNotify();
        }
        return;
      }
      _clearActiveRunToken(capturedPeriodGen, capturedRunGen);
      _runErrorMessage = formatApiErrorMessage(error);
      _feedbackMessage = null;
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
    _periodsLoadId += 1;
    _forecastLoadId += 1;
    _periodSelectionGeneration += 1;
    _runGeneration += 1;
    _activeRunToken = null;
    super.dispose();
  }
}
