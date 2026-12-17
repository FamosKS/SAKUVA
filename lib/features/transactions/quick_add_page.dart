import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/widgets/sakuva_ui.dart';
import '../../core/format/rupiah_formatter.dart';
import '../financial/data/sakuva_financial_api.dart';
import '../financial/models/financial_models.dart';
import 'transactions_controller.dart';
import 'widgets/sakuva_category_selector.dart';
import 'widgets/sakuva_quick_amount_presets.dart';
import 'widgets/sakuva_quick_date_selector.dart';

class QuickAddPage extends StatefulWidget {
  const QuickAddPage({
    super.key,
    required this.api,
    this.controller,
    this.now,
    this.initialTransactionType = CategoryTransactionType.expense,
    this.onNavigateToOnboarding,
    this.onExpenseSaved,
    this.onTransactionSaved,
  });

  final SakuvaFinancialApi api;
  final TransactionsController? controller;
  final DateTime Function()? now;
  final CategoryTransactionType initialTransactionType;
  final VoidCallback? onNavigateToOnboarding;
  final VoidCallback? onExpenseSaved;
  final VoidCallback? onTransactionSaved;

  @override
  State<QuickAddPage> createState() => _QuickAddPageState();
}

class _QuickAddPageState extends State<QuickAddPage> {
  TransactionsController? _ownedController;
  late TransactionsController _activeController;

  late final TextEditingController _amountController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _dateController;

  late CategoryTransactionType _transactionType;
  String? _selectedPeriodId;
  String? _selectedCategoryId;
  String? _categoryValidationError;
  bool _isCategoryDialogOpen = false;

  bool get _isIncome => _transactionType == CategoryTransactionType.income;

  @override
  void initState() {
    super.initState();
    _transactionType = widget.initialTransactionType;
    _initController();
    _amountController = TextEditingController();
    _descriptionController = TextEditingController();
    _dateController = TextEditingController(
      text: _activeController.todayJakartaDate(),
    );
    _attachListener(_activeController);
    _syncDefaultSelections();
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

  void _attachListener(TransactionsController controller) {
    controller.addListener(_syncDefaultSelections);
  }

  void _detachListener(TransactionsController controller) {
    controller.removeListener(_syncDefaultSelections);
  }

  void _ensureInitialized() {
    if (!_activeController.hasInitialized) {
      _activeController.loadQuickAddData();
    }
  }

  void _syncDefaultSelections() {
    if (!mounted) {
      return;
    }
    var changed = false;
    final periods = _activeController.periods;
    if (_selectedPeriodId == null ||
        !periods.any((p) => p.id == _selectedPeriodId)) {
      final defaultPeriod = _activeController.resolveDefaultPeriod(
        forDate: _dateController.text,
      );
      if (defaultPeriod != null && defaultPeriod.id != _selectedPeriodId) {
        _selectedPeriodId = defaultPeriod.id;
        changed = true;
      }
    }

    final categories = _activeController.activeCategoriesForType(
      _transactionType,
    );
    final bool hasValidCategory =
        _selectedCategoryId != null &&
        categories.any((c) => c.id == _selectedCategoryId);
    if (!hasValidCategory) {
      final String? nextDefault = categories.isNotEmpty
          ? categories.first.id
          : null;
      if (nextDefault != _selectedCategoryId) {
        _selectedCategoryId = nextDefault;
        if (nextDefault != null) {
          _categoryValidationError = null;
        }
        changed = true;
      }
    }

    if (changed) {
      setState(() {});
    }
  }

  @override
  void didUpdateWidget(covariant QuickAddPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final controllerSwapped = widget.controller != oldWidget.controller;
    final ownedApiChanged =
        widget.controller == null && widget.api != oldWidget.api;

    if (controllerSwapped || ownedApiChanged) {
      _detachListener(_activeController);
      _ownedController?.dispose();
      _ownedController = null;
      _initController();
      _attachListener(_activeController);
      _syncDefaultSelections();
      _ensureInitialized();
    }
  }

  @override
  void dispose() {
    _detachListener(_activeController);
    _amountController.dispose();
    _descriptionController.dispose();
    _dateController.dispose();
    _ownedController?.dispose();
    _ownedController = null;
    super.dispose();
  }

  void _handleTransactionTypeChanged(CategoryTransactionType nextType) {
    if (nextType == _transactionType) {
      return;
    }
    if (nextType == CategoryTransactionType.income) {
      _activeController.clearTemplateSelection();
    }
    final nextCategories = _activeController.activeCategoriesForType(nextType);
    setState(() {
      _transactionType = nextType;
      _categoryValidationError = null;
      // Always clear any category from the previous transaction type.
      _selectedCategoryId = nextCategories.isNotEmpty
          ? nextCategories.first.id
          : null;
    });
  }

  void _handleTemplateChipTap(TransactionTemplate template) {
    // Prefill form inputs only; never auto-save on chip tap.
    final prefill = _activeController.selectTemplateSuggestion(template);
    setState(() {
      _transactionType = CategoryTransactionType.expense;
      _categoryValidationError = null;
      if (_activeController.activeExpenseCategories.any(
        (c) => c.id == prefill.categoryId,
      )) {
        _selectedCategoryId = prefill.categoryId;
      }
      if (prefill.suggestedAmount != null) {
        _amountController.text = prefill.suggestedAmount.toString();
      }
      if (_descriptionController.text.trim().isEmpty) {
        _descriptionController.text = prefill.templateName;
      }
    });
  }

  Future<void> _showCreateCategoryDialog() async {
    if (_isCategoryDialogOpen || _activeController.isSubmitting) {
      return;
    }
    _isCategoryDialogOpen = true;

    final String? submittedName;
    try {
      submittedName = await showDialog<String>(
        context: context,
        builder: (dialogContext) =>
            _QuickAddCreateCategoryDialog(isIncome: _isIncome),
      );
    } finally {
      _isCategoryDialogOpen = false;
    }

    if (submittedName == null || !mounted) {
      return;
    }

    final created = await _activeController.createCategory(
      name: submittedName,
      transactionType: _transactionType,
    );
    if (created != null && mounted) {
      setState(() {
        _selectedCategoryId = created.id;
        _categoryValidationError = null;
      });
    }
  }

  Future<void> _handleSubmit() async {
    final categories = _activeController.activeCategoriesForType(
      _transactionType,
    );
    final bool hasValidCategory =
        _selectedCategoryId != null &&
        categories.any((c) => c.id == _selectedCategoryId);
    if (!hasValidCategory) {
      setState(() {
        _categoryValidationError =
            'Pilih kategori ${_isIncome ? 'pemasukan' : 'pengeluaran'} terlebih dahulu.';
      });
      return;
    }

    setState(() {
      _categoryValidationError = null;
    });

    final bool saved;
    if (_isIncome) {
      saved = await _activeController.createIncome(
        periodId: _selectedPeriodId ?? '',
        categoryId: _selectedCategoryId!,
        amountInput: _amountController.text,
        transactionDate: _dateController.text,
        note: _descriptionController.text,
      );
    } else {
      saved = await _activeController.submitQuickExpense(
        periodId: _selectedPeriodId ?? '',
        categoryId: _selectedCategoryId!,
        amountInput: _amountController.text,
        transactionDate: _dateController.text,
        description: _descriptionController.text,
        templateId: _activeController.selectedTemplateId,
      );
    }

    if (saved && mounted) {
      _amountController.clear();
      _descriptionController.clear();
      if (!_isIncome) {
        widget.onExpenseSaved?.call();
      }
      widget.onTransactionSaved?.call();
    }
  }

  void _goToOnboarding() {
    if (widget.onNavigateToOnboarding != null) {
      widget.onNavigateToOnboarding!();
      return;
    }
    if (mounted) {
      context.go('/app/onboarding');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: _activeController,
      builder: (context, _) {
        final periods = _activeController.periods;
        final activeCategories = _activeController.activeCategoriesForType(
          _transactionType,
        );
        final suggestions = _activeController.templateSuggestions;
        final String? effectivePeriodId =
            periods.any((p) => p.id == _selectedPeriodId)
            ? _selectedPeriodId
            : null;

        return SingleChildScrollView(
          child: SakuvaPageFrame(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text('Catat Cepat', style: theme.textTheme.headlineSmall),
                const SizedBox(height: 6),
                Text(
                  'Pilih jenis transaksi, masukkan nominal dan kategori, lalu '
                  'konfirmasi untuk menyimpan.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                if (_activeController.referenceErrorMessage !=
                    null) ...<Widget>[
                  _QuickAddNotice(
                    message: _activeController.referenceErrorMessage!,
                    backgroundColor: colorScheme.errorContainer,
                    foregroundColor: colorScheme.onErrorContainer,
                  ),
                  const SizedBox(height: 12),
                ],
                if (_activeController.mutationErrorMessage != null) ...<Widget>[
                  _QuickAddNotice(
                    message: _activeController.mutationErrorMessage!,
                    backgroundColor: colorScheme.errorContainer,
                    foregroundColor: colorScheme.onErrorContainer,
                  ),
                  const SizedBox(height: 12),
                ],
                if (_activeController.mutationSuccessMessage !=
                    null) ...<Widget>[
                  _QuickAddNotice(
                    message: _activeController.mutationSuccessMessage!,
                    backgroundColor: colorScheme.secondaryContainer,
                    foregroundColor: colorScheme.onSecondaryContainer,
                  ),
                  const SizedBox(height: 12),
                ],
                if (!_activeController.isLoadingReferences &&
                    periods.isEmpty) ...<Widget>[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Text(
                            'Belum ada periode keuangan aktif.',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Buat periode keuangan terlebih dahulu agar '
                            'transaksi tercatat pada periode yang tepat.',
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(double.infinity, 48),
                            ),
                            onPressed: _goToOnboarding,
                            child: const Text('Buat Periode Awal'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (!_isIncome && suggestions.isNotEmpty) ...<Widget>[
                  Text(
                    'Saran Cepat (isi otomatis, konfirmasi sebelum simpan)',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: suggestions.map((template) {
                      final selected =
                          _activeController.selectedTemplateId == template.id;
                      final label = template.suggestedAmount != null
                          ? '${template.name} (${RupiahFormatter.format(template.suggestedAmount!)})'
                          : template.name;
                      return ChoiceChip(
                        key: Key('quick_add_template_${template.id}'),
                        label: Text(label),
                        selected: selected,
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        onSelected: _activeController.isSubmitting
                            ? null
                            : (_) => _handleTemplateChipTap(template),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                ],
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        SegmentedButton<CategoryTransactionType>(
                          key: const Key('quick_add_type_selector'),
                          showSelectedIcon: false,
                          segments:
                              const <ButtonSegment<CategoryTransactionType>>[
                                ButtonSegment<CategoryTransactionType>(
                                  value: CategoryTransactionType.expense,
                                  icon: Icon(
                                    Icons.arrow_upward_rounded,
                                    size: 16,
                                  ),
                                  label: Text('Pengeluaran'),
                                ),
                                ButtonSegment<CategoryTransactionType>(
                                  value: CategoryTransactionType.income,
                                  icon: Icon(
                                    Icons.arrow_downward_rounded,
                                    size: 16,
                                  ),
                                  label: Text('Pemasukan'),
                                ),
                              ],
                          selected: <CategoryTransactionType>{_transactionType},
                          onSelectionChanged: _activeController.isSubmitting
                              ? null
                              : (selection) => _handleTransactionTypeChanged(
                                  selection.first,
                                ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          key: const Key('quick_add_amount'),
                          controller: _amountController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: _isIncome
                                ? 'Nominal Pemasukan (Rupiah)'
                                : 'Nominal Pengeluaran (Rupiah)',
                            hintText: _isIncome
                                ? 'Contoh: 500000 atau 500.000'
                                : 'Contoh: 25000 atau 25.000',
                            border: const OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SakuvaQuickAmountPresets(
                          key: const Key('quick_add_amount_presets'),
                          amountController: _amountController,
                          keyPrefix: 'quick_add_amount_preset',
                          enabled: !_activeController.isSubmitting,
                        ),
                        const SizedBox(height: 16),
                        SakuvaCategorySelector(
                          key: const Key('quick_add_category'),
                          keyPrefix: 'quick_add_cat',
                          transactionType: _transactionType,
                          categories: activeCategories,
                          selectedCategoryId: _selectedCategoryId,
                          isLoading: _activeController.isLoadingReferences,
                          enabled: !_activeController.isSubmitting,
                          errorText: _categoryValidationError,
                          onRetry: _activeController.loadReferences,
                          onCreateCategory: _showCreateCategoryDialog,
                          onChanged: (value) {
                            setState(() {
                              _selectedCategoryId = value;
                              _categoryValidationError = null;
                            });
                            if (!_isIncome) {
                              _activeController.handleQuickAddCategoryChanged(
                                value,
                              );
                            }
                          },
                        ),
                        const SizedBox(height: 16),
                        KeyedSubtree(
                          key: const Key('quick_add_period'),
                          child: DropdownButtonFormField<String>(
                            key: ValueKey<String>(
                              'quick_add_period_value_${effectivePeriodId ?? 'none'}',
                            ),
                            initialValue: effectivePeriodId,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Periode Keuangan',
                              border: OutlineInputBorder(),
                            ),
                            selectedItemBuilder: (context) => periods
                                .map(
                                  (period) => Text(
                                    period.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                )
                                .toList(),
                            items: periods
                                .map(
                                  (period) => DropdownMenuItem<String>(
                                    value: period.id,
                                    child: Text(period.name),
                                  ),
                                )
                                .toList(),
                            onChanged: _activeController.isSubmitting
                                ? null
                                : (value) {
                                    setState(() {
                                      _selectedPeriodId = value;
                                    });
                                  },
                          ),
                        ),
                        const SizedBox(height: 12),
                        SakuvaQuickDateSelector(
                          key: const Key('quick_add_date_selector'),
                          controller: _dateController,
                          todayIso: _activeController.todayJakartaDate(),
                          textFieldKey: const Key('quick_add_date'),
                          keyPrefix: 'quick_add_date_preset',
                          labelText: 'Tanggal Transaksi (YYYY-MM-DD)',
                          enabled: !_activeController.isSubmitting,
                          onDateChanged: (nextDate) {
                            final matchedPeriod = _activeController
                                .resolveDefaultPeriod(forDate: nextDate);
                            if (matchedPeriod != null &&
                                matchedPeriod.id != _selectedPeriodId) {
                              setState(() {
                                _selectedPeriodId = matchedPeriod.id;
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          key: const Key('quick_add_description'),
                          controller: _descriptionController,
                          decoration: const InputDecoration(
                            labelText: 'Catatan (Opsional)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          key: const Key('quick_add_submit'),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(double.infinity, 48),
                          ),
                          onPressed:
                              _activeController.isSubmitting || periods.isEmpty
                              ? null
                              : _handleSubmit,
                          child: _activeController.isSubmitting
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  _isIncome
                                      ? 'Simpan Pemasukan'
                                      : 'Simpan Pengeluaran',
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _QuickAddCreateCategoryDialog extends StatefulWidget {
  const _QuickAddCreateCategoryDialog({required this.isIncome});

  final bool isIncome;

  @override
  State<_QuickAddCreateCategoryDialog> createState() =>
      _QuickAddCreateCategoryDialogState();
}

class _QuickAddCreateCategoryDialogState
    extends State<_QuickAddCreateCategoryDialog> {
  static const int _maxNameLength = 100;

  late final TextEditingController _nameController;
  String? _localError;
  bool _isClosing = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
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
    final trimmed = _nameController.text.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _localError = 'Nama kategori wajib diisi.';
      });
      return;
    }
    if (trimmed.length > _maxNameLength) {
      setState(() {
        _localError = 'Nama kategori maksimal $_maxNameLength karakter.';
      });
      return;
    }
    setState(() {
      _localError = null;
      _isClosing = true;
    });
    Navigator.of(context).pop(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.isIncome
            ? 'Tambah Kategori Pemasukan'
            : 'Tambah Kategori Pengeluaran',
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextField(
            key: const Key('quick_add_new_category_name'),
            controller: _nameController,
            autofocus: true,
            enabled: !_isClosing,
            textCapitalization: TextCapitalization.words,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: 'Nama Kategori',
              hintText: widget.isIncome
                  ? 'Contoh: Bonus, Proyek'
                  : 'Contoh: Buku, Hobi',
              errorText: _localError,
              border: const OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          key: const Key('quick_add_new_category_cancel'),
          style: TextButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: _isClosing ? null : _cancel,
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('quick_add_new_category_save'),
          style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: _isClosing ? null : _submit,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

class _QuickAddNotice extends StatelessWidget {
  const _QuickAddNotice({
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
