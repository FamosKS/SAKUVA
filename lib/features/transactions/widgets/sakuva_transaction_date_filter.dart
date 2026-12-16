import 'package:flutter/material.dart';

import '../../../app/theme/sakuva_theme.dart';

enum TransactionQuickDatePreset { today, last7Days, thisMonth, custom }

const List<String> _kIndonesianShortMonths = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

final RegExp _kIsoDatePattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

/// Formats a [DateTime] into ISO `YYYY-MM-DD`.
String formatIsoCalendarDate(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

/// Strictly parses an ISO `YYYY-MM-DD` string into a UTC calendar [DateTime].
DateTime? parseIsoCalendarDate(String raw) {
  final match = _kIsoDatePattern.firstMatch(raw.trim());
  if (match == null) {
    return null;
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  if (month < 1 || month > 12 || day < 1 || day > 31) {
    return null;
  }
  final date = DateTime.utc(year, month, day);
  if (date.year != year || date.month != month || date.day != day) {
    return null;
  }
  return date;
}

/// Formats a [DateTime] into Indonesian short date format `dd MMM yyyy`
/// (for example, `08 Des 2026`).
String formatIndonesianDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = _kIndonesianShortMonths[date.month - 1];
  final year = date.year.toString().padLeft(4, '0');
  return '$day $month $year';
}

/// Formats a valid ISO `YYYY-MM-DD` string into `dd MMM yyyy`, or returns null.
String? formatIsoToIndonesianDate(String raw) {
  final parsed = parseIsoCalendarDate(raw);
  if (parsed == null) {
    return null;
  }
  return formatIndonesianDate(parsed);
}

/// Computes the inclusive `(startDate, endDate)` ISO range for quick presets
/// relative to [todayIso] (`YYYY-MM-DD` in Asia/Jakarta).
({String startDate, String endDate}) resolveQuickDateRange(
  TransactionQuickDatePreset preset,
  String todayIso,
) {
  final today = parseIsoCalendarDate(todayIso) ?? DateTime.now().toUtc();
  return switch (preset) {
    TransactionQuickDatePreset.today => (
      startDate: formatIsoCalendarDate(today),
      endDate: formatIsoCalendarDate(today),
    ),
    TransactionQuickDatePreset.last7Days => (
      startDate: formatIsoCalendarDate(today.subtract(const Duration(days: 6))),
      endDate: formatIsoCalendarDate(today),
    ),
    TransactionQuickDatePreset.thisMonth => (
      startDate: formatIsoCalendarDate(
        DateTime.utc(today.year, today.month, 1),
      ),
      endDate: formatIsoCalendarDate(
        DateTime.utc(today.year, today.month + 1, 0),
      ),
    ),
    TransactionQuickDatePreset.custom => (
      startDate: formatIsoCalendarDate(today),
      endDate: formatIsoCalendarDate(today),
    ),
  };
}

/// Shared calendar + quick-preset + manual date filter for SAKUVA income and
/// expense transaction lists.
class SakuvaTransactionDateFilter extends StatefulWidget {
  const SakuvaTransactionDateFilter({
    super.key,
    required this.startController,
    required this.endController,
    required this.todayIso,
    required this.onApply,
    required this.onReset,
    this.enabled = true,
  });

  final TextEditingController startController;
  final TextEditingController endController;
  final String todayIso;
  final Future<void> Function() onApply;
  final Future<void> Function() onReset;
  final bool enabled;

  @override
  State<SakuvaTransactionDateFilter> createState() =>
      _SakuvaTransactionDateFilterState();
}

class _SakuvaTransactionDateFilterState
    extends State<SakuvaTransactionDateFilter> {
  String? _validationError;
  bool _isPickerOpen = false;

  @override
  void initState() {
    super.initState();
    widget.startController.addListener(_onTextChanged);
    widget.endController.addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(covariant SakuvaTransactionDateFilter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.startController != widget.startController) {
      oldWidget.startController.removeListener(_onTextChanged);
      widget.startController.addListener(_onTextChanged);
    }
    if (oldWidget.endController != widget.endController) {
      oldWidget.endController.removeListener(_onTextChanged);
      widget.endController.addListener(_onTextChanged);
    }
  }

  @override
  void dispose() {
    widget.startController.removeListener(_onTextChanged);
    widget.endController.removeListener(_onTextChanged);
    super.dispose();
  }

  void _onTextChanged() {
    if (!mounted) {
      return;
    }
    final nextError = _computeValidationError();
    if (nextError != _validationError) {
      setState(() {
        _validationError = nextError;
      });
    } else {
      setState(() {});
    }
  }

  String? _computeValidationError() {
    final startRaw = widget.startController.text.trim();
    final endRaw = widget.endController.text.trim();

    DateTime? parsedStart;
    if (startRaw.isNotEmpty) {
      parsedStart = parseIsoCalendarDate(startRaw);
      if (parsedStart == null) {
        return 'Format tanggal mulai harus YYYY-MM-DD.';
      }
    }

    DateTime? parsedEnd;
    if (endRaw.isNotEmpty) {
      parsedEnd = parseIsoCalendarDate(endRaw);
      if (parsedEnd == null) {
        return 'Format tanggal selesai harus YYYY-MM-DD.';
      }
    }

    if (parsedStart != null &&
        parsedEnd != null &&
        parsedStart.isAfter(parsedEnd)) {
      return 'Tanggal mulai tidak boleh melebihi tanggal selesai.';
    }
    return null;
  }

  TransactionQuickDatePreset? _detectActivePreset() {
    final start = widget.startController.text.trim();
    final end = widget.endController.text.trim();
    if (start.isEmpty && end.isEmpty) {
      return null;
    }
    for (final preset in const <TransactionQuickDatePreset>[
      TransactionQuickDatePreset.today,
      TransactionQuickDatePreset.last7Days,
      TransactionQuickDatePreset.thisMonth,
    ]) {
      final range = resolveQuickDateRange(preset, widget.todayIso);
      if (start == range.startDate && end == range.endDate) {
        return preset;
      }
    }
    return TransactionQuickDatePreset.custom;
  }

  String? _buildFormattedRangeSummary() {
    final startLabel = formatIsoToIndonesianDate(widget.startController.text);
    final endLabel = formatIsoToIndonesianDate(widget.endController.text);
    if (startLabel != null && endLabel != null) {
      return startLabel == endLabel ? startLabel : '$startLabel – $endLabel';
    }
    if (startLabel != null) {
      return 'Mulai $startLabel';
    }
    if (endLabel != null) {
      return 'Sampai $endLabel';
    }
    return null;
  }

  DateTime _pickerAnchorDate() =>
      parseIsoCalendarDate(widget.todayIso) ?? DateTime.now();

  Future<void> _pickSingleDate({required bool isStart}) async {
    if (!widget.enabled || _isPickerOpen) {
      return;
    }
    _isPickerOpen = true;
    final anchor = _pickerAnchorDate();
    final currentText = isStart
        ? widget.startController.text
        : widget.endController.text;
    final currentParsed = parseIsoCalendarDate(currentText);
    final firstDate = DateTime(2020, 1, 1);
    final lastDate = DateTime(anchor.year + 2, 12, 31);

    DateTime initialDate = currentParsed != null
        ? DateTime(currentParsed.year, currentParsed.month, currentParsed.day)
        : DateTime(anchor.year, anchor.month, anchor.day);
    if (initialDate.isBefore(firstDate)) {
      initialDate = firstDate;
    } else if (initialDate.isAfter(lastDate)) {
      initialDate = lastDate;
    }

    final DateTime? picked;
    try {
      picked = await showDatePicker(
        context: context,
        initialDate: initialDate,
        firstDate: firstDate,
        lastDate: lastDate,
        helpText: isStart ? 'Pilih Tanggal Mulai' : 'Pilih Tanggal Selesai',
        cancelText: 'Batal',
        confirmText: 'Pilih',
      );
    } finally {
      _isPickerOpen = false;
    }

    if (picked == null || !mounted) {
      return;
    }

    final formattedIso = formatIsoCalendarDate(picked);
    if (isStart) {
      widget.startController.text = formattedIso;
    } else {
      widget.endController.text = formattedIso;
    }
    setState(() {
      _validationError = _computeValidationError();
    });
  }

  Future<void> _pickCustomDateRange() async {
    if (!widget.enabled || _isPickerOpen) {
      return;
    }
    _isPickerOpen = true;
    final anchor = _pickerAnchorDate();
    final firstDate = DateTime(2020, 1, 1);
    final lastDate = DateTime(anchor.year + 2, 12, 31);

    final parsedStart = parseIsoCalendarDate(widget.startController.text);
    final parsedEnd = parseIsoCalendarDate(widget.endController.text);
    DateTimeRange? initialRange;
    if (parsedStart != null &&
        parsedEnd != null &&
        !parsedStart.isAfter(parsedEnd)) {
      final s = DateTime(parsedStart.year, parsedStart.month, parsedStart.day);
      final e = DateTime(parsedEnd.year, parsedEnd.month, parsedEnd.day);
      if (!s.isBefore(firstDate) && !e.isAfter(lastDate)) {
        initialRange = DateTimeRange(start: s, end: e);
      }
    }

    final DateTimeRange? pickedRange;
    try {
      pickedRange = await showDateRangePicker(
        context: context,
        initialDateRange: initialRange,
        firstDate: firstDate,
        lastDate: lastDate,
        helpText: 'Pilih Rentang Tanggal',
        cancelText: 'Batal',
        confirmText: 'Terapkan',
        saveText: 'Terapkan',
      );
    } finally {
      _isPickerOpen = false;
    }

    if (pickedRange == null || !mounted) {
      return;
    }

    widget.startController.text = formatIsoCalendarDate(pickedRange.start);
    widget.endController.text = formatIsoCalendarDate(pickedRange.end);
    setState(() {
      _validationError = null;
    });
    await widget.onApply();
  }

  Future<void> _applyQuickPreset(TransactionQuickDatePreset preset) async {
    if (!widget.enabled) {
      return;
    }
    if (preset == TransactionQuickDatePreset.custom) {
      await _pickCustomDateRange();
      return;
    }
    final range = resolveQuickDateRange(preset, widget.todayIso);
    widget.startController.text = range.startDate;
    widget.endController.text = range.endDate;
    setState(() {
      _validationError = null;
    });
    await widget.onApply();
  }

  Future<void> _handleApplyPressed() async {
    final error = _computeValidationError();
    if (error != null) {
      setState(() {
        _validationError = error;
      });
      return;
    }
    setState(() {
      _validationError = null;
    });
    await widget.onApply();
  }

  Future<void> _handleResetPressed() async {
    setState(() {
      _validationError = null;
    });
    await widget.onReset();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final activePreset = _detectActivePreset();
    final formattedRange = _buildFormattedRangeSummary();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            _QuickDateChip(
              key: const Key('transactions_quick_filter_today'),
              label: 'Hari Ini',
              selected: activePreset == TransactionQuickDatePreset.today,
              enabled: widget.enabled,
              onTap: () => _applyQuickPreset(TransactionQuickDatePreset.today),
            ),
            _QuickDateChip(
              key: const Key('transactions_quick_filter_last7'),
              label: '7 Hari Terakhir',
              selected: activePreset == TransactionQuickDatePreset.last7Days,
              enabled: widget.enabled,
              onTap: () =>
                  _applyQuickPreset(TransactionQuickDatePreset.last7Days),
            ),
            _QuickDateChip(
              key: const Key('transactions_quick_filter_month'),
              label: 'Bulan Ini',
              selected: activePreset == TransactionQuickDatePreset.thisMonth,
              enabled: widget.enabled,
              onTap: () =>
                  _applyQuickPreset(TransactionQuickDatePreset.thisMonth),
            ),
            _QuickDateChip(
              key: const Key('transactions_quick_filter_custom'),
              label: 'Rentang Kustom',
              icon: Icons.date_range_outlined,
              selected: activePreset == TransactionQuickDatePreset.custom,
              enabled: widget.enabled,
              onTap: () => _applyQuickPreset(TransactionQuickDatePreset.custom),
            ),
          ],
        ),
        if (formattedRange != null && _validationError == null) ...<Widget>[
          const SizedBox(height: 6),
          Container(
            key: const Key('transactions_filter_formatted_range'),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: SakuvaTheme.border),
            ),
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 14,
                  color: SakuvaTheme.deepForest,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Rentang aktif: $formattedRange',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: SakuvaTheme.deepForest,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: TextField(
                key: const Key('transactions_filter_start'),
                controller: widget.startController,
                enabled: widget.enabled,
                keyboardType: TextInputType.datetime,
                decoration: InputDecoration(
                  labelText: 'Dari',
                  hintText: 'YYYY-MM-DD',
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    key: const Key('transactions_filter_start_calendar'),
                    tooltip: 'Pilih tanggal mulai',
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                    onPressed: widget.enabled
                        ? () => _pickSingleDate(isStart: true)
                        : null,
                    icon: const Icon(Icons.calendar_today_outlined, size: 18),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                key: const Key('transactions_filter_end'),
                controller: widget.endController,
                enabled: widget.enabled,
                keyboardType: TextInputType.datetime,
                decoration: InputDecoration(
                  labelText: 'Sampai',
                  hintText: 'YYYY-MM-DD',
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    key: const Key('transactions_filter_end_calendar'),
                    tooltip: 'Pilih tanggal selesai',
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                    onPressed: widget.enabled
                        ? () => _pickSingleDate(isStart: false)
                        : null,
                    icon: const Icon(Icons.calendar_today_outlined, size: 18),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (_validationError != null) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            _validationError!,
            key: const Key('transactions_filter_validation_error'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.error,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 6),
        Row(
          children: <Widget>[
            Expanded(
              child: FilledButton(
                key: const Key('transactions_filter_apply'),
                style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                onPressed: widget.enabled ? _handleApplyPressed : null,
                child: const Text('Terapkan Filter'),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              key: const Key('transactions_filter_reset'),
              style: OutlinedButton.styleFrom(minimumSize: const Size(88, 44)),
              onPressed: widget.enabled ? _handleResetPressed : null,
              child: const Text('Reset'),
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickDateChip extends StatelessWidget {
  const _QuickDateChip({
    super.key,
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected ? colorScheme.secondaryContainer : SakuvaTheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: selected ? SakuvaTheme.deepForest : SakuvaTheme.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (icon != null) ...<Widget>[
                    Icon(
                      icon,
                      size: 16,
                      color: selected
                          ? SakuvaTheme.deepForest
                          : SakuvaTheme.mutedForeground,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: selected
                          ? SakuvaTheme.deepForest
                          : SakuvaTheme.darkNeutral,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
