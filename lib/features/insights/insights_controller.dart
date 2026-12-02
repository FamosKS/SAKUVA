import 'package:flutter/foundation.dart';

import '../../core/network/api_error.dart';
import '../financial/data/sakuva_financial_api.dart';
import '../financial/models/financial_models.dart';

/// Page size sent to `GET /api/v1/intelligence/behavior/insights` (`<= 100`).
const int kInsightsPageSize = 50;

/// Maximum pages traversed in one history pass (`500` records cap).
const int kMaxInsightPages = 10;

/// Pagination traversal state for insight history (`CLR-03-A`).
///
/// [complete] strictly denotes that the current offset traversal exhausted the
/// server result (`raw batch.length < kInsightsPageSize`); it is NOT a
/// guarantee of an immutable historical snapshot under concurrent writes.
enum InsightsPaginationState { idle, complete, partialError, truncatedAtLimit }

class InsightsController extends ChangeNotifier {
  InsightsController({required this._api});

  final SakuvaFinancialApi _api;

  // Five monotonic guards required by CLR-03-C.
  bool _disposed = false;
  int _periodsLoadId = 0;
  int _insightsLoadId = 0;
  int _periodSelectionGeneration = 0;
  int _mutationGeneration = 0;

  bool _hasInitialized = false;
  bool _isLoadingPeriods = false;
  bool _isLoadingInsights = false;
  bool _isAnalyzing = false;
  int? _analyzingMutationToken;
  final Map<String, int> _insightUpdateTokens = <String, int>{};
  Set<String> _updatingInsightIds = const <String>{};

  List<FinancialPeriod> _periods = const <FinancialPeriod>[];
  String? _selectedPeriodId;
  List<BehaviorInsight> _insights = const <BehaviorInsight>[];
  InsightsPaginationState _paginationState = InsightsPaginationState.idle;
  int _loadedPages = 0;

  String? _periodsErrorMessage;
  String? _insightsErrorMessage;
  String? _partialErrorMessage;
  String? _feedbackMessage;
  String? _mutationErrorMessage;
  bool _isPostMutationRefreshWarning = false;

  bool get hasInitialized => _hasInitialized;
  bool get isLoadingPeriods => _isLoadingPeriods;
  bool get isLoadingInsights => _isLoadingInsights;
  bool get isAnalyzing => _isAnalyzing;
  Set<String> get updatingInsightIds => _updatingInsightIds;

  List<FinancialPeriod> get periods => _periods;
  String? get selectedPeriodId => _selectedPeriodId;
  List<BehaviorInsight> get insights => _insights;
  InsightsPaginationState get paginationState => _paginationState;
  int get loadedPages => _loadedPages;

  String? get periodsErrorMessage => _periodsErrorMessage;
  String? get insightsErrorMessage => _insightsErrorMessage;
  String? get partialErrorMessage => _partialErrorMessage;
  String? get feedbackMessage => _feedbackMessage;
  String? get mutationErrorMessage => _mutationErrorMessage;
  bool get isPostMutationRefreshWarning => _isPostMutationRefreshWarning;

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

  bool isUpdatingInsight(String insightId) =>
      _updatingInsightIds.contains(insightId);

  bool _isStaleLoad(int loadId, int periodGen) =>
      _disposed ||
      loadId != _insightsLoadId ||
      periodGen != _periodSelectionGeneration;

  bool _isStaleMutation(int periodGen, int mutationGen) =>
      _disposed ||
      periodGen != _periodSelectionGeneration ||
      mutationGen != _mutationGeneration;

  /// Clears only the completing analyze request's own loading ownership token
  /// while respecting period isolation (`POST /analyze` + `PATCH` cleanup).
  bool _clearAnalyzingToken(int capturedPeriodGen, int capturedMutationGen) {
    if (_disposed || capturedPeriodGen != _periodSelectionGeneration) {
      return false;
    }
    if (_analyzingMutationToken != capturedMutationGen) {
      return false;
    }
    _analyzingMutationToken = null;
    _isAnalyzing = false;
    return true;
  }

  /// Clears only the completing request's own per-insight loading ownership
  /// token while respecting period isolation (`OBS-S3-01`).
  bool _clearInsightUpdateToken(
    String insightId,
    int capturedPeriodGen,
    int capturedMutationGen,
  ) {
    if (_disposed || capturedPeriodGen != _periodSelectionGeneration) {
      return false;
    }
    if (_insightUpdateTokens[insightId] != capturedMutationGen) {
      return false;
    }
    _insightUpdateTokens.remove(insightId);
    _updatingInsightIds = Set<String>.unmodifiable(_insightUpdateTokens.keys);
    return true;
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
        _insightsLoadId += 1;
        _mutationGeneration += 1;
        _selectedPeriodId = null;
        _insights = const <BehaviorInsight>[];
        _paginationState = InsightsPaginationState.complete;
        _loadedPages = 0;
        _insightsErrorMessage = null;
        _partialErrorMessage = null;
        _feedbackMessage = null;
        _mutationErrorMessage = null;
        _isPostMutationRefreshWarning = false;
        _isAnalyzing = false;
        _analyzingMutationToken = null;
        _insightUpdateTokens.clear();
        _updatingInsightIds = const <String>{};
        _safeNotify();
        return;
      }

      final String chosenPeriodId = _resolveInitialPeriodId(
        _periods,
        preferredId: initialPeriodId ?? _selectedPeriodId,
      );
      await selectPeriod(chosenPeriodId);
    } catch (error) {
      if (_disposed || periodsReqId != _periodsLoadId) {
        return;
      }
      _isLoadingPeriods = false;
      _periodsErrorMessage = formatApiErrorMessage(error);
      _safeNotify();
    }
  }

  String _resolveInitialPeriodId(
    List<FinancialPeriod> periods, {
    String? preferredId,
  }) {
    if (preferredId != null && periods.any((p) => p.id == preferredId)) {
      return preferredId;
    }
    for (final FinancialPeriod period in periods) {
      if (period.status.toUpperCase() == 'ACTIVE') {
        return period.id;
      }
    }
    return periods.first.id;
  }

  /// Switches the selected period, incrementing all generation guards so any
  /// in-flight page loads, mutations, or post-mutation refreshes for the
  /// previous period are isolated and discarded (`CLR-03-C`).
  Future<void> selectPeriod(String periodId) async {
    if (_disposed) {
      return;
    }
    _periodSelectionGeneration += 1;
    _insightsLoadId += 1;
    _mutationGeneration += 1;

    _selectedPeriodId = periodId;
    _insights = const <BehaviorInsight>[];
    _paginationState = InsightsPaginationState.idle;
    _loadedPages = 0;
    _insightsErrorMessage = null;
    _partialErrorMessage = null;
    _feedbackMessage = null;
    _mutationErrorMessage = null;
    _isPostMutationRefreshWarning = false;
    _isAnalyzing = false;
    _analyzingMutationToken = null;
    _insightUpdateTokens.clear();
    _updatingInsightIds = const <String>{};

    await _loadInsights(
      periodId: periodId,
      periodGen: _periodSelectionGeneration,
      preserveOnPageOneFailure: false,
    );
  }

  Future<void> refreshInsights() async {
    final String? periodId = _selectedPeriodId;
    if (_disposed || periodId == null) {
      return;
    }
    _insightsErrorMessage = null;
    _partialErrorMessage = null;
    _mutationErrorMessage = null;
    _isPostMutationRefreshWarning = false;
    await _loadInsights(
      periodId: periodId,
      periodGen: _periodSelectionGeneration,
      preserveOnPageOneFailure: false,
    );
  }

  Future<void> retryPagination() => refreshInsights();

  Future<void> _loadInsights({
    required String periodId,
    required int periodGen,
    required bool preserveOnPageOneFailure,
    String? successFeedback,
    String? pageOneFailureWarning,
  }) async {
    if (_disposed || periodGen != _periodSelectionGeneration) {
      return;
    }

    final int loadId = ++_insightsLoadId;
    _isLoadingInsights = true;
    if (!preserveOnPageOneFailure) {
      _insightsErrorMessage = null;
      _partialErrorMessage = null;
      _paginationState = InsightsPaginationState.idle;
    }
    _safeNotify();

    final List<BehaviorInsight> merged = <BehaviorInsight>[];
    final Set<String> seenIds = <String>{};
    var pagesLoaded = 0;

    for (var page = 1; page <= kMaxInsightPages; page++) {
      try {
        final List<BehaviorInsight> batch = await _api.listBehaviorInsights(
          periodId: periodId,
          page: page,
          pageSize: kInsightsPageSize,
        );
        if (_isStaleLoad(loadId, periodGen)) {
          return;
        }

        pagesLoaded = page;
        for (final BehaviorInsight item in batch) {
          if (seenIds.add(item.id)) {
            merged.add(item);
          }
        }

        // Termination inspects RAW server batch length, never post-dedup delta.
        if (batch.length < kInsightsPageSize) {
          _insights = List<BehaviorInsight>.unmodifiable(merged);
          _loadedPages = pagesLoaded;
          _paginationState = InsightsPaginationState.complete;
          _insightsErrorMessage = null;
          _partialErrorMessage = null;
          _mutationErrorMessage = null;
          _isPostMutationRefreshWarning = false;
          if (successFeedback != null) {
            _feedbackMessage = successFeedback;
          }
          _isLoadingInsights = false;
          _safeNotify();
          return;
        }

        if (page == kMaxInsightPages) {
          _insights = List<BehaviorInsight>.unmodifiable(merged);
          _loadedPages = pagesLoaded;
          _paginationState = InsightsPaginationState.truncatedAtLimit;
          _insightsErrorMessage = null;
          _partialErrorMessage = null;
          _mutationErrorMessage = null;
          _isPostMutationRefreshWarning = false;
          if (successFeedback != null) {
            _feedbackMessage = successFeedback;
          }
          _isLoadingInsights = false;
          _safeNotify();
          return;
        }
      } catch (error) {
        if (_isStaleLoad(loadId, periodGen)) {
          return;
        }

        final String message = formatApiErrorMessage(error);
        if (page == 1) {
          if (preserveOnPageOneFailure) {
            // §6.6 Outcome 2 & OBS-S3-03: preserve last valid list and surface
            // a single coherent warning acknowledging mutation success and
            // list-refresh failure without stacking a conflicting success banner.
            _feedbackMessage = null;
            _isPostMutationRefreshWarning = true;
            _mutationErrorMessage =
                pageOneFailureWarning ??
                'Perubahan berhasil disimpan, namun daftar wawasan belum sempat dimuat ulang: $message';
          } else {
            _insights = const <BehaviorInsight>[];
            _loadedPages = 0;
            _paginationState = InsightsPaginationState.idle;
            _isPostMutationRefreshWarning = false;
            _insightsErrorMessage = message;
          }
        } else {
          // Page 2+ failure: preserve loaded prefix pages with partialError.
          _insights = List<BehaviorInsight>.unmodifiable(merged);
          _loadedPages = pagesLoaded;
          _paginationState = InsightsPaginationState.partialError;
          _insightsErrorMessage = null;
          _isPostMutationRefreshWarning = false;
          _partialErrorMessage =
              'Sebagian riwayat wawasan berhasil dimuat ($pagesLoaded halaman), '
              'namun halaman berikutnya terkendala: $message';
          if (successFeedback != null) {
            _feedbackMessage = successFeedback;
          }
        }
        _isLoadingInsights = false;
        _safeNotify();
        return;
      }
    }
  }

  /// Triggers `POST /api/v1/intelligence/behavior/analyze` for the selected
  /// period with full stale-mutation and post-mutation refresh isolation
  /// (`CLR-03-C` & §6.6).
  Future<void> analyzeSelectedPeriod() async {
    final String? periodId = _selectedPeriodId;
    if (_disposed || periodId == null) {
      return;
    }

    final int capturedPeriodGen = _periodSelectionGeneration;
    final int capturedMutationGen = ++_mutationGeneration;

    _analyzingMutationToken = capturedMutationGen;
    _isAnalyzing = true;
    _mutationErrorMessage = null;
    _isPostMutationRefreshWarning = false;
    _feedbackMessage = null;
    _safeNotify();

    try {
      final List<BehaviorInsight> analyzed = await _api.analyzeBehavior(
        periodId: periodId,
      );
      final bool clearedOwnAnalyzing = _clearAnalyzingToken(
        capturedPeriodGen,
        capturedMutationGen,
      );
      if (_isStaleMutation(capturedPeriodGen, capturedMutationGen)) {
        if (clearedOwnAnalyzing) {
          _safeNotify();
        }
        return;
      }

      if (_insights.isEmpty && analyzed.isNotEmpty) {
        _insights = List<BehaviorInsight>.unmodifiable(analyzed);
      }
      _safeNotify();

      final String feedback = analyzed.isEmpty
          ? 'Analisis selesai. Belum ada pola yang perlu perhatian khusus pada periode ini.'
          : 'Analisis Ritme Saku selesai. Daftar wawasan diperbarui.';

      await _loadInsights(
        periodId: periodId,
        periodGen: capturedPeriodGen,
        preserveOnPageOneFailure: true,
        successFeedback: feedback,
        pageOneFailureWarning: 'Analisis Ritme Saku berhasil, namun daftar wawasan belum sempat dimuat ulang. Ketuk Muat Ulang untuk menyegarkan tampilan.',
      );
    } catch (error) {
      final bool clearedOwnAnalyzing = _clearAnalyzingToken(
        capturedPeriodGen,
        capturedMutationGen,
      );
      if (_isStaleMutation(capturedPeriodGen, capturedMutationGen)) {
        if (clearedOwnAnalyzing) {
          _safeNotify();
        }
        return;
      }
      _isPostMutationRefreshWarning = false;
      _mutationErrorMessage = formatApiErrorMessage(error);
      _safeNotify();
    }
  }

  /// Updates an insight status (`RESOLVED` or `DISMISSED`) via
  /// `PATCH /api/v1/intelligence/behavior/insights/{id}` with full
  /// stale-mutation and post-mutation refresh isolation (`CLR-03-C`, §6.6,
  /// and `OBS-S3-01` per-insight loading cleanup).
  Future<void> updateInsightStatus(
    String insightId,
    BehaviorInsightStatusUpdate status,
  ) async {
    final String? periodId = _selectedPeriodId;
    if (_disposed || periodId == null) {
      return;
    }

    final int capturedPeriodGen = _periodSelectionGeneration;
    final int capturedMutationGen = ++_mutationGeneration;

    _insightUpdateTokens[insightId] = capturedMutationGen;
    _updatingInsightIds = Set<String>.unmodifiable(_insightUpdateTokens.keys);
    _mutationErrorMessage = null;
    _isPostMutationRefreshWarning = false;
    _feedbackMessage = null;
    _safeNotify();

    try {
      final BehaviorInsight updated = await _api.updateBehaviorInsightStatus(
        insightId: insightId,
        status: status,
      );
      final bool clearedOwnLoading = _clearInsightUpdateToken(
        insightId,
        capturedPeriodGen,
        capturedMutationGen,
      );
      if (_isStaleMutation(capturedPeriodGen, capturedMutationGen)) {
        if (clearedOwnLoading) {
          _safeNotify();
        }
        return;
      }

      // Reconcile local status before refresh so §6.6 Outcome 2 preserves it.
      _insights = List<BehaviorInsight>.unmodifiable(
        _insights.map((item) => item.id == insightId ? updated : item),
      );
      _safeNotify();

      final String feedback = status == BehaviorInsightStatusUpdate.resolved
          ? 'Wawasan ditandai selesai.'
          : 'Wawasan diabaikan dari daftar aktif.';

      await _loadInsights(
        periodId: periodId,
        periodGen: capturedPeriodGen,
        preserveOnPageOneFailure: true,
        successFeedback: feedback,
        pageOneFailureWarning: 'Status wawasan berhasil diperbarui, namun daftar penuh belum sempat dimuat ulang. Ketuk Muat Ulang untuk menyegarkan tampilan.',
      );
    } catch (error) {
      final bool clearedOwnLoading = _clearInsightUpdateToken(
        insightId,
        capturedPeriodGen,
        capturedMutationGen,
      );
      if (_isStaleMutation(capturedPeriodGen, capturedMutationGen)) {
        if (clearedOwnLoading) {
          _safeNotify();
        }
        return;
      }
      _isPostMutationRefreshWarning = false;
      _mutationErrorMessage = formatApiErrorMessage(error);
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
    _insightsLoadId += 1;
    _periodSelectionGeneration += 1;
    _mutationGeneration += 1;
    _analyzingMutationToken = null;
    _insightUpdateTokens.clear();
    super.dispose();
  }
}
