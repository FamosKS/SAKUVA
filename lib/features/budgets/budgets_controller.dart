import 'package:flutter/foundation.dart';

import '../../core/format/rupiah_formatter.dart';
import '../../core/network/api_error.dart';
import '../financial/data/sakuva_financial_api.dart';
import '../financial/models/financial_models.dart';

const int kBudgetsPageSize = 100;
const int kMaxReferencePages = 10;

typedef _PaginatedResult<T> = ({List<T> items, bool truncated});

enum _BudgetLoadOutcome { succeeded, failed, superseded }

class BudgetsController extends ChangeNotifier {
  BudgetsController({required this._api});

  final SakuvaFinancialApi _api;

  bool _hasInitialized = false;
  bool _disposed = false;

  // Independent monotonic read-generation counters per read stream.
  // Read counters invalidate stale reads/read errors only; they never
  // discard confirmed mutation results.
  int _referenceLoadId = 0;
  int _budgetsLoadId = 0;

  // Reference data
  List<FinancialPeriod> _periods = const <FinancialPeriod>[];
  List<FinancialCategory> _categories = const <FinancialCategory>[];
  bool _isPeriodsTruncated = false;
  bool _isCategoriesTruncated = false;
  bool _isLoadingReferences = false;
  String? _referenceErrorMessage;

  // Budgets data
  String? _selectedPeriodId;
  List<BudgetStatus> _budgets = const <BudgetStatus>[];
  bool _isBudgetsTruncated = false;
  bool _isLoadingBudgets = false;
  String? _budgetsErrorMessage;

  // Single-flight mutation and post-mutation refresh state
  bool _isSubmitting = false;
  String? _mutationErrorMessage;
  String? _mutationSuccessMessage;
  String? _refreshWarningMessage;
  bool _needsRefresh = false;

  bool get hasInitialized => _hasInitialized;

  List<FinancialPeriod> get periods => _periods;
  List<FinancialCategory> get categories => _categories;
  List<FinancialCategory> get activeExpenseCategories => _categories
      .where(
        (category) =>
            category.isActive &&
            category.transactionType == CategoryTransactionType.expense,
      )
      .toList(growable: false);
  bool get isPeriodsTruncated => _isPeriodsTruncated;
  bool get isCategoriesTruncated => _isCategoriesTruncated;
  bool get isLoadingReferences => _isLoadingReferences;
  String? get referenceErrorMessage => _referenceErrorMessage;

  String? get selectedPeriodId => _selectedPeriodId;
  List<BudgetStatus> get budgets => _budgets;
  bool get isBudgetsTruncated => _isBudgetsTruncated;
  bool get isLoadingBudgets => _isLoadingBudgets;
  String? get budgetsErrorMessage => _budgetsErrorMessage;

  bool get hasTruncatedData =>
      _isPeriodsTruncated || _isCategoriesTruncated || _isBudgetsTruncated;

  bool get isSubmitting => _isSubmitting;
  String? get mutationErrorMessage => _mutationErrorMessage;
  String? get mutationSuccessMessage => _mutationSuccessMessage;
  String? get refreshWarningMessage => _refreshWarningMessage;
  bool get needsRefresh => _needsRefresh;

  String periodNameById(String periodId) {
    for (final period in _periods) {
      if (period.id == periodId) {
        return period.name;
      }
    }
    return 'Periode';
  }

  String categoryNameById(String categoryId) {
    for (final category in _categories) {
      if (category.id == categoryId) {
        return category.name;
      }
    }
    return 'Kategori';
  }

  String budgetLabelFor(BudgetStatus status) {
    final categoryId = status.categoryId;
    if (categoryId == null) {
      return 'Total Periode';
    }
    return categoryNameById(categoryId);
  }

  FinancialPeriod? resolveDefaultPeriod() {
    if (_periods.isEmpty) {
      return null;
    }
    if (_selectedPeriodId != null) {
      for (final period in _periods) {
        if (period.id == _selectedPeriodId) {
          return period;
        }
      }
    }
    for (final period in _periods) {
      if (period.status.toUpperCase() == 'ACTIVE') {
        return period;
      }
    }
    return _periods.first;
  }

  Future<_PaginatedResult<T>?> _fetchAllPages<T>({
    required Future<List<T>> Function(int page) fetchPage,
    required String Function(T item) keyOf,
    required bool Function() isStale,
  }) async {
    final collected = <T>[];
    final seenKeys = <String>{};
    var truncated = false;

    for (var page = 1; page <= kMaxReferencePages; page++) {
      final batch = await fetchPage(page);
      if (isStale()) {
        return null;
      }
      for (final item in batch) {
        if (seenKeys.add(keyOf(item))) {
          collected.add(item);
        }
      }
      if (batch.length < kBudgetsPageSize) {
        truncated = false;
        break;
      }
      if (page == kMaxReferencePages) {
        truncated = true;
      }
    }

    return (items: List<T>.unmodifiable(collected), truncated: truncated);
  }

  Future<void> loadInitial() async {
    if (_disposed) {
      return;
    }
    _hasInitialized = true;
    await Future.wait<void>(<Future<void>>[loadReferences(), loadBudgets()]);
  }

  Future<void> loadReferences() async {
    if (_disposed) {
      return;
    }
    final requestId = ++_referenceLoadId;
    _isLoadingReferences = true;
    _referenceErrorMessage = null;
    _safeNotify();

    bool isStale() => _disposed || requestId != _referenceLoadId;

    try {
      final results = await Future.wait<Object?>(<Future<Object?>>[
        _fetchAllPages<FinancialPeriod>(
          fetchPage: (page) =>
              _api.listPeriods(page: page, pageSize: kBudgetsPageSize),
          keyOf: (period) => period.id,
          isStale: isStale,
        ),
        _fetchAllPages<FinancialCategory>(
          fetchPage: (page) =>
              _api.listCategories(page: page, pageSize: kBudgetsPageSize),
          keyOf: (category) => category.id,
          isStale: isStale,
        ),
      ]);
      if (isStale()) {
        return;
      }
      final periodsResult = results[0] as _PaginatedResult<FinancialPeriod>?;
      final categoriesResult =
          results[1] as _PaginatedResult<FinancialCategory>?;
      if (periodsResult == null || categoriesResult == null) {
        return;
      }

      _periods = periodsResult.items;
      _isPeriodsTruncated = periodsResult.truncated;
      _categories = categoriesResult.items;
      _isCategoriesTruncated = categoriesResult.truncated;
    } catch (error) {
      if (isStale()) {
        return;
      }
      _referenceErrorMessage = formatApiErrorMessage(error);
    } finally {
      if (!isStale()) {
        _isLoadingReferences = false;
        _safeNotify();
      }
    }
  }

  Future<bool> loadBudgets() async {
    final outcome = await _loadBudgetsInternal();
    return outcome == _BudgetLoadOutcome.succeeded;
  }

  Future<_BudgetLoadOutcome> _loadBudgetsInternal() async {
    if (_disposed) {
      return _BudgetLoadOutcome.superseded;
    }
    final requestId = ++_budgetsLoadId;
    final targetPeriodId = _selectedPeriodId;
    _isLoadingBudgets = true;
    _budgetsErrorMessage = null;
    _safeNotify();

    bool isStale() => _disposed || requestId != _budgetsLoadId;

    try {
      final result = await _fetchAllPages<BudgetStatus>(
        fetchPage: (page) => _api.listBudgets(
          periodId: targetPeriodId,
          page: page,
          pageSize: kBudgetsPageSize,
        ),
        keyOf: (status) => '${status.periodId}:${status.categoryId ?? 'TOTAL'}',
        isStale: isStale,
      );
      if (result == null || isStale()) {
        return _BudgetLoadOutcome.superseded;
      }

      _budgets = result.items;
      _isBudgetsTruncated = result.truncated;
      _needsRefresh = false;
      _refreshWarningMessage = null;
      return _BudgetLoadOutcome.succeeded;
    } catch (error) {
      if (isStale()) {
        return _BudgetLoadOutcome.superseded;
      }
      _budgetsErrorMessage = formatApiErrorMessage(error);
      return _BudgetLoadOutcome.failed;
    } finally {
      if (!isStale()) {
        _isLoadingBudgets = false;
        _safeNotify();
      }
    }
  }

  Future<void> selectPeriodFilter(String? periodId) async {
    if (_disposed) {
      return;
    }
    final normalized = periodId?.trim().isEmpty == true
        ? null
        : periodId?.trim();
    _selectedPeriodId = normalized;
    _budgets = const <BudgetStatus>[];
    _isBudgetsTruncated = false;
    _budgetsErrorMessage = null;
    _safeNotify();
    await loadBudgets();
  }

  Future<void> refresh() async {
    if (_disposed) {
      return;
    }
    await Future.wait<void>(<Future<void>>[loadReferences(), loadBudgets()]);
  }

  String? _validateBudgetInputs({
    required String periodId,
    required String? categoryId,
    required String amountInput,
  }) {
    if (periodId.trim().isEmpty) {
      return 'Pilih periode keuangan terlebih dahulu.';
    }
    final amount = RupiahFormatter.parse(amountInput);
    if (amount == null) {
      return 'Masukkan nominal anggaran berupa angka Rupiah bulat lebih dari Rp0.';
    }
    final normalizedCategoryId = categoryId?.trim().isEmpty == true
        ? null
        : categoryId?.trim();
    if (normalizedCategoryId != null && _categories.isNotEmpty) {
      final isValidActiveExpense = activeExpenseCategories.any(
        (category) => category.id == normalizedCategoryId,
      );
      if (!isValidActiveExpense) {
        return 'Kategori anggaran harus berupa kategori pengeluaran yang aktif.';
      }
    }
    return null;
  }

  void _setValidationError(String message) {
    _mutationErrorMessage = message;
    _mutationSuccessMessage = null;
    _refreshWarningMessage = null;
    _needsRefresh = false;
    _safeNotify();
  }

  Future<bool> _runBudgetMutation({
    required Future<void> Function() action,
    required String successMessage,
  }) async {
    _isSubmitting = true;
    _mutationErrorMessage = null;
    _mutationSuccessMessage = null;
    _refreshWarningMessage = null;
    _needsRefresh = false;
    _safeNotify();

    var persisted = false;
    try {
      await action();
      persisted = true;
      if (_disposed) {
        return true;
      }
      _mutationSuccessMessage = successMessage;
      _budgetsLoadId += 1;
      final outcome = await _loadBudgetsInternal();
      if (_disposed) {
        return true;
      }
      if (outcome == _BudgetLoadOutcome.failed) {
        _needsRefresh = true;
        _refreshWarningMessage = 'Perubahan anggaran sudah tersimpan, tetapi daftar anggaran gagal dimuat ulang. Tekan "Muat Ulang" untuk menyegarkan data.';
        _mutationErrorMessage = null;
      }
      return true;
    } catch (error) {
      if (persisted) {
        if (!_disposed) {
          _needsRefresh = true;
          _refreshWarningMessage = 'Perubahan anggaran sudah tersimpan, tetapi daftar anggaran gagal dimuat ulang. Tekan "Muat Ulang" untuk menyegarkan data.';
          _mutationErrorMessage = null;
        }
        return true;
      }
      if (_disposed) {
        return false;
      }
      _mutationErrorMessage = formatApiErrorMessage(error);
      return false;
    } finally {
      if (!_disposed) {
        _isSubmitting = false;
        _safeNotify();
      }
    }
  }

  Future<bool> createBudget({
    required String periodId,
    String? categoryId,
    required String amountInput,
  }) async {
    if (_disposed || _isSubmitting) {
      return false;
    }
    final validationError = _validateBudgetInputs(
      periodId: periodId,
      categoryId: categoryId,
      amountInput: amountInput,
    );
    if (validationError != null) {
      _setValidationError(validationError);
      return false;
    }

    final normalizedPeriodId = periodId.trim();
    final normalizedCategoryId = categoryId?.trim().isEmpty == true
        ? null
        : categoryId?.trim();
    final amount = RupiahFormatter.parse(amountInput)!;

    return _runBudgetMutation(
      action: () => _api.createBudget(
        periodId: normalizedPeriodId,
        categoryId: normalizedCategoryId,
        budgetAmount: amount,
      ),
      successMessage: 'Anggaran berhasil ditambahkan.',
    );
  }

  Future<bool> updateBudget({
    required String budgetId,
    required String periodId,
    String? categoryId,
    required String amountInput,
  }) async {
    if (_disposed || _isSubmitting) {
      return false;
    }
    final normalizedBudgetId = budgetId.trim();
    if (normalizedBudgetId.isEmpty) {
      _setValidationError('Anggaran yang dipilih tidak valid.');
      return false;
    }
    final validationError = _validateBudgetInputs(
      periodId: periodId,
      categoryId: categoryId,
      amountInput: amountInput,
    );
    if (validationError != null) {
      _setValidationError(validationError);
      return false;
    }

    final normalizedPeriodId = periodId.trim();
    final normalizedCategoryId = categoryId?.trim().isEmpty == true
        ? null
        : categoryId?.trim();
    final amount = RupiahFormatter.parse(amountInput)!;

    return _runBudgetMutation(
      action: () => _api.updateBudget(
        budgetId: normalizedBudgetId,
        periodId: normalizedPeriodId,
        categoryId: normalizedCategoryId,
        budgetAmount: amount,
      ),
      successMessage: 'Anggaran berhasil diperbarui.',
    );
  }

  Future<bool> deleteBudget(String budgetId) async {
    if (_disposed || _isSubmitting) {
      return false;
    }
    final normalizedBudgetId = budgetId.trim();
    if (normalizedBudgetId.isEmpty) {
      _setValidationError('Anggaran yang dipilih tidak valid.');
      return false;
    }

    return _runBudgetMutation(
      action: () => _api.deleteBudget(normalizedBudgetId),
      successMessage: 'Anggaran berhasil dihapus.',
    );
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _referenceLoadId += 1;
    _budgetsLoadId += 1;
    super.dispose();
  }
}
