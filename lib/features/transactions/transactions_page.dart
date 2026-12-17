import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/sakuva_theme.dart';
import '../../app/widgets/sakuva_ui.dart';
import '../../core/format/rupiah_formatter.dart';
import '../financial/data/sakuva_financial_api.dart';
import '../financial/models/financial_models.dart';
import 'transactions_controller.dart';
import 'widgets/sakuva_category_selector.dart';
import 'widgets/sakuva_quick_amount_presets.dart';
import 'widgets/sakuva_quick_date_selector.dart';
import 'widgets/sakuva_transaction_date_filter.dart';

enum _TransactionsTab { expenses, incomes, templates }

class TransactionsPage extends StatefulWidget {
  const TransactionsPage({
    super.key,
    required this.api,
    this.controller,
    this.now,
    this.onNavigateToQuickAdd,
  });

  final SakuvaFinancialApi api;
  final TransactionsController? controller;
  final DateTime Function()? now;
  final VoidCallback? onNavigateToQuickAdd;

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  TransactionsController? _ownedController;
  late TransactionsController _activeController;

  late final TextEditingController _startDateFilterController;
  late final TextEditingController _endDateFilterController;

  _TransactionsTab _selectedTab = _TransactionsTab.expenses;
  String? _filterPeriodId;
  bool _isDialogOpen = false;

  @override
  void initState() {
    super.initState();
    _initController();
    _startDateFilterController = TextEditingController(
      text: _activeController.startDate ?? '',
    );
    _endDateFilterController = TextEditingController(
      text: _activeController.endDate ?? '',
    );
    _filterPeriodId = _activeController.selectedPeriodId;
    _ensureInitialized();
  }

  void _initController() {
    if (widget.controller != null) {
      _ownedController = null;
      _activeController = widget.controller!;
    } else {
      _ownedController = TransactionsController(
        api: widget.api,
        now: widget.now,
      );
      _activeController = _ownedController!;
    }
  }

  void _ensureInitialized() {
    if (!_activeController.hasInitialized) {
      _activeController.loadInitial();
    }
  }

  @override
  void didUpdateWidget(covariant TransactionsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final controllerSwapped = widget.controller != oldWidget.controller;
    final ownedApiChanged =
        widget.controller == null && widget.api != oldWidget.api;

    if (controllerSwapped || ownedApiChanged) {
      _ownedController?.dispose();
      _ownedController = null;
      _initController();
      _ensureInitialized();
    }
  }

  @override
  void dispose() {
    _startDateFilterController.dispose();
    _endDateFilterController.dispose();
    _ownedController?.dispose();
    _ownedController = null;
    super.dispose();
  }

  void _goToQuickAdd() {
    if (widget.onNavigateToQuickAdd != null) {
      widget.onNavigateToQuickAdd!();
      return;
    }
    if (mounted) {
      context.go('/app/quick-add');
    }
  }

  Future<void> _applyFilters() async {
    await _activeController.applyFilters(
      periodId: _filterPeriodId,
      startDate: _startDateFilterController.text,
      endDate: _endDateFilterController.text,
    );
  }

  Future<void> _resetFilters() async {
    setState(() {
      _filterPeriodId = null;
      _startDateFilterController.clear();
      _endDateFilterController.clear();
    });
    await _activeController.applyFilters();
  }

  Future<void> _confirmAndDelete({
    required String title,
    required String content,
    required Future<bool> Function() onDelete,
  }) async {
    if (_isDialogOpen || _activeController.isSubmitting) {
      return;
    }
    _isDialogOpen = true;

    final bool? confirmed;
    try {
      confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) =>
            _ConfirmDeleteDialog(title: title, content: content),
      );
    } finally {
      _isDialogOpen = false;
    }
    if (confirmed == true && mounted) {
      await onDelete();
    }
  }

  Widget _collapsedDropdownText(String label) =>
      Text(label, maxLines: 1, overflow: TextOverflow.ellipsis);

  Future<void> _showIncomeDialog({IncomeTransaction? existing}) async {
    if (_isDialogOpen || _activeController.isSubmitting) {
      return;
    }
    final periods = _activeController.periods;
    if (periods.isEmpty) {
      return;
    }
    final incomeCategories = _activeController.activeIncomeCategories;
    final bool existingIsActiveIncome =
        existing != null &&
        incomeCategories.any((c) => c.id == existing.categoryId);
    final FinancialCategory? legacyCategory =
        existing != null && !existingIsActiveIncome
        ? _activeController.categoryById(existing.categoryId)
        : null;
    final String? legacyMissingCategoryId =
        existing != null && !existingIsActiveIncome && legacyCategory == null
        ? existing.categoryId
        : null;
    final initialPeriodId =
        existing?.periodId ??
        _activeController.resolveDefaultPeriod()?.id ??
        periods.first.id;
    final String? initialCategoryId = existing != null
        ? (existingIsActiveIncome ? existing.categoryId : null)
        : (incomeCategories.isNotEmpty ? incomeCategories.first.id : null);

    _isDialogOpen = true;
    final _IncomeDialogResult? result;
    try {
      result = await showDialog<_IncomeDialogResult>(
        context: context,
        builder: (dialogContext) => _IncomeDialog(
          isEditing: existing != null,
          periods: periods,
          categoriesProvider: () => _activeController.activeIncomeCategories,
          onRetryReferences: _activeController.loadReferences,
          initialAmountText: existing != null ? existing.amount.toString() : '',
          initialDateText:
              existing?.transactionDate ?? _activeController.todayJakartaDate(),
          todayIso: _activeController.todayJakartaDate(),
          initialNoteText: existing?.note ?? '',
          initialPeriodId: initialPeriodId,
          initialCategoryId: initialCategoryId,
          legacyCategory: legacyCategory,
          legacyMissingCategoryId: legacyMissingCategoryId,
        ),
      );
    } finally {
      _isDialogOpen = false;
    }

    if (result == null || !mounted) {
      return;
    }

    if (existing == null) {
      await _activeController.createIncome(
        periodId: result.periodId,
        categoryId: result.categoryId,
        amountInput: result.amountInput,
        transactionDate: result.transactionDate,
        note: result.note,
      );
    } else {
      await _activeController.updateIncome(
        incomeId: existing.id,
        periodId: result.periodId,
        categoryId: result.categoryId,
        amountInput: result.amountInput,
        transactionDate: result.transactionDate,
        note: result.note,
      );
    }
  }

  Future<void> _showEditExpenseDialog(ExpenseTransaction existing) async {
    if (_isDialogOpen || _activeController.isSubmitting) {
      return;
    }
    final periods = _activeController.periods;
    if (periods.isEmpty) {
      return;
    }
    final expenseCategories = _activeController.activeExpenseCategories;
    final bool existingIsActiveExpense = expenseCategories.any(
      (c) => c.id == existing.categoryId,
    );
    final FinancialCategory? legacyCategory = !existingIsActiveExpense
        ? _activeController.categoryById(existing.categoryId)
        : null;
    final String? legacyMissingCategoryId =
        !existingIsActiveExpense && legacyCategory == null
        ? existing.categoryId
        : null;

    _isDialogOpen = true;
    final _EditExpenseDialogResult? result;
    try {
      result = await showDialog<_EditExpenseDialogResult>(
        context: context,
        builder: (dialogContext) => _EditExpenseDialog(
          periods: periods,
          categoriesProvider: () => _activeController.activeExpenseCategories,
          onRetryReferences: _activeController.loadReferences,
          initialAmountText: existing.amount.toString(),
          initialDateText: existing.transactionDate,
          todayIso: _activeController.todayJakartaDate(),
          initialNoteText: existing.note ?? '',
          initialPeriodId: existing.periodId,
          initialCategoryId: existingIsActiveExpense
              ? existing.categoryId
              : null,
          legacyCategory: legacyCategory,
          legacyMissingCategoryId: legacyMissingCategoryId,
        ),
      );
    } finally {
      _isDialogOpen = false;
    }

    if (result == null || !mounted) {
      return;
    }

    await _activeController.updateExpense(
      expenseId: existing.id,
      periodId: result.periodId,
      categoryId: result.categoryId,
      amountInput: result.amountInput,
      transactionDate: result.transactionDate,
      note: result.note,
    );
  }

  Future<void> _showTemplateDialog({TransactionTemplate? existing}) async {
    if (_isDialogOpen || _activeController.isSubmitting) {
      return;
    }
    final expenseCategories = _activeController.activeExpenseCategories;
    if (expenseCategories.isEmpty) {
      return;
    }
    final bool existingIsActive =
        existing != null &&
        expenseCategories.any((c) => c.id == existing.categoryId);
    final FinancialCategory? legacyCategory =
        existing != null && !existingIsActive
        ? _activeController.categoryById(existing.categoryId)
        : null;
    final String? legacyMissingCategoryId =
        existing != null && !existingIsActive && legacyCategory == null
        ? existing.categoryId
        : null;

    _isDialogOpen = true;
    final _TemplateDialogResult? result;
    try {
      result = await showDialog<_TemplateDialogResult>(
        context: context,
        builder: (dialogContext) => _TemplateDialog(
          isEditing: existing != null,
          categories: expenseCategories,
          initialNameText: existing?.name ?? '',
          initialSuggestedAmountText:
              existing?.suggestedAmount?.toString() ?? '',
          initialCategoryId: existing != null
              ? (existingIsActive ? existing.categoryId : null)
              : expenseCategories.first.id,
          legacyCategory: legacyCategory,
          legacyMissingCategoryId: legacyMissingCategoryId,
        ),
      );
    } finally {
      _isDialogOpen = false;
    }

    if (result == null || !mounted) {
      return;
    }

    if (existing == null) {
      await _activeController.createTemplate(
        name: result.name,
        categoryId: result.categoryId,
        suggestedAmountInput: result.suggestedAmountInput,
      );
    } else {
      await _activeController.updateTemplate(
        templateId: existing.id,
        name: result.name,
        categoryId: result.categoryId,
        suggestedAmountInput: result.suggestedAmountInput,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: _activeController,
      builder: (context, _) {
        final int loadedIncomeTotal = _activeController.incomes.fold<int>(
          0,
          (sum, item) => sum + item.amount,
        );
        final int loadedExpenseTotal = _activeController.expenses.fold<int>(
          0,
          (sum, item) => sum + item.amount,
        );
        final semantic = SakuvaTheme.semanticOf(context);

        return SingleChildScrollView(
          child: SakuvaPageFrame(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      'Transaksi',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Catatan kecil, gambaran besar.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: SakuvaTheme.mutedForeground,
                      ),
                    ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      key: const Key('transactions_quick_add_cta'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(double.infinity, 44),
                      ),
                      onPressed: _goToQuickAdd,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Catat Cepat'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  key: const Key('transactions_summary_card'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: SakuvaTheme.surface,
                    borderRadius: BorderRadius.circular(
                      SakuvaTheme.radiusControl,
                    ),
                    border: Border.all(color: SakuvaTheme.border),
                  ),
                  child: IntrinsicHeight(
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Pemasukan',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: SakuvaTheme.mutedForeground,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 3),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  RupiahFormatter.format(loadedIncomeTotal),
                                  style: SakuvaTheme.tabularNumStyle(
                                    theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                    color: semantic.success,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        VerticalDivider(
                          width: 24,
                          thickness: 1,
                          color: semantic.border,
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Pengeluaran',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: SakuvaTheme.mutedForeground,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 3),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  RupiahFormatter.format(loadedExpenseTotal),
                                  style: SakuvaTheme.tabularNumStyle(
                                    theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SegmentedButton<_TransactionsTab>(
                  showSelectedIcon: false,
                  style: ButtonStyle(
                    padding: WidgetStateProperty.all(
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                    ),
                  ),
                  segments: const <ButtonSegment<_TransactionsTab>>[
                    ButtonSegment<_TransactionsTab>(
                      value: _TransactionsTab.expenses,
                      label: Text(
                        'Pengeluaran',
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ButtonSegment<_TransactionsTab>(
                      value: _TransactionsTab.incomes,
                      label: Text(
                        'Pemasukan',
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ButtonSegment<_TransactionsTab>(
                      value: _TransactionsTab.templates,
                      label: Text(
                        'Template',
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  selected: <_TransactionsTab>{_selectedTab},
                  onSelectionChanged: (selection) {
                    setState(() {
                      _selectedTab = selection.first;
                    });
                  },
                ),
                const SizedBox(height: 10),
                if (_activeController.mutationErrorMessage != null) ...<Widget>[
                  _TransactionsBanner(
                    message: _activeController.mutationErrorMessage!,
                    backgroundColor: colorScheme.errorContainer,
                    foregroundColor: colorScheme.onErrorContainer,
                  ),
                  const SizedBox(height: 10),
                ],
                if (_activeController.mutationSuccessMessage !=
                    null) ...<Widget>[
                  _TransactionsBanner(
                    message: _activeController.mutationSuccessMessage!,
                    backgroundColor: colorScheme.secondaryContainer,
                    foregroundColor: colorScheme.onSecondaryContainer,
                  ),
                  const SizedBox(height: 10),
                ],
                if (_selectedTab != _TransactionsTab.templates) ...<Widget>[
                  _buildFilterSection(context),
                  const SizedBox(height: 12),
                ],
                switch (_selectedTab) {
                  _TransactionsTab.expenses => _buildExpensesSection(context),
                  _TransactionsTab.incomes => _buildIncomesSection(context),
                  _TransactionsTab.templates => _buildTemplatesSection(context),
                },
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFilterSection(BuildContext context) {
    final periods = _activeController.periods;
    final periodFilterOptions = <({String? value, String label})>[
      (value: null, label: 'Semua Periode'),
      ...periods.map((period) => (value: period.id, label: period.name)),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: SakuvaTheme.border),
          bottom: BorderSide(color: SakuvaTheme.border),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          DropdownButtonFormField<String?>(
            key: const Key('transactions_filter_period'),
            initialValue:
                _filterPeriodId != null &&
                    periods.any((p) => p.id == _filterPeriodId)
                ? _filterPeriodId
                : null,
            isExpanded: true,
            isDense: true,
            decoration: InputDecoration(
              labelText: 'Filter Periode',
              filled: true,
              fillColor: SakuvaTheme.surface,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(SakuvaTheme.radiusControl),
                borderSide: const BorderSide(color: SakuvaTheme.border),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(SakuvaTheme.radiusControl),
              ),
            ),
            selectedItemBuilder: (context) => periodFilterOptions
                .map((option) => _collapsedDropdownText(option.label))
                .toList(),
            items: periodFilterOptions
                .map(
                  (option) => DropdownMenuItem<String?>(
                    value: option.value,
                    child: Text(option.label),
                  ),
                )
                .toList(),
            onChanged: (value) {
              setState(() {
                _filterPeriodId = value;
              });
            },
          ),
          const SizedBox(height: 6),
          SakuvaTransactionDateFilter(
            key: const Key('transactions_date_filter'),
            startController: _startDateFilterController,
            endController: _endDateFilterController,
            todayIso: _activeController.todayJakartaDate(),
            enabled: !_activeController.isSubmitting,
            onApply: _applyFilters,
            onReset: _resetFilters,
          ),
        ],
      ),
    );
  }

  Widget _buildExpensesSection(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final expenses = _activeController.expenses;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (_activeController.expenseErrorMessage != null) ...<Widget>[
          _TransactionsBanner(
            message: _activeController.expenseErrorMessage!,
            backgroundColor: colorScheme.errorContainer,
            foregroundColor: colorScheme.onErrorContainer,
          ),
          const SizedBox(height: 12),
        ],
        if (_activeController.isLoadingExpenses && expenses.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
          )
        else if (expenses.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: SakuvaTheme.surface,
              borderRadius: BorderRadius.circular(SakuvaTheme.radiusControl),
              border: Border.all(color: SakuvaTheme.border),
            ),
            child: Text(
              'Belum ada catatan pengeluaran pada filter ini.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: SakuvaTheme.mutedForeground,
              ),
            ),
          )
        else
          DecoratedBox(
            decoration: BoxDecoration(
              color: SakuvaTheme.surface,
              borderRadius: BorderRadius.circular(SakuvaTheme.radiusControl),
              border: Border.all(color: SakuvaTheme.border),
            ),
            child: Column(
              children: expenses.asMap().entries.map((entry) {
                final int index = entry.key;
                final ExpenseTransaction expense = entry.value;
                final bool isLast = index == expenses.length - 1;
                final categoryName = _activeController.categoryNameById(
                  expense.categoryId,
                );
                final hasNote =
                    expense.note != null && expense.note!.isNotEmpty;
                return Container(
                  padding: const EdgeInsets.fromLTRB(14, 12, 8, 6),
                  decoration: isLast
                      ? null
                      : const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: SakuvaTheme.border),
                          ),
                        ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: <Widget>[
                          SakuvaCategoryAvatar(
                            categoryName: categoryName,
                            size: 36,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  hasNote ? expense.note! : categoryName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$categoryName • ${expense.transactionDate}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: SakuvaTheme.mutedForeground,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Text(
                              RupiahFormatter.format(expense.amount),
                              style: SakuvaTheme.tabularNumStyle(
                                theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: <Widget>[
                          IconButton(
                            tooltip: 'Edit pengeluaran',
                            color: SakuvaTheme.mutedForeground,
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(
                              minWidth: 44,
                              minHeight: 44,
                            ),
                            onPressed: _activeController.isSubmitting
                                ? null
                                : () => _showEditExpenseDialog(expense),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                          ),
                          IconButton(
                            tooltip: 'Hapus pengeluaran',
                            color: SakuvaTheme.mutedForeground,
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(
                              minWidth: 44,
                              minHeight: 44,
                            ),
                            onPressed: _activeController.isSubmitting
                                ? null
                                : () => _confirmAndDelete(
                                    title: 'Hapus Pengeluaran',
                                    content:
                                        'Catatan pengeluaran ${RupiahFormatter.format(expense.amount)} akan dihapus.',
                                    onDelete: () => _activeController
                                        .deleteExpense(expense.id),
                                  ),
                            icon: const Icon(Icons.delete_outline, size: 18),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        if (_activeController.hasMoreExpenses) ...<Widget>[
          const SizedBox(height: 10),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
            ),
            onPressed: _activeController.isLoadingExpenses
                ? null
                : _activeController.loadNextExpensesPage,
            child: _activeController.isLoadingExpenses
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Muat Lebih Banyak Pengeluaran'),
          ),
        ],
      ],
    );
  }

  Widget _buildIncomesSection(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final incomes = _activeController.incomes;
    final hasPeriods = _activeController.periods.isNotEmpty;
    final hasIncomeCategories =
        _activeController.activeIncomeCategories.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        FilledButton.icon(
          key: const Key('transactions_add_income'),
          style: FilledButton.styleFrom(
            minimumSize: const Size(double.infinity, 46),
          ),
          onPressed: hasPeriods && !_activeController.isSubmitting
              ? () => _showIncomeDialog()
              : null,
          icon: const Icon(Icons.add_rounded, size: 19),
          label: const Text('Catat Pemasukan'),
        ),
        if (hasPeriods &&
            !hasIncomeCategories &&
            !_activeController.isLoadingReferences) ...<Widget>[
          const SizedBox(height: 10),
          _TransactionsBanner(
            message: 'Belum ada kategori pemasukan aktif yang termuat. Ketuk Catat Pemasukan lalu muat ulang kategori.',
            backgroundColor: SakuvaTheme.semanticOf(context).warningSoft,
            foregroundColor: SakuvaTheme.semanticOf(context)
                .warningSoftForeground,
          ),
        ],
        const SizedBox(height: 12),
        if (_activeController.incomeErrorMessage != null) ...<Widget>[
          _TransactionsBanner(
            message: _activeController.incomeErrorMessage!,
            backgroundColor: colorScheme.errorContainer,
            foregroundColor: colorScheme.onErrorContainer,
          ),
          const SizedBox(height: 12),
        ],
        if (_activeController.isLoadingIncomes && incomes.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
          )
        else if (incomes.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: SakuvaTheme.surface,
              borderRadius: BorderRadius.circular(SakuvaTheme.radiusControl),
              border: Border.all(color: SakuvaTheme.border),
            ),
            child: Text(
              'Belum ada catatan pemasukan pada filter ini.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: SakuvaTheme.mutedForeground,
              ),
            ),
          )
        else
          DecoratedBox(
            decoration: BoxDecoration(
              color: SakuvaTheme.surface,
              borderRadius: BorderRadius.circular(SakuvaTheme.radiusControl),
              border: Border.all(color: SakuvaTheme.border),
            ),
            child: Column(
              children: incomes.asMap().entries.map((entry) {
                final int index = entry.key;
                final IncomeTransaction income = entry.value;
                final bool isLast = index == incomes.length - 1;
                final categoryName = _activeController.categoryNameById(
                  income.categoryId,
                );
                final hasNote = income.note != null && income.note!.isNotEmpty;
                final semantic = SakuvaTheme.semanticOf(context);
                return Container(
                  padding: const EdgeInsets.fromLTRB(14, 12, 8, 6),
                  decoration: isLast
                      ? null
                      : const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: SakuvaTheme.border),
                          ),
                        ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: <Widget>[
                          SakuvaCategoryAvatar(
                            categoryName: categoryName,
                            isIncome: true,
                            size: 36,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  hasNote ? income.note! : categoryName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$categoryName • ${income.transactionDate}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: SakuvaTheme.mutedForeground,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Text(
                              RupiahFormatter.format(
                                income.amount,
                                showPlus: true,
                              ),
                              style: SakuvaTheme.tabularNumStyle(
                                theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                                color: semantic.success,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: <Widget>[
                          IconButton(
                            tooltip: 'Edit pemasukan',
                            color: SakuvaTheme.mutedForeground,
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(
                              minWidth: 44,
                              minHeight: 44,
                            ),
                            onPressed: _activeController.isSubmitting
                                ? null
                                : () => _showIncomeDialog(existing: income),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                          ),
                          IconButton(
                            tooltip: 'Hapus pemasukan',
                            color: SakuvaTheme.mutedForeground,
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(
                              minWidth: 44,
                              minHeight: 44,
                            ),
                            onPressed: _activeController.isSubmitting
                                ? null
                                : () => _confirmAndDelete(
                                    title: 'Hapus Pemasukan',
                                    content:
                                        'Catatan pemasukan ${RupiahFormatter.format(income.amount)} akan dihapus.',
                                    onDelete: () => _activeController
                                        .deleteIncome(income.id),
                                  ),
                            icon: const Icon(Icons.delete_outline, size: 18),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        if (_activeController.hasMoreIncomes) ...<Widget>[
          const SizedBox(height: 10),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
            ),
            onPressed: _activeController.isLoadingIncomes
                ? null
                : _activeController.loadNextIncomesPage,
            child: _activeController.isLoadingIncomes
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Muat Lebih Banyak Pemasukan'),
          ),
        ],
      ],
    );
  }

  Widget _buildTemplatesSection(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final templates = _activeController.templates;
    final canCreate = _activeController.activeExpenseCategories.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        FilledButton.icon(
          key: const Key('transactions_add_template'),
          style: FilledButton.styleFrom(
            minimumSize: const Size(double.infinity, 46),
          ),
          onPressed: canCreate && !_activeController.isSubmitting
              ? () => _showTemplateDialog()
              : null,
          icon: const Icon(Icons.bookmark_add_outlined, size: 19),
          label: const Text('Buat Template Transaksi'),
        ),
        const SizedBox(height: 12),
        if (_activeController.templateErrorMessage != null) ...<Widget>[
          _TransactionsBanner(
            message: _activeController.templateErrorMessage!,
            backgroundColor: colorScheme.errorContainer,
            foregroundColor: colorScheme.onErrorContainer,
          ),
          const SizedBox(height: 12),
        ],
        if (_activeController.isLoadingTemplates && templates.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
          )
        else if (templates.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: SakuvaTheme.surface,
              borderRadius: BorderRadius.circular(SakuvaTheme.radiusControl),
              border: Border.all(color: SakuvaTheme.border),
            ),
            child: Text(
              'Belum ada template. Template membantu mengisi form Catat '
              'Cepat tanpa menyimpan transaksi otomatis.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: SakuvaTheme.mutedForeground,
              ),
            ),
          )
        else
          DecoratedBox(
            decoration: BoxDecoration(
              color: SakuvaTheme.surface,
              borderRadius: BorderRadius.circular(SakuvaTheme.radiusControl),
              border: Border.all(color: SakuvaTheme.border),
            ),
            child: Column(
              children: templates.asMap().entries.map((entry) {
                final int index = entry.key;
                final TransactionTemplate template = entry.value;
                final bool isLast = index == templates.length - 1;
                final categoryName = _activeController.categoryNameById(
                  template.categoryId,
                );
                final suggestedLabel = template.suggestedAmount != null
                    ? RupiahFormatter.format(template.suggestedAmount!)
                    : 'Nominal fleksibel';
                return Container(
                  decoration: isLast
                      ? null
                      : const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: SakuvaTheme.border),
                          ),
                        ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.fromLTRB(14, 4, 6, 4),
                    title: Text(
                      template.name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      '$categoryName • $suggestedLabel • Dipakai ${template.useCount}x',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: SakuvaTheme.mutedForeground,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        IconButton(
                          tooltip: 'Edit template',
                          color: SakuvaTheme.mutedForeground,
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                          onPressed: _activeController.isSubmitting
                              ? null
                              : () => _showTemplateDialog(existing: template),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                        ),
                        IconButton(
                          tooltip: 'Hapus template',
                          color: SakuvaTheme.mutedForeground,
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                          onPressed: _activeController.isSubmitting
                              ? null
                              : () => _confirmAndDelete(
                                  title: 'Hapus Template',
                                  content:
                                      'Template "${template.name}" akan dihapus.',
                                  onDelete: () => _activeController
                                      .deleteTemplate(template.id),
                                ),
                          icon: const Icon(Icons.delete_outline, size: 18),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }
}

class _ConfirmDeleteDialog extends StatefulWidget {
  const _ConfirmDeleteDialog({required this.title, required this.content});

  final String title;
  final String content;

  @override
  State<_ConfirmDeleteDialog> createState() => _ConfirmDeleteDialogState();
}

class _ConfirmDeleteDialogState extends State<_ConfirmDeleteDialog> {
  bool _isClosing = false;

  void _close(bool confirmed) {
    if (_isClosing) {
      return;
    }
    setState(() {
      _isClosing = true;
    });
    Navigator.of(context).pop(confirmed);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Text(widget.content),
      actions: <Widget>[
        TextButton(
          style: TextButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: _isClosing ? null : () => _close(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: _isClosing ? null : () => _close(true),
          child: const Text('Hapus'),
        ),
      ],
    );
  }
}

final class _IncomeDialogResult {
  const _IncomeDialogResult({
    required this.periodId,
    required this.categoryId,
    required this.amountInput,
    required this.transactionDate,
    required this.note,
  });

  final String periodId;
  final String categoryId;
  final String amountInput;
  final String transactionDate;
  final String note;
}

class _IncomeDialog extends StatefulWidget {
  const _IncomeDialog({
    required this.isEditing,
    required this.periods,
    required this.categoriesProvider,
    required this.onRetryReferences,
    required this.initialAmountText,
    required this.initialDateText,
    required this.todayIso,
    required this.initialNoteText,
    required this.initialPeriodId,
    required this.initialCategoryId,
    required this.legacyCategory,
    required this.legacyMissingCategoryId,
  });

  final bool isEditing;
  final List<FinancialPeriod> periods;
  final List<FinancialCategory> Function() categoriesProvider;
  final Future<void> Function() onRetryReferences;
  final String initialAmountText;
  final String initialDateText;
  final String todayIso;
  final String initialNoteText;
  final String initialPeriodId;
  final String? initialCategoryId;
  final FinancialCategory? legacyCategory;
  final String? legacyMissingCategoryId;

  @override
  State<_IncomeDialog> createState() => _IncomeDialogState();
}

class _IncomeDialogState extends State<_IncomeDialog> {
  late final TextEditingController _amountCtrl;
  late final TextEditingController _dateCtrl;
  late final TextEditingController _noteCtrl;
  late String _periodId;
  String? _categoryId;
  String? _categoryError;
  bool _isRetrying = false;
  bool _isClosing = false;

  @override
  void initState() {
    super.initState();
    _amountCtrl = TextEditingController(text: widget.initialAmountText);
    _dateCtrl = TextEditingController(text: widget.initialDateText);
    _noteCtrl = TextEditingController(text: widget.initialNoteText);
    _periodId = widget.initialPeriodId;
    _categoryId = widget.initialCategoryId;
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _dateCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleRetry() async {
    if (_isRetrying || _isClosing) {
      return;
    }
    setState(() {
      _isRetrying = true;
    });
    try {
      await widget.onRetryReferences();
    } finally {
      if (mounted && !_isClosing) {
        setState(() {
          _isRetrying = false;
          final refreshed = widget.categoriesProvider();
          if (_categoryId == null && refreshed.isNotEmpty) {
            _categoryId = refreshed.first.id;
            _categoryError = null;
          }
        });
      }
    }
  }

  void _cancel() {
    if (_isClosing) {
      return;
    }
    setState(() {
      _isClosing = true;
    });
    Navigator.of(context).pop();
  }

  void _submit() {
    if (_isClosing) {
      return;
    }
    final currentIncomeCategories = widget.categoriesProvider();
    final valid =
        _categoryId != null &&
        currentIncomeCategories.any((c) => c.id == _categoryId);
    if (!valid) {
      setState(() {
        _categoryError = 'Pilih kategori pemasukan aktif terlebih dahulu.';
      });
      return;
    }
    final effectivePeriodId = widget.periods.any((p) => p.id == _periodId)
        ? _periodId
        : widget.periods.first.id;
    setState(() {
      _categoryError = null;
      _isClosing = true;
    });
    Navigator.of(context).pop(
      _IncomeDialogResult(
        periodId: effectivePeriodId,
        categoryId: _categoryId!,
        amountInput: _amountCtrl.text,
        transactionDate: _dateCtrl.text,
        note: _noteCtrl.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentIncomeCategories = widget.categoriesProvider();
    final effectivePeriodId = widget.periods.any((p) => p.id == _periodId)
        ? _periodId
        : widget.periods.first.id;

    return AlertDialog(
      title: Text(widget.isEditing ? 'Edit Pemasukan' : 'Tambah Pemasukan'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TextField(
              key: const Key('income_dialog_amount'),
              controller: _amountCtrl,
              enabled: !_isClosing,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Nominal (Rupiah)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            SakuvaQuickAmountPresets(
              key: const Key('income_dialog_amount_presets'),
              amountController: _amountCtrl,
              keyPrefix: 'income_dialog_amount_preset',
              enabled: !_isClosing,
            ),
            const SizedBox(height: 14),
            SakuvaCategorySelector(
              key: const Key('income_dialog_category'),
              keyPrefix: 'income_dialog_cat',
              transactionType: CategoryTransactionType.income,
              categories: currentIncomeCategories,
              selectedCategoryId: _categoryId,
              isLoading: _isRetrying,
              enabled: !_isClosing && !_isRetrying,
              legacyCategory: widget.legacyCategory,
              legacyMissingCategoryId: widget.legacyMissingCategoryId,
              errorText: _categoryError,
              onRetry: _handleRetry,
              onChanged: (value) {
                if (_isClosing) {
                  return;
                }
                setState(() {
                  _categoryId = value;
                  _categoryError = null;
                });
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              key: ValueKey<String>('income_dialog_period_$effectivePeriodId'),
              initialValue: effectivePeriodId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Periode',
                border: OutlineInputBorder(),
              ),
              selectedItemBuilder: (context) => widget.periods
                  .map(
                    (p) => Text(
                      p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  )
                  .toList(),
              items: widget.periods
                  .map(
                    (p) => DropdownMenuItem<String>(
                      value: p.id,
                      child: Text(p.name),
                    ),
                  )
                  .toList(),
              onChanged: _isClosing
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() => _periodId = value);
                      }
                    },
            ),
            const SizedBox(height: 12),
            SakuvaQuickDateSelector(
              key: const Key('income_dialog_date_selector'),
              controller: _dateCtrl,
              todayIso: widget.todayIso,
              textFieldKey: const Key('income_dialog_date'),
              keyPrefix: 'income_dialog_date_preset',
              labelText: 'Tanggal (YYYY-MM-DD)',
              enabled: !_isClosing,
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('income_dialog_note'),
              controller: _noteCtrl,
              enabled: !_isClosing,
              decoration: const InputDecoration(
                labelText: 'Catatan (Opsional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          key: const Key('income_dialog_cancel'),
          style: TextButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: _isClosing ? null : _cancel,
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('income_dialog_submit'),
          style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: _isClosing ? null : _submit,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

final class _EditExpenseDialogResult {
  const _EditExpenseDialogResult({
    required this.periodId,
    required this.categoryId,
    required this.amountInput,
    required this.transactionDate,
    required this.note,
  });

  final String periodId;
  final String categoryId;
  final String amountInput;
  final String transactionDate;
  final String note;
}

class _EditExpenseDialog extends StatefulWidget {
  const _EditExpenseDialog({
    required this.periods,
    required this.categoriesProvider,
    required this.onRetryReferences,
    required this.initialAmountText,
    required this.initialDateText,
    required this.todayIso,
    required this.initialNoteText,
    required this.initialPeriodId,
    required this.initialCategoryId,
    required this.legacyCategory,
    required this.legacyMissingCategoryId,
  });

  final List<FinancialPeriod> periods;
  final List<FinancialCategory> Function() categoriesProvider;
  final Future<void> Function() onRetryReferences;
  final String initialAmountText;
  final String initialDateText;
  final String todayIso;
  final String initialNoteText;
  final String initialPeriodId;
  final String? initialCategoryId;
  final FinancialCategory? legacyCategory;
  final String? legacyMissingCategoryId;

  @override
  State<_EditExpenseDialog> createState() => _EditExpenseDialogState();
}

class _EditExpenseDialogState extends State<_EditExpenseDialog> {
  late final TextEditingController _amountCtrl;
  late final TextEditingController _dateCtrl;
  late final TextEditingController _noteCtrl;
  late String _periodId;
  String? _categoryId;
  String? _categoryError;
  bool _isRetrying = false;
  bool _isClosing = false;

  @override
  void initState() {
    super.initState();
    _amountCtrl = TextEditingController(text: widget.initialAmountText);
    _dateCtrl = TextEditingController(text: widget.initialDateText);
    _noteCtrl = TextEditingController(text: widget.initialNoteText);
    _periodId = widget.initialPeriodId;
    _categoryId = widget.initialCategoryId;
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _dateCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleRetry() async {
    if (_isRetrying || _isClosing) {
      return;
    }
    setState(() {
      _isRetrying = true;
    });
    try {
      await widget.onRetryReferences();
    } finally {
      if (mounted && !_isClosing) {
        setState(() {
          _isRetrying = false;
        });
      }
    }
  }

  void _cancel() {
    if (_isClosing) {
      return;
    }
    setState(() {
      _isClosing = true;
    });
    Navigator.of(context).pop();
  }

  void _submit() {
    if (_isClosing) {
      return;
    }
    final currentExpenseCategories = widget.categoriesProvider();
    final valid =
        _categoryId != null &&
        currentExpenseCategories.any((c) => c.id == _categoryId);
    if (!valid) {
      setState(() {
        _categoryError = 'Pilih kategori pengeluaran aktif terlebih dahulu.';
      });
      return;
    }
    final effectivePeriodId = widget.periods.any((p) => p.id == _periodId)
        ? _periodId
        : widget.periods.first.id;
    setState(() {
      _categoryError = null;
      _isClosing = true;
    });
    Navigator.of(context).pop(
      _EditExpenseDialogResult(
        periodId: effectivePeriodId,
        categoryId: _categoryId!,
        amountInput: _amountCtrl.text,
        transactionDate: _dateCtrl.text,
        note: _noteCtrl.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentExpenseCategories = widget.categoriesProvider();
    final effectivePeriodId = widget.periods.any((p) => p.id == _periodId)
        ? _periodId
        : widget.periods.first.id;

    return AlertDialog(
      title: const Text('Edit Pengeluaran'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TextField(
              key: const Key('expense_dialog_amount'),
              controller: _amountCtrl,
              enabled: !_isClosing,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Nominal (Rupiah)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            SakuvaQuickAmountPresets(
              key: const Key('expense_dialog_amount_presets'),
              amountController: _amountCtrl,
              keyPrefix: 'expense_dialog_amount_preset',
              enabled: !_isClosing,
            ),
            const SizedBox(height: 14),
            SakuvaCategorySelector(
              key: const Key('expense_dialog_category'),
              keyPrefix: 'expense_dialog_cat',
              transactionType: CategoryTransactionType.expense,
              categories: currentExpenseCategories,
              selectedCategoryId: _categoryId,
              isLoading: _isRetrying,
              enabled: !_isClosing && !_isRetrying,
              legacyCategory: widget.legacyCategory,
              legacyMissingCategoryId: widget.legacyMissingCategoryId,
              errorText: _categoryError,
              onRetry: _handleRetry,
              onChanged: (value) {
                if (_isClosing) {
                  return;
                }
                setState(() {
                  _categoryId = value;
                  _categoryError = null;
                });
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              key: ValueKey<String>('expense_dialog_period_$effectivePeriodId'),
              initialValue: effectivePeriodId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Periode',
                border: OutlineInputBorder(),
              ),
              selectedItemBuilder: (context) => widget.periods
                  .map(
                    (p) => Text(
                      p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  )
                  .toList(),
              items: widget.periods
                  .map(
                    (p) => DropdownMenuItem<String>(
                      value: p.id,
                      child: Text(p.name),
                    ),
                  )
                  .toList(),
              onChanged: _isClosing
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() => _periodId = value);
                      }
                    },
            ),
            const SizedBox(height: 12),
            SakuvaQuickDateSelector(
              key: const Key('expense_dialog_date_selector'),
              controller: _dateCtrl,
              todayIso: widget.todayIso,
              textFieldKey: const Key('expense_dialog_date'),
              keyPrefix: 'expense_dialog_date_preset',
              labelText: 'Tanggal (YYYY-MM-DD)',
              enabled: !_isClosing,
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('expense_dialog_note'),
              controller: _noteCtrl,
              enabled: !_isClosing,
              decoration: const InputDecoration(
                labelText: 'Catatan (Opsional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          key: const Key('expense_dialog_cancel'),
          style: TextButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: _isClosing ? null : _cancel,
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('expense_dialog_submit'),
          style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: _isClosing ? null : _submit,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

final class _TemplateDialogResult {
  const _TemplateDialogResult({
    required this.name,
    required this.categoryId,
    required this.suggestedAmountInput,
  });

  final String name;
  final String categoryId;
  final String suggestedAmountInput;
}

class _TemplateDialog extends StatefulWidget {
  const _TemplateDialog({
    required this.isEditing,
    required this.categories,
    required this.initialNameText,
    required this.initialSuggestedAmountText,
    required this.initialCategoryId,
    required this.legacyCategory,
    required this.legacyMissingCategoryId,
  });

  final bool isEditing;
  final List<FinancialCategory> categories;
  final String initialNameText;
  final String initialSuggestedAmountText;
  final String? initialCategoryId;
  final FinancialCategory? legacyCategory;
  final String? legacyMissingCategoryId;

  @override
  State<_TemplateDialog> createState() => _TemplateDialogState();
}

class _TemplateDialogState extends State<_TemplateDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _amountCtrl;
  String? _categoryId;
  String? _categoryError;
  bool _isClosing = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialNameText);
    _amountCtrl = TextEditingController(
      text: widget.initialSuggestedAmountText,
    );
    _categoryId = widget.initialCategoryId;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  void _cancel() {
    if (_isClosing) {
      return;
    }
    setState(() {
      _isClosing = true;
    });
    Navigator.of(context).pop();
  }

  void _submit() {
    if (_isClosing) {
      return;
    }
    if (_categoryId == null ||
        !widget.categories.any((c) => c.id == _categoryId)) {
      setState(() {
        _categoryError = 'Pilih kategori pengeluaran aktif terlebih dahulu.';
      });
      return;
    }
    setState(() {
      _categoryError = null;
      _isClosing = true;
    });
    Navigator.of(context).pop(
      _TemplateDialogResult(
        name: _nameCtrl.text,
        categoryId: _categoryId!,
        suggestedAmountInput: _amountCtrl.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.isEditing ? 'Edit Template' : 'Buat Template'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TextField(
              key: const Key('template_dialog_name'),
              controller: _nameCtrl,
              enabled: !_isClosing,
              decoration: const InputDecoration(
                labelText: 'Nama Template',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            SakuvaCategorySelector(
              key: const Key('template_dialog_category'),
              keyPrefix: 'template_dialog_cat',
              transactionType: CategoryTransactionType.expense,
              categories: widget.categories,
              selectedCategoryId: _categoryId,
              enabled: !_isClosing,
              legacyCategory: widget.legacyCategory,
              legacyMissingCategoryId: widget.legacyMissingCategoryId,
              errorText: _categoryError,
              onChanged: (value) {
                if (_isClosing) {
                  return;
                }
                setState(() {
                  _categoryId = value;
                  _categoryError = null;
                });
              },
            ),
            const SizedBox(height: 14),
            TextField(
              key: const Key('template_dialog_amount'),
              controller: _amountCtrl,
              enabled: !_isClosing,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Nominal Saran (Opsional)',
                helperText: widget.isEditing
                    ? 'Biarkan kosong untuk mempertahankan nominal saran saat ini.'
                    : null,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          key: const Key('template_dialog_cancel'),
          style: TextButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: _isClosing ? null : _cancel,
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('template_dialog_submit'),
          style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: _isClosing ? null : _submit,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

class _TransactionsBanner extends StatelessWidget {
  const _TransactionsBanner({
    required this.message,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final String message;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: foregroundColor),
      ),
    );
  }
}
