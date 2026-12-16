import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/sakuva_theme.dart';
import '../../app/widgets/sakuva_ui.dart';
import '../../core/format/rupiah_formatter.dart';
import '../dashboard/dashboard_controller.dart'
    show kSafeToSpendUnavailableMessage;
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
  bool _isDialogOpen = false;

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
      final periodId = _activeController.selectedPeriodId;
      final target = (periodId != null && periodId.isNotEmpty)
          ? Uri(
              path: '/app/what-if',
              queryParameters: <String, String>{'period_id': periodId},
            ).toString()
          : '/app/what-if';
      context.push(target);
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
    if (_isDialogOpen || _activeController.isSubmitting) {
      return;
    }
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

    _isDialogOpen = true;
    final _BudgetDialogResult? result;
    try {
      result = await showDialog<_BudgetDialogResult>(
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
    } finally {
      _isDialogOpen = false;
    }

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
    if (_isDialogOpen || _activeController.isSubmitting) {
      return;
    }
    final budgetId = status.id;
    if (budgetId == null) {
      return;
    }
    final label = _activeController.budgetLabelFor(status);
    _isDialogOpen = true;
    final bool? confirmed;
    try {
      confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => _BudgetConfirmDeleteDialog(label: label),
      );
    } finally {
      _isDialogOpen = false;
    }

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
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Anggaran',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Batas pengeluaran sebagai panduan ramah untuk menjaga ritme uang saku.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: SakuvaTheme.mutedForeground,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: const Key('budgets_refresh_button'),
                      tooltip: 'Muat ulang anggaran',
                      color: SakuvaTheme.deepForest,
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      onPressed: _activeController.isSubmitting
                          ? null
                          : _activeController.refresh,
                      icon: const Icon(Icons.refresh_rounded, size: 22),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  key: const Key('budgets_add_button'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                  ),
                  onPressed: _activeController.isSubmitting || periods.isEmpty
                      ? null
                      : () => _showBudgetDialog(),
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: const Text('Tambah Anggaran'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('budgets_what_if_cta'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 10,
                          ),
                        ),
                        onPressed: _goToWhatIf,
                        icon: const Icon(Icons.calculate_outlined, size: 16),
                        label: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Simulasi What If?', maxLines: 1),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('budgets_scenario_lab_cta'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 10,
                          ),
                        ),
                        onPressed: _goToScenarioLab,
                        icon: const Icon(Icons.explore_outlined, size: 16),
                        label: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Scenario Lab', maxLines: 1),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  key: const Key('budgets_safe_to_spend_card'),
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  decoration: const BoxDecoration(
                    color: SakuvaTheme.surface,
                    border: Border(
                      left: BorderSide(color: SakuvaTheme.deepForest, width: 3),
                      top: BorderSide(color: SakuvaTheme.border),
                      right: BorderSide(color: SakuvaTheme.border),
                      bottom: BorderSide(color: SakuvaTheme.border),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Batas Aman Harian (Safe-to-Spend)',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        kSafeToSpendUnavailableMessage,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: SakuvaTheme.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (_activeController.mutationErrorMessage != null) ...<Widget>[
                  _BudgetsBanner(
                    key: const Key('budgets_mutation_error_banner'),
                    message: _activeController.mutationErrorMessage!,
                    backgroundColor: colorScheme.errorContainer,
                    foregroundColor: colorScheme.onErrorContainer,
                  ),
                  const SizedBox(height: 12),
                ],
                if (_activeController.mutationSuccessMessage !=
                    null) ...<Widget>[
                  _BudgetsBanner(
                    key: const Key('budgets_mutation_success_banner'),
                    message: _activeController.mutationSuccessMessage!,
                    backgroundColor: colorScheme.secondaryContainer,
                    foregroundColor: colorScheme.onSecondaryContainer,
                  ),
                  const SizedBox(height: 12),
                ],
                if (_activeController.refreshWarningMessage !=
                    null) ...<Widget>[
                  _BudgetsActionBanner(
                    key: const Key('budgets_refresh_warning_banner'),
                    message: _activeController.refreshWarningMessage!,
                    actionLabel: 'Muat Ulang',
                    actionKey: const Key(
                      'budgets_reload_after_mutation_button',
                    ),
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
                if (_activeController.referenceErrorMessage !=
                    null) ...<Widget>[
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
                    _activeController.refreshWarningMessage ==
                        null) ...<Widget>[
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
                  _buildPeriodFilterField(context),
                  const SizedBox(height: 14),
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
                  Container(
                    key: const Key('budgets_empty_list'),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: SakuvaTheme.surface,
                      borderRadius: BorderRadius.circular(
                        SakuvaTheme.radiusControl,
                      ),
                      border: Border.all(color: SakuvaTheme.border),
                    ),
                    child: Text(
                      'Belum ada data anggaran pada filter ini. Tambahkan anggaran periode atau kategori untuk memantau pengeluaran secara terarah.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: SakuvaTheme.mutedForeground,
                      ),
                    ),
                  )
                else
                  ...budgets.map((status) => _buildBudgetItem(context, status)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPeriodFilterField(BuildContext context) {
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

    return DropdownButtonFormField<String?>(
      key: const Key('budgets_filter_period'),
      initialValue: effectiveSelected,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Filter Periode',
        filled: true,
        fillColor: SakuvaTheme.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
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
      onChanged: _activeController.isSubmitting
          ? null
          : (value) {
              _activeController.selectPeriodFilter(value);
            },
    );
  }

  Widget _buildEmptyPeriodCard(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      key: const Key('budgets_empty_period'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SakuvaTheme.surface,
        borderRadius: BorderRadius.circular(SakuvaTheme.radiusControl),
        border: Border.all(color: SakuvaTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Periode Keuangan Belum Tersedia',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Buat periode keuangan terlebih dahulu di halaman Pengaturan sebelum menetapkan anggaran.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: SakuvaTheme.mutedForeground,
            ),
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
    );
  }

  Widget _buildBudgetItem(BuildContext context, BudgetStatus status) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final title = _activeController.budgetLabelFor(status);
    final periodName = _activeController.periodNameById(status.periodId);
    final showPeriodSubtitle = _activeController.selectedPeriodId == null;

    if (!status.configured) {
      return Container(
        key: Key(
          'budget_card_unconfigured_${status.periodId}_${status.categoryId ?? 'total'}',
        ),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: SakuvaTheme.background,
          borderRadius: BorderRadius.circular(SakuvaTheme.radiusControl),
          border: Border.all(color: SakuvaTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (showPeriodSubtitle) ...<Widget>[
              const SizedBox(height: 2),
              Text(
                periodName,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: SakuvaTheme.mutedForeground,
                ),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              'Anggaran belum diatur',
              style: theme.textTheme.labelMedium?.copyWith(
                color: SakuvaTheme.mutedForeground,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Pengeluaran aktual: ${RupiahFormatter.format(status.actualExpense)}',
              style: SakuvaTheme.tabularNumStyle(
                theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(
                key: Key(
                  'budget_configure_${status.periodId}_${status.categoryId ?? 'total'}',
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(120, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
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
        : SakuvaTheme.deepForest;
    final Color statusColor = isExceeded
        ? semantic.danger
        : isWarning
        ? semantic.warningSoftForeground
        : semantic.success;
    final String statusText = isExceeded
        ? 'Melewati batas'
        : isWarning
        ? 'Mendekati batas'
        : 'Terkendali';

    return Container(
      key: Key('budget_card_${status.id}'),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(16, 14, 10, 12),
      decoration: BoxDecoration(
        color: SakuvaTheme.surface,
        borderRadius: BorderRadius.circular(SakuvaTheme.radiusControl),
        border: Border.all(color: SakuvaTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        showPeriodSubtitle
                            ? '$periodName • $statusText'
                            : statusText,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '$utilizationPercent%',
                  style: SakuvaTheme.tabularNumStyle(
                    theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                    color: isExceeded ? colorScheme.error : colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: SakuvaRoundedProgressBar(
              value: utilization,
              color: barColor,
              backgroundColor: semantic.surfaceMuted,
              height: 6,
            ),
          ),
          const SizedBox(height: 8),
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
                          color: SakuvaTheme.mutedForeground,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                key: Key('budget_edit_${status.id}'),
                tooltip: 'Edit anggaran',
                color: SakuvaTheme.mutedForeground,
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                onPressed: _activeController.isSubmitting
                    ? null
                    : () => _showBudgetDialog(existing: status),
                icon: const Icon(Icons.edit_outlined, size: 19),
              ),
              IconButton(
                key: Key('budget_delete_${status.id}'),
                tooltip: 'Hapus anggaran',
                color: SakuvaTheme.mutedForeground,
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                onPressed: _activeController.isSubmitting
                    ? null
                    : () => _confirmAndDelete(status),
                icon: const Icon(Icons.delete_outline, size: 19),
              ),
            ],
          ),
          if (isExceeded) ...<Widget>[
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Text(
                'Pengeluaran telah melewati batas anggaran yang ditetapkan.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.error,
                ),
              ),
            ),
          ],
        ],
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

class _BudgetConfirmDeleteDialog extends StatefulWidget {
  const _BudgetConfirmDeleteDialog({required this.label});

  final String label;

  @override
  State<_BudgetConfirmDeleteDialog> createState() =>
      _BudgetConfirmDeleteDialogState();
}

class _BudgetConfirmDeleteDialogState
    extends State<_BudgetConfirmDeleteDialog> {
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
      title: const Text('Hapus Anggaran'),
      content: Text(
        'Anggaran untuk "${widget.label}" akan dihapus permanen. Pengeluaran yang sudah tercatat tetap tersimpan.',
      ),
      actions: <Widget>[
        TextButton(
          key: const Key('budget_cancel_delete_button'),
          style: TextButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: _isClosing ? null : () => _close(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('budget_confirm_delete_button'),
          style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: _isClosing ? null : () => _close(true),
          child: const Text('Hapus'),
        ),
      ],
    );
  }
}

class _BudgetDialogState extends State<_BudgetDialog> {
  late final TextEditingController _amountController;
  late String _selectedPeriodId;
  String? _selectedCategoryId;
  bool _isClosing = false;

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
    setState(() {
      _isClosing = true;
    });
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
              onChanged: _isClosing
                  ? null
                  : (value) {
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
              onChanged: _isClosing
                  ? null
                  : (value) {
                      setState(() => _selectedCategoryId = value);
                    },
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('budget_dialog_amount'),
              controller: _amountController,
              enabled: !_isClosing,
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
          onPressed: _isClosing ? null : _cancel,
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('budget_dialog_save'),
          style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: _isClosing ? null : _submit,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
