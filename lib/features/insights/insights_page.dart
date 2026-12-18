import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/sakuva_theme.dart';
import '../../app/widgets/sakuva_ui.dart';
import '../financial/data/sakuva_financial_api.dart';
import '../financial/models/financial_models.dart';
import 'insights_controller.dart';
import 'insights_presenter.dart';

class InsightsPage extends StatefulWidget {
  const InsightsPage({
    super.key,
    required this.api,
    this.controller,
    this.initialPeriodId,
    this.onNavigateToGuidance,
    this.onNavigateToHealthCheck,
  });

  final SakuvaFinancialApi api;
  final InsightsController? controller;
  final String? initialPeriodId;
  final VoidCallback? onNavigateToGuidance;
  final VoidCallback? onNavigateToHealthCheck;

  void _openHealthCheck(BuildContext context, String? periodId) {
    if (onNavigateToHealthCheck != null) {
      onNavigateToHealthCheck!();
      return;
    }
    final String route = periodId != null
        ? '/app/health-check?period_id=${Uri.encodeQueryComponent(periodId)}'
        : '/app/health-check';
    GoRouter.of(context).push(route);
  }

  @override
  State<InsightsPage> createState() => _InsightsPageState();
}

class _InsightsPageState extends State<InsightsPage> {
  InsightsController? _ownedController;
  late InsightsController _activeController;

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
      _ownedController = InsightsController(api: widget.api);
      _activeController = _ownedController!;
    }
  }

  void _ensureInitialized() {
    if (!_activeController.hasInitialized) {
      _activeController.loadInitial(initialPeriodId: widget.initialPeriodId);
    }
  }

  @override
  void didUpdateWidget(covariant InsightsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool controllerSwapped = widget.controller != oldWidget.controller;
    final bool ownedApiChanged =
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

  String _periodSelectorLabel(FinancialPeriod period) =>
      '${period.name} (${period.startDate} – ${period.endDate})';

  void _goToGuidance() {
    if (widget.onNavigateToGuidance != null) {
      widget.onNavigateToGuidance!();
      return;
    }
    if (!mounted) {
      return;
    }
    final String? periodId = _activeController.selectedPeriodId;
    final String route = periodId != null
        ? '/app/guidance?period_id=${Uri.encodeQueryComponent(periodId)}'
        : '/app/guidance';
    context.go(route);
  }

  void _goToForecast() {
    if (!mounted) {
      return;
    }
    final String? periodId = _activeController.selectedPeriodId;
    final String route = periodId != null
        ? '/app/forecast?period_id=${Uri.encodeQueryComponent(periodId)}'
        : '/app/forecast';
    unawaited(context.push<void>(route));
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: _activeController,
      builder: (context, _) {
        final List<FinancialPeriod> periods = _activeController.periods;
        final ({List<BehaviorInsight> active, List<BehaviorInsight> history})
        partitioned = partitionInsights(_activeController.insights);

        return SingleChildScrollView(
          child: SakuvaPageFrame(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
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
                            'Ritme Saku',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Kenali pola pengeluaran, siapkan langkah berbasis aturan yang dapat dijelaskan.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: SakuvaTheme.mutedForeground,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: const Key('insights_refresh_button'),
                      tooltip: 'Muat ulang wawasan',
                      color: SakuvaTheme.deepForest,
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      onPressed:
                          (_activeController.isLoadingPeriods ||
                              _activeController.isLoadingInsights)
                          ? null
                          : _activeController.selectedPeriodId != null
                          ? _activeController.refreshInsights
                          : () => _activeController.loadInitial(
                              initialPeriodId: widget.initialPeriodId,
                            ),
                      icon: const Icon(Icons.refresh_rounded, size: 22),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (periods.isNotEmpty) ...<Widget>[
                  DropdownButtonFormField<String>(
                    key: const Key('insights_period_selector'),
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
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          SakuvaTheme.radiusControl,
                        ),
                        borderSide: const BorderSide(color: SakuvaTheme.border),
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
                    onChanged: _activeController.isLoadingPeriods
                        ? null
                        : (value) {
                            if (value != null) {
                              _activeController.selectPeriod(value);
                            }
                          },
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    key: const Key('insights_analyze_button'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                    ),
                    onPressed:
                        (_activeController.isAnalyzing ||
                            _activeController.selectedPeriodId == null)
                        ? null
                        : _activeController.analyzeSelectedPeriod,
                    icon: _activeController.isAnalyzing
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colorScheme.onPrimary,
                            ),
                          )
                        : const Icon(Icons.insights_outlined, size: 19),
                    label: Text(
                      _activeController.isAnalyzing
                          ? 'Menganalisis Ritme Saku...'
                          : 'Analisis Ritme Saku',
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (_activeController.feedbackMessage != null) ...<Widget>[
                  _BannerCard(
                    key: const Key('insights_feedback_banner'),
                    backgroundColor: colorScheme.secondary.withValues(
                      alpha: 0.2,
                    ),
                    foregroundColor: colorScheme.onSurface,
                    icon: Icons.check_circle_outline,
                    message: _activeController.feedbackMessage!,
                  ),
                  const SizedBox(height: 12),
                ],
                if (_activeController.mutationErrorMessage != null) ...<Widget>[
                  _BannerCard(
                    key: const Key('insights_mutation_error_banner'),
                    backgroundColor:
                        _activeController.isPostMutationRefreshWarning
                        ? colorScheme.tertiary.withValues(alpha: 0.25)
                        : colorScheme.errorContainer,
                    foregroundColor:
                        _activeController.isPostMutationRefreshWarning
                        ? colorScheme.onSurface
                        : colorScheme.onErrorContainer,
                    icon: _activeController.isPostMutationRefreshWarning
                        ? Icons.warning_amber_rounded
                        : Icons.error_outline,
                    message: _activeController.mutationErrorMessage!,
                    actionLabel: 'Muat Ulang',
                    onAction: _activeController.refreshInsights,
                  ),
                  const SizedBox(height: 12),
                ],
                if (_activeController.periodsErrorMessage != null)
                  _BannerCard(
                    key: const Key('insights_periods_error_banner'),
                    backgroundColor: colorScheme.errorContainer,
                    foregroundColor: colorScheme.onErrorContainer,
                    icon: Icons.error_outline,
                    message: _activeController.periodsErrorMessage!,
                    actionLabel: 'Coba Lagi',
                    onAction: () => _activeController.loadInitial(
                      initialPeriodId: widget.initialPeriodId,
                    ),
                  )
                else if (_activeController.isLoadingPeriods ||
                    (_activeController.isLoadingInsights &&
                        _activeController.insights.isEmpty))
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (_activeController.hasNoPeriod)
                  _buildNoPeriodState(context)
                else if (_activeController.insightsErrorMessage != null)
                  _BannerCard(
                    key: const Key('insights_error_banner'),
                    backgroundColor: colorScheme.errorContainer,
                    foregroundColor: colorScheme.onErrorContainer,
                    icon: Icons.error_outline,
                    message: _activeController.insightsErrorMessage!,
                    actionLabel: 'Coba Lagi',
                    onAction: _activeController.refreshInsights,
                  )
                else ...<Widget>[
                  if (_activeController.paginationState ==
                          InsightsPaginationState.partialError &&
                      _activeController.partialErrorMessage !=
                          null) ...<Widget>[
                    _BannerCard(
                      key: const Key('insights_partial_error_banner'),
                      backgroundColor: colorScheme.tertiary.withValues(
                        alpha: 0.25,
                      ),
                      foregroundColor: colorScheme.onSurface,
                      icon: Icons.warning_amber_rounded,
                      message: _activeController.partialErrorMessage!,
                      actionLabel: 'Muat Ulang Riwayat',
                      onAction: _activeController.retryPagination,
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_activeController.paginationState ==
                      InsightsPaginationState.truncatedAtLimit) ...<Widget>[
                    _BannerCard(
                      key: const Key('insights_truncated_banner'),
                      backgroundColor: colorScheme.tertiary.withValues(
                        alpha: 0.2,
                      ),
                      foregroundColor: colorScheme.onSurface,
                      icon: Icons.info_outline,
                      message:
                          'Menampilkan hingga ${_activeController.insights.length} '
                          'wawasan terbaru ($kMaxInsightPages halaman). '
                          'Riwayat yang lebih lama mungkin tersedia di server.',
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_activeController.insights.isEmpty)
                    _buildEmptyInsightsState(context)
                  else ...<Widget>[
                    Text(
                      'Wawasan Aktif (${partitioned.active.length})',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (partitioned.active.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Text(
                          'Tidak ada wawasan aktif saat ini. Catatan keuanganmu tetap terkendali.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: SakuvaTheme.mutedForeground,
                          ),
                        ),
                      )
                    else
                      ...partitioned.active.map(
                        (insight) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _InsightCard(
                            insight: insight,
                            fallbackPeriod: _activeController.selectedPeriod,
                            isUpdating: _activeController.isUpdatingInsight(
                              insight.id,
                            ),
                            onResolve: () =>
                                _activeController.updateInsightStatus(
                                  insight.id,
                                  BehaviorInsightStatusUpdate.resolved,
                                ),
                            onDismiss: () =>
                                _activeController.updateInsightStatus(
                                  insight.id,
                                  BehaviorInsightStatusUpdate.dismissed,
                                ),
                          ),
                        ),
                      ),
                    if (partitioned.history.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 12),
                      Text(
                        'Riwayat Wawasan (${partitioned.history.length})',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...partitioned.history.map(
                        (insight) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _InsightCard(
                            insight: insight,
                            fallbackPeriod: _activeController.selectedPeriod,
                            isUpdating: false,
                          ),
                        ),
                      ),
                    ],
                  ],
                ],
                if (periods.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 22),
                  const Divider(height: 1, color: SakuvaTheme.border),
                  const SizedBox(height: 18),
                  Text(
                    'LANGKAH LANJUTAN',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: SakuvaTheme.mutedForeground,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.9,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Prediksi sebelum akhir periode',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Lihat estimasi arus kas 7 hari jika data terkonfirmasi memadai. Hasil selalu diberi label kualitas data dan dipisahkan dari angka aktual.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: SakuvaTheme.mutedForeground,
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    key: const Key('insights_forecast_cta'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(double.infinity, 46),
                    ),
                    onPressed: _goToForecast,
                    icon: const Icon(Icons.trending_up_outlined, size: 18),
                    label: const Text('Lihat Prediksi Saku'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    key: const Key('insights_guidance_cta'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 46),
                    ),
                    onPressed: _goToGuidance,
                    icon: const Icon(Icons.menu_book_outlined, size: 18),
                    label: const Text('Panduan Saku (opsional)'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    key: const Key('insights_health_check_cta'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 46),
                    ),
                    onPressed: () => widget._openHealthCheck(
                      context,
                      _activeController.selectedPeriodId,
                    ),
                    icon: const Icon(
                      Icons.health_and_safety_outlined,
                      size: 18,
                    ),
                    label: const Text('Cek Kondisi Keuangan (opsional)'),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildNoPeriodState(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      key: const Key('insights_no_period_state'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SakuvaTheme.surface,
        borderRadius: BorderRadius.circular(SakuvaTheme.radiusControl),
        border: Border.all(color: SakuvaTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Belum Ada Periode Keuangan',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Buat periode keuangan terlebih dahulu agar Ritme Saku dapat '
            'membaca pola pengeluaran dan anggaranmu.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: SakuvaTheme.mutedForeground,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyInsightsState(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      key: const Key('insights_empty_state'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: const BoxDecoration(
        color: SakuvaTheme.surface,
        border: Border(
          left: BorderSide(color: SakuvaTheme.freshMint, width: 3),
          top: BorderSide(color: SakuvaTheme.border),
          right: BorderSide(color: SakuvaTheme.border),
          bottom: BorderSide(color: SakuvaTheme.border),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Belum Ada Wawasan pada Periode Ini',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Tekan "Analisis Ritme Saku" untuk memeriksa anggaran, laju '
            'pengeluaran, dan pola kategori. Jika anggaran belum diatur atau '
            'riwayat harian belum cukup, wawasan tidak akan dipaksakan.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: SakuvaTheme.mutedForeground,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({
    super.key,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final Color backgroundColor;
  final Color foregroundColor;
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      color: backgroundColor,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(icon, color: foregroundColor, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    message,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: foregroundColor,
                    ),
                  ),
                ),
              ],
            ),
            if (actionLabel != null && onAction != null) ...<Widget>[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(120, 44),
                  ),
                  onPressed: onAction,
                  child: Text(actionLabel!),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({
    required this.insight,
    required this.fallbackPeriod,
    required this.isUpdating,
    this.onResolve,
    this.onDismiss,
  });

  final BehaviorInsight insight;
  final FinancialPeriod? fallbackPeriod;
  final bool isUpdating;
  final VoidCallback? onResolve;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final String key = resolveRuleKey(insight);
    final int? version = resolveRuleVersion(insight);
    final String? scope = scopeLabel(insight.metricSnapshot);
    final String periodLabel = periodRangeLabel(
      insight.metricSnapshot,
      fallbackPeriod,
    );
    final List<InsightMetricRow> metrics = extractMetricRows(insight);
    final bool isCritical = insight.severity.toUpperCase() == 'CRITICAL';
    final bool isWarning = insight.severity.toUpperCase() == 'WARNING';

    final Color severityBg = isCritical
        ? colorScheme.errorContainer
        : isWarning
        ? colorScheme.tertiary.withValues(alpha: 0.3)
        : colorScheme.secondary.withValues(alpha: 0.25);
    final Color severityFg = isCritical
        ? colorScheme.onErrorContainer
        : colorScheme.onSurface;
    final IconData severityIcon = isCritical
        ? Icons.priority_high_rounded
        : isWarning
        ? Icons.warning_amber_rounded
        : Icons.info_outline;

    final IconData statusIcon = switch (insight.status) {
      BehaviorInsightStatus.active => Icons.radio_button_checked,
      BehaviorInsightStatus.resolved => Icons.check_circle_outline,
      BehaviorInsightStatus.dismissed => Icons.do_not_disturb_on_outlined,
    };

    final SakuvaSemanticColors semantic = SakuvaTheme.semanticOf(context);
    final Color accentColor = isCritical
        ? semantic.danger
        : isWarning
        ? SakuvaTheme.warmAmber
        : semantic.success;

    return Card(
      key: Key('insight_card_${insight.id}'),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: accentColor, width: 4)),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: <Widget>[
                _TagChip(
                  backgroundColor: severityBg,
                  foregroundColor: severityFg,
                  icon: severityIcon,
                  label: severityLabel(insight.severity),
                ),
                _TagChip(
                  backgroundColor: colorScheme.surfaceContainerHighest,
                  foregroundColor: colorScheme.onSurface,
                  icon: statusIcon,
                  label: statusLabel(insight.status),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(ruleTitle(key), style: theme.textTheme.titleMedium),
            if (scope != null) ...<Widget>[
              const SizedBox(height: 4),
              Text(scope, style: theme.textTheme.bodySmall),
            ],
            const SizedBox(height: 4),
            Text('Periode: $periodLabel', style: theme.textTheme.bodySmall),
            Text(
              'Waktu analisis: ${formatInsightTimestamp(insight.generatedAt)}'
              '${version != null ? ' • Aturan v$version' : ''}',
              style: theme.textTheme.bodySmall,
            ),
            if (metrics.isNotEmpty) ...<Widget>[
              const Divider(height: 20),
              ...metrics.map(
                (row) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          row.label,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        row.value,
                        style: SakuvaTheme.tabularNumStyle(
                          theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const Divider(height: 20),
            Text(
              resolveRecommendation(insight),
              style: theme.textTheme.bodyMedium,
            ),
            if (insight.status == BehaviorInsightStatus.active &&
                onResolve != null &&
                onDismiss != null) ...<Widget>[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  FilledButton.tonalIcon(
                    key: Key('insight_resolve_${insight.id}'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(140, 44),
                    ),
                    onPressed: isUpdating ? null : onResolve,
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Tandai Selesai'),
                  ),
                  OutlinedButton.icon(
                    key: Key('insight_dismiss_${insight.id}'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(116, 44),
                    ),
                    onPressed: isUpdating ? null : onDismiss,
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text('Abaikan'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({
    required this.backgroundColor,
    required this.foregroundColor,
    required this.icon,
    required this.label,
  });

  final Color backgroundColor;
  final Color foregroundColor;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: foregroundColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: foregroundColor,
            ),
          ),
        ],
      ),
    );
  }
}
