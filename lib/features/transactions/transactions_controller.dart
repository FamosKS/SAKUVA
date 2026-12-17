import 'package:flutter/foundation.dart';

import '../../core/format/rupiah_formatter.dart';
import '../../core/network/api_error.dart';
import '../financial/data/sakuva_financial_api.dart';
import '../financial/models/financial_models.dart';

const int kTransactionsPageSize = 20;
const int _kMaxNoteLength = 500;
const int _kMaxTemplateNameLength = 120;

final RegExp _kIsoDatePattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

DateTime _defaultJakartaNow() =>
    DateTime.now().toUtc().add(const Duration(hours: 7));

String _formatIsoDate(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

DateTime? _parseIsoDate(String raw) {
  final match = _kIsoDatePattern.firstMatch(raw.trim());
  if (match == null) {
    return null;
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  if (month < 1 || month > 12 || day < 1 || day > 31) {
    return null;
  }
  final date = DateTime.utc(year, month, day);
  if (date.year != year || date.month != month || date.day != day) {
    return null;
  }
  return date;
}

List<T> _deduplicateById<T>(Iterable<T> items, String Function(T item) getId) {
  final seen = <String>{};
  final result = <T>[];
  for (final item in items) {
    if (seen.add(getId(item))) {
      result.add(item);
    }
  }
  return List<T>.unmodifiable(result);
}

typedef TemplatePrefill = ({
  String templateId,
  String templateName,
  String categoryId,
  int? suggestedAmount,
});

class TransactionsController extends ChangeNotifier {
  TransactionsController({required this._api, DateTime Function()? now})
    : _now = now ?? _defaultJakartaNow;

  final SakuvaFinancialApi _api;
  final DateTime Function() _now;

  bool _hasInitialized = false;
  bool _disposed = false;

  // Independent monotonic request-generation counters per read stream.
  int _referenceLoadId = 0;
  int _expenseListRequestId = 0;
  int _incomeListRequestId = 0;
  int _templateListRequestId = 0;

  // Reference data
  List<FinancialPeriod> _periods = const <FinancialPeriod>[];
  List<FinancialCategory> _categories = const <FinancialCategory>[];
  bool _isLoadingReferences = false;
  String? _referenceErrorMessage;

  // Templates & Quick Add suggestions
  List<TransactionTemplate> _templates = const <TransactionTemplate>[];
  List<TransactionTemplate> _templateSuggestions =
      const <TransactionTemplate>[];
  bool _isLoadingTemplates = false;
  String? _templateErrorMessage;

  // Independent expense pagination stream
  List<ExpenseTransaction> _expenses = const <ExpenseTransaction>[];
  int _expensePage = 1;
  bool _hasMoreExpenses = false;
  bool _isLoadingExpenses = false;
  String? _expenseErrorMessage;

  // Independent income pagination stream
  List<IncomeTransaction> _incomes = const <IncomeTransaction>[];
  int _incomePage = 1;
  bool _hasMoreIncomes = false;
  bool _isLoadingIncomes = false;
  String? _incomeErrorMessage;

  // Active filters (shared across income & expense lists)
  String? _selectedPeriodId;
  String? _startDate;
  String? _endDate;

  // Quick Add in-memory template prefill (never triggers network calls on tap)
  String? _selectedTemplateId;
  String? _selectedTemplateCategoryId;
  String? _selectedTemplateName;

  // Single-flight mutation state
  bool _isSubmitting = false;
  String? _mutationErrorMessage;
  String? _mutationSuccessMessage;

  bool get hasInitialized => _hasInitialized;
  List<FinancialPeriod> get periods => _periods;
  List<FinancialCategory> get categories => _categories;
  List<FinancialCategory> get activeExpenseCategories => _categories
      .where(
        (c) =>
            c.isActive && c.transactionType == CategoryTransactionType.expense,
      )
      .toList(growable: false);
  List<FinancialCategory> get activeIncomeCategories => _categories
      .where(
        (c) =>
            c.isActive && c.transactionType == CategoryTransactionType.income,
      )
      .toList(growable: false);
  bool get isLoadingReferences => _isLoadingReferences;
  String? get referenceErrorMessage => _referenceErrorMessage;

  List<TransactionTemplate> get templates => _templates;
  List<TransactionTemplate> get templateSuggestions => _templateSuggestions;
  bool get isLoadingTemplates => _isLoadingTemplates;
  String? get templateErrorMessage => _templateErrorMessage;

  List<ExpenseTransaction> get expenses => _expenses;
  int get expensePage => _expensePage;
  bool get hasMoreExpenses => _hasMoreExpenses;
  bool get isLoadingExpenses => _isLoadingExpenses;
  String? get expenseErrorMessage => _expenseErrorMessage;

  List<IncomeTransaction> get incomes => _incomes;
  int get incomePage => _incomePage;
  bool get hasMoreIncomes => _hasMoreIncomes;
  bool get isLoadingIncomes => _isLoadingIncomes;
  String? get incomeErrorMessage => _incomeErrorMessage;

  String? get selectedPeriodId => _selectedPeriodId;
  String? get startDate => _startDate;
  String? get endDate => _endDate;

  String? get selectedTemplateId => _selectedTemplateId;
  String? get selectedTemplateName => _selectedTemplateName;

  bool get isSubmitting => _isSubmitting;
  String? get mutationErrorMessage => _mutationErrorMessage;
  String? get mutationSuccessMessage => _mutationSuccessMessage;

  String todayJakartaDate() => _formatIsoDate(_now());

  FinancialCategory? categoryById(String categoryId) {
    for (final category in _categories) {
      if (category.id == categoryId) {
        return category;
      }
    }
    return null;
  }

  List<FinancialCategory> activeCategoriesForType(
    CategoryTransactionType type,
  ) {
    return switch (type) {
      CategoryTransactionType.expense => activeExpenseCategories,
      CategoryTransactionType.income => activeIncomeCategories,
    };
  }

  String categoryNameById(String categoryId) {
    final category = categoryById(categoryId);
    if (category != null) {
      return category.name;
    }
    return 'Kategori';
  }

  String? _validateCategoryForType(
    String categoryId,
    CategoryTransactionType expectedType,
  ) {
    final normalized = categoryId.trim();
    final typeLabel = expectedType == CategoryTransactionType.expense
        ? 'pengeluaran'
        : 'pemasukan';
    if (normalized.isEmpty) {
      return 'Pilih kategori $typeLabel terlebih dahulu.';
    }
    if (_categories.isEmpty) {
      return null;
    }
    final category = categoryById(normalized);
    if (category == null) {
      return 'Kategori $typeLabel tidak ditemukan. Pilih kategori aktif yang tersedia.';
    }
    if (!category.isActive) {
      return 'Kategori "${category.name}" sudah nonaktif. Pilih kategori aktif lainnya.';
    }
    if (category.transactionType != expectedType) {
      return 'Kategori "${category.name}" bukan kategori $typeLabel.';
    }
    return null;
  }

  Future<FinancialCategory?> createCategory({
    required String name,
    required CategoryTransactionType transactionType,
  }) async {
    if (_disposed || _isSubmitting) {
      return null;
    }
    final normalizedName = name.trim();
    if (normalizedName.isEmpty || normalizedName.length > 100) {
      _mutationErrorMessage =
          'Nama kategori wajib diisi (maksimal 100 karakter).';
      _mutationSuccessMessage = null;
      _safeNotify();
      return null;
    }

    _isSubmitting = true;
    _mutationErrorMessage = null;
    _mutationSuccessMessage = null;
    _safeNotify();

    FinancialCategory? created;
    try {
      created = await _api.createCategory(
        name: normalizedName,
        transactionType: transactionType,
      );
      if (_disposed) {
        return created;
      }
      _categories = List<FinancialCategory>.unmodifiable(<FinancialCategory>[
        ..._categories.where((c) => c.id != created!.id),
        created,
      ]);
      _mutationSuccessMessage =
          'Kategori "${created.name}" berhasil ditambahkan.';
      return created;
    } catch (error) {
      if (_disposed) {
        return null;
      }
      _mutationErrorMessage = formatApiErrorMessage(error);
      return null;
    } finally {
      if (!_disposed) {
        _isSubmitting = false;
        _safeNotify();
      }
    }
  }

  FinancialPeriod? resolveDefaultPeriod({String? forDate}) {
    if (_periods.isEmpty) {
      return null;
    }
    final targetDate = _parseIsoDate(forDate ?? todayJakartaDate());
    if (targetDate != null) {
      for (final period in _periods) {
        final start = _parseIsoDate(period.startDate);
        final end = _parseIsoDate(period.endDate);
        if (start != null &&
            end != null &&
            !targetDate.isBefore(start) &&
            !targetDate.isAfter(end)) {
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

  Future<void> loadInitial() async {
    if (_disposed) {
      return;
    }
    _hasInitialized = true;
    await Future.wait<void>(<Future<void>>[
      loadReferences(),
      loadTemplates(),
      loadExpenses(page: 1),
      loadIncomes(page: 1),
    ]);
  }

  Future<void> loadQuickAddData() async {
    if (_disposed) {
      return;
    }
    _hasInitialized = true;
    await Future.wait<void>(<Future<void>>[loadReferences(), loadTemplates()]);
  }

  Future<void> loadReferences() async {
    if (_disposed) {
      return;
    }
    final requestId = ++_referenceLoadId;
    _isLoadingReferences = true;
    _referenceErrorMessage = null;
    _safeNotify();

    try {
      final results = await Future.wait<Object>(<Future<Object>>[
        _api.listPeriods(page: 1, pageSize: 100),
        _api.listCategories(page: 1, pageSize: 100),
      ]);
      if (_disposed || requestId != _referenceLoadId) {
        return;
      }
      _periods = List<FinancialPeriod>.unmodifiable(
        results[0] as List<FinancialPeriod>,
      );
      _categories = List<FinancialCategory>.unmodifiable(
        results[1] as List<FinancialCategory>,
      );
    } catch (error) {
      if (_disposed || requestId != _referenceLoadId) {
        return;
      }
      _referenceErrorMessage = formatApiErrorMessage(error);
    } finally {
      if (!_disposed && requestId == _referenceLoadId) {
        _isLoadingReferences = false;
        _safeNotify();
      }
    }
  }

  Future<void> loadTemplates() async {
    if (_disposed) {
      return;
    }
    final requestId = ++_templateListRequestId;
    _isLoadingTemplates = true;
    _templateErrorMessage = null;
    _safeNotify();

    try {
      final results = await Future.wait<Object>(<Future<Object>>[
        _api.listTemplateSuggestions(page: 1, pageSize: 20),
        _api.listTemplates(page: 1, pageSize: 100),
      ]);
      if (_disposed || requestId != _templateListRequestId) {
        return;
      }
      _templateSuggestions = List<TransactionTemplate>.unmodifiable(
        results[0] as List<TransactionTemplate>,
      );
      _templates = List<TransactionTemplate>.unmodifiable(
        results[1] as List<TransactionTemplate>,
      );
    } catch (error) {
      if (_disposed || requestId != _templateListRequestId) {
        return;
      }
      _templateErrorMessage = formatApiErrorMessage(error);
    } finally {
      if (!_disposed && requestId == _templateListRequestId) {
        _isLoadingTemplates = false;
        _safeNotify();
      }
    }
  }

  Future<void> loadExpenses({int page = 1}) async {
    if (_disposed || page < 1) {
      return;
    }
    final requestId = ++_expenseListRequestId;
    _isLoadingExpenses = true;
    _expenseErrorMessage = null;
    _safeNotify();

    try {
      final batch = await _api.listExpenses(
        periodId: _selectedPeriodId,
        startDate: _startDate,
        endDate: _endDate,
        page: page,
        pageSize: kTransactionsPageSize,
      );
      if (_disposed || requestId != _expenseListRequestId) {
        return;
      }
      if (page == 1) {
        _expenses = _deduplicateById(batch, (item) => item.id);
      } else {
        _expenses = _deduplicateById(<ExpenseTransaction>[
          ..._expenses,
          ...batch,
        ], (item) => item.id);
      }
      _expensePage = page;
      _hasMoreExpenses = batch.length == kTransactionsPageSize;
    } catch (error) {
      if (_disposed || requestId != _expenseListRequestId) {
        return;
      }
      // Preserve existing loaded items, page index, and hasMore on failure.
      _expenseErrorMessage = formatApiErrorMessage(error);
    } finally {
      if (!_disposed && requestId == _expenseListRequestId) {
        _isLoadingExpenses = false;
        _safeNotify();
      }
    }
  }

  Future<void> loadNextExpensesPage() async {
    if (_disposed || _isLoadingExpenses || !_hasMoreExpenses) {
      return;
    }
    await loadExpenses(page: _expensePage + 1);
  }

  Future<void> loadIncomes({int page = 1}) async {
    if (_disposed || page < 1) {
      return;
    }
    final requestId = ++_incomeListRequestId;
    _isLoadingIncomes = true;
    _incomeErrorMessage = null;
    _safeNotify();

    try {
      final batch = await _api.listIncomes(
        periodId: _selectedPeriodId,
        startDate: _startDate,
        endDate: _endDate,
        page: page,
        pageSize: kTransactionsPageSize,
      );
      if (_disposed || requestId != _incomeListRequestId) {
        return;
      }
      if (page == 1) {
        _incomes = _deduplicateById(batch, (item) => item.id);
      } else {
        _incomes = _deduplicateById(<IncomeTransaction>[
          ..._incomes,
          ...batch,
        ], (item) => item.id);
      }
      _incomePage = page;
      _hasMoreIncomes = batch.length == kTransactionsPageSize;
    } catch (error) {
      if (_disposed || requestId != _incomeListRequestId) {
        return;
      }
      // Preserve existing loaded items, page index, and hasMore on failure.
      _incomeErrorMessage = formatApiErrorMessage(error);
    } finally {
      if (!_disposed && requestId == _incomeListRequestId) {
        _isLoadingIncomes = false;
        _safeNotify();
      }
    }
  }

  Future<void> loadNextIncomesPage() async {
    if (_disposed || _isLoadingIncomes || !_hasMoreIncomes) {
      return;
    }
    await loadIncomes(page: _incomePage + 1);
  }

  /// Applies period/date filters atomically, resetting both pagination streams
  /// to page 1 and clearing stale entries from previous filter configurations.
  Future<bool> applyFilters({
    String? periodId,
    String? startDate,
    String? endDate,
  }) async {
    if (_disposed) {
      return false;
    }
    final normalizedPeriodId = periodId?.trim().isEmpty == true
        ? null
        : periodId?.trim();
    final normalizedStart = startDate?.trim().isEmpty == true
        ? null
        : startDate?.trim();
    final normalizedEnd = endDate?.trim().isEmpty == true
        ? null
        : endDate?.trim();

    DateTime? parsedStart;
    if (normalizedStart != null) {
      parsedStart = _parseIsoDate(normalizedStart);
      if (parsedStart == null) {
        _mutationErrorMessage =
            'Tanggal mulai filter harus berformat YYYY-MM-DD.';
        _safeNotify();
        return false;
      }
    }

    DateTime? parsedEnd;
    if (normalizedEnd != null) {
      parsedEnd = _parseIsoDate(normalizedEnd);
      if (parsedEnd == null) {
        _mutationErrorMessage =
            'Tanggal selesai filter harus berformat YYYY-MM-DD.';
        _safeNotify();
        return false;
      }
    }

    if (parsedStart != null &&
        parsedEnd != null &&
        parsedEnd.isBefore(parsedStart)) {
      _mutationErrorMessage =
          'Tanggal selesai filter tidak boleh lebih awal dari tanggal mulai.';
      _safeNotify();
      return false;
    }

    _selectedPeriodId = normalizedPeriodId;
    _startDate = normalizedStart;
    _endDate = normalizedEnd;
    _mutationErrorMessage = null;

    // Synchronously reset pagination and clear old-filter entries before load.
    _expenses = const <ExpenseTransaction>[];
    _expensePage = 1;
    _hasMoreExpenses = false;
    _expenseErrorMessage = null;

    _incomes = const <IncomeTransaction>[];
    _incomePage = 1;
    _hasMoreIncomes = false;
    _incomeErrorMessage = null;

    _safeNotify();

    await Future.wait<void>(<Future<void>>[
      loadExpenses(page: 1),
      loadIncomes(page: 1),
    ]);
    return true;
  }

  /// Prefills Quick Add state from a template suggestion without any HTTP call.
  TemplatePrefill selectTemplateSuggestion(TransactionTemplate template) {
    _selectedTemplateId = template.id;
    _selectedTemplateCategoryId = template.categoryId;
    _selectedTemplateName = template.name;
    _mutationErrorMessage = null;
    _safeNotify();
    return (
      templateId: template.id,
      templateName: template.name,
      categoryId: template.categoryId,
      suggestedAmount: template.suggestedAmount,
    );
  }

  void handleQuickAddCategoryChanged(String? categoryId) {
    if (_selectedTemplateCategoryId != null &&
        categoryId != _selectedTemplateCategoryId) {
      clearTemplateSelection();
    }
  }

  void clearTemplateSelection() {
    if (_selectedTemplateId == null &&
        _selectedTemplateCategoryId == null &&
        _selectedTemplateName == null) {
      return;
    }
    _selectedTemplateId = null;
    _selectedTemplateCategoryId = null;
    _selectedTemplateName = null;
    _safeNotify();
  }

  String? _validateOptionalText(String? raw, {required String fieldLabel}) {
    if (raw == null) {
      return null;
    }
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    if (trimmed.length > _kMaxNoteLength) {
      throw ArgumentError('$fieldLabel maksimal $_kMaxNoteLength karakter.');
    }
    return trimmed;
  }

  Future<bool> submitQuickExpense({
    required String periodId,
    required String categoryId,
    required String amountInput,
    required String transactionDate,
    String? description,
    String? templateId,
  }) async {
    if (_disposed || _isSubmitting) {
      return false;
    }

    final amount = RupiahFormatter.parse(amountInput);
    if (amount == null) {
      _mutationErrorMessage = 'Masukkan nominal pengeluaran berupa angka Rupiah bulat lebih dari Rp0.';
      _mutationSuccessMessage = null;
      _safeNotify();
      return false;
    }

    if (periodId.trim().isEmpty) {
      _mutationErrorMessage = 'Pilih periode keuangan terlebih dahulu.';
      _mutationSuccessMessage = null;
      _safeNotify();
      return false;
    }

    final categoryError = _validateCategoryForType(
      categoryId,
      CategoryTransactionType.expense,
    );
    if (categoryError != null) {
      _mutationErrorMessage = categoryError;
      _mutationSuccessMessage = null;
      _safeNotify();
      return false;
    }

    final parsedDate = _parseIsoDate(transactionDate);
    if (parsedDate == null) {
      _mutationErrorMessage = 'Tanggal transaksi harus berformat YYYY-MM-DD.';
      _mutationSuccessMessage = null;
      _safeNotify();
      return false;
    }
    final todayDate = _parseIsoDate(todayJakartaDate());
    if (todayDate != null && parsedDate.isAfter(todayDate)) {
      _mutationErrorMessage =
          'Tanggal transaksi tidak boleh melebihi hari ini.';
      _mutationSuccessMessage = null;
      _safeNotify();
      return false;
    }

    final String? normalizedDescription;
    try {
      normalizedDescription = _validateOptionalText(
        description,
        fieldLabel: 'Catatan',
      );
    } on ArgumentError catch (error) {
      _mutationErrorMessage = error.message.toString();
      _mutationSuccessMessage = null;
      _safeNotify();
      return false;
    }

    final effectiveTemplateId = templateId ?? _selectedTemplateId;

    _isSubmitting = true;
    _mutationErrorMessage = null;
    _mutationSuccessMessage = null;
    _safeNotify();

    var persisted = false;
    try {
      await _api.createExpense(
        periodId: periodId.trim(),
        categoryId: categoryId.trim(),
        amount: amount,
        transactionDate: transactionDate.trim(),
        description: normalizedDescription,
        entryMode: 'QUICK_ADD',
        templateId: effectiveTemplateId,
      );
      persisted = true;
      if (_disposed) {
        return true;
      }
      _selectedTemplateId = null;
      _selectedTemplateCategoryId = null;
      _selectedTemplateName = null;
      _mutationSuccessMessage = 'Pengeluaran berhasil dicatat.';

      // Invalidate any older in-flight reads before reloading post-mutation data.
      _expenseListRequestId += 1;
      if (effectiveTemplateId != null) {
        _templateListRequestId += 1;
      }

      final reloads = <Future<void>>[
        loadExpenses(page: 1),
        if (effectiveTemplateId != null) loadTemplates(),
      ];
      await Future.wait<void>(reloads);
      return true;
    } catch (error) {
      if (persisted) {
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

  Future<bool> updateExpense({
    required String expenseId,
    required String periodId,
    required String categoryId,
    required String amountInput,
    required String transactionDate,
    String? note,
  }) async {
    if (_disposed || _isSubmitting) {
      return false;
    }

    final amount = RupiahFormatter.parse(amountInput);
    final parsedDate = _parseIsoDate(transactionDate);
    if (amount == null || periodId.trim().isEmpty || parsedDate == null) {
      _mutationErrorMessage =
          'Periksa kembali nominal (> Rp0), periode, kategori, dan tanggal.';
      _mutationSuccessMessage = null;
      _safeNotify();
      return false;
    }
    final todayDate = _parseIsoDate(todayJakartaDate());
    if (todayDate != null && parsedDate.isAfter(todayDate)) {
      _mutationErrorMessage =
          'Tanggal transaksi tidak boleh melebihi hari ini.';
      _mutationSuccessMessage = null;
      _safeNotify();
      return false;
    }

    final categoryError = _validateCategoryForType(
      categoryId,
      CategoryTransactionType.expense,
    );
    if (categoryError != null) {
      _mutationErrorMessage = categoryError;
      _mutationSuccessMessage = null;
      _safeNotify();
      return false;
    }

    final String? normalizedNote;
    try {
      normalizedNote = _validateOptionalText(note, fieldLabel: 'Catatan');
    } on ArgumentError catch (error) {
      _mutationErrorMessage = error.message.toString();
      _safeNotify();
      return false;
    }

    _isSubmitting = true;
    _mutationErrorMessage = null;
    _mutationSuccessMessage = null;
    _safeNotify();

    var persisted = false;
    try {
      await _api.updateExpense(
        expenseId: expenseId,
        periodId: periodId.trim(),
        categoryId: categoryId.trim(),
        amount: amount,
        transactionDate: transactionDate.trim(),
        note: normalizedNote,
      );
      persisted = true;
      if (_disposed) {
        return true;
      }
      _mutationSuccessMessage = 'Pengeluaran berhasil diperbarui.';
      _expenseListRequestId += 1;
      await loadExpenses(page: 1);
      return true;
    } catch (error) {
      if (persisted) {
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

  Future<bool> deleteExpense(String expenseId) async {
    if (_disposed || _isSubmitting) {
      return false;
    }
    _isSubmitting = true;
    _mutationErrorMessage = null;
    _mutationSuccessMessage = null;
    _safeNotify();

    var persisted = false;
    try {
      await _api.deleteExpense(expenseId);
      persisted = true;
      if (_disposed) {
        return true;
      }
      _mutationSuccessMessage = 'Pengeluaran berhasil dihapus.';
      _expenseListRequestId += 1;
      await loadExpenses(page: 1);
      return true;
    } catch (error) {
      if (persisted) {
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

  Future<bool> createIncome({
    required String periodId,
    required String categoryId,
    required String amountInput,
    required String transactionDate,
    String? note,
  }) async {
    if (_disposed || _isSubmitting) {
      return false;
    }

    final amount = RupiahFormatter.parse(amountInput);
    final parsedDate = _parseIsoDate(transactionDate);
    if (amount == null || periodId.trim().isEmpty || parsedDate == null) {
      _mutationErrorMessage =
          'Periksa kembali nominal (> Rp0), periode, kategori, dan tanggal.';
      _mutationSuccessMessage = null;
      _safeNotify();
      return false;
    }
    final todayDate = _parseIsoDate(todayJakartaDate());
    if (todayDate != null && parsedDate.isAfter(todayDate)) {
      _mutationErrorMessage =
          'Tanggal transaksi tidak boleh melebihi hari ini.';
      _mutationSuccessMessage = null;
      _safeNotify();
      return false;
    }

    final categoryError = _validateCategoryForType(
      categoryId,
      CategoryTransactionType.income,
    );
    if (categoryError != null) {
      _mutationErrorMessage = categoryError;
      _mutationSuccessMessage = null;
      _safeNotify();
      return false;
    }

    final String? normalizedNote;
    try {
      normalizedNote = _validateOptionalText(note, fieldLabel: 'Catatan');
    } on ArgumentError catch (error) {
      _mutationErrorMessage = error.message.toString();
      _safeNotify();
      return false;
    }

    _isSubmitting = true;
    _mutationErrorMessage = null;
    _mutationSuccessMessage = null;
    _safeNotify();

    var persisted = false;
    try {
      await _api.createIncome(
        periodId: periodId.trim(),
        categoryId: categoryId.trim(),
        amount: amount,
        transactionDate: transactionDate.trim(),
        note: normalizedNote,
      );
      persisted = true;
      if (_disposed) {
        return true;
      }
      _mutationSuccessMessage = 'Pemasukan berhasil dicatat.';
      _incomeListRequestId += 1;
      await loadIncomes(page: 1);
      return true;
    } catch (error) {
      if (persisted) {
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

  Future<bool> updateIncome({
    required String incomeId,
    required String periodId,
    required String categoryId,
    required String amountInput,
    required String transactionDate,
    String? note,
  }) async {
    if (_disposed || _isSubmitting) {
      return false;
    }

    final amount = RupiahFormatter.parse(amountInput);
    final parsedDate = _parseIsoDate(transactionDate);
    if (amount == null || periodId.trim().isEmpty || parsedDate == null) {
      _mutationErrorMessage =
          'Periksa kembali nominal (> Rp0), periode, kategori, dan tanggal.';
      _mutationSuccessMessage = null;
      _safeNotify();
      return false;
    }
    final todayDate = _parseIsoDate(todayJakartaDate());
    if (todayDate != null && parsedDate.isAfter(todayDate)) {
      _mutationErrorMessage =
          'Tanggal transaksi tidak boleh melebihi hari ini.';
      _mutationSuccessMessage = null;
      _safeNotify();
      return false;
    }

    final categoryError = _validateCategoryForType(
      categoryId,
      CategoryTransactionType.income,
    );
    if (categoryError != null) {
      _mutationErrorMessage = categoryError;
      _mutationSuccessMessage = null;
      _safeNotify();
      return false;
    }

    final String? normalizedNote;
    try {
      normalizedNote = _validateOptionalText(note, fieldLabel: 'Catatan');
    } on ArgumentError catch (error) {
      _mutationErrorMessage = error.message.toString();
      _safeNotify();
      return false;
    }

    _isSubmitting = true;
    _mutationErrorMessage = null;
    _mutationSuccessMessage = null;
    _safeNotify();

    var persisted = false;
    try {
      await _api.updateIncome(
        incomeId: incomeId,
        periodId: periodId.trim(),
        categoryId: categoryId.trim(),
        amount: amount,
        transactionDate: transactionDate.trim(),
        note: normalizedNote,
      );
      persisted = true;
      if (_disposed) {
        return true;
      }
      _mutationSuccessMessage = 'Pemasukan berhasil diperbarui.';
      _incomeListRequestId += 1;
      await loadIncomes(page: 1);
      return true;
    } catch (error) {
      if (persisted) {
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

  Future<bool> deleteIncome(String incomeId) async {
    if (_disposed || _isSubmitting) {
      return false;
    }
    _isSubmitting = true;
    _mutationErrorMessage = null;
    _mutationSuccessMessage = null;
    _safeNotify();

    var persisted = false;
    try {
      await _api.deleteIncome(incomeId);
      persisted = true;
      if (_disposed) {
        return true;
      }
      _mutationSuccessMessage = 'Pemasukan berhasil dihapus.';
      _incomeListRequestId += 1;
      await loadIncomes(page: 1);
      return true;
    } catch (error) {
      if (persisted) {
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

  Future<bool> createTemplate({
    required String name,
    required String categoryId,
    String? suggestedAmountInput,
  }) async {
    if (_disposed || _isSubmitting) {
      return false;
    }

    final trimmedName = name.trim();
    if (trimmedName.isEmpty ||
        trimmedName.length > _kMaxTemplateNameLength ||
        categoryId.trim().isEmpty) {
      _mutationErrorMessage =
          'Nama template (1–$_kMaxTemplateNameLength karakter) dan kategori '
          'pengeluaran wajib diisi.';
      _mutationSuccessMessage = null;
      _safeNotify();
      return false;
    }

    int? suggestedAmount;
    final trimmedAmount = suggestedAmountInput?.trim() ?? '';
    if (trimmedAmount.isNotEmpty) {
      suggestedAmount = RupiahFormatter.parse(trimmedAmount);
      if (suggestedAmount == null) {
        _mutationErrorMessage =
            'Nominal saran harus berupa angka Rupiah bulat lebih dari Rp0.';
        _mutationSuccessMessage = null;
        _safeNotify();
        return false;
      }
    }

    _isSubmitting = true;
    _mutationErrorMessage = null;
    _mutationSuccessMessage = null;
    _safeNotify();

    var persisted = false;
    try {
      await _api.createTemplate(
        name: trimmedName,
        categoryId: categoryId.trim(),
        suggestedAmount: suggestedAmount,
      );
      persisted = true;
      if (_disposed) {
        return true;
      }
      _mutationSuccessMessage = 'Template transaksi berhasil dibuat.';
      _templateListRequestId += 1;
      await loadTemplates();
      return true;
    } catch (error) {
      if (persisted) {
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

  Future<bool> updateTemplate({
    required String templateId,
    required String name,
    required String categoryId,
    String? suggestedAmountInput,
  }) async {
    if (_disposed || _isSubmitting) {
      return false;
    }

    final trimmedName = name.trim();
    if (trimmedName.isEmpty ||
        trimmedName.length > _kMaxTemplateNameLength ||
        categoryId.trim().isEmpty) {
      _mutationErrorMessage =
          'Nama template (1–$_kMaxTemplateNameLength karakter) dan kategori '
          'pengeluaran wajib diisi.';
      _mutationSuccessMessage = null;
      _safeNotify();
      return false;
    }

    // Backend PATCH /transaction-templates/{id} rejects explicit null for
    // suggested_amount, so blank input omits the field to preserve existing value.
    int? suggestedAmount;
    final trimmedAmount = suggestedAmountInput?.trim() ?? '';
    if (trimmedAmount.isNotEmpty) {
      suggestedAmount = RupiahFormatter.parse(trimmedAmount);
      if (suggestedAmount == null) {
        _mutationErrorMessage =
            'Nominal saran harus berupa angka Rupiah bulat lebih dari Rp0.';
        _mutationSuccessMessage = null;
        _safeNotify();
        return false;
      }
    }

    _isSubmitting = true;
    _mutationErrorMessage = null;
    _mutationSuccessMessage = null;
    _safeNotify();

    var persisted = false;
    try {
      await _api.updateTemplate(
        templateId: templateId,
        name: trimmedName,
        categoryId: categoryId.trim(),
        suggestedAmount: suggestedAmount,
      );
      persisted = true;
      if (_disposed) {
        return true;
      }
      _mutationSuccessMessage = 'Template transaksi berhasil diperbarui.';
      _templateListRequestId += 1;
      await loadTemplates();
      return true;
    } catch (error) {
      if (persisted) {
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

  Future<bool> deleteTemplate(String templateId) async {
    if (_disposed || _isSubmitting) {
      return false;
    }
    _isSubmitting = true;
    _mutationErrorMessage = null;
    _mutationSuccessMessage = null;
    _safeNotify();

    var persisted = false;
    try {
      await _api.deleteTemplate(templateId);
      persisted = true;
      if (_disposed) {
        return true;
      }
      if (_selectedTemplateId == templateId) {
        clearTemplateSelection();
      }
      _mutationSuccessMessage = 'Template transaksi berhasil dihapus.';
      _templateListRequestId += 1;
      await loadTemplates();
      return true;
    } catch (error) {
      if (persisted) {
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

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _referenceLoadId += 1;
    _expenseListRequestId += 1;
    _incomeListRequestId += 1;
    _templateListRequestId += 1;
    super.dispose();
  }
}
