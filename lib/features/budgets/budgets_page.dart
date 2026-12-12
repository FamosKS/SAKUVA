import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/sakuva_theme.dart';
import '../../app/widgets/sakuva_ui.dart';
import '../../core/format/rupiah_formatter.dart';
import '../financial/data/sakuva_financial_api.dart';
import '../financial/models/financial_models.dart';
import 'budgets_controller.dart';

class BudgetsPage extends StatefulWidget {
  const BudgetsPage({
    super.key,
    required this.api,
    this.controller,
    this.onNavigateToSettings,
    this.onNavigateToWhatIf,
    this.onNavigateToScenarioLab,
  });

  final SakuvaFinancialApi api;
  final BudgetsController? controller;
  final VoidCallback? onNavigateToSettings;
  final VoidCallback? onNavigateToWhatIf;
  final VoidCallback? onNavigateToScenarioLab;

  @override
  State<BudgetsPage> createState() => _BudgetsPageState();
}

class _BudgetsPageState extends State<BudgetsPage> {
  BudgetsController? _ownedController;
  late BudgetsController _activeController;

  @override
  void initState() {
    super.initState();
    _initController();
    _ensureInitialized();
  }

  void _initController() {
    if (widget.controller != null) {
      _ownedController = null;
      _activeController = widget.controller!;
    } else {
      _ownedController = BudgetsController(api: widget.api);
      _activeController = _ownedController!;
    }
  }

  void _ensureInitialized() {
    if (!_activeController.hasInitialized) {
      _activeController.loadInitial();
    }
  }

  @override
  void didUpdateWidget(covariant BudgetsPage oldWidget) {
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
    _ownedController?.dispose();
    _ownedController = null;
    super.dispose();
  }

  void _goToSettings() {
    if (widget.onNavigateToSettings != null) {
      widget.onNavigateToSettings!();
      return;
    }
    if (mounted) {
      context.go('/app/settings');
    }
  }

  void _goToWhatIf() {
    if (widget.onNavigateToWhatIf != null) {
      widget.onNavigateToWhatIf!();
      return;
    }
    if (mounted) {
      context.push('/app/what-if');
    }
  }

  void _goToScenarioLab() {
    if (widget.onNavigateToScenarioLab != null) {
      widget.onNavigateToScenarioLab!();
      return;
    }
    if (mounted) {
      context.push('/app/scenario-lab');
    }
  }

  Future<void> _showBudgetDialog({
    BudgetStatus? existing,
    String? prefillPeriodId,
    String? prefillCategoryId,
  }) async {
    final periods = _activeController.periods;
    if (periods.isEmpty) {
      return;
    }

    final expenseCategories = _activeController.activeExpenseCategories;
    final categoryOptions = <_BudgetCategoryOption>[
      (value: null, label: 'Total Periode'),
      ...expenseCategories.map(
        (category) => (value: category.id, label: category.name),
      ),
    ];

    final initialPeriodCandidate =
        existing?.periodId ??
        prefillPeriodId ??
        _activeController.resolveDefaultPeriod()?.id ??
        periods.first.id;
    final initialPeriodId = periods.any((p) => p.id == initialPeriodCandidate)
        ? initialPeriodCandidate
        : periods.first.id;

    final initialCategoryCandidate = existing != null
        ? existing.categoryId
        : prefillCategoryId;
    final initialCategoryId =
        categoryOptions.any((o) => o.value == initialCategoryCandidate)
        ? initialCategoryCandidate
        : null;

    final result = await showDialog<_BudgetDialogResult>(
      context: context,
      builder: (dialogContext) => _BudgetDialog(
        title: existing == null ? 'Tambah Anggaran' : 'Edit Anggaran',
        periods: periods,
        categoryOptions: categoryOptions,
        initialPeriodId: initialPeriodId,
        initialCategoryId: initialCategoryId,
        initialAmountText: existing?.budgetAmount?.toString() ?? '',
      ),
    );

    if (result == null || !mounted) {
      return;
    }

    if (existing == null) {
      await _activeController.createBudget(
        periodId: result.periodId,
        categoryId: result.categoryId,
        amountInput: result.amountInput,
      );
    } else if (existing.id != null) {
      await _activeController.updateBudget(
        budgetId: existing.id!,
        periodId: result.periodId,
        categoryId: result.categoryId,
        amountInput: result.amountInput,
      );
    }
  }

  Future<void> _confirmAndDelete(BudgetStatus status) async {
    final budgetId = status.id;
    if (budgetId == null) {
      return;
    }
    final label = _activeController.budgetLabelFor(status);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Anggaran'),
        content: Text(
          'Anggaran untuk "$label" akan dihapus permanen. Pengeluaran yang sudah tercatat tetap tersimpan.',
        ),
        actions: <Widget>[
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(64, 44)),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('budget_confirm_delete_button'),
            style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await _activeController.deleteBudget(budgetId);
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
        final budgets = _activeController.budgets;
        final isInitialLoading =
            (_activeController.isLoadingReferences ||
                _activeController.isLoadingBudgets) &&
            periods.isEmpty &&
            budgets.isEmpty;

        return SingleChildScrollView(
          child: SakuvaPageFrame(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Anggaran',
                        style: theme.textTheme.headlineSmall,
                      ),
                    ),
                    IconButton(
                      key: const Key('budgets_refresh_button'),
                      tooltip: 'Muat ulang anggaran',
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      onPressed: _activeController.isSubmitting
                          ? null
                          : _activeController.refresh,
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
              const SizedBox(height: 4),
              Text(
                'Tetapkan batas pengeluaran sebagai panduan ramah untuk menjaga ritme uang saku Anda.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                key: const Key('budgets_add_button'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
                onPressed: _activeController.isSubmitting || periods.isEmpty
                    ? null
                    : () => _showBudgetDialog(),
                icon: const Icon(Icons.add),
                label: const Text('Tambah Anggaran'),
              ),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('budgets_what_if_cta'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 46),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                      ),
                      onPressed: _goToWhatIf,
                      icon: const Icon(Icons.calculate_outlined, size: 18),
                      label: const Text(
                        'Simulasi What If?',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('budgets_scenario_lab_cta'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 46),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                      ),
                      onPressed: _goToScenarioLab,
                      icon: const Icon(Icons.explore_outlined, size: 18),
                      label: const Text(
                        'Scenario Lab',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_activeController.mutationErrorMessage != null) ...<Widget>[
                _BudgetsBanner(
                  key: const Key('budgets_mutation_error_banner'),
                  message: _activeController.mutationErrorMessage!,
                  backgroundColor: colorScheme.errorContainer,
                  foregroundColor: colorScheme.onErrorContainer,
                ),
                const SizedBox(height: 12),
              ],
              if (_activeController.mutationSuccessMessage != null) ...<Widget>[
                _BudgetsBanner(
                  key: const Key('budgets_mutation_success_banner'),
                  message: _activeController.mutationSuccessMessage!,
                  backgroundColor: colorScheme.secondaryContainer,
                  foregroundColor: colorScheme.onSecondaryContainer,
                ),
                const SizedBox(height: 12),
              ],
              if (_activeController.refreshWarningMessage != null) ...<Widget>[
                _BudgetsActionBanner(
                  key: const Key('budgets_refresh_warning_banner'),
                  message: _activeController.refreshWarningMessage!,
                  actionLabel: 'Muat Ulang',
                  actionKey: const Key('budgets_reload_after_mutation_button'),
                  backgroundColor: colorScheme.tertiaryContainer,
                  foregroundColor: colorScheme.onTertiaryContainer,
                  onAction: _activeController.isSubmitting
                      ? null
                      : _activeController.refresh,
                ),
                const SizedBox(height: 12),
              ],
              if (_activeController.hasTruncatedData) ...<Widget>[
                _BudgetsBanner(
                  key: const Key('budgets_truncation_banner'),
                  message: 'Sebagian daftar dibatasi pada 1.000 data terbaru. Gunakan filter periode untuk melihat anggaran lebih spesifik.',
                  backgroundColor: colorScheme.tertiaryContainer,
                  foregroundColor: colorScheme.onTertiaryContainer,
                ),
                const SizedBox(height: 12),
              ],
              if (_activeController.referenceErrorMessage != null) ...<Widget>[
                _BudgetsActionBanner(
                  key: const Key('budgets_reference_error_banner'),
                  message: _activeController.referenceErrorMessage!,
                  actionLabel: 'Coba Lagi',
                  actionKey: const Key('budgets_retry_references_button'),
                  backgroundColor: colorScheme.errorContainer,
                  foregroundColor: colorScheme.onErrorContainer,
                  onAction: _activeController.refresh,
                ),
                const SizedBox(height: 12),
              ],
              if (_activeController.budgetsErrorMessage != null &&
                  _activeController.refreshWarningMessage == null) ...<Widget>[
                _BudgetsActionBanner(
                  key: const Key('budgets_load_error_banner'),
                  message: _activeController.budgetsErrorMessage!,
                  actionLabel: 'Coba Lagi',
                  actionKey: const Key('budgets_retry_budgets_button'),
                  backgroundColor: colorScheme.errorContainer,
                  foregroundColor: colorScheme.onErrorContainer,
                  onAction: _activeController.loadBudgets,
                ),
                const SizedBox(height: 12),
              ],
              if (periods.isNotEmpty) ...<Widget>[
                _buildPeriodFilterCard(context),
                const SizedBox(height: 12),
              ],
              if (isInitialLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (!_activeController.isLoadingReferences &&
                  periods.isEmpty &&
                  _activeController.referenceErrorMessage == null)
                _buildEmptyPeriodCard(context)
              else if (_activeController.isLoadingBudgets && budgets.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (budgets.isEmpty &&
                  _activeController.budgetsErrorMessage == null)
                const Card(
                  key: Key('budgets_empty_list'),
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Belum ada data anggaran pada filter ini. Tambahkan anggaran periode atau kategori untuk memantau pengeluaran secara terarah.',
                    ),
                  ),
                )
              else
                ...budgets.map((status) => _buildBudgetCard(context, status)),
            ],
          ),
          ),
        );
      },
    );
  }

  Widget _buildPeriodFilterCard(BuildContext context) {
    final periods = _activeController.periods;
    final periodFilterOptions = <({String? value, String label})>[
      (value: null, label: 'Semua Periode'),
      ...periods.map((period) => (value: period.id, label: period.name)),
    ];
    final selectedPeriodId = _activeController.selectedPeriodId;
    final effectiveSelected =
        selectedPeriodId != null && periods.any((p) => p.id == selectedPeriodId)
        ? selectedPeriodId
        : null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: DropdownButtonFormField<String?>(
          key: const Key('budgets_filter_period'),
          initialValue: effectiveSelected,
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
          onChanged: _activeController.isSubmitting
              ? null
              : (value) {
                  _activeController.selectPeriodFilter(value);
                },
        ),
      ),
    );
  }

  Widget _buildEmptyPeriodCard(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      key: const Key('budgets_empty_period'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Periode Keuangan Belum Tersedia',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Buat periode keuangan terlebih dahulu di halaman Pengaturan sebelum menetapkan anggaran.',
            ),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('budgets_go_settings_button'),
              style: FilledButton.styleFrom(minimumSize: const Size(120, 44)),
              onPressed: _goToSettings,
              child: const Text('Buka Pengaturan'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBudgetCard(BuildContext context, BudgetStatus status) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final title = _activeController.budgetLabelFor(status);
    final periodName = _activeController.periodNameById(status.periodId);
    final showPeriodSubtitle = _activeController.selectedPeriodId == null;

    if (!status.configured) {
      return Card(
        key: Key(
          'budget_card_unconfigured_${status.periodId}_${status.categoryId ?? 'total'}',
        ),
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(title, style: theme.textTheme.titleMedium),
              if (showPeriodSubtitle) ...<Widget>[
                const SizedBox(height: 2),
                Text(periodName, style: theme.textTheme.bodySmall),
              ],
              const SizedBox(height: 6),
              Text(
                'Anggaran belum diatur',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Pengeluaran aktual: ${RupiahFormatter.format(status.actualExpense)}',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton(
                  key: Key(
                    'budget_configure_${status.periodId}_${status.categoryId ?? 'total'}',
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(120, 44),
                  ),
                  onPressed:
                      _activeController.isSubmitting ||
                          _activeController.periods.isEmpty
                      ? null
                      : () => _showBudgetDialog(
                          prefillPeriodId: status.periodId,
                          prefillCategoryId: status.categoryId,
                        ),
                  child: const Text('Atur Anggaran'),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final utilization = status.utilization!;
    final utilizationPercent = (utilization * 100).round();
    final budgetAmount = status.budgetAmount ?? 0;
    final remaining = budgetAmount - status.actualExpense;
    final isExceeded = budgetAmount > 0 && utilization >= 1.0;
    final isWarning = !isExceeded && budgetAmount > 0 && utilization >= 0.8;
    final semantic = SakuvaTheme.semanticOf(context);
    final Color barColor = isExceeded
        ? semantic.danger
        : isWarning
        ? SakuvaTheme.warmAmber
        : SakuvaTheme.freshMint;
    final Color pillBg = isExceeded
        ? semantic.dangerSoft
        : isWarning
        ? semantic.warningSoft
        : semantic.successSoft;
    final Color pillFg = isExceeded
        ? semantic.dangerSoftForeground
        : isWarning
        ? semantic.warningSoftForeground
        : semantic.successSoftForeground;
    final String statusText = isExceeded
        ? 'Melewati batas'
        : isWarning
        ? 'Mendekati batas'
        : 'Terkendali';
    final IconData statusIcon = isExceeded
        ? Icons.error_outline
        : isWarning
        ? Icons.warning_amber_rounded
        : Icons.check_circle_outline;

    return Card(
      key: Key('budget_card_${status.id}'),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SakuvaCategoryAvatar(categoryName: title),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(title, style: theme.textTheme.titleMedium),
                      if (showPeriodSubtitle) ...<Widget>[
                        const SizedBox(height: 2),
                        Text(periodName, style: theme.textTheme.bodySmall),
                      ],
                      const SizedBox(height: 4),
                      SakuvaStatusPill(
                        label: statusText,
                        backgroundColor: pillBg,
                        foregroundColor: pillFg,
                        icon: statusIcon,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '$utilizationPercent%',
                  style: SakuvaTheme.tabularNumStyle(
                    theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    color: isExceeded ? colorScheme.error : colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SakuvaRoundedProgressBar(
              value: utilization,
              color: barColor,
              backgroundColor: semantic.surfaceMuted,
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '${RupiahFormatter.format(status.actualExpense)} dari ${RupiahFormatter.format(status.budgetAmount!)}',
                        style: SakuvaTheme.tabularNumStyle(
                          theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (remaining >= 0) ...<Widget>[
                        const SizedBox(height: 2),
                        Text(
                          'Sisa ${RupiahFormatter.format(remaining)}',
                          style: SakuvaTheme.tabularNumStyle(
                            theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  key: Key('budget_edit_${status.id}'),
                  tooltip: 'Edit anggaran',
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  onPressed: _activeController.isSubmitting
                      ? null
                      : () => _showBudgetDialog(existing: status),
                  icon: const Icon(Icons.edit_outlined, size: 20),
                ),
                IconButton(
                  key: Key('budget_delete_${status.id}'),
                  tooltip: 'Hapus anggaran',
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  onPressed: _activeController.isSubmitting
                      ? null
                      : () => _confirmAndDelete(status),
                  icon: const Icon(Icons.delete_outline, size: 20),
                ),
              ],
            ),
            if (isExceeded) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                'Pengeluaran telah melewati batas anggaran yang ditetapkan.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.error,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BudgetsBanner extends StatelessWidget {
  const _BudgetsBanner({
    super.key,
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
      child: Text(message, style: TextStyle(color: foregroundColor)),
    );
  }
}

class _BudgetsActionBanner extends StatelessWidget {
  const _BudgetsActionBanner({
    super.key,
    required this.message,
    required this.actionLabel,
    required this.actionKey,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onAction,
  });

  final String message;
  final String actionLabel;
  final Key actionKey;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(message, style: TextStyle(color: foregroundColor)),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(
              key: actionKey,
              style: OutlinedButton.styleFrom(minimumSize: const Size(88, 44)),
              onPressed: onAction,
              child: Text(actionLabel),
            ),
          ),
        ],
      ),
    );
  }
}

typedef _BudgetCategoryOption = ({String? value, String label});

Widget _collapsedDropdownText(String label) =>
    Text(label, maxLines: 1, overflow: TextOverflow.ellipsis);

final class _BudgetDialogResult {
  const _BudgetDialogResult({
    required this.periodId,
    required this.categoryId,
    required this.amountInput,
  });

  final String periodId;
  final String? categoryId;
  final String amountInput;
}

class _BudgetDialog extends StatefulWidget {
  const _BudgetDialog({
    required this.title,
    required this.periods,
    required this.categoryOptions,
    required this.initialPeriodId,
    required this.initialCategoryId,
    required this.initialAmountText,
  });

  final String title;
  final List<FinancialPeriod> periods;
  final List<_BudgetCategoryOption> categoryOptions;
  final String initialPeriodId;
  final String? initialCategoryId;
  final String initialAmountText;

  @override
  State<_BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<_BudgetDialog> {
  late final TextEditingController _amountController;
  late String _selectedPeriodId;
  String? _selectedCategoryId;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(text: widget.initialAmountText);
    _selectedPeriodId = widget.initialPeriodId;
    _selectedCategoryId = widget.initialCategoryId;
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _submit() {
    final result = _BudgetDialogResult(
      periodId: _selectedPeriodId,
      categoryId: _selectedCategoryId,
      amountInput: _amountController.text,
    );
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            DropdownButtonFormField<String>(
              key: const Key('budget_dialog_period'),
              initialValue: _selectedPeriodId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Periode Keuangan',
                border: OutlineInputBorder(),
              ),
              selectedItemBuilder: (context) => widget.periods
                  .map((period) => _collapsedDropdownText(period.name))
                  .toList(),
              items: widget.periods
                  .map(
                    (period) => DropdownMenuItem<String>(
                      value: period.id,
                      child: Text(period.name),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedPeriodId = value);
                }
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              key: const Key('budget_dialog_category'),
              initialValue: _selectedCategoryId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Kategori (Opsional)',
                border: OutlineInputBorder(),
              ),
              selectedItemBuilder: (context) => widget.categoryOptions
                  .map((option) => _collapsedDropdownText(option.label))
                  .toList(),
              items: widget.categoryOptions
                  .map(
                    (option) => DropdownMenuItem<String?>(
                      value: option.value,
                      child: Text(option.label),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                setState(() => _selectedCategoryId = value);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('budget_dialog_amount'),
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Nominal Anggaran (Rupiah)',
                helperText: 'Angka Rupiah bulat lebih dari Rp0.',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          key: const Key('budget_dialog_cancel'),
          style: TextButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('budget_dialog_save'),
          style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: _submit,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
