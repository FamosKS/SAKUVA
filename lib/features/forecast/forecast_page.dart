import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/sakuva_theme.dart';
import '../../app/widgets/sakuva_ui.dart';
import '../../core/format/rupiah_formatter.dart';
import '../financial/data/sakuva_financial_api.dart';
import '../financial/models/financial_models.dart';
import 'forecast_controller.dart';
import 'forecast_presenter.dart';

class ForecastPage extends StatefulWidget {
  const ForecastPage({
    super.key,
    required this.api,
    this.controller,
    this.initialPeriodId,
    this.onNavigateToSettings,
    this.onNavigateToGuidance,
  });

  final SakuvaFinancialApi api;
  final ForecastController? controller;
  final String? initialPeriodId;
  final VoidCallback? onNavigateToSettings;
  final VoidCallback? onNavigateToGuidance;

  @override
  State<ForecastPage> createState() => _ForecastPageState();
}

class _ForecastPageState extends State<ForecastPage> {
  ForecastController? _ownedController;
  late ForecastController _activeController;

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
      _ownedController = ForecastController(api: widget.api);
      _activeController = _ownedController!;
    }
  }

  void _ensureInitialized() {
    if (!_activeController.hasInitialized) {
      _activeController.loadInitial(initialPeriodId: widget.initialPeriodId);
    }
  }

  @override
  void didUpdateWidget(covariant ForecastPage oldWidget) {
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

  void _goToSettings() {
    if (widget.onNavigateToSettings != null) {
      widget.onNavigateToSettings!();
      return;
    }
    if (mounted) {
      context.go('/app/settings');
    }
  }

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

  Future<void> _pickAsOfDate(FinancialPeriod period) async {
    final DateTime firstDate =
        parseIsoDate(period.startDate) ?? DateTime.utc(2020, 1, 1);
    final DateTime currentSelected =
        parseIsoDate(_activeController.asOfDate) ?? firstDate;
    final DateTime clampedInitial = currentSelected.isBefore(firstDate)
        ? firstDate
        : currentSelected;
    final DateTime lastDate = DateTime.utc(clampedInitial.year + 2, 12, 31);

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: clampedInitial,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: 'Pilih Tanggal Acuan Prediksi',
    );
    if (picked != null && mounted) {
      _activeController.setAsOfDate(formatIsoDate(picked));
    }
  }

  String _periodSelectorLabel(FinancialPeriod period) =>
      '${period.name} (${period.startDate} – ${period.endDate})';

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: _activeController,
      builder: (context, _) {
        final List<FinancialPeriod> periods = _activeController.periods;
        final FinancialPeriod? selectedPeriod =
            _activeController.selectedPeriod;
        final ForecastResult? latest = _activeController.latestForecast;

        return SingleChildScrollView(
          child: SakuvaPageFrame(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _buildHeader(theme, colorScheme),
                const SizedBox(height: 12),
                if (_activeController.periodsErrorMessage != null) ...<Widget>[
                  _ErrorBannerCard(
                    key: const Key('forecast_periods_error'),
                    title: 'Gagal Memuat Periode',
                    message: _activeController.periodsErrorMessage!,
                    onRetry: _activeController.loadInitial,
                  ),
                  const SizedBox(height: 12),
                ],
                if (_activeController.isLoadingPeriods && periods.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (_activeController.hasNoPeriod)
                  _buildEmptyPeriodsCard(theme)
                else if (selectedPeriod != null) ...<Widget>[
                  _buildControlsCard(theme, periods, selectedPeriod),
                  const SizedBox(height: 12),
                  if (_activeController.feedbackMessage != null) ...<Widget>[
                    _FeedbackBannerCard(
                      key: const Key('forecast_feedback_banner'),
                      title: 'Prediksi Diperbarui',
                      message: _activeController.feedbackMessage!,
                      isError: false,
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_activeController.runErrorMessage != null) ...<Widget>[
                    _FeedbackBannerCard(
                      key: const Key('forecast_run_error_banner'),
                      title: 'Prediksi Belum Berhasil',
                      message: _activeController.runErrorMessage!,
                      isError: true,
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_activeController.forecastErrorMessage !=
                      null) ...<Widget>[
                    _ErrorBannerCard(
                      key: const Key('forecast_load_error'),
                      title: 'Gagal Memuat Prediksi Saku',
                      message: _activeController.forecastErrorMessage!,
                      onRetry: _activeController.refresh,
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_activeController.isLoadingForecast && latest == null)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (latest != null) ...<Widget>[
                    _ActualFinancialCard(
                      forecast: latest,
                      selectedPeriod: selectedPeriod,
                    ),
                    const SizedBox(height: 12),
                    _ForecastEstimateCard(forecast: latest),
                  ] else if (_activeController.forecastErrorMessage == null)
                    _buildEmptyForecastCard(theme),
                  const SizedBox(height: 12),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: colorScheme.secondary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colorScheme.primary.withValues(alpha: 0.22),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Text(
                            'Belajar dari Pola Prediksi Saku',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Pelajari cara menjaga kelengkapan catatan harian dan membaca estimasi proyeksi dengan tenang.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            key: const Key('forecast_guidance_cta'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 44),
                            ),
                            onPressed: _goToGuidance,
                            icon: const Icon(Icons.menu_book_outlined),
                            label: const Text('Buka Panduan Saku Kontekstual'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _ForecastHistorySection(
                    history: _activeController.history,
                    hasLoadError:
                        _activeController.forecastErrorMessage != null,
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(ThemeData theme, ColorScheme colorScheme) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Prediksi Saku', style: theme.textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text(
                'Estimasi pengeluaran dan proyeksi saldo berbasis rata-rata 7 hari terkonfirmasi (SMA-7). Nilai proyeksi adalah estimasi bersyarat kualitas data, bukan jaminan.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          key: const Key('forecast_refresh_button'),
          tooltip: 'Muat ulang prediksi',
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          onPressed:
              (_activeController.isLoadingPeriods ||
                  _activeController.isLoadingForecast ||
                  _activeController.isRunningForecast)
              ? null
              : _activeController.refresh,
          icon: const Icon(Icons.refresh),
        ),
      ],
    );
  }

  Widget _buildEmptyPeriodsCard(ThemeData theme) {
    return Card(
      key: const Key('forecast_empty_periods'),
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
              'Buat periode uang saku terlebih dahulu di Pengaturan sebelum menjalankan Prediksi Saku.',
            ),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('forecast_go_settings_cta'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
              onPressed: _goToSettings,
              child: const Text('Buka Pengaturan'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlsCard(
    ThemeData theme,
    List<FinancialPeriod> periods,
    FinancialPeriod selectedPeriod,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            DropdownButtonFormField<String>(
              key: const Key('forecast_period_selector'),
              initialValue: selectedPeriod.id,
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
              onChanged: _activeController.isLoadingPeriods
                  ? null
                  : (value) {
                      if (value != null) {
                        _activeController.selectPeriod(value);
                      }
                    },
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: 12,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text('Tanggal Acuan', style: theme.textTheme.labelMedium),
                      const SizedBox(height: 2),
                      Text(
                        _activeController.asOfDate,
                        key: const Key('forecast_as_of_date_value'),
                        maxLines: 1,
                        softWrap: false,
                        style: SakuvaTheme.tabularNumStyle(
                          theme.textTheme.titleSmall,
                        ),
                      ),
                    ],
                  ),
                  OutlinedButton.icon(
                    key: const Key('forecast_pick_date_button'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(120, 44),
                    ),
                    onPressed: _activeController.isRunningForecast
                        ? null
                        : () => _pickAsOfDate(selectedPeriod),
                    icon: const Icon(Icons.calendar_today_outlined, size: 18),
                    label: const Text('Ubah Tanggal'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('forecast_run_button'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
              onPressed: _activeController.isRunningForecast
                  ? null
                  : _activeController.runForecast,
              icon: _activeController.isRunningForecast
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_graph_outlined),
              label: Text(
                _activeController.isRunningForecast
                    ? 'Menghitung...'
                    : 'Hitung Prediksi Saku',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyForecastCard(ThemeData theme) {
    return Card(
      key: const Key('forecast_empty_state'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Belum ada hasil Prediksi Saku untuk periode ini',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Pilih tanggal acuan lalu tekan Hitung Prediksi Saku untuk mengevaluasi proyeksi pengeluaran dan saldo dari dua jendela 7 hari terkonfirmasi.',
            ),
          ],
        ),
      ),
    );
  }
}

class _ActualFinancialCard extends StatelessWidget {
  const _ActualFinancialCard({
    required this.forecast,
    required this.selectedPeriod,
  });

  final ForecastResult forecast;
  final FinancialPeriod selectedPeriod;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final int? actualIncome = deriveActualIncomeForPeriod(
      forecast,
      selectedPeriod,
    );
    final String budgetLabel =
        formatOptionalRupiah(forecast.budgetTotal) ?? 'Belum diatur';
    final String curMaLabel =
        formatOptionalRupiah(forecast.currentMa7) ?? 'Belum tersedia';
    final String prevMaLabel =
        formatOptionalRupiah(forecast.previousMa7) ?? 'Belum tersedia';

    return Card(
      key: const Key('forecast_actual_section'),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: <Widget>[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.fact_check_outlined,
                      size: 20,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Text('Data Aktual', style: theme.textTheme.titleMedium),
                  ],
                ),
                _StatusPill(
                  label: 'Tercatat Sebelum ${forecast.asOfDate}',
                  tone: ForecastVisualTone.secondary,
                ),
              ],
            ),
            const Divider(height: 24),
            _MetricRow(
              label: 'Saldo Tersedia Aktual',
              value: RupiahFormatter.format(forecast.currentAvailableBalance),
              emphasize: true,
              valueColor: forecast.currentAvailableBalance < 0
                  ? colorScheme.error
                  : colorScheme.primary,
            ),
            const SizedBox(height: 8),
            _MetricRow(
              label: 'Pengeluaran Aktual',
              value: RupiahFormatter.format(forecast.actualExpensesToDate),
            ),
            if (actualIncome != null) ...<Widget>[
              const SizedBox(height: 8),
              _MetricRow(
                label: 'Pemasukan Aktual Tercatat',
                value: RupiahFormatter.format(actualIncome),
              ),
            ],
            const SizedBox(height: 8),
            _MetricRow(
              label: 'Sisa Hari Periode',
              value: '${forecast.remainingDays} hari',
            ),
            const SizedBox(height: 8),
            _MetricRow(label: 'Anggaran Total Periode', value: budgetLabel),
            const SizedBox(height: 8),
            _MetricRow(
              label: 'Rata-Rata Harian (Jendela Kini / Lalu)',
              value: '$curMaLabel / $prevMaLabel',
            ),
          ],
        ),
      ),
    );
  }
}

class _ForecastEstimateCard extends StatelessWidget {
  const _ForecastEstimateCard({required this.forecast});

  final ForecastResult forecast;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final ForecastDataQualityMeta qualityMeta = presentDataQuality(
      forecast.dataQuality,
    );
    final bool eligible = hasEligibleProjections(forecast);
    final ForecastSuppressionNotice? suppression = presentSuppressionNotice(
      forecast,
    );
    final ForecastTrendSummary trendSummary = presentTrendSummary(forecast);
    final ForecastBudgetVarianceSummary? variance = presentBudgetVariance(
      forecast.projectedBudgetVariance,
    );
    final String? runwayLabel = formatRunwayDays(forecast.cashRunwayDays);
    final int prevDays = forecast.confirmedDaysPreviousWindow ?? 0;

    return Card(
      key: const Key('forecast_estimate_section'),
      elevation: 0,
      color: colorScheme.secondaryContainer.withValues(alpha: 0.25),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: colorScheme.primary.withValues(alpha: 0.45),
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  Icons.trending_up_outlined,
                  size: 20,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Estimasi Prediksi',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                const _StatusPill(
                  label: 'Estimasi — Bukan Kepastian',
                  tone: ForecastVisualTone.neutral,
                ),
                _StatusPill(label: qualityMeta.label, tone: qualityMeta.tone),
              ],
            ),
            const SizedBox(height: 8),
            Text(qualityMeta.description, style: theme.textTheme.bodySmall),
            const SizedBox(height: 6),
            Text(
              'Tanggal acuan: ${forecast.asOfDate} · Dihitung ${formatForecastTimestampWib(forecast.calculatedAt)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const Divider(height: 24),
            if (suppression != null) ...<Widget>[
              Container(
                key: const Key('forecast_suppression_notice'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: suppression.isWarning
                      ? colorScheme.tertiaryContainer.withValues(alpha: 0.5)
                      : colorScheme.surfaceContainerHighest.withValues(
                          alpha: 0.6,
                        ),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: suppression.isWarning
                        ? colorScheme.tertiary
                        : colorScheme.outlineVariant,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(suppression.title, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 4),
                    Text(
                      suppression.description,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (eligible &&
                forecast.projectedPeriodExpenses != null &&
                forecast.projectedEndingBalance != null &&
                runwayLabel != null) ...<Widget>[
              Container(
                key: const Key('forecast_projection_metrics'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _MetricRow(
                      label: 'Proyeksi Pengeluaran Periode (Estimasi)',
                      value: RupiahFormatter.format(
                        forecast.projectedPeriodExpenses!,
                      ),
                      emphasize: true,
                    ),
                    const SizedBox(height: 8),
                    _MetricRow(
                      label: 'Proyeksi Saldo Akhir (Estimasi)',
                      value: RupiahFormatter.format(
                        forecast.projectedEndingBalance!,
                      ),
                      emphasize: true,
                      valueColor: forecast.projectedEndingBalance! < 0
                          ? colorScheme.error
                          : colorScheme.primary,
                    ),
                    const SizedBox(height: 8),
                    _MetricRow(
                      label: 'Proyeksi Selisih Anggaran (Estimasi)',
                      value:
                          variance?.statusLabel ??
                          'Anggaran total belum diatur',
                    ),
                    const SizedBox(height: 8),
                    _MetricRow(
                      label: 'Estimasi Daya Tahan Kas (Runway)',
                      value: runwayLabel,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            Container(
              key: const Key('forecast_trend_section'),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        'Perbandingan Tren Dua Jendela 7 Hari',
                        style: theme.textTheme.titleSmall,
                      ),
                      _StatusPill(
                        label: trendSummary.badgeLabel,
                        tone: trendSummary.tone,
                      ),
                    ],
                  ),
                  if (trendSummary.directionLabel != null) ...<Widget>[
                    const SizedBox(height: 6),
                    Text(
                      trendSummary.directionLabel!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    trendSummary.explanation,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              key: const Key('forecast_methodology_section'),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Metodologi & Asumsi Prediksi',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Algoritma: ${forecast.algorithmVersion} · Jendela terkonfirmasi: ${forecast.confirmedDaysCurrentWindow}/7 kini & $prevDays/7 lalu',
                    style: theme.textTheme.bodySmall,
                  ),
                  if (forecast.assumptions.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 8),
                    for (final String assumption in forecast.assumptions)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          '• $assumption',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ForecastHistorySection extends StatelessWidget {
  const _ForecastHistorySection({
    required this.history,
    required this.hasLoadError,
  });

  final List<ForecastResult> history;
  final bool hasLoadError;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;

    return Column(
      key: const Key('forecast_history_section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Riwayat Perhitungan Prediksi',
                style: theme.textTheme.titleMedium,
              ),
            ),
            _StatusPill(
              label: '${history.length}',
              tone: ForecastVisualTone.neutral,
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (history.isEmpty && !hasLoadError)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Belum ada riwayat perhitungan prediksi untuk periode ini.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          for (final ForecastResult item in history) ...<Widget>[
            _ForecastHistoryItemCard(item: item),
            const SizedBox(height: 8),
          ],
      ],
    );
  }
}

class _ForecastHistoryItemCard extends StatelessWidget {
  const _ForecastHistoryItemCard({required this.item});

  final ForecastResult item;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ForecastDataQualityMeta qualityMeta = presentDataQuality(
      item.dataQuality,
    );
    final bool eligible = hasEligibleProjections(item);
    final String projectedEnding =
        eligible && item.projectedEndingBalance != null
        ? RupiahFormatter.format(item.projectedEndingBalance!)
        : 'Proyeksi belum tersedia';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                _StatusPill(label: qualityMeta.label, tone: qualityMeta.tone),
                Text(
                  'Acuan ${item.asOfDate}',
                  style: theme.textTheme.titleSmall,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${item.algorithmVersion} · ${formatForecastTimestampWib(item.calculatedAt)}',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            _MetricRow(
              label: 'Saldo aktual',
              value: RupiahFormatter.format(item.currentAvailableBalance),
            ),
            const SizedBox(height: 4),
            _MetricRow(label: 'Saldo akhir (estimasi)', value: projectedEnding),
          ],
        ),
      ),
    );
  }
}

class _ErrorBannerCard extends StatelessWidget {
  const _ErrorBannerCard({
    super.key,
    required this.title,
    required this.message,
    required this.onRetry,
  });

  final String title;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    return Card(
      color: colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                color: colorScheme.onErrorContainer,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onErrorContainer,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size(120, 44)),
              onPressed: onRetry,
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeedbackBannerCard extends StatelessWidget {
  const _FeedbackBannerCard({
    super.key,
    required this.title,
    required this.message,
    required this.isError,
  });

  final String title;
  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final Color bg = isError
        ? colorScheme.errorContainer
        : colorScheme.secondaryContainer.withValues(alpha: 0.55);
    final Color fg = isError
        ? colorScheme.onErrorContainer
        : colorScheme.onSecondaryContainer;
    return Card(
      color: bg,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(title, style: theme.textTheme.titleSmall?.copyWith(color: fg)),
            const SizedBox(height: 4),
            Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(color: fg),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.tone});

  final String label;
  final ForecastVisualTone tone;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final (Color bg, Color fg, Color border) = switch (tone) {
      ForecastVisualTone.primary => (
        colorScheme.primaryContainer,
        colorScheme.onPrimaryContainer,
        colorScheme.primary.withValues(alpha: 0.3),
      ),
      ForecastVisualTone.secondary => (
        colorScheme.secondaryContainer,
        colorScheme.onSecondaryContainer,
        colorScheme.secondary.withValues(alpha: 0.5),
      ),
      ForecastVisualTone.tertiary => (
        colorScheme.tertiaryContainer,
        colorScheme.onTertiaryContainer,
        colorScheme.tertiary,
      ),
      ForecastVisualTone.neutral => (
        colorScheme.surface,
        colorScheme.onSurface,
        colorScheme.outlineVariant,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({
    required this.label,
    required this.value,
    this.emphasize = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool emphasize;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style:
                (emphasize
                        ? theme.textTheme.titleSmall
                        : theme.textTheme.bodyMedium)
                    ?.copyWith(
                      fontWeight: emphasize ? FontWeight.w700 : FontWeight.w600,
                      color: valueColor,
                    ),
          ),
        ),
      ],
    );
  }
}
