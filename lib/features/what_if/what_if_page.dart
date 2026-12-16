import 'package:flutter/material.dart';

import '../../app/widgets/sakuva_ui.dart';
import '../../core/format/rupiah_formatter.dart';
import '../financial/data/sakuva_financial_api.dart';
import 'what_if_controller.dart';
import 'what_if_presenter.dart';
import 'what_if_simulation_engine.dart';

/// Material 3 What If? MVP screen powered by [WhatIfSimulationEngine].
///
/// Separates Actual Financial Data, User-Provided Assumptions, and Simulation
/// Results (Estimates) without ever modifying actual SAKUVA balances.
class WhatIfPage extends StatefulWidget {
  const WhatIfPage({
    super.key,
    required this.api,
    this.controller,
    this.initialPeriodId,
  });

  final SakuvaFinancialApi api;
  final WhatIfController? controller;
  final String? initialPeriodId;

  @override
  State<WhatIfPage> createState() => _WhatIfPageState();
}

class _WhatIfPageState extends State<WhatIfPage> {
  WhatIfController? _ownedController;
  late WhatIfController _activeController;
  final Map<String, TextEditingController> _textControllers =
      <String, TextEditingController>{};
  int _categoryResetGeneration = 0;

  static const List<String> _fieldKeys = <String>[
    'manualStartingBalance',
    'periodicIncome',
    'recurringExpense',
    'expenseReduction',
    'plannedPurchase',
    'unexpectedExpense',
    'currentSavings',
    'savingsTarget',
    'baseSavingsContribution',
  ];

  @override
  void initState() {
    super.initState();
    _initController();
    _initTextControllers();
    if (!_activeController.hasInitialized) {
      _activeController.loadInitial();
    }
  }

  void _initController() {
    if (widget.controller != null) {
      _ownedController = null;
      _activeController = widget.controller!;
    } else {
      _ownedController = WhatIfController(
        api: widget.api,
        initialPeriodId: widget.initialPeriodId,
      );
      _activeController = _ownedController!;
    }
  }

  void _initTextControllers() {
    for (final key in _fieldKeys) {
      _textControllers[key] = TextEditingController(
        text: _activeController.rawField(key),
      );
    }
  }

  void _syncTextControllersFromState() {
    for (final key in _fieldKeys) {
      final ctrl = _textControllers[key];
      final desired = _activeController.rawField(key);
      if (ctrl != null && ctrl.text != desired) {
        ctrl.value = TextEditingValue(
          text: desired,
          selection: TextSelection.collapsed(offset: desired.length),
        );
      }
    }
  }

  @override
  void didUpdateWidget(covariant WhatIfPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final swapped = widget.controller != oldWidget.controller;
    final apiChanged = widget.controller == null && widget.api != oldWidget.api;
    if (swapped || apiChanged) {
      _ownedController?.dispose();
      _ownedController = null;
      _initController();
      _syncTextControllersFromState();
      if (!_activeController.hasInitialized) {
        _activeController.loadInitial();
      }
    }
  }

  @override
  void dispose() {
    for (final ctrl in _textControllers.values) {
      ctrl.dispose();
    }
    _textControllers.clear();
    _ownedController?.dispose();
    _ownedController = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _activeController,
      builder: (context, _) {
        final theme = Theme.of(context);
        final cs = theme.colorScheme;
        final ctrl = _activeController;
        final output = ctrl.output;

        return SingleChildScrollView(
          child: SakuvaPageFrame(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _buildHeader(theme, ctrl),
                const SizedBox(height: 12),
                _buildProvenanceBanner(theme, cs, output),
                const SizedBox(height: 12),
                _buildActualDataCard(theme, cs, ctrl),
                const SizedBox(height: 12),
                _buildModeAndUnitControls(theme, ctrl),
                const SizedBox(height: 12),
                _buildAssumptionsCard(theme, cs, ctrl),
                const SizedBox(height: 16),
                _buildResultsSection(theme, cs, output),
                if (output.isValid && output.result != null) ...<Widget>[
                  const SizedBox(height: 12),
                  _buildBeforeAfterCard(theme, cs, output.result!),
                ],
                if (ctrl.actual.categories.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 12),
                  _buildCategoryBreakdownCard(theme, cs, ctrl, output),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(ThemeData theme, WhatIfController ctrl) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Simulasi What If?',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Uji keputusan keuanganmu sebelum bertindak. Semua hasil adalah estimasi.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton.icon(
          key: const Key('what_if_reset_button'),
          style: OutlinedButton.styleFrom(minimumSize: const Size(88, 44)),
          onPressed: () {
            ctrl.resetAssumptions();
            _syncTextControllersFromState();
            setState(() {
              _categoryResetGeneration += 1;
            });
          },
          icon: const Icon(Icons.restart_alt, size: 18),
          label: const Text('Reset'),
        ),
      ],
    );
  }

  Widget _buildProvenanceBanner(
    ThemeData theme,
    ColorScheme cs,
    WhatIfSimulationOutput output,
  ) {
    return Card(
      key: const Key('what_if_provenance_banner'),
      elevation: 0,
      color: cs.secondaryContainer.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: cs.primary.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Simulasi Hipotetis · Semua Hasil Berupa Estimasi',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: cs.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Simulasi ini memisahkan Data Aktual (baca-saja), Asumsi Pengguna, dan Hasil Estimasi. Tidak ada transaksi aktual yang dibuat atau diubah.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: <Widget>[
                Chip(
                  label: Text(
                    output.provenance.startingBalanceProvenance ==
                            StartingBalanceProvenance.actualSnapshot
                        ? 'Saldo Awal: Data Aktual'
                        : 'Saldo Awal: Asumsi Pengguna',
                    softWrap: true,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
                const Chip(
                  label: Text('Output: Estimasi', softWrap: true),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActualDataCard(
    ThemeData theme,
    ColorScheme cs,
    WhatIfController ctrl,
  ) {
    final actual = ctrl.actual;
    return Card(
      key: const Key('what_if_actual_data_card'),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    WhatIfPresenter.actualAvailabilityLabel(actual),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (ctrl.isLoadingActual)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  TextButton(
                    key: const Key('what_if_refresh_actual_button'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(64, 44),
                    ),
                    onPressed: ctrl.refreshActualSnapshot,
                    child: const Text('Muat Ulang'),
                  ),
              ],
            ),
            if (actual.availability ==
                ActualDataAvailability.loaded) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                'Saldo aktual (baca-saja): ${actual.availableBalance != null ? RupiahFormatter.format(actual.availableBalance!) : 'Tidak tersedia'}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Status tracking: ${WhatIfPresenter.trackingStatusLabel(actual.trackingStatus)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
            ],
            if (ctrl.loadErrorMessage != null) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                ctrl.loadErrorMessage!,
                key: const Key('what_if_actual_error_text'),
                style: theme.textTheme.bodySmall?.copyWith(color: cs.error),
              ),
            ],
            for (final notice in ctrl.output.notices) ...<Widget>[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: cs.tertiaryContainer.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(notice.message, style: theme.textTheme.bodySmall),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildModeAndUnitControls(ThemeData theme, WhatIfController ctrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: WhatIfMode.values.map((m) {
            return ChoiceChip(
              key: Key('what_if_mode_${m.name}'),
              label: Text(WhatIfPresenter.modeLabel(m), softWrap: true),
              selected: ctrl.mode == m,
              materialTapTargetSize: MaterialTapTargetSize.padded,
              onSelected: (_) => ctrl.setMode(m),
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text('Satuan periode:', style: theme.textTheme.labelLarge),
            ChoiceChip(
              key: const Key('what_if_unit_monthly'),
              label: const Text('Bulanan'),
              selected: ctrl.periodUnit == WhatIfPeriodUnit.monthly,
              materialTapTargetSize: MaterialTapTargetSize.padded,
              onSelected: (_) => ctrl.setPeriodUnit(WhatIfPeriodUnit.monthly),
            ),
            ChoiceChip(
              key: const Key('what_if_unit_weekly'),
              label: const Text('Mingguan'),
              selected: ctrl.periodUnit == WhatIfPeriodUnit.weekly,
              materialTapTargetSize: MaterialTapTargetSize.padded,
              onSelected: (_) => ctrl.setPeriodUnit(WhatIfPeriodUnit.weekly),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRupiahField({
    required String fieldKey,
    required String label,
    required String helperText,
    List<int> quickValues = const <int>[],
  }) {
    final ctrl = _activeController;
    final errorText = ctrl.errorForField(fieldKey);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          TextField(
            key: Key('what_if_input_$fieldKey'),
            controller: _textControllers[fieldKey],
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: label,
              prefixText: 'Rp ',
              helperText: helperText,
              errorText: errorText,
              border: const OutlineInputBorder(),
            ),
            onChanged: (value) => ctrl.updateField(fieldKey, value),
          ),
          if (quickValues.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: quickValues.map((amt) {
                return ActionChip(
                  key: Key('what_if_quick_${fieldKey}_$amt'),
                  label: Text(RupiahFormatter.format(amt)),
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onPressed: () {
                    ctrl.applyQuickAmount(fieldKey, amt);
                    _syncTextControllersFromState();
                  },
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAssumptionsCard(
    ThemeData theme,
    ColorScheme cs,
    WhatIfController ctrl,
  ) {
    final mode = ctrl.mode;
    final unit = WhatIfPresenter.unitLabel(ctrl.periodUnit);
    final showBalance =
        mode == WhatIfMode.purchase ||
        mode == WhatIfMode.reduction ||
        mode == WhatIfMode.combined;
    final showPurchase =
        mode == WhatIfMode.purchase || mode == WhatIfMode.combined;
    final showReduction =
        mode == WhatIfMode.reduction || mode == WhatIfMode.combined;
    final showTarget =
        mode == WhatIfMode.target ||
        mode == WhatIfMode.reduction ||
        mode == WhatIfMode.combined;
    final showCombinedExtras = mode == WhatIfMode.combined;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Asumsi Pengguna',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            if (showBalance) ...<Widget>[
              SwitchListTile(
                key: const Key('what_if_use_actual_toggle'),
                contentPadding: EdgeInsets.zero,
                title: const Text('Gunakan saldo aktual sebagai saldo awal'),
                subtitle: Text(
                  ctrl.canUseActualStartingBalance
                      ? 'Membaca saldo aktual periode aktif secara baca-saja.'
                      : 'Dinonaktifkan karena data aktual belum tersedia atau berstatus INCOMPLETE/UNKNOWN (E-01).',
                ),
                value: ctrl.useActualBalanceAsStarting,
                onChanged: ctrl.canUseActualStartingBalance
                    ? ctrl.setUseActualBalance
                    : null,
              ),
              const SizedBox(height: 8),
              if (!ctrl.useActualBalanceAsStarting)
                _buildRupiahField(
                  fieldKey: 'manualStartingBalance',
                  label: 'Saldo Simulasi Awal (Asumsi)',
                  helperText: 'Nominal bulat integer Rupiah (mis. Rp800.000).',
                  quickValues: const <int>[500000, 800000, 1500000],
                ),
            ],
            if (showPurchase)
              _buildRupiahField(
                fieldKey: 'plannedPurchase',
                label: 'Nominal Pembelian Terencana',
                helperText: 'Pembelian hipotetis yang ingin diuji dampaknya.',
                quickValues: const <int>[100000, 250000, 400000],
              ),
            if (showReduction) ...<Widget>[
              _buildRupiahField(
                fieldKey: 'recurringExpense',
                label: 'Pengeluaran Rutin per $unit (Asumsi)',
                helperText:
                    'Dasar pengeluaran pos sebelum rencana pengurangan.',
                quickValues: const <int>[200000, 300000, 500000],
              ),
              _buildRupiahField(
                fieldKey: 'expenseReduction',
                label: 'Total Pengurangan Pengeluaran per $unit',
                helperText:
                    'Tidak boleh melebihi pengeluaran rutin di atas (E-02).',
                quickValues: const <int>[50000, 75000, 150000],
              ),
              SwitchListTile(
                key: const Key('what_if_allocate_reduction_toggle'),
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Alokasikan penghematan ini ke kontribusi tabungan',
                ),
                subtitle: const Text(
                  'Aktifkan jika penghematan ingin ditambahkan ke tabungan; jika nonaktif, dana tetap menjadi ruang sisa kas (mencegah penghitungan ganda).',
                ),
                value: ctrl.allocateReductionToSavings,
                onChanged: ctrl.setAllocateReductionToSavings,
              ),
              const SizedBox(height: 8),
            ],
            if (showTarget) ...<Widget>[
              _buildRupiahField(
                fieldKey: 'savingsTarget',
                label: 'Target Tabungan',
                helperText: 'Isi 0 jika belum ingin mensimulasikan target.',
                quickValues: const <int>[500000, 1200000, 2000000],
              ),
              _buildRupiahField(
                fieldKey: 'currentSavings',
                label: 'Tabungan Terkumpul Saat Ini (Asumsi)',
                helperText: 'Dana yang sudah terkumpul untuk target ini.',
                quickValues: const <int>[0, 300000, 600000],
              ),
              _buildRupiahField(
                fieldKey: 'baseSavingsContribution',
                label: 'Kontribusi Tabungan Rutin per $unit',
                helperText: 'Kontribusi mandiri di luar penghematan pengeluaran di atas.',
                quickValues: const <int>[0, 100000, 150000, 250000],
              ),
            ],
            if (showCombinedExtras) ...<Widget>[
              _buildRupiahField(
                fieldKey: 'periodicIncome',
                label: 'Pemasukan / Uang Saku per $unit (Asumsi)',
                helperText: 'Opsional untuk simulasi arus kas periode.',
                quickValues: const <int>[0, 500000, 1500000],
              ),
              _buildRupiahField(
                fieldKey: 'unexpectedExpense',
                label: 'Pengeluaran Tak Terduga (Asumsi)',
                helperText: 'Opsional (mis. Rp75.000 biaya cetak mendadak).',
                quickValues: const <int>[0, 50000, 75000],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildResultsSection(
    ThemeData theme,
    ColorScheme cs,
    WhatIfSimulationOutput output,
  ) {
    if (!output.isValid || output.result == null) {
      return Card(
        key: const Key('what_if_validation_error_card'),
        elevation: 0,
        color: cs.errorContainer.withValues(alpha: 0.45),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: cs.error),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Text(
            'Periksa input bertanda merah di atas. Engine hanya menghitung integer Rupiah bulat yang valid.',
            style: theme.textTheme.bodyMedium?.copyWith(color: cs.error),
          ),
        ),
      );
    }

    final res = output.result!;
    final unit = WhatIfPresenter.unitLabel(res.periodUnit);
    final disclosureLines = WhatIfPresenter.buildDisclosureLines(output);

    return Card(
      key: const Key('what_if_result_card'),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: cs.primary, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Hasil Simulasi (Estimasi)',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: cs.primary,
              ),
            ),
            const SizedBox(height: 12),
            if (res.isDeficit) ...<Widget>[
              Container(
                key: const Key('what_if_deficit_banner'),
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: cs.errorContainer.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Saldo simulasi defisit sebesar ${RupiahFormatter.format(res.deficitAmount)} (estimasi). Pertimbangkan menunda pembelian atau menyesuaikan nominal.',
                  style: theme.textTheme.bodySmall?.copyWith(color: cs.error),
                ),
              ),
            ],
            _MetricRow(
              rowKey: const Key('what_if_remaining_balance'),
              label: 'Sisa Saldo Simulasi',
              value: RupiahFormatter.format(res.remainingBalance),
              subtitle:
                  'Dari dana tersedia ${RupiahFormatter.format(res.availableFunds)} − total pengeluaran ${RupiahFormatter.format(res.totalSimulatedExpense)}',
            ),
            const Divider(height: 20),
            _MetricRow(
              rowKey: const Key('what_if_purchase_share'),
              label: 'Porsi Pembelian terhadap Dana',
              value: WhatIfPresenter.purchaseShareValueText(res),
              subtitle: WhatIfPresenter.purchaseShareExplanation(res),
            ),
            const Divider(height: 20),
            _MetricRow(
              rowKey: const Key('what_if_effective_savings'),
              label: 'Kontribusi Tabungan Efektif',
              value:
                  '${RupiahFormatter.format(res.effectiveSavingsContribution)}/$unit',
              subtitle: WhatIfPresenter.savingsAllocationExplanation(res),
            ),
            if (res.totalExpenseReduction > 0) ...<Widget>[
              const Divider(height: 20),
              _MetricRow(
                rowKey: const Key('what_if_cashflow_headroom'),
                label: res.allocatedReductionToSavings > 0
                    ? 'Total Pengurangan Pengeluaran (Dialokasikan ke Tabungan)'
                    : 'Ruang Sisa Kas Bebas (Belum Dialokasikan ke Tabungan)',
                value: res.allocatedReductionToSavings > 0
                    ? '${RupiahFormatter.format(res.totalExpenseReduction)}/$unit'
                    : '${RupiahFormatter.format(res.unallocatedExpenseReduction)}/$unit',
                subtitle: res.allocatedReductionToSavings > 0
                    ? 'Proyeksi total pengurangan 3 $unit: ${RupiahFormatter.format(res.totalExpenseReduction3Periods)} (termasuk di tabungan efektif, bukan manfaat ganda).'
                    : 'Proyeksi ruang sisa kas 3 $unit: ${RupiahFormatter.format(res.unallocatedCashflowHeadroom3Periods)} (terpisah dari tabungan).',
              ),
            ],
            const Divider(height: 20),
            _MetricRow(
              rowKey: const Key('what_if_target_estimate'),
              label: 'Estimasi Waktu Mencapai Target',
              value: WhatIfPresenter.targetEstimateText(res),
              subtitle: res.savingsGap > 0
                  ? 'Sisa jarak target: ${RupiahFormatter.format(res.savingsGap)} · Proyeksi tabungan 3 $unit: ${RupiahFormatter.format(res.projectedSavings3Periods)}'
                  : 'Proyeksi tabungan 3 $unit: ${RupiahFormatter.format(res.projectedSavings3Periods)}',
            ),
            const SizedBox(height: 12),
            ExpansionTile(
              key: const Key('what_if_assumptions_tile'),
              tilePadding: EdgeInsets.zero,
              title: Text(
                'Penjelasan Sumber Data & Asumsi',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              children: disclosureLines
                  .map(
                    (line) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '• $line',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBeforeAfterCard(
    ThemeData theme,
    ColorScheme cs,
    WhatIfSimulationResult res,
  ) {
    final unit = WhatIfPresenter.unitLabel(res.periodUnit);
    final ba = res.beforeAfter;
    return Card(
      key: const Key('what_if_before_after_card'),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Perbandingan Sebelum vs. Sesudah (Simulasi)',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            _MetricRow(
              rowKey: const Key('what_if_ba_expense'),
              label: 'Total Pengeluaran',
              value:
                  '${RupiahFormatter.format(ba.baselineExpense)} → ${RupiahFormatter.format(ba.simulatedExpense)}',
              subtitle:
                  'Selisih: ${RupiahFormatter.format(ba.expenseDelta, showPlus: true)}',
            ),
            const Divider(height: 16),
            _MetricRow(
              rowKey: const Key('what_if_ba_balance'),
              label: 'Sisa Saldo',
              value:
                  '${RupiahFormatter.format(ba.baselineRemainingBalance)} → ${RupiahFormatter.format(ba.simulatedRemainingBalance)}',
              subtitle:
                  'Selisih: ${RupiahFormatter.format(ba.remainingBalanceDelta, showPlus: true)}',
            ),
            const Divider(height: 16),
            _MetricRow(
              rowKey: const Key('what_if_ba_savings'),
              label: 'Kontribusi Tabungan/$unit',
              value:
                  '${RupiahFormatter.format(ba.baselineSavingsContribution)} → ${RupiahFormatter.format(ba.simulatedSavingsContribution)}',
              subtitle: ba.periodsSaved > 0
                  ? 'Estimasi target lebih cepat ${ba.periodsSaved} $unit.'
                  : 'Selisih kontribusi: ${RupiahFormatter.format(ba.savingsContributionDelta, showPlus: true)}',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryBreakdownCard(
    ThemeData theme,
    ColorScheme cs,
    WhatIfController ctrl,
    WhatIfSimulationOutput output,
  ) {
    final breakdown = output.result?.categoryBreakdown;
    return Card(
      key: const Key('what_if_category_breakdown_card'),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Rincian Kategori Pengeluaran (Simulasi)',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Uji pengurangan per kategori dari pengeluaran rinci periode ini tanpa mengubah data aktual.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            Column(
              key: ValueKey<int>(_categoryResetGeneration),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (final cat in ctrl.actual.categories) ...<Widget>[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '${cat.categoryName} · Aktual ${RupiahFormatter.format(cat.actualAmount)}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          key: Key('what_if_cat_cut_${cat.categoryId}'),
                          initialValue: ctrl.rawCategoryReduction(
                            cat.categoryId,
                          ),
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Simulasi kurangi ${cat.categoryName}',
                            prefixText: 'Rp ',
                            errorText: ctrl.errorForField(
                              'categoryReduction:${cat.categoryId}',
                            ),
                            border: const OutlineInputBorder(),
                          ),
                          onChanged: (value) => ctrl.updateCategoryReduction(
                            cat.categoryId,
                            value,
                          ),
                        ),
                        if (breakdown != null) ...<Widget>[
                          const SizedBox(height: 4),
                          Builder(
                            builder: (_) {
                              final item = breakdown.items.firstWhere(
                                (e) => e.categoryId == cat.categoryId,
                              );
                              return Text(
                                'Setelah simulasi: ${RupiahFormatter.format(item.simulatedAmount)} (${item.simulatedSharePct}% dari ${item.actualSharePct}%)',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: cs.primary,
                                ),
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
            if (breakdown != null) ...<Widget>[
              const Divider(height: 16),
              Text(
                'Total kategori: ${RupiahFormatter.format(breakdown.totalActualExpense)} → ${RupiahFormatter.format(breakdown.totalSimulatedExpense)} (hemat ${RupiahFormatter.format(breakdown.totalCategoryReduction)})',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                key: const Key('what_if_apply_category_reduction_button'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 44),
                ),
                onPressed: () {
                  ctrl.applyCategoryTotalToReduction();
                  _syncTextControllersFromState();
                },
                child: const Text('Terapkan ke Simulasi Pengurangan'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({
    required this.rowKey,
    required this.label,
    required this.value,
    required this.subtitle,
  });

  final Key rowKey;
  final String label;
  final String value;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      key: rowKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(subtitle, style: theme.textTheme.bodySmall),
      ],
    );
  }
}
