import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/widgets/sakuva_ui.dart';
import '../../core/format/rupiah_formatter.dart';
import '../financial/data/sakuva_financial_api.dart';
import '../financial/models/financial_models.dart';
import 'tracking_controller.dart';

class TrackingPage extends StatefulWidget {
  const TrackingPage({
    super.key,
    required this.api,
    this.controller,
    this.now,
    this.onNavigateToSettings,
  });

  final SakuvaFinancialApi api;
  final TrackingController? controller;
  final DateTime Function()? now;
  final VoidCallback? onNavigateToSettings;

  @override
  State<TrackingPage> createState() => _TrackingPageState();
}

class _TrackingPageState extends State<TrackingPage> {
  TrackingController? _ownedController;
  late TrackingController _activeController;
  late String _lastSyncedDate;

  late final TextEditingController _dateController;
  late final TextEditingController _summaryAmountController;
  late final TextEditingController _summaryNoteController;

  @override
  void initState() {
    super.initState();
    _initController();
    _lastSyncedDate = _activeController.selectedDate;
    _dateController = TextEditingController(text: _lastSyncedDate);
    _summaryAmountController = TextEditingController();
    _summaryNoteController = TextEditingController();
    _activeController.addListener(_syncDateFieldFromController);
    _ensureInitialized();
  }

  void _initController() {
    if (widget.controller != null) {
      _ownedController = null;
      _activeController = widget.controller!;
    } else {
      _ownedController = TrackingController(api: widget.api, now: widget.now);
      _activeController = _ownedController!;
    }
  }

  void _ensureInitialized() {
    if (!_activeController.hasInitialized) {
      _activeController.loadInitial();
    }
  }

  void _syncDateFieldFromController() {
    final currentDate = _activeController.selectedDate;
    if (currentDate != _lastSyncedDate) {
      _lastSyncedDate = currentDate;
      _dateController.text = currentDate;
    }
  }

  @override
  void didUpdateWidget(covariant TrackingPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final controllerSwapped = widget.controller != oldWidget.controller;
    final ownedApiChanged =
        widget.controller == null && widget.api != oldWidget.api;

    if (controllerSwapped || ownedApiChanged) {
      _activeController.removeListener(_syncDateFieldFromController);
      _ownedController?.dispose();
      _ownedController = null;
      _initController();
      _lastSyncedDate = _activeController.selectedDate;
      _dateController.text = _lastSyncedDate;
      _activeController.addListener(_syncDateFieldFromController);
      _ensureInitialized();
    }
  }

  @override
  void dispose() {
    _activeController.removeListener(_syncDateFieldFromController);
    _dateController.dispose();
    _summaryAmountController.dispose();
    _summaryNoteController.dispose();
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

  Future<void> _submitDailySummary() async {
    final submittedDate = _activeController.selectedDate;
    final saved = await _activeController.recordDailySummary(
      totalAmountInput: _summaryAmountController.text,
      note: _summaryNoteController.text,
    );
    if (saved && mounted && _activeController.selectedDate == submittedDate) {
      _summaryAmountController.clear();
      _summaryNoteController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: _activeController,
      builder: (context, _) {
        final tracking = _activeController.tracking;
        final noCoveringPeriod = _activeController.noCoveringPeriod;
        final isReadOnlySummary = _activeController.isDailySummaryReadOnly;
        final showSummaryForm =
            !noCoveringPeriod &&
            _activeController.coveringPeriod != null &&
            !isReadOnlySummary &&
            tracking != null;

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
                        'Tracking Harian',
                        style: theme.textTheme.headlineSmall,
                      ),
                    ),
                  IconButton(
                    key: const Key('tracking_refresh_button'),
                    tooltip: 'Muat ulang tracking harian',
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                    onPressed: _activeController.refresh,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Konfirmasi status pencatatan harian atau simpan total ringkasan harian saat sedang sibuk.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              if (_activeController.mutationErrorMessage != null) ...<Widget>[
                _TrackingBanner(
                  key: const Key('tracking_mutation_error_banner'),
                  message: _activeController.mutationErrorMessage!,
                  backgroundColor: colorScheme.errorContainer,
                  foregroundColor: colorScheme.onErrorContainer,
                ),
                const SizedBox(height: 12),
              ],
              if (_activeController.mutationSuccessMessage != null) ...<Widget>[
                _TrackingBanner(
                  key: const Key('tracking_mutation_success_banner'),
                  message: _activeController.mutationSuccessMessage!,
                  backgroundColor: colorScheme.secondaryContainer,
                  foregroundColor: colorScheme.onSecondaryContainer,
                ),
                const SizedBox(height: 12),
              ],
              if (_activeController.refreshWarningMessage != null) ...<Widget>[
                _TrackingActionBanner(
                  key: const Key('tracking_refresh_warning_banner'),
                  message: _activeController.refreshWarningMessage!,
                  actionLabel: 'Muat Ulang',
                  actionKey: const Key('tracking_reload_after_mutation_button'),
                  backgroundColor: colorScheme.tertiaryContainer,
                  foregroundColor: colorScheme.onTertiaryContainer,
                  onAction: _activeController.refresh,
                ),
                const SizedBox(height: 12),
              ],
              if (_activeController.isPeriodsTruncated) ...<Widget>[
                _TrackingBanner(
                  key: const Key('tracking_truncation_banner'),
                  message: 'Daftar periode dibatasi pada 1.000 periode terbaru. Pastikan periode aktif Anda tercakup.',
                  backgroundColor: colorScheme.tertiaryContainer,
                  foregroundColor: colorScheme.onTertiaryContainer,
                ),
                const SizedBox(height: 12),
              ],
              if (_activeController.loadErrorMessage != null &&
                  _activeController.refreshWarningMessage == null) ...<Widget>[
                _TrackingActionBanner(
                  key: const Key('tracking_load_error_banner'),
                  message: _activeController.loadErrorMessage!,
                  actionLabel: 'Coba Lagi',
                  actionKey: const Key('tracking_retry_button'),
                  backgroundColor: colorScheme.errorContainer,
                  foregroundColor: colorScheme.onErrorContainer,
                  onAction: _activeController.refresh,
                ),
                const SizedBox(height: 12),
              ],
              _buildDateSelectorCard(context),
              const SizedBox(height: 12),
              if (_activeController.isLoading &&
                  tracking == null &&
                  !noCoveringPeriod)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (noCoveringPeriod)
                _buildNoCoveringPeriodCard(context)
              else if (tracking != null) ...<Widget>[
                _buildStatusCard(context, tracking),
                const SizedBox(height: 12),
                _buildCheckInActionsCard(context, isReadOnlySummary),
                if (showSummaryForm) ...<Widget>[
                  const SizedBox(height: 12),
                  _buildDailySummaryFormCard(context),
                ],
              ],
            ],
          ),
          ),
        );
      },
    );
  }

  Widget _buildDateSelectorCard(BuildContext context) {
    return Card(
      key: const Key('tracking_date_card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TextField(
              key: const Key('tracking_date_input'),
              controller: _dateController,
              decoration: const InputDecoration(
                labelText: 'Tanggal (YYYY-MM-DD)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                IconButton(
                  key: const Key('tracking_prev_day_button'),
                  tooltip: 'Hari sebelumnya',
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  onPressed: () => _activeController.stepDate(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
                IconButton(
                  key: const Key('tracking_next_day_button'),
                  tooltip: 'Hari berikutnya',
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  onPressed: () => _activeController.stepDate(1),
                  icon: const Icon(Icons.chevron_right),
                ),
                OutlinedButton(
                  key: const Key('tracking_today_button'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(88, 44),
                  ),
                  onPressed: _activeController.selectToday,
                  child: const Text('Hari Ini'),
                ),
                FilledButton(
                  key: const Key('tracking_load_date_button'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(112, 44),
                  ),
                  onPressed: () =>
                      _activeController.loadForDate(_dateController.text),
                  child: const Text('Muat Tanggal'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoCoveringPeriodCard(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      key: const Key('tracking_no_period_card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Tanggal Belum Tercakup Periode',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Tanggal ${_activeController.selectedDate} belum masuk ke dalam periode keuangan mana pun. Buat atau sesuaikan periode di halaman Pengaturan untuk mengaktifkan tracking harian.',
            ),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('tracking_go_settings_button'),
              style: FilledButton.styleFrom(minimumSize: const Size(120, 44)),
              onPressed: _goToSettings,
              child: const Text('Buka Pengaturan'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard(BuildContext context, DailyTracking tracking) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final meta = _statusMeta(tracking.status);

    return Card(
      key: const Key('tracking_status_card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Status Tanggal ${tracking.trackingDate}',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              meta.title,
              style: theme.textTheme.titleSmall?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(meta.description, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 12),
            switch (tracking.status) {
              TrackingStatus.dailySummary => _buildDailySummaryReadOnlyDetails(
                context,
                tracking,
              ),
              TrackingStatus.complete || TrackingStatus.noSpending => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    'Jumlah transaksi pengeluaran detail: ${tracking.detailTransactionIds.length}',
                    style: theme.textTheme.bodyMedium,
                  ),
                  if (tracking.confirmedAt != null) ...<Widget>[
                    const SizedBox(height: 4),
                    Text(
                      'Terkonfirmasi pada: ${tracking.confirmedAt}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
              TrackingStatus.incomplete || TrackingStatus.unknown => Text(
                'Hari ini belum terkonfirmasi dan tidak dihitung sebagai Rp0 dalam tren atau prakiraan pengeluaran.',
                style: theme.textTheme.bodySmall,
              ),
            },
          ],
        ),
      ),
    );
  }

  Widget _buildDailySummaryReadOnlyDetails(
    BuildContext context,
    DailyTracking tracking,
  ) {
    final theme = Theme.of(context);
    final summary = tracking.summary!;
    return Column(
      key: const Key('tracking_daily_summary_readonly_card'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'Total Ringkasan Harian: ${RupiahFormatter.format(summary.totalAmount)}',
          style: theme.textTheme.titleMedium,
        ),
        if (summary.note != null && summary.note!.isNotEmpty) ...<Widget>[
          const SizedBox(height: 4),
          Text('Catatan: ${summary.note!}', style: theme.textTheme.bodyMedium),
        ],
        if (tracking.confirmedAt != null) ...<Widget>[
          const SizedBox(height: 4),
          Text(
            'Terkonfirmasi pada: ${tracking.confirmedAt}',
            style: theme.textTheme.bodySmall,
          ),
        ],
        const SizedBox(height: 8),
        Text(
          'Mode Ringkasan Harian bersifat baca-saja. Pengeluaran detail terpisah tidak dapat ditambahkan pada tanggal yang sama untuk mencegah penghitungan ganda.',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _buildCheckInActionsCard(
    BuildContext context,
    bool isReadOnlySummary,
  ) {
    final theme = Theme.of(context);
    final disableWrites =
        _activeController.isSubmitting ||
        _activeController.noCoveringPeriod ||
        isReadOnlySummary;

    return Card(
      key: const Key('tracking_checkin_card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('Check-in Status Harian', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Pilih status yang sesuai dengan pencatatan Anda hari ini.',
              style: theme.textTheme.bodySmall,
            ),
            if (isReadOnlySummary) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                'Tombol check-in dinonaktifkan karena tanggal ini memiliki Ringkasan Harian yang bersifat baca-saja.',
                key: const Key('tracking_daily_summary_lock_notice'),
                style: theme.textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('tracking_status_complete_button'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
              onPressed: disableWrites
                  ? null
                  : () =>
                        _activeController.updateStatus(TrackingStatus.complete),
              child: const Text('Tandai Lengkap'),
            ),
            const SizedBox(height: 8),
            FilledButton.tonal(
              key: const Key('tracking_status_no_spending_button'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
              onPressed: disableWrites
                  ? null
                  : () => _activeController.updateStatus(
                      TrackingStatus.noSpending,
                    ),
              child: const Text('Tidak Ada Pengeluaran'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              key: const Key('tracking_status_incomplete_button'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
              onPressed: disableWrites
                  ? null
                  : () => _activeController.updateStatus(
                      TrackingStatus.incomplete,
                    ),
              child: const Text('Tandai Belum Lengkap'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              key: const Key('tracking_status_unknown_button'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
              onPressed: disableWrites
                  ? null
                  : () =>
                        _activeController.updateStatus(TrackingStatus.unknown),
              child: const Text('Reset Belum Dikonfirmasi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDailySummaryFormCard(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      key: const Key('tracking_summary_form_card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('Catat Ringkasan Harian', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Gunakan jika Anda hanya ingin mencatat total pengeluaran satu hari. Ringkasan harian tidak dapat digabung dengan transaksi pengeluaran detail pada tanggal yang sama.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('tracking_summary_amount_input'),
              controller: _summaryAmountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Total Pengeluaran Hari Ini (Rupiah)',
                helperText: 'Masukkan angka Rupiah bulat lebih dari Rp0.',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('tracking_summary_note_input'),
              controller: _summaryNoteController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Catatan (Opsional)',
                helperText: 'Maksimal 500 karakter.',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('tracking_summary_submit_button'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
              onPressed: _activeController.isSubmitting
                  ? null
                  : _submitDailySummary,
              child: const Text('Simpan Ringkasan Harian'),
            ),
          ],
        ),
      ),
    );
  }
}

({String title, String description}) _statusMeta(TrackingStatus status) {
  return switch (status) {
    TrackingStatus.complete => (
      title: 'Tercatat Lengkap',
      description: 'Seluruh pengeluaran detail pada tanggal ini sudah Anda konfirmasi lengkap.',
    ),
    TrackingStatus.noSpending => (
      title: 'Tidak Ada Pengeluaran (Rp0 Terkonfirmasi)',
      description: 'Anda mengonfirmasi tidak ada pengeluaran pada tanggal ini. Berbeda dengan hari yang belum dicatat.',
    ),
    TrackingStatus.dailySummary => (
      title: 'Ringkasan Harian',
      description: 'Total pengeluaran hari ini dicatat sebagai ringkasan harian tanpa transaksi detail terpisah.',
    ),
    TrackingStatus.incomplete => (
      title: 'Belum Lengkap',
      description: 'Tidak apa-apa jika pencatatan hari ini masih sebagian. Hari ini belum dihitung sebagai hari terkonfirmasi.',
    ),
    TrackingStatus.unknown => (
      title: 'Belum Dikonfirmasi',
      description: 'Belum ada konfirmasi untuk tanggal ini. Anda dapat memilih status check-in atau mencatat ringkasan harian.',
    ),
  };
}

class _TrackingBanner extends StatelessWidget {
  const _TrackingBanner({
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

class _TrackingActionBanner extends StatelessWidget {
  const _TrackingActionBanner({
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
