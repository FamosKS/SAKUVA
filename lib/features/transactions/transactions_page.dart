import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/sakuva_theme.dart';
import '../../app/widgets/sakuva_ui.dart';
import '../../core/format/rupiah_formatter.dart';
import '../financial/data/sakuva_financial_api.dart';
import '../financial/models/financial_models.dart';
import 'transactions_controller.dart';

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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: <Widget>[
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(64, 44)),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await onDelete();
    }
  }

  Widget _collapsedDropdownText(String label) =>
      Text(label, maxLines: 1, overflow: TextOverflow.ellipsis);

  Future<void> _showIncomeDialog({IncomeTransaction? existing}) async {
    final periods = _activeController.periods;
    final incomeCategories = _activeController.activeIncomeCategories;
    if (periods.isEmpty || incomeCategories.isEmpty) {
      return;
    }

    final amountCtrl = TextEditingController(
      text: existing != null ? existing.amount.toString() : '',
    );
    final dateCtrl = TextEditingController(
      text: existing?.transactionDate ?? _activeController.todayJakartaDate(),
    );
    final noteCtrl = TextEditingController(text: existing?.note ?? '');
    var periodId =
        existing?.periodId ??
        _activeController.resolveDefaultPeriod()?.id ??
        periods.first.id;
    var categoryId = existing?.categoryId ?? incomeCategories.first.id;

    final submit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Tambah Pemasukan' : 'Edit Pemasukan'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Nominal (Rupiah)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: incomeCategories.any((c) => c.id == categoryId)
                      ? categoryId
                      : incomeCategories.first.id,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Kategori Pemasukan',
                    border: OutlineInputBorder(),
                  ),
                  selectedItemBuilder: (context) => incomeCategories
                      .map((c) => _collapsedDropdownText(c.name))
                      .toList(),
                  items: incomeCategories
                      .map(
                        (c) => DropdownMenuItem<String>(
                          value: c.id,
                          child: Text(c.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => categoryId = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: periods.any((p) => p.id == periodId)
                      ? periodId
                      : periods.first.id,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Periode',
                    border: OutlineInputBorder(),
                  ),
                  selectedItemBuilder: (context) => periods
                      .map((p) => _collapsedDropdownText(p.name))
                      .toList(),
                  items: periods
                      .map(
                        (p) => DropdownMenuItem<String>(
                          value: p.id,
                          child: Text(p.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => periodId = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: dateCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tanggal (YYYY-MM-DD)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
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
              style: TextButton.styleFrom(minimumSize: const Size(64, 44)),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (submit == true && mounted) {
      if (existing == null) {
        await _activeController.createIncome(
          periodId: periodId,
          categoryId: categoryId,
          amountInput: amountCtrl.text,
          transactionDate: dateCtrl.text,
          note: noteCtrl.text,
        );
      } else {
        await _activeController.updateIncome(
          incomeId: existing.id,
          periodId: periodId,
          categoryId: categoryId,
          amountInput: amountCtrl.text,
          transactionDate: dateCtrl.text,
          note: noteCtrl.text,
        );
      }
    }

    amountCtrl.dispose();
    dateCtrl.dispose();
    noteCtrl.dispose();
  }

  Future<void> _showEditExpenseDialog(ExpenseTransaction existing) async {
    final periods = _activeController.periods;
    final expenseCategories = _activeController.activeExpenseCategories;
    if (periods.isEmpty || expenseCategories.isEmpty) {
      return;
    }

    final amountCtrl = TextEditingController(text: existing.amount.toString());
    final dateCtrl = TextEditingController(text: existing.transactionDate);
    final noteCtrl = TextEditingController(text: existing.note ?? '');
    var periodId = existing.periodId;
    var categoryId = existing.categoryId;

    final submit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Edit Pengeluaran'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Nominal (Rupiah)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: expenseCategories.any((c) => c.id == categoryId)
                      ? categoryId
                      : expenseCategories.first.id,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Kategori Pengeluaran',
                    border: OutlineInputBorder(),
                  ),
                  selectedItemBuilder: (context) => expenseCategories
                      .map((c) => _collapsedDropdownText(c.name))
                      .toList(),
                  items: expenseCategories
                      .map(
                        (c) => DropdownMenuItem<String>(
                          value: c.id,
                          child: Text(c.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => categoryId = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: periods.any((p) => p.id == periodId)
                      ? periodId
                      : periods.first.id,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Periode',
                    border: OutlineInputBorder(),
                  ),
                  selectedItemBuilder: (context) => periods
                      .map((p) => _collapsedDropdownText(p.name))
                      .toList(),
                  items: periods
                      .map(
                        (p) => DropdownMenuItem<String>(
                          value: p.id,
                          child: Text(p.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => periodId = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: dateCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tanggal (YYYY-MM-DD)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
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
              style: TextButton.styleFrom(minimumSize: const Size(64, 44)),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (submit == true && mounted) {
      await _activeController.updateExpense(
        expenseId: existing.id,
        periodId: periodId,
        categoryId: categoryId,
        amountInput: amountCtrl.text,
        transactionDate: dateCtrl.text,
        note: noteCtrl.text,
      );
    }

    amountCtrl.dispose();
    dateCtrl.dispose();
    noteCtrl.dispose();
  }

  Future<void> _showTemplateDialog({TransactionTemplate? existing}) async {
    final expenseCategories = _activeController.activeExpenseCategories;
    if (expenseCategories.isEmpty) {
      return;
    }

    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final amountCtrl = TextEditingController(
      text: existing?.suggestedAmount?.toString() ?? '',
    );
    var categoryId = existing?.categoryId ?? expenseCategories.first.id;

    final submit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Buat Template' : 'Edit Template'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Template',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: expenseCategories.any((c) => c.id == categoryId)
                      ? categoryId
                      : expenseCategories.first.id,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Kategori Pengeluaran',
                    border: OutlineInputBorder(),
                  ),
                  selectedItemBuilder: (context) => expenseCategories
                      .map((c) => _collapsedDropdownText(c.name))
                      .toList(),
                  items: expenseCategories
                      .map(
                        (c) => DropdownMenuItem<String>(
                          value: c.id,
                          child: Text(c.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => categoryId = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Nominal Saran (Opsional)',
                    helperText: existing != null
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
              style: TextButton.styleFrom(minimumSize: const Size(64, 44)),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (submit == true && mounted) {
      if (existing == null) {
        await _activeController.createTemplate(
          name: nameCtrl.text,
          categoryId: categoryId,
          suggestedAmountInput: amountCtrl.text,
        );
      } else {
        await _activeController.updateTemplate(
          templateId: existing.id,
          name: nameCtrl.text,
          categoryId: categoryId,
          suggestedAmountInput: amountCtrl.text,
        );
      }
    }

    nameCtrl.dispose();
    amountCtrl.dispose();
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text('Transaksi', style: theme.textTheme.headlineSmall),
                    const SizedBox(height: 2),
                    Text(
                      'Catatan kecil, gambaran besar.',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      key: const Key('transactions_quick_add_cta'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(double.infinity, 44),
                      ),
                      onPressed: _goToQuickAdd,
                      icon: const Icon(Icons.flash_on_outlined),
                      label: const Text('Catat Cepat'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Card(
                  key: const Key('transactions_summary_card'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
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
                                  style: theme.textTheme.bodySmall,
                                ),
                                const SizedBox(height: 4),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    RupiahFormatter.format(loadedIncomeTotal),
                                    style: SakuvaTheme.tabularNumStyle(
                                      theme.textTheme.titleLarge,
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
                                  style: theme.textTheme.bodySmall,
                                ),
                                const SizedBox(height: 4),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    RupiahFormatter.format(loadedExpenseTotal),
                                    style: SakuvaTheme.tabularNumStyle(
                                      theme.textTheme.titleLarge,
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
                const SizedBox(height: 12),
                if (_activeController.mutationErrorMessage != null) ...<Widget>[
                  _TransactionsBanner(
                    message: _activeController.mutationErrorMessage!,
                    backgroundColor: colorScheme.errorContainer,
                    foregroundColor: colorScheme.onErrorContainer,
                  ),
                  const SizedBox(height: 12),
                ],
                if (_activeController.mutationSuccessMessage !=
                    null) ...<Widget>[
                  _TransactionsBanner(
                    message: _activeController.mutationSuccessMessage!,
                    backgroundColor: colorScheme.secondaryContainer,
                    foregroundColor: colorScheme.onSecondaryContainer,
                  ),
                  const SizedBox(height: 12),
                ],
                if (_selectedTab != _TransactionsTab.templates) ...<Widget>[
                  _buildFilterCard(context),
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

  Widget _buildFilterCard(BuildContext context) {
    final periods = _activeController.periods;
    final periodFilterOptions = <({String? value, String label})>[
      (value: null, label: 'Semua Periode'),
      ...periods.map((period) => (value: period.id, label: period.name)),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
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
              decoration: const InputDecoration(
                labelText: 'Filter Periode',
                border: OutlineInputBorder(),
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
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    key: const Key('transactions_filter_start'),
                    controller: _startDateFilterController,
                    decoration: const InputDecoration(
                      labelText: 'Dari',
                      hintText: 'YYYY-MM-DD',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    key: const Key('transactions_filter_end'),
                    controller: _endDateFilterController,
                    decoration: const InputDecoration(
                      labelText: 'Sampai',
                      hintText: 'YYYY-MM-DD',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 44),
                    ),
                    onPressed: _applyFilters,
                    child: const Text('Terapkan Filter'),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(88, 44),
                  ),
                  onPressed: _resetFilters,
                  child: const Text('Reset'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExpensesSection(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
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
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Belum ada catatan pengeluaran pada filter ini.'),
            ),
          )
        else
          ...expenses.map((expense) {
            final categoryName = _activeController.categoryNameById(
              expense.categoryId,
            );
            final hasNote = expense.note != null && expense.note!.isNotEmpty;
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: <Widget>[
                        SakuvaCategoryAvatar(categoryName: categoryName),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                hasNote ? expense.note! : categoryName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$categoryName • ${expense.transactionDate}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          RupiahFormatter.format(expense.amount),
                          style: SakuvaTheme.tabularNumStyle(
                            Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: <Widget>[
                        IconButton(
                          tooltip: 'Edit pengeluaran',
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                          onPressed: _activeController.isSubmitting
                              ? null
                              : () => _showEditExpenseDialog(expense),
                          icon: const Icon(Icons.edit_outlined, size: 20),
                        ),
                        IconButton(
                          tooltip: 'Hapus pengeluaran',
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
                          icon: const Icon(Icons.delete_outline, size: 20),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        if (_activeController.hasMoreExpenses) ...<Widget>[
          const SizedBox(height: 8),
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
    final colorScheme = Theme.of(context).colorScheme;
    final incomes = _activeController.incomes;
    final canCreate =
        _activeController.periods.isNotEmpty &&
        _activeController.activeIncomeCategories.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        FilledButton.icon(
          key: const Key('transactions_add_income'),
          style: FilledButton.styleFrom(
            minimumSize: const Size(double.infinity, 48),
          ),
          onPressed: canCreate && !_activeController.isSubmitting
              ? () => _showIncomeDialog()
              : null,
          icon: const Icon(Icons.add),
          label: const Text('Catat Pemasukan'),
        ),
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
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Belum ada catatan pemasukan pada filter ini.'),
            ),
          )
        else
          ...incomes.map((income) {
            final categoryName = _activeController.categoryNameById(
              income.categoryId,
            );
            final hasNote = income.note != null && income.note!.isNotEmpty;
            final semantic = SakuvaTheme.semanticOf(context);
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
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
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$categoryName • ${income.transactionDate}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          RupiahFormatter.format(income.amount, showPlus: true),
                          style: SakuvaTheme.tabularNumStyle(
                            Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                            color: semantic.success,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: <Widget>[
                        IconButton(
                          tooltip: 'Edit pemasukan',
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                          onPressed: _activeController.isSubmitting
                              ? null
                              : () => _showIncomeDialog(existing: income),
                          icon: const Icon(Icons.edit_outlined, size: 20),
                        ),
                        IconButton(
                          tooltip: 'Hapus pemasukan',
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
                                  onDelete: () =>
                                      _activeController.deleteIncome(income.id),
                                ),
                          icon: const Icon(Icons.delete_outline, size: 20),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        if (_activeController.hasMoreIncomes) ...<Widget>[
          const SizedBox(height: 8),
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
    final colorScheme = Theme.of(context).colorScheme;
    final templates = _activeController.templates;
    final canCreate = _activeController.activeExpenseCategories.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        FilledButton.icon(
          key: const Key('transactions_add_template'),
          style: FilledButton.styleFrom(
            minimumSize: const Size(double.infinity, 48),
          ),
          onPressed: canCreate && !_activeController.isSubmitting
              ? () => _showTemplateDialog()
              : null,
          icon: const Icon(Icons.bookmark_add_outlined),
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
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Belum ada template. Template membantu mengisi form Catat '
                'Cepat tanpa menyimpan transaksi otomatis.',
              ),
            ),
          )
        else
          ...templates.map((template) {
            final categoryName = _activeController.categoryNameById(
              template.categoryId,
            );
            final suggestedLabel = template.suggestedAmount != null
                ? RupiahFormatter.format(template.suggestedAmount!)
                : 'Nominal fleksibel';
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text(template.name),
                subtitle: Text(
                  '$categoryName • $suggestedLabel • Dipakai ${template.useCount}x',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    IconButton(
                      tooltip: 'Edit template',
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      onPressed: _activeController.isSubmitting
                          ? null
                          : () => _showTemplateDialog(existing: template),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: 'Hapus template',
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
                              onDelete: () =>
                                  _activeController.deleteTemplate(template.id),
                            ),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
              ),
            );
          }),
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
