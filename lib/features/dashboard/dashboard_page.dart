import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/sakuva_theme.dart';
import '../../app/widgets/sakuva_ui.dart';
import '../../core/format/rupiah_formatter.dart';
import '../financial/data/sakuva_financial_api.dart';
import '../financial/models/financial_models.dart';
import 'dashboard_controller.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({
    super.key,
    required this.api,
    this.controller,
    this.onNavigateToQuickAdd,
    this.onNavigateToOnboarding,
    this.onNavigateToInsights,
    this.onNavigateToForecast,
    this.onNavigateToGuidance,
    this.onNavigateToHealthCheck,
    this.onNavigateToTracking,
  });

  final SakuvaFinancialApi api;
  final DashboardController? controller;
  final VoidCallback? onNavigateToQuickAdd;
  final VoidCallback? onNavigateToOnboarding;
  final VoidCallback? onNavigateToInsights;
  final VoidCallback? onNavigateToForecast;
  final VoidCallback? onNavigateToGuidance;
  final VoidCallback? onNavigateToHealthCheck;
  final VoidCallback? onNavigateToTracking;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  DashboardController? _ownedController;
  late DashboardController _activeController;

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
      _ownedController = DashboardController(api: widget.api);
      _activeController = _ownedController!;
    }
  }

  void _ensureInitialized() {
    if (!_activeController.hasInitialized) {
      _activeController.load();
    }
  }

  @override
  void didUpdateWidget(covariant DashboardPage oldWidget) {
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

  void _goToQuickAdd() {
    if (widget.onNavigateToQuickAdd != null) {
      widget.onNavigateToQuickAdd!();
      return;
    }
    if (mounted) {
      context.go('/app/quick-add');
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

  void _goToInsights() {
    if (widget.onNavigateToInsights != null) {
      widget.onNavigateToInsights!();
      return;
    }
    if (mounted) {
      context.go('/app/insights');
    }
  }

  void _goToForecast() {
    if (widget.onNavigateToForecast != null) {
      widget.onNavigateToForecast!();
      return;
    }
    if (mounted) {
      context.go('/app/forecast');
    }
  }

  void _goToGuidance() {
    if (widget.onNavigateToGuidance != null) {
      widget.onNavigateToGuidance!();
      return;
    }
    if (mounted) {
      final periodId = _activeController.selectedPeriodId;
      final route = periodId != null && periodId.trim().isNotEmpty
          ? '/app/guidance?period_id=${Uri.encodeQueryComponent(periodId.trim())}'
          : '/app/guidance';
      context.go(route);
    }
  }

  void _goToHealthCheck() {
    if (widget.onNavigateToHealthCheck != null) {
      widget.onNavigateToHealthCheck!();
      return;
    }
    if (mounted) {
      final periodId = _activeController.selectedPeriodId;
      final route = periodId != null && periodId.trim().isNotEmpty
          ? '/app/health-check?period_id=${Uri.encodeQueryComponent(periodId.trim())}'
          : '/app/health-check';
      context.go(route);
    }
  }

  void _goToTracking() {
    if (widget.onNavigateToTracking != null) {
      widget.onNavigateToTracking!();
      return;
    }
    if (mounted) {
      context.go('/app/tracking');
    }
  }

  String _trackingStatusLabel(TrackingStatus status) {
    return switch (status) {
      TrackingStatus.complete => 'Lengkap',
      TrackingStatus.noSpending => 'Tidak Ada Pengeluaran',
      TrackingStatus.dailySummary => 'Ringkasan Harian',
      TrackingStatus.incomplete => 'Belum Lengkap (bukan Rp0)',
      TrackingStatus.unknown => 'Belum Dicatat (bukan Rp0)',
    };
  }

  String _periodSelectorLabel(FinancialPeriod period) =>
      '${period.name} (${period.startDate} – ${period.endDate})';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: _activeController,
      builder: (context, _) {
        final summary = _activeController.summary;
        final periods = _activeController.periods;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Dashboard SAKUVA',
                              style: theme.textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(
                                  Icons.fact_check_outlined,
                                  size: 16,
                                  color: colorScheme.primary,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'Data aktual',
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      color: colorScheme.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Muat ulang dashboard',
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        onPressed: _activeController.isLoading
                            ? null
                            : _activeController.refresh,
                        icon: const Icon(Icons.refresh),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_activeController.errorMessage != null) ...<Widget>[
                    Card(
                      color: colorScheme.errorContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Text(
                              _activeController.errorMessage!,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onErrorContainer,
                              ),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(120, 44),
                              ),
                              onPressed: _activeController.refresh,
                              child: const Text('Coba Lagi'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_activeController.isLoading && summary == null)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (_activeController.hasNoPeriod) ...<Widget>[
                    _buildEmptyPeriodState(context),
                    const SizedBox(height: 12),
                  ] else if (summary != null) ...<Widget>[
                    _buildKpiSection(context, summary),
                    const SizedBox(height: 12),
                  ],
                  FilledButton.icon(
                    key: const Key('dashboard_quick_add_cta'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                    ),
                    onPressed: _goToQuickAdd,
                    icon: const Icon(Icons.flash_on_outlined),
                    label: const Text('Catat Cepat Pengeluaran'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const Key('dashboard_insights_cta'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 10,
                            ),
                          ),
                          onPressed: _goToInsights,
                          icon: const Icon(Icons.insights_outlined, size: 18),
                          label: const Text(
                            'Lihat Ritme Saku (Wawasan)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const Key('dashboard_forecast_cta'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 10,
                            ),
                          ),
                          onPressed: _goToForecast,
                          icon: const Icon(
                            Icons.trending_up_outlined,
                            size: 18,
                          ),
                          label: const Text(
                            'Prediksi Saku',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const Key('dashboard_health_check_cta'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 10,
                            ),
                          ),
                          onPressed: _goToHealthCheck,
                          icon: const Icon(
                            Icons.health_and_safety_outlined,
                            size: 18,
                          ),
                          label: const Text(
                            'Cek Kesehatan',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const Key('dashboard_tracking_cta'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 10,
                            ),
                          ),
                          onPressed: _goToTracking,
                          icon: const Icon(Icons.fact_check_outlined, size: 18),
                          label: const Text(
                            'Check-in Harian',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: colorScheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(
                        SakuvaTheme.radiusCard,
                      ),
                      border: Border.all(color: SakuvaTheme.border),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Icon(
                                  Icons.menu_book_outlined,
                                  color: colorScheme.primary,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      'Belajar dari Pola',
                                      style: theme.textTheme.labelLarge
                                          ?.copyWith(
                                            color: colorScheme.primary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Langkah praktis sesuai pola pengeluaranmu, tanpa kuis.',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            key: const Key('dashboard_guidance_cta'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                            ),
                            onPressed: _goToGuidance,
                            icon: const Icon(
                              Icons.menu_book_outlined,
                              size: 18,
                            ),
                            label: const Text('Panduan Saku'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (periods.isNotEmpty) ...<Widget>[
                    DropdownButtonFormField<String>(
                      key: const Key('dashboard_period_selector'),
                      initialValue:
                          periods.any(
                            (p) => p.id == _activeController.selectedPeriodId,
                          )
                          ? _activeController.selectedPeriodId
                          : periods.first.id,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Periode Keuangan',
                        border: OutlineInputBorder(),
                      ),
                      selectedItemBuilder: (context) => periods
                          .map(
                            (period) => Text(
                              _periodSelectorLabel(period),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          )
                          .toList(),
                      items: periods
                          .map(
                            (period) => DropdownMenuItem<String>(
                              value: period.id,
                              child: Text(_periodSelectorLabel(period)),
                            ),
                          )
                          .toList(),
                      onChanged: _activeController.isLoading
                          ? null
                          : (value) {
                              if (value != null) {
                                _activeController.selectPeriod(value);
                              }
                            },
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (summary != null) ...<Widget>[
                    _buildTrendsSection(context, _activeController.trends),
                    const SizedBox(height: 12),
                    _buildSafeToSpendCard(context),
                    const SizedBox(height: 12),
                    _buildTrackingStatusCard(context, summary.trackingStatus),
                    const SizedBox(height: 12),
                    _buildBudgetSection(context, summary.budgetStatus),
                    const SizedBox(height: 12),
                    _buildCategoryTotalsSection(
                      context,
                      _activeController.categoryTotals,
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyPeriodState(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      key: const Key('dashboard_empty_period'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Belum Ada Periode Keuangan',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Buat periode keuangan pertama Anda untuk melihat ringkasan '
              'saldo aktual, anggaran, dan tren pengeluaran harian.',
            ),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('dashboard_create_period_cta'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
              onPressed: _goToOnboarding,
              child: const Text('Buat Periode Awal'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKpiSection(BuildContext context, DashboardSummary summary) {
    final theme = Theme.of(context);
    final semantic = SakuvaTheme.semanticOf(context);
    final openingLabel = summary.openingBalance != null
        ? RupiahFormatter.format(summary.openingBalance!)
        : '-';
    final bool isNegative = summary.availableBalance < 0;

    return DecoratedBox(
      key: const Key('dashboard_hero_balance_card'),
      decoration: BoxDecoration(
        color: semantic.surfaceInverse,
        borderRadius: BorderRadius.circular(SakuvaTheme.radiusDialog),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'SALDO TERSEDIA',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: SakuvaTheme.freshMint,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SakuvaStatusPill(
                  label: 'Aktual',
                  backgroundColor: Colors.white.withValues(alpha: 0.14),
                  foregroundColor: semantic.surfaceInverseForeground,
                  icon: Icons.fact_check_outlined,
                ),
              ],
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                RupiahFormatter.format(summary.availableBalance),
                style: SakuvaTheme.tabularNumStyle(
                  theme.textTheme.displaySmall,
                  color: isNegative
                      ? SakuvaTheme.warmAmber
                      : semantic.surfaceInverseForeground,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isNegative
                  ? 'Saldo tercatat di bawah Rp0 pada periode ini.'
                  : 'Biar hari ini tetap terkendali.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: semantic.surfaceInverseForeground.withValues(
                  alpha: 0.78,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Divider(height: 1, color: Colors.white.withValues(alpha: 0.14)),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Icon(
                        Icons.arrow_downward_rounded,
                        size: 16,
                        color: SakuvaTheme.freshMint,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Pemasukan',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: semantic.surfaceInverseForeground
                                    .withValues(alpha: 0.72),
                              ),
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                RupiahFormatter.format(
                                  summary.totalIncome,
                                  showPlus: summary.totalIncome > 0,
                                ),
                                style: SakuvaTheme.tabularNumStyle(
                                  theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                  color: SakuvaTheme.freshMint,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Icon(
                        Icons.arrow_upward_rounded,
                        size: 16,
                        color: SakuvaTheme.warmAmber,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Pengeluaran',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: semantic.surfaceInverseForeground
                                    .withValues(alpha: 0.72),
                              ),
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                RupiahFormatter.format(summary.totalExpense),
                                style: SakuvaTheme.tabularNumStyle(
                                  theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                  color: semantic.surfaceInverseForeground,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Saldo Awal Periode',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: semantic.surfaceInverseForeground.withValues(
                        alpha: 0.72,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      openingLabel,
                      style: SakuvaTheme.tabularNumStyle(
                        theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        color: semantic.surfaceInverseForeground.withValues(
                          alpha: 0.9,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSafeToSpendCard(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      key: const Key('dashboard_safe_to_spend_card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  Icons.shield_outlined,
                  color: colorScheme.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Batas Aman Harian (Safe-to-Spend)',
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              kSafeToSpendUnavailableMessage,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrackingStatusCard(BuildContext context, TrackingStatus status) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: <Widget>[
            Icon(Icons.fact_check_outlined, color: colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Status Pencatatan Hari Ini',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _trackingStatusLabel(status),
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              key: const Key('dashboard_tracking_status_cta'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(44, 44),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              onPressed: _goToTracking,
              child: const Text('Check-in'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBudgetSection(
    BuildContext context,
    List<BudgetStatus> budgetStatuses,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Status Anggaran (Data aktual)',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            if (budgetStatuses.isEmpty)
              const Text(
                'Belum ada anggaran atau pengeluaran pada periode ini.',
              )
            else
              ...budgetStatuses.map((status) {
                final label = _activeController.budgetLabelFor(status);
                if (!status.configured) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                label,
                                style: theme.textTheme.titleSmall,
                              ),
                            ),
                            Text(
                              RupiahFormatter.format(status.actualExpense),
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Anggaran belum diatur',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  );
                }

                final utilization = status.utilization ?? 0.0;
                final percentage = (utilization * 100).round();
                final budgetAmount = status.budgetAmount ?? 0;
                final exceeded = budgetAmount > 0 && utilization >= 1.0;
                final warning =
                    !exceeded && budgetAmount > 0 && utilization >= 0.8;
                final Color barColor = exceeded
                    ? colorScheme.error
                    : warning
                    ? SakuvaTheme.warmAmber
                    : SakuvaTheme.freshMint;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          SakuvaCategoryAvatar(categoryName: label, size: 36),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              label,
                              style: theme.textTheme.titleSmall,
                            ),
                          ),
                          Text(
                            '$percentage%',
                            style: SakuvaTheme.tabularNumStyle(
                              theme.textTheme.labelLarge,
                              color: exceeded
                                  ? colorScheme.error
                                  : colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SakuvaRoundedProgressBar(
                        value: utilization,
                        color: barColor,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${RupiahFormatter.format(status.actualExpense)} '
                        'dari ${RupiahFormatter.format(status.budgetAmount!)}',
                        style: SakuvaTheme.tabularNumStyle(
                          theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryTotalsSection(
    BuildContext context,
    List<CategoryExpenseTotal> totals,
  ) {
    final theme = Theme.of(context);
    var maxAmount = 0;
    for (final item in totals) {
      if (item.totalAmount > maxAmount) {
        maxAmount = item.totalAmount;
      }
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Pengeluaran per Kategori (Data aktual)',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            if (totals.isEmpty)
              const Text('Belum ada pengeluaran berkategori pada periode ini.')
            else
              ...totals.map((item) {
                final ratio = maxAmount > 0
                    ? item.totalAmount / maxAmount
                    : 0.0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          SakuvaCategoryAvatar(
                            categoryName: item.categoryName,
                            size: 36,
                          ),
                          const SizedBox(width: 10),
                          Expanded(child: Text(item.categoryName)),
                          Text(
                            RupiahFormatter.format(item.totalAmount),
                            style: SakuvaTheme.tabularNumStyle(
                              theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      SakuvaRoundedProgressBar(
                        value: ratio,
                        color: SakuvaTheme.freshMint,
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildTrendsSection(BuildContext context, List<TrendPoint> trends) {
    final theme = Theme.of(context);
    var maxAmount = 0;
    for (final point in trends) {
      if (point.totalExpense > maxAmount) {
        maxAmount = point.totalExpense;
      }
    }
    final List<TrendPoint> chartPoints = trends.length > 7
        ? trends.sublist(trends.length - 7)
        : trends;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Tren Pengeluaran Harian Terkonfirmasi (Data aktual)',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Hanya menampilkan hari terkonfirmasi; hari yang belum dicatat '
              'tidak dihitung sebagai Rp0.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            if (trends.isEmpty)
              const Text('Belum ada hari terkonfirmasi pada periode ini.')
            else ...<Widget>[
              SizedBox(
                height: 112,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: chartPoints.map((point) {
                    final double ratio = maxAmount > 0
                        ? (point.totalExpense / maxAmount).clamp(0.08, 1.0)
                        : 0.08;
                    final String shortDay = point.date.length >= 10
                        ? point.date.substring(8, 10)
                        : point.date;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: <Widget>[
                            Expanded(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: FractionallySizedBox(
                                  heightFactor: ratio,
                                  widthFactor: 0.72,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: SakuvaTheme.freshMint,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              shortDay,
                              style: SakuvaTheme.tabularNumStyle(
                                theme.textTheme.labelSmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 14),
              ...trends.map((point) {
                final ratio = maxAmount > 0
                    ? point.totalExpense / maxAmount
                    : 0.0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              point.date,
                              style: SakuvaTheme.tabularNumStyle(
                                theme.textTheme.bodyMedium,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            RupiahFormatter.format(point.totalExpense),
                            style: SakuvaTheme.tabularNumStyle(
                              theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      SakuvaRoundedProgressBar(
                        value: ratio,
                        color: SakuvaTheme.freshMint,
                        height: 6,
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}
