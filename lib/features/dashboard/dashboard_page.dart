import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/sakuva_theme.dart';
import '../../app/widgets/sakuva_ui.dart';
import '../../core/format/rupiah_formatter.dart';
import '../financial/data/sakuva_financial_api.dart';
import '../financial/models/financial_models.dart';
import 'dashboard_controller.dart';
import 'widgets/sakuva_expense_trend_chart.dart';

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
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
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
                              'Dashboard SAKUVA',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Data aktual',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: SakuvaTheme.mutedForeground,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Muat ulang dashboard',
                        style: IconButton.styleFrom(
                          minimumSize: const Size(44, 44),
                          foregroundColor: SakuvaTheme.deepForest,
                        ),
                        onPressed: _activeController.isLoading
                            ? null
                            : _activeController.refresh,
                        icon: const Icon(Icons.refresh_rounded, size: 22),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_activeController.errorMessage != null) ...<Widget>[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(
                          SakuvaTheme.radiusControl,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Text(
                            _activeController.errorMessage!,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onErrorContainer,
                            ),
                          ),
                          const SizedBox(height: 10),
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
                      minimumSize: const Size(double.infinity, 46),
                    ),
                    onPressed: _goToQuickAdd,
                    icon: const Icon(Icons.add_rounded, size: 20),
                    label: const Text('Catat Transaksi Cepat'),
                  ),
                  const SizedBox(height: 10),
                  _buildToolsStrip(context),
                  if (periods.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      key: const Key('dashboard_period_selector'),
                      initialValue:
                          periods.any(
                            (p) => p.id == _activeController.selectedPeriodId,
                          )
                          ? _activeController.selectedPeriodId
                          : periods.first.id,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'Periode Keuangan',
                        filled: true,
                        fillColor: SakuvaTheme.surface,
                        prefixIcon: const Padding(
                          padding: EdgeInsets.only(left: 12, right: 6),
                          child: Icon(
                            Icons.calendar_today_outlined,
                            size: 16,
                            color: SakuvaTheme.deepForest,
                          ),
                        ),
                        prefixIconConstraints: const BoxConstraints(
                          minWidth: 34,
                          minHeight: 34,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 12,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            SakuvaTheme.radiusControl,
                          ),
                          borderSide: const BorderSide(
                            color: SakuvaTheme.border,
                          ),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            SakuvaTheme.radiusControl,
                          ),
                        ),
                      ),
                      selectedItemBuilder: (context) => periods
                          .map(
                            (period) => Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                _periodSelectorLabel(period),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: SakuvaTheme.tabularNumStyle(
                                  theme.textTheme.bodyMedium?.copyWith(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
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
                  ],
                  if (summary != null) ...<Widget>[
                    const SizedBox(height: 18),
                    _buildTrendsSection(context, _activeController.trends),
                    const SizedBox(height: 22),
                    const Divider(height: 1, color: SakuvaTheme.border),
                    const SizedBox(height: 20),
                    _buildOperationalStatusSection(
                      context,
                      summary.trackingStatus,
                    ),
                    const SizedBox(height: 22),
                    const Divider(height: 1, color: SakuvaTheme.border),
                    const SizedBox(height: 20),
                    _buildBudgetSection(context, summary.budgetStatus),
                    const SizedBox(height: 22),
                    const Divider(height: 1, color: SakuvaTheme.border),
                    const SizedBox(height: 20),
                    _buildCategoryTotalsSection(
                      context,
                      _activeController.categoryTotals,
                    ),
                  ],
                  const SizedBox(height: 22),
                  const Divider(height: 1, color: SakuvaTheme.border),
                  const SizedBox(height: 18),
                  _buildLearningCompanionSection(context),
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
    return Container(
      key: const Key('dashboard_empty_period'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: SakuvaTheme.surface,
        borderRadius: BorderRadius.circular(SakuvaTheme.radiusCard),
        border: Border.all(color: SakuvaTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Belum Ada Periode Keuangan',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Buat periode keuangan pertama Anda untuk melihat ringkasan '
            'saldo aktual, anggaran, dan tren pengeluaran harian.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: SakuvaTheme.mutedForeground,
            ),
          ),
          const SizedBox(height: 14),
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
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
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
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Aktual',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: semantic.surfaceInverseForeground.withValues(
                      alpha: 0.68,
                    ),
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                RupiahFormatter.format(summary.availableBalance),
                style: SakuvaTheme.tabularNumStyle(
                  theme.textTheme.displaySmall?.copyWith(
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                    height: 1.1,
                  ),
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
                  alpha: 0.72,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Divider(height: 1, color: Colors.white.withValues(alpha: 0.14)),
            const SizedBox(height: 14),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            const Icon(
                              Icons.arrow_downward_rounded,
                              size: 13,
                              color: SakuvaTheme.freshMint,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                'Pemasukan',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: semantic.surfaceInverseForeground
                                      .withValues(alpha: 0.72),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            RupiahFormatter.format(
                              summary.totalIncome,
                              showPlus: summary.totalIncome > 0,
                            ),
                            style: SakuvaTheme.tabularNumStyle(
                              theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              color: SakuvaTheme.freshMint,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  VerticalDivider(
                    width: 24,
                    thickness: 1,
                    color: Colors.white.withValues(alpha: 0.14),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            const Icon(
                              Icons.arrow_upward_rounded,
                              size: 13,
                              color: SakuvaTheme.warmAmber,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                'Pengeluaran',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: semantic.surfaceInverseForeground
                                      .withValues(alpha: 0.72),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            RupiahFormatter.format(summary.totalExpense),
                            style: SakuvaTheme.tabularNumStyle(
                              theme.textTheme.titleMedium?.copyWith(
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
            const SizedBox(height: 14),
            Divider(height: 1, color: Colors.white.withValues(alpha: 0.14)),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Saldo Awal Periode',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: semantic.surfaceInverseForeground.withValues(
                        alpha: 0.70,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  openingLabel,
                  textAlign: TextAlign.right,
                  style: SakuvaTheme.tabularNumStyle(
                    theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    color: semantic.surfaceInverseForeground.withValues(
                      alpha: 0.92,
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

  Widget _buildToolsStrip(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: SakuvaTheme.border),
          bottom: BorderSide(color: SakuvaTheme.border),
        ),
      ),
      child: Column(
        children: <Widget>[
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: _DashboardToolCell(
                    key: const Key('dashboard_insights_cta'),
                    icon: Icons.insights_outlined,
                    label: 'Ritme Saku',
                    onTap: _goToInsights,
                  ),
                ),
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: SakuvaTheme.border,
                ),
                Expanded(
                  child: _DashboardToolCell(
                    key: const Key('dashboard_forecast_cta'),
                    icon: Icons.trending_up_outlined,
                    label: 'Prediksi Saku',
                    onTap: _goToForecast,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: SakuvaTheme.border),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: _DashboardToolCell(
                    key: const Key('dashboard_health_check_cta'),
                    icon: Icons.health_and_safety_outlined,
                    label: 'Cek Kesehatan',
                    onTap: _goToHealthCheck,
                  ),
                ),
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: SakuvaTheme.border,
                ),
                Expanded(
                  child: _DashboardToolCell(
                    key: const Key('dashboard_tracking_cta'),
                    icon: Icons.fact_check_outlined,
                    label: 'Check-in Harian',
                    onTap: _goToTracking,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLearningCompanionSection(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(
              Icons.menu_book_outlined,
              size: 18,
              color: colorScheme.primary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Belajar dari Pola',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: SakuvaTheme.darkNeutral,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Langkah praktis sesuai pola pengeluaranmu, tanpa kuis.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: SakuvaTheme.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            key: const Key('dashboard_guidance_cta'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
            onPressed: _goToGuidance,
            icon: const Icon(Icons.arrow_forward_rounded, size: 17),
            label: const Text('Panduan Saku'),
          ),
        ),
      ],
    );
  }

  Widget _buildOperationalStatusSection(
    BuildContext context,
    TrackingStatus status,
  ) {
    final theme = Theme.of(context);

    return Column(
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
                    'Status Pencatatan Hari Ini',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _trackingStatusLabel(status),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: SakuvaTheme.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            OutlinedButton(
              key: const Key('dashboard_tracking_status_cta'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(44, 44),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              onPressed: _goToTracking,
              child: const Text('Check-in'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          key: const Key('dashboard_safe_to_spend_card'),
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
      ],
    );
  }

  Widget _buildBudgetSection(
    BuildContext context,
    List<BudgetStatus> budgetStatuses,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'Status Anggaran (Data aktual)',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        if (budgetStatuses.isEmpty)
          Text(
            'Belum ada anggaran atau pengeluaran pada periode ini.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: SakuvaTheme.mutedForeground,
            ),
          )
        else
          ...budgetStatuses.asMap().entries.map((entry) {
            final int index = entry.key;
            final BudgetStatus status = entry.value;
            final label = _activeController.budgetLabelFor(status);
            final bool isLast = index == budgetStatuses.length - 1;

            if (!status.configured) {
              return Container(
                padding: EdgeInsets.only(
                  top: index == 0 ? 0 : 12,
                  bottom: isLast ? 0 : 12,
                ),
                decoration: isLast
                    ? null
                    : const BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: SakuvaTheme.border),
                        ),
                      ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            label,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          RupiahFormatter.format(status.actualExpense),
                          style: SakuvaTheme.tabularNumStyle(
                            theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Anggaran belum diatur',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: SakuvaTheme.mutedForeground,
                      ),
                    ),
                  ],
                ),
              );
            }

            final utilization = status.utilization ?? 0.0;
            final percentage = (utilization * 100).round();
            final budgetAmount = status.budgetAmount ?? 0;
            final exceeded = budgetAmount > 0 && utilization >= 1.0;
            final warning = !exceeded && budgetAmount > 0 && utilization >= 0.8;
            final Color barColor = exceeded
                ? colorScheme.error
                : warning
                ? SakuvaTheme.warmAmber
                : SakuvaTheme.deepForest;

            return Container(
              padding: EdgeInsets.only(
                top: index == 0 ? 0 : 12,
                bottom: isLast ? 0 : 12,
              ),
              decoration: isLast
                  ? null
                  : const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: SakuvaTheme.border),
                      ),
                    ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          label,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$percentage%',
                        style: SakuvaTheme.tabularNumStyle(
                          theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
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
                    height: 6,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${RupiahFormatter.format(status.actualExpense)} '
                    'dari ${RupiahFormatter.format(status.budgetAmount!)}',
                    style: SakuvaTheme.tabularNumStyle(
                      theme.textTheme.bodySmall,
                      color: SakuvaTheme.mutedForeground,
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'Pengeluaran per Kategori (Data aktual)',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        if (totals.isEmpty)
          Text(
            'Belum ada pengeluaran berkategori pada periode ini.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: SakuvaTheme.mutedForeground,
            ),
          )
        else
          ...totals.asMap().entries.map((entry) {
            final int index = entry.key;
            final CategoryExpenseTotal item = entry.value;
            final ratio = maxAmount > 0 ? item.totalAmount / maxAmount : 0.0;
            return Padding(
              padding: EdgeInsets.only(
                bottom: index == totals.length - 1 ? 0 : 12,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          item.categoryName,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        RupiahFormatter.format(item.totalAmount),
                        style: SakuvaTheme.tabularNumStyle(
                          theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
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
    );
  }

  Widget _buildTrendsSection(BuildContext context, List<TrendPoint> trends) {
    final theme = Theme.of(context);
    final List<TrendPoint> chartPoints = trends.length > 14
        ? trends.sublist(trends.length - 14)
        : trends;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'Tren Pengeluaran Harian Terkonfirmasi (Data aktual)',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          'Hanya menampilkan hari terkonfirmasi; hari yang belum dicatat '
          'tidak dihitung sebagai Rp0.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: SakuvaTheme.mutedForeground,
          ),
        ),
        const SizedBox(height: 12),
        if (trends.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: SakuvaTheme.surface,
              borderRadius: BorderRadius.circular(SakuvaTheme.radiusControl),
              border: Border.all(color: SakuvaTheme.border),
            ),
            child: Text(
              'Belum ada hari terkonfirmasi pada periode ini.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: SakuvaTheme.mutedForeground,
              ),
            ),
          )
        else ...<Widget>[
          Container(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
            decoration: BoxDecoration(
              color: SakuvaTheme.surface,
              borderRadius: BorderRadius.circular(SakuvaTheme.radiusControl),
              border: Border.all(color: SakuvaTheme.border),
            ),
            child: SakuvaExpenseTrendChart(points: chartPoints, height: 152),
          ),
          const SizedBox(height: 10),
          ...trends.asMap().entries.map((entry) {
            final int index = entry.key;
            final TrendPoint point = entry.value;
            final bool isLast = index == trends.length - 1;
            return Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: isLast
                  ? null
                  : const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: SakuvaTheme.border),
                      ),
                    ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Expanded(
                    child: Text(
                      point.date,
                      style: SakuvaTheme.tabularNumStyle(
                        theme.textTheme.bodySmall,
                        color: SakuvaTheme.mutedForeground,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    RupiahFormatter.format(point.totalExpense),
                    style: SakuvaTheme.tabularNumStyle(
                      theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ],
    );
  }
}

class _DashboardToolCell extends StatelessWidget {
  const _DashboardToolCell({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Row(
            children: <Widget>[
              Icon(icon, size: 17, color: SakuvaTheme.deepForest),
              const SizedBox(width: 8),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontSize: 13,
                      color: SakuvaTheme.darkNeutral,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
