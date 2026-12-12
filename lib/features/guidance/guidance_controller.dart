import 'package:flutter/foundation.dart';

import '../../core/network/api_error.dart';
import '../financial/data/sakuva_financial_api.dart';
import '../financial/models/financial_models.dart';
import 'guidance_presenter.dart';

/// Race-safe `ChangeNotifier` managing the Panduan Saku (`F5-01`) screen state.
///
/// Uses monotonic load, period-selection, detail-open, and progress-mutation
/// tokens so overlapping refreshes or period switches never apply stale
/// responses or strand loading spinners.
class GuidanceController extends ChangeNotifier {
  GuidanceController({required this._api});

  final SakuvaFinancialApi _api;

  bool _disposed = false;
  int _periodsLoadId = 0;
  int _contentLoadId = 0;
  int _periodSelectionGeneration = 0;
  int _lessonLoadId = 0;
  int _progressGeneration = 0;

  bool _hasInitialized = false;
  bool _isLoadingPeriods = false;
  bool _isLoadingGuidance = false;
  bool _isLoadingLesson = false;
  String? _mutatingLessonId;

  List<FinancialPeriod> _periods = const <FinancialPeriod>[];
  String? _selectedPeriodId;
  List<ContextualGuidanceItem> _contextualGuidance =
      const <ContextualGuidanceItem>[];
  List<LearningModuleItem> _modules = const <LearningModuleItem>[];
  List<LearningProgressItem> _progress = const <LearningProgressItem>[];
  LessonDetailItem? _selectedLesson;
  String? _expandedModuleId;
  bool _isLoadingModuleLessons = false;
  int _moduleLessonsLoadId = 0;
  final Map<String, List<ModuleLessonItem>> _moduleLessonsCache =
      <String, List<ModuleLessonItem>>{};
  String? _moduleLessonsErrorMessage;

  String? _loadErrorMessage;
  String? _lessonErrorMessage;
  String? _mutationErrorMessage;
  String? _feedbackMessage;

  bool get hasInitialized => _hasInitialized;
  bool get isLoadingPeriods => _isLoadingPeriods;
  bool get isLoadingGuidance => _isLoadingGuidance;
  bool get isLoadingLesson => _isLoadingLesson;
  String? get mutatingLessonId => _mutatingLessonId;

  List<FinancialPeriod> get periods => _periods;
  String? get selectedPeriodId => _selectedPeriodId;
  List<ContextualGuidanceItem> get contextualGuidance => _contextualGuidance;
  List<LearningModuleItem> get modules => _modules;
  List<LearningProgressItem> get progress => _progress;
  LessonDetailItem? get selectedLesson => _selectedLesson;
  String? get expandedModuleId => _expandedModuleId;
  bool get isLoadingModuleLessons => _isLoadingModuleLessons;
  String? get moduleLessonsErrorMessage => _moduleLessonsErrorMessage;
  List<ModuleLessonItem> lessonsForModule(String moduleId) =>
      _moduleLessonsCache[moduleId] ?? const <ModuleLessonItem>[];

  String? get loadErrorMessage => _loadErrorMessage;
  String? get lessonErrorMessage => _lessonErrorMessage;
  String? get mutationErrorMessage => _mutationErrorMessage;
  String? get feedbackMessage => _feedbackMessage;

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

  LearningCompletionStatus? statusForLesson(
    String lessonId, {
    LearningCompletionStatus? fallback,
  }) {
    for (final LearningProgressItem item in _progress) {
      if (item.lessonId == lessonId) {
        return item.completionStatus;
      }
    }
    return fallback;
  }

  int get completedCount => _progress
      .where(
        (item) => item.completionStatus == LearningCompletionStatus.completed,
      )
      .length;

  int get readCount => _progress
      .where((item) => item.completionStatus == LearningCompletionStatus.read)
      .length;

  FinancialPeriod? _resolvePreferredPeriod(
    List<FinancialPeriod> fetched, {
    String? preferredPeriodId,
  }) {
    if (fetched.isEmpty) {
      return null;
    }
    if (preferredPeriodId != null) {
      for (final FinancialPeriod p in fetched) {
        if (p.id == preferredPeriodId) {
          return p;
        }
      }
    }
    for (final FinancialPeriod p in fetched) {
      if (p.status.toUpperCase() == 'ACTIVE') {
        return p;
      }
    }
    return fetched.first;
  }

  Future<void> loadInitial({
    String? initialPeriodId,
    String? initialLessonId,
  }) async {
    _hasInitialized = true;
    final int loadId = ++_periodsLoadId;
    _isLoadingPeriods = true;
    _loadErrorMessage = null;
    _feedbackMessage = null;
    _mutationErrorMessage = null;
    _notifySafe();

    try {
      final List<FinancialPeriod> fetchedPeriods = await _api.listPeriods();
      if (_disposed || loadId != _periodsLoadId) {
        return;
      }
      _periods = fetchedPeriods;
      final FinancialPeriod? chosen = _resolvePreferredPeriod(
        fetchedPeriods,
        preferredPeriodId: initialPeriodId ?? _selectedPeriodId,
      );
      _selectedPeriodId = chosen?.id;
      _periodSelectionGeneration += 1;
      _isLoadingPeriods = false;
      _notifySafe();

      await _loadGuidanceContent(periodId: _selectedPeriodId);
      if (initialLessonId != null && initialLessonId.isNotEmpty && !_disposed) {
        await openLesson(initialLessonId);
      }
    } catch (error) {
      if (_disposed || loadId != _periodsLoadId) {
        return;
      }
      _isLoadingPeriods = false;
      _loadErrorMessage = _formatError(error);
      _notifySafe();
    }
  }

  Future<void> selectPeriod(String periodId) async {
    if (periodId == _selectedPeriodId && _loadErrorMessage == null) {
      return;
    }
    _selectedPeriodId = periodId;
    _periodSelectionGeneration += 1;
    _feedbackMessage = null;
    _mutationErrorMessage = null;
    _notifySafe();
    await _loadGuidanceContent(periodId: periodId);
  }

  Future<void> refresh() async {
    final expandedId = _expandedModuleId;
    _moduleLessonsCache.clear();
    await _loadGuidanceContent(periodId: _selectedPeriodId);
    if (!_disposed && expandedId != null && _expandedModuleId == expandedId) {
      await _reloadModuleLessons(expandedId);
    }
  }

  Future<void> _reloadModuleLessons(String moduleId) async {
    final int loadId = ++_moduleLessonsLoadId;
    _isLoadingModuleLessons = true;
    _moduleLessonsErrorMessage = null;
    _notifySafe();
    try {
      final List<ModuleLessonItem> lessons = await _api.listModuleLessons(
        moduleId,
      );
      if (_disposed || loadId != _moduleLessonsLoadId) {
        return;
      }
      _moduleLessonsCache[moduleId] = lessons;
      _isLoadingModuleLessons = false;
      _notifySafe();
    } catch (error) {
      if (_disposed || loadId != _moduleLessonsLoadId) {
        return;
      }
      _isLoadingModuleLessons = false;
      _moduleLessonsErrorMessage = _formatError(error);
      _notifySafe();
    }
  }

  Future<void> _loadGuidanceContent({String? periodId}) async {
    final int loadId = ++_contentLoadId;
    final int periodGen = _periodSelectionGeneration;
    _isLoadingGuidance = true;
    _loadErrorMessage = null;
    _notifySafe();

    try {
      final List<Object> results = await Future.wait<Object>(<Future<Object>>[
        _api.getContextualGuidance(periodId: periodId),
        _api.listLearningModules(),
        _api.listLearningProgress(),
      ]);

      if (_disposed ||
          loadId != _contentLoadId ||
          periodGen != _periodSelectionGeneration) {
        return;
      }

      _contextualGuidance = results[0] as List<ContextualGuidanceItem>;
      _modules = results[1] as List<LearningModuleItem>;
      _progress = results[2] as List<LearningProgressItem>;
      _isLoadingGuidance = false;
      _notifySafe();
    } catch (error) {
      if (_disposed ||
          loadId != _contentLoadId ||
          periodGen != _periodSelectionGeneration) {
        return;
      }
      _isLoadingGuidance = false;
      _loadErrorMessage = _formatError(error);
      _notifySafe();
    }
  }

  Future<void> openLesson(String lessonId) async {
    final int loadId = ++_lessonLoadId;
    _isLoadingLesson = true;
    _lessonErrorMessage = null;
    _notifySafe();

    try {
      final LessonDetailItem detail = await _api.getLearningLesson(lessonId);
      if (_disposed || loadId != _lessonLoadId) {
        return;
      }
      _selectedLesson = detail;
      _isLoadingLesson = false;
      _notifySafe();
    } catch (error) {
      if (_disposed || loadId != _lessonLoadId) {
        return;
      }
      _isLoadingLesson = false;
      _selectedLesson = null;
      _lessonErrorMessage = _formatError(error);
      _notifySafe();
    }
  }

  void closeLesson() {
    _lessonLoadId += 1;
    _isLoadingLesson = false;
    _selectedLesson = null;
    _lessonErrorMessage = null;
    _notifySafe();
  }

  Future<void> toggleModuleLessons(String moduleId) async {
    if (_expandedModuleId == moduleId) {
      _expandedModuleId = null;
      _moduleLessonsErrorMessage = null;
      _isLoadingModuleLessons = false;
      _moduleLessonsLoadId += 1;
      _notifySafe();
      return;
    }

    _expandedModuleId = moduleId;
    _moduleLessonsErrorMessage = null;
    if (_moduleLessonsCache.containsKey(moduleId)) {
      _isLoadingModuleLessons = false;
      _notifySafe();
      return;
    }

    final int loadId = ++_moduleLessonsLoadId;
    _isLoadingModuleLessons = true;
    _notifySafe();

    try {
      final List<ModuleLessonItem> lessons = await _api.listModuleLessons(
        moduleId,
      );
      if (_disposed || loadId != _moduleLessonsLoadId) {
        return;
      }
      _moduleLessonsCache[moduleId] = lessons;
      _isLoadingModuleLessons = false;
      _notifySafe();
    } catch (error) {
      if (_disposed || loadId != _moduleLessonsLoadId) {
        return;
      }
      _isLoadingModuleLessons = false;
      _moduleLessonsErrorMessage = _formatError(error);
      _notifySafe();
    }
  }

  Future<void> markProgress({
    required String lessonId,
    required LearningCompletionStatus status,
  }) async {
    final int gen = ++_progressGeneration;
    _mutatingLessonId = lessonId;
    _mutationErrorMessage = null;
    _feedbackMessage = null;
    _notifySafe();

    final LearningCompletionStatus effectiveRequested = resolveMonotonicStatus(
      statusForLesson(lessonId),
      status,
    );

    try {
      final LearningProgressItem updated = await _api.recordLearningProgress(
        lessonId: lessonId,
        completionStatus: effectiveRequested,
      );
      if (_disposed || gen != _progressGeneration) {
        return;
      }
      _progress = <LearningProgressItem>[
        updated,
        ..._progress.where((item) => item.lessonId != updated.lessonId),
      ];
      _contextualGuidance = _contextualGuidance
          .map(
            (item) => item.lessonId == updated.lessonId
                ? ContextualGuidanceItem(
                    lessonId: item.lessonId,
                    moduleId: item.moduleId,
                    title: item.title,
                    summary: item.summary,
                    matchedContext: item.matchedContext,
                    actionTarget: item.actionTarget,
                    completionStatus: updated.completionStatus,
                  )
                : item,
          )
          .toList(growable: false);
      for (final entry in _moduleLessonsCache.entries.toList()) {
        final bool hasLesson = entry.value.any(
          (lesson) => lesson.id == updated.lessonId,
        );
        if (hasLesson) {
          _moduleLessonsCache[entry.key] = entry.value
              .map(
                (lesson) => lesson.id == updated.lessonId
                    ? ModuleLessonItem(
                        id: lesson.id,
                        moduleId: lesson.moduleId,
                        title: lesson.title,
                        sequenceNumber: lesson.sequenceNumber,
                        actionTarget: lesson.actionTarget,
                        completionStatus: updated.completionStatus,
                      )
                    : lesson,
              )
              .toList(growable: false);
        }
      }
      _mutatingLessonId = null;
      _feedbackMessage =
          updated.completionStatus == LearningCompletionStatus.completed
          ? 'Panduan berhasil ditandai selesai dipelajari.'
          : 'Panduan berhasil ditandai sudah dibaca.';
      _notifySafe();
    } catch (error) {
      if (_disposed || gen != _progressGeneration) {
        return;
      }
      _mutatingLessonId = null;
      _mutationErrorMessage = _formatError(error);
      _notifySafe();
    }
  }

  String _formatError(Object error) {
    if (error is SakuvaApiException && error.statusCode == 404) {
      return 'Panduan tidak ditemukan atau belum dipublikasikan.';
    }
    return formatApiErrorMessage(error);
  }

  void _notifySafe() {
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
