import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/widgets/sakuva_ui.dart';
import '../financial/data/sakuva_financial_api.dart';
import '../financial/models/financial_models.dart';
import 'health_check_controller.dart';
import 'health_check_models.dart';

class HealthCheckPage extends StatefulWidget {
  const HealthCheckPage({
    super.key,
    required this.api,
    this.controller,
    this.initialPeriodId,
    this.onNavigateToRoute,
  });

  final SakuvaFinancialApi api;
  final HealthCheckController? controller;
  final String? initialPeriodId;
  final void Function(String route)? onNavigateToRoute;

  @override
  State<HealthCheckPage> createState() => _HealthCheckPageState();
}

class _HealthCheckPageState extends State<HealthCheckPage> {
  HealthCheckController? _ownedController;
  late HealthCheckController _activeController;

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
      _ownedController = HealthCheckController(api: widget.api);
      _activeController = _ownedController!;
    }
  }

  void _ensureInitialized() {
    if (!_activeController.hasInitialized) {
      _activeController.loadInitial(initialPeriodId: widget.initialPeriodId);
    }
  }

  @override
  void didUpdateWidget(covariant HealthCheckPage oldWidget) {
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

  void _navigateToRoute(String route) {
    if (widget.onNavigateToRoute != null) {
      widget.onNavigateToRoute!(route);
      return;
    }
    if (mounted) {
      context.go(route);
    }
  }

  String _readinessLabel(HealthCheckReadinessStatus status) {
    return switch (status) {
      HealthCheckReadinessStatus.unknown => 'Data Belum Tersedia',
      HealthCheckReadinessStatus.insufficient => 'Data Belum Cukup',
      HealthCheckReadinessStatus.limited => 'Evaluasi Terbatas',
      HealthCheckReadinessStatus.sufficient => 'Data Cukup Lengkap',
    };
  }

  String _indicatorStatusLabel(HealthCheckIndicatorStatus status) {
    return switch (status) {
      HealthCheckIndicatorStatus.evaluated => 'Dievaluasi',
      HealthCheckIndicatorStatus.unavailable => 'Belum Tersedia',
      HealthCheckIndicatorStatus.insufficientData => 'Data Belum Cukup',
      HealthCheckIndicatorStatus.notConfigured => 'Belum Dikonfigurasi',
      HealthCheckIndicatorStatus.unavailableNoIncomeBaseline =>
        'Belum Ada Pemasukan',
      HealthCheckIndicatorStatus.noExpenseBaseline =>
        'Belum Ada Pembanding Pengeluaran',
    };
  }

  String _periodSelectorLabel(FinancialPeriod period) =>
      '${period.name} (${period.startDate} – ${period.endDate})';

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: _activeController,
      builder: (BuildContext context, Widget? _) {
        final HealthCheckResult? result = _activeController.result;
        final List<FinancialPeriod> periods = _activeController.periods;
        final String? selectedPeriodId = _activeController.selectedPeriodId;
        final String? errorMessage = _activeController.errorMessage;
        final bool isInitialLoading =
            _activeController.isLoading &&
            result == null &&
            errorMessage == null;

        return Scaffold(
          body: RefreshIndicator(
            onRefresh: () => _activeController.refresh(),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: SakuvaPageFrame(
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
                                'Cek Kesehatan Keuangan',
                                style: theme.textTheme.headlineSmall,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Gambaran kebiasaan uang saku berbasis data terkonfirmasi (hanya-baca, tanpa skor kredit).',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          key: const Key('health_check_refresh_button'),
                          tooltip: 'Muat ulang evaluasi',
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                          onPressed: _activeController.isLoading
                              ? null
                              : () => _activeController.refresh(),
                          icon: const Icon(Icons.refresh),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (periods.isNotEmpty) ...<Widget>[
                      DropdownButtonFormField<String>(
                        key: const Key('health_check_period_dropdown'),
                        isExpanded: true,
                        initialValue:
                            periods.any((p) => p.id == selectedPeriodId)
                            ? selectedPeriodId
                            : null,
                        decoration: const InputDecoration(
                          labelText: 'Periode Keuangan',
                          border: OutlineInputBorder(),
                        ),
                        items: periods
                            .map(
                              (FinancialPeriod period) =>
                                  DropdownMenuItem<String>(
                                    value: period.id,
                                    child: Text(
                                      _periodSelectorLabel(period),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                            )
                            .toList(growable: false),
                        onChanged: _activeController.isLoading
                            ? null
                            : (String? value) {
                                if (value != null) {
                                  _activeController.selectPeriod(value);
                                }
                              },
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (isInitialLoading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (errorMessage != null) ...<Widget>[
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Icon(
                                    Icons.error_outline,
                                    color: colorScheme.error,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Evaluasi Belum Dapat Dimuat',
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: colorScheme.error,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                errorMessage,
                                style: theme.textTheme.bodyMedium,
                              ),
                              const SizedBox(height: 12),
                              FilledButton.icon(
                                key: const Key('health_check_error_retry'),
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(double.infinity, 44),
                                ),
                                onPressed: () => _activeController.refresh(),
                                icon: const Icon(Icons.refresh),
                                label: const Text('Coba Lagi'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ] else if (result != null) ...<Widget>[
                      if (_activeController.isLoadingHealthCheck) ...<Widget>[
                        const LinearProgressIndicator(),
                        const SizedBox(height: 12),
                      ],
                      _ReadinessHeaderSection(
                        result: result,
                        readinessLabel: _readinessLabel(result.readinessStatus),
                      ),
                      const SizedBox(height: 12),
                      if (result.hasLimitationBanner) ...<Widget>[
                        _LimitationBannerSection(result: result),
                        const SizedBox(height: 12),
                      ],
                      if (result.scoreSuppressed || result.overallScore == null)
                        _SuppressedScoreSection(result: result)
                      else
                        _OverallScoreSection(result: result),
                      const SizedBox(height: 16),
                      Text(
                        'Rincian 5 Indikator',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final HealthCheckIndicator indicator
                          in result.indicators)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _IndicatorTile(
                            indicator: indicator,
                            statusLabel: _indicatorStatusLabel(
                              indicator.status,
                            ),
                          ),
                        ),
                      if (result.limitations.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 8),
                        _LimitationsNotesSection(
                          limitations: result.limitations,
                        ),
                      ],
                      if (result.recommendations.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 16),
                        Text(
                          'Langkah Berikutnya',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (final HealthCheckRecommendation rec
                            in result.recommendations)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _RecommendationTile(
                              recommendation: rec,
                              periodId: result.periodId ?? selectedPeriodId,
                              onNavigate: _navigateToRoute,
                            ),
                          ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ReadinessHeaderSection extends StatelessWidget {
  const _ReadinessHeaderSection({
    required this.result,
    required this.readinessLabel,
  });

  final HealthCheckResult result;
  final String readinessLabel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final bool isSufficient =
        result.readinessStatus == HealthCheckReadinessStatus.sufficient;
    final Color badgeBg = isSufficient
        ? colorScheme.secondaryContainer
        : colorScheme.surfaceContainerHighest;
    final Color badgeFg = isSufficient
        ? colorScheme.onSecondaryContainer
        : colorScheme.onSurfaceVariant;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              key: const Key('health_check_readiness_badge'),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                readinessLabel,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: badgeFg,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(result.summaryExplanation, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: <Widget>[
                Text(
                  'Terkonfirmasi: ${result.confirmedDays}/${result.elapsedDays} hari',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  'Rinci/Rp0: ${result.detailConfirmedDays}',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  'Ringkasan: ${result.summaryConfirmedDays}',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  'Versi: ${result.algorithmVersion}',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LimitationBannerSection extends StatelessWidget {
  const _LimitationBannerSection({required this.result});

  final HealthCheckResult result;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    return Card(
      key: const Key('health_check_limitation_banner'),
      color: colorScheme.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(Icons.info_outline, color: colorScheme.onTertiaryContainer),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Skor dihitung dengan data terbatas (${result.confirmedDays} dari ${result.elapsedDays} hari berjalan). Jadikan panduan awal, bukan penilaian mutlak.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onTertiaryContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SuppressedScoreSection extends StatelessWidget {
  const _SuppressedScoreSection({required this.result});

  final HealthCheckResult result;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    return Card(
      key: const Key('health_check_suppressed_card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(Icons.hourglass_empty, color: colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Skor Keseluruhan Belum Ditampilkan',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              result.suppressionReason ?? 'Data terkonfirmasi belum cukup untuk menampilkan skor keseluruhan.',
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _OverallScoreSection extends StatelessWidget {
  const _OverallScoreSection({required this.result});

  final HealthCheckResult result;

  static String _formatScoreBand(String? rawBand) {
    final String? trimmed = rawBand?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return 'Evaluasi Kebiasaan';
    }
    return switch (trimmed.toUpperCase()) {
      'HEALTHY' => 'Kebiasaan Sehat',
      'GOOD' => 'Cukup Terarah',
      'FAIR' || 'MODERATE' => 'Perlu Penyesuaian Ringan',
      'ATTENTION' || 'NEEDS_ATTENTION' => 'Perlu Perhatian',
      'AT_RISK' || 'POOR' => 'Perlu Penyesuaian Segera',
      _ => trimmed,
    };
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    return Card(
      key: const Key('health_check_score_card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Container(
              width: 72,
              height: 72,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                '${result.overallScore}',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    _formatScoreBand(result.scoreBand),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Evaluasi per ${result.asOfDate}'
                    '${result.periodName != null ? ' • ${result.periodName}' : ''}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IndicatorTile extends StatelessWidget {
  const _IndicatorTile({required this.indicator, required this.statusLabel});

  final HealthCheckIndicator indicator;
  final String statusLabel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final bool isEvaluated =
        indicator.status == HealthCheckIndicatorStatus.evaluated;
    final int? weightPercent = indicator.effectiveWeight != null
        ? (indicator.effectiveWeight! * 100).round()
        : null;

    return Card(
      key: Key('health_check_indicator_${indicator.key.name}'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        indicator.title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        indicator.metricLabel,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Text(
                      isEvaluated && indicator.score != null
                          ? '${indicator.score}/100'
                          : statusLabel,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: isEvaluated
                            ? colorScheme.primary
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (weightPercent != null)
                      Text(
                        'Bobot $weightPercent%',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(indicator.explanation, style: theme.textTheme.bodyMedium),
            if (indicator.formulaBasis.trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: 4),
              Theme(
                data: theme.copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  key: Key('health_check_formula_${indicator.key.name}'),
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(bottom: 4),
                  visualDensity: VisualDensity.compact,
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  expandedAlignment: Alignment.centerLeft,
                  title: Text(
                    'Cara perhitungan',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colorScheme.primary,
                    ),
                  ),
                  children: <Widget>[
                    Text(
                      indicator.formulaBasis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            for (final String note in indicator.limitations) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                '• $note',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LimitationsNotesSection extends StatelessWidget {
  const _LimitationsNotesSection({required this.limitations});

  final List<String> limitations;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Keterbatasan & Catatan Data',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            for (final String note in limitations) ...<Widget>[
              Text(
                '• $note',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
            ],
          ],
        ),
      ),
    );
  }
}

class _RecommendationTile extends StatelessWidget {
  const _RecommendationTile({
    required this.recommendation,
    required this.periodId,
    required this.onNavigate,
  });

  final HealthCheckRecommendation recommendation;
  final String? periodId;
  final void Function(String route) onNavigate;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final HealthCheckActionRoute? action = resolveHealthCheckActionRoute(
      recommendation.actionTarget,
      periodId: periodId,
    );

    return Card(
      key: Key('health_check_recommendation_${recommendation.key}'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              recommendation.title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(recommendation.description, style: theme.textTheme.bodyMedium),
            if (action != null) ...<Widget>[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 44),
                ),
                onPressed: () => onNavigate(action.route),
                icon: const Icon(Icons.arrow_forward),
                label: Text(action.label),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
