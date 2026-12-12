import 'package:flutter/material.dart';

import '../../app/widgets/sakuva_ui.dart';
import '../../core/format/rupiah_formatter.dart';
import 'scenario_lab_catalog.dart';
import 'scenario_lab_controller.dart';
import 'scenario_lab_models.dart';
import 'scenario_lab_presenter.dart';

/// Material 3 six-stage Scenario Lab MVP page.
///
/// Stateless with respect to persistence/backend; uses SakuvaTheme colorScheme
/// tokens (zero hardcoded hex), >= 44dp touch targets, stacked mobile-friendly
/// comparison rows, and strictly read-only non-graded reflection prompts.
class ScenarioLabPage extends StatefulWidget {
  const ScenarioLabPage({super.key, this.controller});

  final ScenarioLabController? controller;

  @override
  State<ScenarioLabPage> createState() => _ScenarioLabPageState();
}

class _ScenarioLabPageState extends State<ScenarioLabPage> {
  ScenarioLabController? _ownedController;
  late ScenarioLabController _activeController;
  final Map<String, TextEditingController> _initialTextControllers =
      <String, TextEditingController>{};
  final Map<String, TextEditingController> _finalTextControllers =
      <String, TextEditingController>{};
  bool _showCustomBuilder = false;
  bool _customIncludeOptional = false;
  final TextEditingController _customTitleCtrl = TextEditingController(
    text: 'Skenario Mingguan Saya',
  );
  final TextEditingController _customDaysCtrl = TextEditingController(
    text: '7',
  );
  final TextEditingController _customFundsCtrl = TextEditingController(
    text: '700000',
  );
  final TextEditingController _customEventTitleCtrl = TextEditingController(
    text: 'Kebutuhan Mendadak',
  );
  final TextEditingController _customEventAmountCtrl = TextEditingController(
    text: '100000',
  );
  final TextEditingController _customOptionalAmountCtrl = TextEditingController(
    text: '150000',
  );
  final TextEditingController _customSavingsTargetCtrl = TextEditingController(
    text: '150000',
  );
  Map<String, String> _customParseErrors = const <String, String>{};

  @override
  void initState() {
    super.initState();
    _initController();
    _rebuildTextControllers();
  }

  void _initController() {
    if (widget.controller != null) {
      _ownedController = null;
      _activeController = widget.controller!;
    } else {
      _ownedController = ScenarioLabController();
      _activeController = _ownedController!;
    }
  }

  void _disposeTextControllers() {
    for (final ctrl in _initialTextControllers.values) {
      ctrl.dispose();
    }
    for (final ctrl in _finalTextControllers.values) {
      ctrl.dispose();
    }
    _initialTextControllers.clear();
    _finalTextControllers.clear();
  }

  void _rebuildTextControllers() {
    _disposeTextControllers();
    for (final cat in _activeController.scenario.categories) {
      _initialTextControllers[cat.id] = TextEditingController(
        text: _activeController.initialRaw(cat.id),
      );
      _finalTextControllers[cat.id] = TextEditingController(
        text: _activeController.finalRaw(cat.id),
      );
    }
  }

  void _syncTextControllers() {
    final categories = _activeController.scenario.categories;
    if (_initialTextControllers.length != categories.length ||
        categories.any((c) => !_initialTextControllers.containsKey(c.id))) {
      _rebuildTextControllers();
      return;
    }
    for (final cat in categories) {
      _syncSingle(
        _initialTextControllers[cat.id],
        _activeController.initialRaw(cat.id),
      );
      _syncSingle(
        _finalTextControllers[cat.id],
        _activeController.finalRaw(cat.id),
      );
    }
  }

  void _syncSingle(TextEditingController? ctrl, String desired) {
    if (ctrl != null && ctrl.text != desired) {
      ctrl.value = TextEditingValue(
        text: desired,
        selection: TextSelection.collapsed(offset: desired.length),
      );
    }
  }

  @override
  void didUpdateWidget(covariant ScenarioLabPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      _ownedController?.dispose();
      _ownedController = null;
      _initController();
      _rebuildTextControllers();
    }
  }

  @override
  void dispose() {
    _customTitleCtrl.dispose();
    _customDaysCtrl.dispose();
    _customFundsCtrl.dispose();
    _customEventTitleCtrl.dispose();
    _customEventAmountCtrl.dispose();
    _customOptionalAmountCtrl.dispose();
    _customSavingsTargetCtrl.dispose();
    _disposeTextControllers();
    _ownedController?.dispose();
    _ownedController = null;
    super.dispose();
  }

  void _applyCustomDraft(ScenarioLabController ctrl) {
    final errors = <String, String>{};
    final days = int.tryParse(_customDaysCtrl.text.trim()) ?? -1;
    final funds = RupiahFormatter.parse(
      _customFundsCtrl.text.trim(),
      allowZero: false,
      allowNegative: false,
    );
    final eventAmt = RupiahFormatter.parse(
      _customEventAmountCtrl.text.trim(),
      allowZero: true,
      allowNegative: false,
    );
    final optionalAmt = _customIncludeOptional
        ? RupiahFormatter.parse(
            _customOptionalAmountCtrl.text.trim(),
            allowZero: true,
            allowNegative: false,
          )
        : 0;
    final trimmedSavings = _customSavingsTargetCtrl.text.trim();
    final savingsTarget = trimmedSavings.isEmpty
        ? null
        : RupiahFormatter.parse(
            trimmedSavings,
            allowZero: true,
            allowNegative: false,
          );

    if (funds == null) {
      errors['initialFunds'] =
          'Modal skenario harus integer Rupiah minimal Rp1.';
    }
    if (eventAmt == null) {
      errors['mandatoryEventAmount'] =
          'Biaya tak terduga harus integer Rupiah bulat minimal Rp0.';
    }
    if (_customIncludeOptional && optionalAmt == null) {
      errors['optionalDecisionAmount'] =
          'Pilihan opsional harus integer Rupiah bulat minimal Rp0.';
    }
    if (trimmedSavings.isNotEmpty && savingsTarget == null) {
      errors['savingsGoalTarget'] =
          'Niat tabungan harus integer Rupiah bulat minimal Rp0.';
    }

    if (errors.isNotEmpty) {
      setState(() => _customParseErrors = errors);
      return;
    }

    final ok = ctrl.applyCustomScenario(
      CustomScenarioDraft(
        title: _customTitleCtrl.text,
        durationDays: days,
        initialFunds: funds!,
        mandatoryEventTitle: _customEventTitleCtrl.text,
        mandatoryEventAmount: eventAmt!,
        includeOptionalDecision: _customIncludeOptional,
        optionalDecisionAmount: optionalAmt ?? 0,
        savingsGoalTarget: savingsTarget,
      ),
    );
    setState(() {
      _customParseErrors = ok
          ? const <String, String>{}
          : ctrl.customScenarioErrors;
      if (ok) {
        _showCustomBuilder = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _activeController,
      builder: (context, _) {
        _syncTextControllers();
        final theme = Theme.of(context);
        final cs = theme.colorScheme;
        final ctrl = _activeController;
        final step = ctrl.step;
        final showStickyBar =
            step == ScenarioLabStep.allocation ||
            step == ScenarioLabStep.adjustment;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (showStickyBar) _buildStickyBalanceBar(theme, cs, ctrl),
            Expanded(
              child: SingleChildScrollView(
                child: SakuvaPageFrame(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _buildHeader(theme, ctrl),
                      const SizedBox(height: 12),
                      _buildProvenanceBanner(theme, cs),
                      const SizedBox(height: 12),
                      _buildStepHeader(theme, cs, step),
                      const SizedBox(height: 12),
                      switch (step) {
                        ScenarioLabStep.intro => _buildIntroStage(
                          theme,
                          cs,
                          ctrl,
                        ),
                        ScenarioLabStep.allocation => _buildAllocationStage(
                          theme,
                          cs,
                          ctrl,
                        ),
                        ScenarioLabStep.event => _buildEventStage(
                          theme,
                          cs,
                          ctrl,
                        ),
                        ScenarioLabStep.adjustment => _buildAdjustmentStage(
                          theme,
                          cs,
                          ctrl,
                        ),
                        ScenarioLabStep.comparison => _buildComparisonStage(
                          theme,
                          cs,
                          ctrl,
                        ),
                        ScenarioLabStep.reflection => _buildReflectionStage(
                          theme,
                          cs,
                          ctrl,
                        ),
                      },
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHeader(ThemeData theme, ScenarioLabController ctrl) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Scenario Lab',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Latih pembagian uang saku dan penyesuaian keputusan tanpa mengubah saldo aktual.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton.icon(
          key: const Key('scenario_lab_reset_button'),
          style: OutlinedButton.styleFrom(minimumSize: const Size(88, 44)),
          onPressed: ctrl.resetScenario,
          icon: const Icon(Icons.restart_alt, size: 18),
          label: const Text('Ulang'),
        ),
      ],
    );
  }

  Widget _buildProvenanceBanner(ThemeData theme, ColorScheme cs) {
    return Card(
      key: const Key('scenario_lab_provenance_banner'),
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
              'Simulasi Latihan (Hipotetis) · Tidak Mengubah Saldo Aktual SAKUVA',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: cs.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Semua angka adalah skenario latihan berbasis integer Rupiah. Tidak ada transaksi aktual yang dibuat dan tidak ada penilaian benar/salah.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepHeader(
    ThemeData theme,
    ColorScheme cs,
    ScenarioLabStep step,
  ) {
    final stepNum = ScenarioLabPresenter.stepNumber(step);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Langkah $stepNum dari 6 · ${ScenarioLabPresenter.stepTitle(step)}',
          key: const Key('scenario_lab_step_label'),
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: cs.primary,
          ),
        ),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          value: stepNum / 6,
          minHeight: 6,
          borderRadius: BorderRadius.circular(4),
        ),
      ],
    );
  }

  /// F-SL-M02: Pinned sticky live balance bar during Steps 2 & 4.
  Widget _buildStickyBalanceBar(
    ThemeData theme,
    ColorScheme cs,
    ScenarioLabController ctrl,
  ) {
    final res = ctrl.output.result;
    final isStep2 = ctrl.step == ScenarioLabStep.allocation;

    final String headline;
    final String detail;
    final Color bg;

    if (res == null) {
      headline = 'Periksa Nominal Input';
      detail =
          ctrl.initialErrorFor('_total') ??
          'Masukkan nominal integer Rupiah bulat minimal Rp0.';
      bg = cs.errorContainer.withValues(alpha: 0.55);
    } else if (isStep2) {
      headline =
          'Sisa Belum Dialokasikan: ${RupiahFormatter.format(res.initialUnallocated)}';
      detail =
          'Rencana Alokasi: ${RupiahFormatter.format(res.initialAllocatedTotal)} dari Modal ${RupiahFormatter.format(res.initialFunds)}';
      bg = cs.secondaryContainer.withValues(alpha: 0.65);
    } else {
      headline = res.hasShortfall
          ? 'Kekurangan Simulasi: ${RupiahFormatter.format(res.shortfall)}'
          : 'Sisa Bebas: ${RupiahFormatter.format(res.finalUnallocated)}';
      detail = ScenarioLabPresenter.step4BalanceStatusCopy(res);
      bg = res.hasShortfall
          ? cs.tertiaryContainer.withValues(alpha: 0.65)
          : cs.secondaryContainer.withValues(alpha: 0.65);
    }

    return Material(
      key: const Key('scenario_lab_sticky_balance_bar'),
      color: bg,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              headline,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(detail, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }

  Widget _buildIntroStage(
    ThemeData theme,
    ColorScheme cs,
    ScenarioLabController ctrl,
  ) {
    final scenario = ctrl.scenario;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'Pilih Skenario Latihan',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            ...ScenarioLabCatalog.all.map((item) {
              final bool isSelected = ctrl.scenario.id == item.id;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: isSelected ? cs.secondaryContainer : cs.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: isSelected ? cs.primary : cs.outlineVariant,
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: Key('scenario_lab_pick_${item.id}'),
                    onTap: () => ctrl.selectScenario(item),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: <Widget>[
                            Icon(
                              isSelected
                                  ? Icons.check_circle
                                  : Icons.radio_button_unchecked,
                              size: 20,
                              color: isSelected
                                  ? cs.primary
                                  : cs.onSurfaceVariant,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '${item.id}: ${item.title}',
                                softWrap: true,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: isSelected
                                      ? cs.onSecondaryContainer
                                      : cs.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
            OutlinedButton.icon(
              key: const Key('scenario_lab_custom_toggle'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 44),
              ),
              onPressed: () {
                setState(() => _showCustomBuilder = !_showCustomBuilder);
              },
              icon: Icon(
                _showCustomBuilder ? Icons.close : Icons.tune_outlined,
                size: 18,
              ),
              label: Text(
                _showCustomBuilder
                    ? 'Tutup Skenario Kustom'
                    : 'Buat Skenario Kustom',
              ),
            ),
          ],
        ),
        if (_showCustomBuilder) ...<Widget>[
          const SizedBox(height: 12),
          Card(
            key: const Key('scenario_lab_custom_builder_card'),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: cs.primary),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    'Parameter Skenario Kustom (Sementara)',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    key: const Key('scenario_lab_custom_title_input'),
                    controller: _customTitleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nama Skenario',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    key: const Key('scenario_lab_custom_days_input'),
                    controller: _customDaysCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Durasi (hari)',
                      errorText:
                          _customParseErrors['durationDays'] ??
                          ctrl.customScenarioErrors['durationDays'],
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    key: const Key('scenario_lab_custom_funds_input'),
                    controller: _customFundsCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Modal Awal (Rp)',
                      prefixText: 'Rp ',
                      errorText:
                          _customParseErrors['initialFunds'] ??
                          ctrl.customScenarioErrors['initialFunds'],
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    key: const Key('scenario_lab_custom_event_amount_input'),
                    controller: _customEventAmountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Biaya Tak Terduga Wajib (Rp)',
                      prefixText: 'Rp ',
                      errorText:
                          _customParseErrors['mandatoryEventAmount'] ??
                          ctrl.customScenarioErrors['mandatoryEventAmount'],
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    key: const Key('scenario_lab_custom_savings_input'),
                    controller: _customSavingsTargetCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Niat Tabungan Opsional (Rp)',
                      prefixText: 'Rp ',
                      errorText:
                          _customParseErrors['savingsGoalTarget'] ??
                          ctrl.customScenarioErrors['savingsGoalTarget'],
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 6),
                  SwitchListTile(
                    key: const Key('scenario_lab_custom_optional_switch'),
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Sertakan pilihan pengeluaran opsional'),
                    value: _customIncludeOptional,
                    onChanged: (v) =>
                        setState(() => _customIncludeOptional = v),
                  ),
                  if (_customIncludeOptional) ...<Widget>[
                    TextField(
                      key: const Key(
                        'scenario_lab_custom_optional_amount_input',
                      ),
                      controller: _customOptionalAmountCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Nominal Pilihan Opsional (Rp)',
                        prefixText: 'Rp ',
                        errorText:
                            _customParseErrors['optionalDecisionAmount'] ??
                            ctrl.customScenarioErrors['optionalDecisionAmount'],
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  FilledButton(
                    key: const Key('scenario_lab_apply_custom_button'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(double.infinity, 44),
                    ),
                    onPressed: () => _applyCustomDraft(ctrl),
                    child: const Text('Terapkan Skenario Kustom'),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        Card(
          key: const Key('scenario_lab_intro_card'),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: cs.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${scenario.id} · ${scenario.title}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(scenario.contextNote, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 12),
                Text(
                  'Modal Simulasi: ${RupiahFormatter.format(scenario.initialFunds)} (${scenario.durationDays} hari)',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: cs.primary,
                  ),
                ),
                if (scenario.savingsGoalTarget != null) ...<Widget>[
                  const SizedBox(height: 6),
                  Text(
                    'Niat Tabungan Awal (Bisa Disesuaikan): ${RupiahFormatter.format(scenario.savingsGoalTarget!)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Text(
                  '• Tidak ada skor atau benar/salah\n'
                  '• Kamu mulai dari Rp0 dan bebas membagi sendiri\n'
                  '• Pengeluaran simulasi terpisah dari saldo nyata SAKUVA',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('scenario_lab_start_button'),
          style: FilledButton.styleFrom(
            minimumSize: const Size(double.infinity, 48),
          ),
          onPressed: ctrl.startAllocation,
          child: const Text('Mulai Rencana Alokasi'),
        ),
      ],
    );
  }

  Widget _buildAllocationStage(
    ThemeData theme,
    ColorScheme cs,
    ScenarioLabController ctrl,
  ) {
    final scenario = ctrl.scenario;
    final totalError = ctrl.initialErrorFor('_total');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'Rencana Pembagian Uang Saku (Belum Dibelanjakan)',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Bagikan modal simulasi ${RupiahFormatter.format(scenario.initialFunds)} ke pos rencanamu. Rencana ini masih dapat diubah saat kejadian tak terduga muncul.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: cs.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          key: const Key('scenario_lab_neutral_example_button'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, 44),
          ),
          onPressed: ctrl.applyNeutralExample,
          icon: const Icon(Icons.auto_fix_high_outlined, size: 18),
          label: const Text(ScenarioLabPresenter.neutralExampleButtonLabel),
        ),
        if (totalError != null) ...<Widget>[
          const SizedBox(height: 10),
          Container(
            key: const Key('scenario_lab_initial_total_error'),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cs.errorContainer.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              totalError,
              style: theme.textTheme.bodySmall?.copyWith(color: cs.error),
            ),
          ),
        ],
        const SizedBox(height: 12),
        for (final cat in scenario.categories) ...<Widget>[
          _buildCategoryInputCard(
            theme: theme,
            cs: cs,
            category: cat,
            textController: _initialTextControllers[cat.id]!,
            inputKey: Key('scenario_lab_init_input_${cat.id}'),
            minusKey: Key('scenario_lab_init_minus_${cat.id}'),
            plusKey: Key('scenario_lab_init_plus_${cat.id}'),
            errorText: ctrl.initialErrorFor(cat.id),
            subtitle:
                '${ScenarioLabPresenter.roleLabel(cat.role)} · ${cat.helperHint}',
            onChanged: (v) => ctrl.updateInitialField(cat.id, v),
            onStepMinus: () => ctrl.stepInitialAllocation(
              cat.id,
              -ScenarioLabController.quickStepRupiah,
            ),
            onStepPlus: () => ctrl.stepInitialAllocation(
              cat.id,
              ScenarioLabController.quickStepRupiah,
            ),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 6),
        Row(
          children: <Widget>[
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
                onPressed: () => ctrl.goToStep(ScenarioLabStep.intro),
                child: const Text('Kembali'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: FilledButton(
                key: const Key('scenario_lab_to_event_button'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
                onPressed: ctrl.canProceedFromAllocation
                    ? ctrl.proceedFromAllocation
                    : null,
                child: const Text('Lanjut ke Kejadian'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEventStage(
    ThemeData theme,
    ColorScheme cs,
    ScenarioLabController ctrl,
  ) {
    final scenario = ctrl.scenario;
    final res = ctrl.output.result;
    final opt = scenario.optionalDecision;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Card(
          key: const Key('scenario_lab_mandatory_event_card'),
          elevation: 0,
          color: cs.tertiaryContainer.withValues(alpha: 0.45),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: cs.tertiary),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Biaya Tak Terduga (Simulasi · Wajib Ditangani)',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  scenario.mandatoryEvent.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  RupiahFormatter.format(scenario.mandatoryEvent.amount),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: cs.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  scenario.mandatoryEvent.description,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ),
        if (opt != null) ...<Widget>[
          const SizedBox(height: 12),
          Card(
            key: const Key('scenario_lab_optional_event_card'),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: cs.primary.withValues(alpha: 0.45)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Pilihan Tambahan (Opsional · Terpisah dari Biaya Wajib)',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: cs.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    opt.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    RupiahFormatter.format(opt.amount),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(opt.description, style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
          ),
        ],
        if (res != null) ...<Widget>[
          const SizedBox(height: 12),
          Card(
            key: const Key('scenario_lab_step3_impact_card'),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: cs.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                ScenarioLabPresenter.step3EventImpactCopy(res),
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        Row(
          children: <Widget>[
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
                onPressed: () => ctrl.goToStep(ScenarioLabStep.allocation),
                child: const Text('Ubah Awal'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: FilledButton(
                key: const Key('scenario_lab_to_adjustment_button'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
                onPressed: ctrl.proceedToAdjustment,
                child: const Text('Sesuaikan Keputusan'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAdjustmentStage(
    ThemeData theme,
    ColorScheme cs,
    ScenarioLabController ctrl,
  ) {
    final scenario = ctrl.scenario;
    final opt = scenario.optionalDecision;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Sesuaikan Rencana Alokasi',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            TextButton(
              key: const Key('scenario_lab_reset_adjustments_button'),
              style: TextButton.styleFrom(minimumSize: const Size(64, 44)),
              onPressed: ctrl.resetAdjustmentsToInitial,
              child: const Text('Reset ke Awal'),
            ),
          ],
        ),
        Text(
          'Biaya tak terduga ${RupiahFormatter.format(scenario.mandatoryEvent.amount)} sudah dihitung satu kali terpisah. Mengurangi pos rencana di bawah akan langsung memberi ruang dana.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: cs.onSurfaceVariant,
          ),
        ),
        if (opt != null) ...<Widget>[
          const SizedBox(height: 12),
          Card(
            key: const Key('scenario_lab_optional_toggle_card'),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: cs.primary.withValues(alpha: 0.4)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Keputusan Opsional: ${opt.title}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      ChoiceChip(
                        key: const Key('scenario_lab_optional_decline'),
                        label: Text(opt.declineLabel),
                        selected: !ctrl.acceptOptionalDecision,
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        onSelected: (_) =>
                            ctrl.setAcceptOptionalDecision(false),
                      ),
                      ChoiceChip(
                        key: const Key('scenario_lab_optional_accept'),
                        label: Text(opt.acceptLabel),
                        selected: ctrl.acceptOptionalDecision,
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        onSelected: (_) => ctrl.setAcceptOptionalDecision(true),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        for (final cat in scenario.categories) ...<Widget>[
          _buildCategoryInputCard(
            theme: theme,
            cs: cs,
            category: cat,
            textController: _finalTextControllers[cat.id]!,
            inputKey: Key('scenario_lab_final_input_${cat.id}'),
            minusKey: Key('scenario_lab_final_minus_${cat.id}'),
            plusKey: Key('scenario_lab_final_plus_${cat.id}'),
            errorText: ctrl.finalErrorFor(cat.id),
            subtitle:
                'Rencana Awal: ${RupiahFormatter.format(RupiahFormatter.parse(ctrl.initialRaw(cat.id), allowZero: true) ?? 0)} · ${ScenarioLabPresenter.roleLabel(cat.role)}',
            onChanged: (v) => ctrl.updateFinalField(cat.id, v),
            onStepMinus: () => ctrl.stepFinalAllocation(
              cat.id,
              -ScenarioLabController.quickStepRupiah,
            ),
            onStepPlus: () => ctrl.stepFinalAllocation(
              cat.id,
              ScenarioLabController.quickStepRupiah,
            ),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 6),
        Row(
          children: <Widget>[
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
                onPressed: () => ctrl.goToStep(ScenarioLabStep.event),
                child: const Text('Kembali'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: FilledButton(
                key: const Key('scenario_lab_to_comparison_button'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
                onPressed: ctrl.canProceedFromAdjustment
                    ? ctrl.proceedToComparison
                    : null,
                child: const Text('Lihat Perbandingan'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildComparisonStage(
    ThemeData theme,
    ColorScheme cs,
    ScenarioLabController ctrl,
  ) {
    final res = ctrl.output.result;
    if (res == null) {
      return const SizedBox.shrink();
    }
    final scenario = ctrl.scenario;
    final disclosures = ScenarioLabPresenter.buildDisclosureLines(
      scenario,
      res,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (res.hasShortfall) ...<Widget>[
          Container(
            key: const Key('scenario_lab_shortfall_banner'),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cs.tertiaryContainer.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: cs.tertiary),
            ),
            child: Text(
              ScenarioLabPresenter.shortfallExplanationCopy(res),
              style: theme.textTheme.bodyMedium,
            ),
          ),
          const SizedBox(height: 12),
        ],
        Card(
          key: const Key('scenario_lab_summary_card'),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: cs.primary, width: 1.4),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Ringkasan Dampak Simulasi (Estimasi)',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: cs.primary,
                  ),
                ),
                const SizedBox(height: 10),
                _SummaryLine(
                  label: 'Modal Skenario',
                  value: RupiahFormatter.format(res.initialFunds),
                ),
                _SummaryLine(
                  label: 'Total Rencana Alokasi Akhir',
                  value: RupiahFormatter.format(res.finalAllocatedTotal),
                ),
                _SummaryLine(
                  label: 'Biaya Tak Terduga (Wajib)',
                  value: RupiahFormatter.format(res.mandatoryEventAmount),
                ),
                if (scenario.optionalDecision != null)
                  _SummaryLine(
                    label: 'Pilihan Tambahan (Opsional)',
                    value: RupiahFormatter.format(res.optionalDecisionAmount),
                  ),
                _SummaryLine(
                  label: 'Sisa Belum Dialokasikan',
                  value: RupiahFormatter.format(res.finalUnallocated),
                ),
                if (res.hasShortfall)
                  _SummaryLine(
                    label: 'Kekurangan Dana Simulasi',
                    value: RupiahFormatter.format(res.shortfall),
                  ),
                const Divider(height: 20),
                _SummaryLine(
                  label: 'Kebutuhan Pokok (Awal → Akhir)',
                  value:
                      '${RupiahFormatter.format(res.initialRoleTotals.essential)} → ${RupiahFormatter.format(res.finalRoleTotals.essential)}',
                ),
                _SummaryLine(
                  label: 'Pos Fleksibel (Awal → Akhir)',
                  value:
                      '${RupiahFormatter.format(res.initialRoleTotals.flexible)} → ${RupiahFormatter.format(res.finalRoleTotals.flexible)}',
                ),
                _SummaryLine(
                  label: 'Tabungan / Cadangan (Awal → Akhir)',
                  value:
                      '${RupiahFormatter.format(res.initialRoleTotals.savings)} → ${RupiahFormatter.format(res.finalRoleTotals.savings)}',
                ),
                if (scenario.optionalDecision != null) ...<Widget>[
                  const Divider(height: 20),
                  Text(
                    ScenarioLabPresenter.optionalDecisionSummaryCopy(
                      scenario,
                      res,
                    ),
                    key: const Key('scenario_lab_optional_summary_text'),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
                if (res.savingsGoalTarget != null) ...<Widget>[
                  const Divider(height: 20),
                  Text(
                    ScenarioLabPresenter.savingsIntentSummaryCopy(res),
                    key: const Key('scenario_lab_savings_intent_text'),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Perubahan per Pos Rencana',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        // F-SL-L01: Stacked mobile-friendly comparison rows (no cramped table)
        for (final item in res.categoryComparisons) ...<Widget>[
          Container(
            key: Key('scenario_lab_compare_${item.category.id}'),
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        item.category.label,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      item.delta == 0
                          ? 'Tetap (Rp0)'
                          : RupiahFormatter.format(item.delta, showPlus: true),
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: cs.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Awal: ${RupiahFormatter.format(item.initialAmount)} → Akhir: ${RupiahFormatter.format(item.finalAmount)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 6),
        ExpansionTile(
          key: const Key('scenario_lab_assumptions_tile'),
          tilePadding: EdgeInsets.zero,
          title: Text(
            'Penjelasan Asumsi & Keterbatasan Simulasi',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          children: disclosures
              .map(
                (line) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text('• $line', style: theme.textTheme.bodySmall),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          key: const Key('scenario_lab_save_comparison_button'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, 44),
          ),
          onPressed: ctrl.saveCurrentToComparison,
          icon: const Icon(Icons.bookmark_add_outlined, size: 18),
          label: const Text('Simpan ke Perbandingan Variasi'),
        ),
        if (ctrl.savedSnapshots.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          Card(
            key: const Key('scenario_lab_multi_comparison_card'),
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
                          'Perbandingan Antar Skenario / Variasi (Sementara)',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: ctrl.clearComparisonSnapshots,
                        child: const Text('Kosongkan'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final snap in ctrl.savedSnapshots)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: cs.outlineVariant),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              '${snap.label} (${snap.durationDays} hari)',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Modal ${RupiahFormatter.format(snap.result.initialFunds)} · Pengeluaran ${RupiahFormatter.format(snap.result.totalCommittedOutflows)} · ${snap.result.hasShortfall ? 'Kurang ${RupiahFormatter.format(snap.result.shortfall)}' : 'Sisa ${RupiahFormatter.format(snap.result.finalUnallocated)}'}',
                              style: theme.textTheme.bodySmall,
                            ),
                            Text(
                              'Pokok ${RupiahFormatter.format(snap.result.finalRoleTotals.essential)} · Fleksibel ${RupiahFormatter.format(snap.result.finalRoleTotals.flexible)} · Tabungan ${RupiahFormatter.format(snap.result.finalRoleTotals.savings)}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: <Widget>[
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
                onPressed: ctrl.tryAnotherVariation,
                child: const Text('Ubah Lagi'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: FilledButton(
                key: const Key('scenario_lab_to_reflection_button'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
                onPressed: ctrl.proceedToReflection,
                child: const Text('Lanjut ke Refleksi'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// F-SL-L02 & FR-19 REMOVED: Static, read-only, non-graded reflection prompts.
  /// Zero TextField/TextFormField inputs, zero scoring, zero persistence.
  Widget _buildReflectionStage(
    ThemeData theme,
    ColorScheme cs,
    ScenarioLabController ctrl,
  ) {
    final scenario = ctrl.scenario;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'Refleksi Mandiri (Tanpa Nilai)',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Pertanyaan ini hanya untuk renungan pribadimu—tidak dinilai, tidak ada jawaban benar/salah, dan tidak disimpan ke server.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: cs.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        for (int i = 0; i < scenario.reflectionPrompts.length; i++) ...<Widget>[
          Container(
            key: Key('scenario_lab_reflection_prompt_$i'),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: Text(
              '${i + 1}. ${scenario.reflectionPrompts[i]}',
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
        const SizedBox(height: 12),
        FilledButton(
          key: const Key('scenario_lab_try_variation_button'),
          style: FilledButton.styleFrom(
            minimumSize: const Size(double.infinity, 48),
          ),
          onPressed: ctrl.tryAnotherVariation,
          child: const Text('Coba Variasi Keputusan Lain'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          key: const Key('scenario_lab_pick_another_button'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, 48),
          ),
          onPressed: ctrl.resetScenario,
          child: const Text('Pilih Skenario Lain'),
        ),
      ],
    );
  }

  Widget _buildCategoryInputCard({
    required ThemeData theme,
    required ColorScheme cs,
    required ScenarioCategory category,
    required TextEditingController textController,
    required Key inputKey,
    required Key minusKey,
    required Key plusKey,
    required String? errorText,
    required String subtitle,
    required ValueChanged<String> onChanged,
    required VoidCallback onStepMinus,
    required VoidCallback onStepPlus,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: errorText != null ? cs.error : cs.outlineVariant,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            category.label,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            key: inputKey,
            controller: textController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              prefixText: 'Rp ',
              isDense: true,
              border: const OutlineInputBorder(),
              errorText: errorText,
            ),
            onChanged: onChanged,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              OutlinedButton(
                key: minusKey,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(88, 44),
                ),
                onPressed: onStepMinus,
                child: const Text('-Rp25.000'),
              ),
              OutlinedButton(
                key: plusKey,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(88, 44),
                ),
                onPressed: onStepPlus,
                child: const Text('+Rp25.000'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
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
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
