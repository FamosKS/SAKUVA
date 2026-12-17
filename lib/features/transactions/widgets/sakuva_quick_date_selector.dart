import 'package:flutter/material.dart';

import '../../../app/theme/sakuva_theme.dart';
import 'sakuva_transaction_date_filter.dart';

/// Quick date selection presets for recording mobile transactions.
enum QuickTransactionDatePreset {
  today,
  yesterday,
  twoDaysAgo,
  sevenDaysAgo,
  custom,
}

/// Computes the Asia/Jakarta ISO `YYYY-MM-DD` date string for [preset]
/// relative to [todayIso] using calendar arithmetic (zero local-TZ drift).
String resolveQuickTransactionDate(
  QuickTransactionDatePreset preset,
  String todayIso,
) {
  final today = parseIsoCalendarDate(todayIso) ?? DateTime.now().toUtc();
  return switch (preset) {
    QuickTransactionDatePreset.today => formatIsoCalendarDate(today),
    QuickTransactionDatePreset.yesterday => formatIsoCalendarDate(
      today.subtract(const Duration(days: 1)),
    ),
    QuickTransactionDatePreset.twoDaysAgo => formatIsoCalendarDate(
      today.subtract(const Duration(days: 2)),
    ),
    QuickTransactionDatePreset.sevenDaysAgo => formatIsoCalendarDate(
      today.subtract(const Duration(days: 7)),
    ),
    QuickTransactionDatePreset.custom => formatIsoCalendarDate(today),
  };
}

/// Detects which quick preset matches [valueIso] relative to [todayIso].
QuickTransactionDatePreset detectQuickTransactionDatePreset(
  String valueIso,
  String todayIso,
) {
  final normalized = valueIso.trim();
  if (normalized ==
      resolveQuickTransactionDate(QuickTransactionDatePreset.today, todayIso)) {
    return QuickTransactionDatePreset.today;
  }
  if (normalized ==
      resolveQuickTransactionDate(
        QuickTransactionDatePreset.yesterday,
        todayIso,
      )) {
    return QuickTransactionDatePreset.yesterday;
  }
  if (normalized ==
      resolveQuickTransactionDate(
        QuickTransactionDatePreset.twoDaysAgo,
        todayIso,
      )) {
    return QuickTransactionDatePreset.twoDaysAgo;
  }
  if (normalized ==
      resolveQuickTransactionDate(
        QuickTransactionDatePreset.sevenDaysAgo,
        todayIso,
      )) {
    return QuickTransactionDatePreset.sevenDaysAgo;
  }
  return QuickTransactionDatePreset.custom;
}

/// Returns true if [dateIso] is a valid ISO calendar date strictly after
/// [todayIso] (Asia/Jakarta today).
bool isFutureTransactionDate(String dateIso, String todayIso) {
  final parsed = parseIsoCalendarDate(dateIso);
  final today = parseIsoCalendarDate(todayIso);
  if (parsed == null || today == null) {
    return false;
  }
  return parsed.isAfter(today);
}

/// Reusable quick date preset selector + calendar picker + synced ISO input
/// for SAKUVA mobile transaction entry forms.
class SakuvaQuickDateSelector extends StatefulWidget {
  const SakuvaQuickDateSelector({
    super.key,
    required this.controller,
    required this.todayIso,
    required this.textFieldKey,
    this.keyPrefix = 'quick_date',
    this.labelText = 'Tanggal Transaksi (YYYY-MM-DD)',
    this.enabled = true,
    this.onDateChanged,
  });

  final TextEditingController controller;
  final String todayIso;
  final Key textFieldKey;
  final String keyPrefix;
  final String labelText;
  final bool enabled;
  final ValueChanged<String>? onDateChanged;

  @override
  State<SakuvaQuickDateSelector> createState() =>
      _SakuvaQuickDateSelectorState();
}

class _SakuvaQuickDateSelectorState extends State<SakuvaQuickDateSelector> {
  bool _isPickerOpen = false;

  void _selectPreset(QuickTransactionDatePreset preset) {
    if (!widget.enabled) {
      return;
    }
    final nextIso = resolveQuickTransactionDate(preset, widget.todayIso);
    widget.controller.value = TextEditingValue(
      text: nextIso,
      selection: TextSelection.collapsed(offset: nextIso.length),
    );
    widget.onDateChanged?.call(nextIso);
  }

  Future<void> _openCalendarPicker() async {
    if (!widget.enabled || _isPickerOpen) {
      return;
    }
    _isPickerOpen = true;
    final todayParsed =
        parseIsoCalendarDate(widget.todayIso) ?? DateTime.now().toUtc();
    final firstDate = DateTime(2020, 1, 1);
    final lastDate = DateTime(
      todayParsed.year,
      todayParsed.month,
      todayParsed.day,
    );

    final currentParsed = parseIsoCalendarDate(widget.controller.text);
    DateTime initialDate = currentParsed != null
        ? DateTime(currentParsed.year, currentParsed.month, currentParsed.day)
        : lastDate;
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
        helpText: 'Pilih Tanggal Transaksi',
        cancelText: 'Batal',
        confirmText: 'Pilih',
      );
    } finally {
      _isPickerOpen = false;
    }

    if (picked == null || !mounted) {
      return;
    }

    final nextIso = formatIsoCalendarDate(picked);
    widget.controller.value = TextEditingValue(
      text: nextIso,
      selection: TextSelection.collapsed(offset: nextIso.length),
    );
    widget.onDateChanged?.call(nextIso);
  }

  String? _computeValidationError(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    final parsed = parseIsoCalendarDate(trimmed);
    if (parsed == null) {
      return 'Format tanggal harus YYYY-MM-DD.';
    }
    if (isFutureTransactionDate(trimmed, widget.todayIso)) {
      return 'Tanggal transaksi tidak boleh melebihi hari ini.';
    }
    return null;
  }

  String _presetSuffix(QuickTransactionDatePreset preset) {
    return switch (preset) {
      QuickTransactionDatePreset.today => 'Hari ini',
      QuickTransactionDatePreset.yesterday => 'Kemarin',
      QuickTransactionDatePreset.twoDaysAgo => '2 hari lalu',
      QuickTransactionDatePreset.sevenDaysAgo => '7 hari lalu',
      QuickTransactionDatePreset.custom => 'Tanggal pilihan',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: widget.controller,
      builder: (context, value, _) {
        final activePreset = detectQuickTransactionDatePreset(
          value.text,
          widget.todayIso,
        );
        final formattedId = formatIsoToIndonesianDate(value.text);
        final validationError = _computeValidationError(value.text);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  'Tanggal cepat',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: SakuvaTheme.mutedForeground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (formattedId != null && validationError == null)
                  Container(
                    key: Key('${widget.keyPrefix}_display_badge'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$formattedId · ${_presetSuffix(activePreset)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: SakuvaTheme.deepForest,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                _QuickDatePill(
                  key: Key('${widget.keyPrefix}_today'),
                  label: 'Hari ini',
                  selected: activePreset == QuickTransactionDatePreset.today,
                  enabled: widget.enabled,
                  onTap: () => _selectPreset(QuickTransactionDatePreset.today),
                ),
                _QuickDatePill(
                  key: Key('${widget.keyPrefix}_yesterday'),
                  label: 'Kemarin',
                  selected:
                      activePreset == QuickTransactionDatePreset.yesterday,
                  enabled: widget.enabled,
                  onTap: () =>
                      _selectPreset(QuickTransactionDatePreset.yesterday),
                ),
                _QuickDatePill(
                  key: Key('${widget.keyPrefix}_2days'),
                  label: '2 hari lalu',
                  selected:
                      activePreset == QuickTransactionDatePreset.twoDaysAgo,
                  enabled: widget.enabled,
                  onTap: () =>
                      _selectPreset(QuickTransactionDatePreset.twoDaysAgo),
                ),
                _QuickDatePill(
                  key: Key('${widget.keyPrefix}_7days'),
                  label: '7 hari lalu',
                  selected:
                      activePreset == QuickTransactionDatePreset.sevenDaysAgo,
                  enabled: widget.enabled,
                  onTap: () =>
                      _selectPreset(QuickTransactionDatePreset.sevenDaysAgo),
                ),
                _QuickDatePill(
                  key: Key('${widget.keyPrefix}_pick'),
                  label: 'Pilih tanggal',
                  icon: Icons.calendar_today_outlined,
                  selected: activePreset == QuickTransactionDatePreset.custom,
                  enabled: widget.enabled,
                  onTap: _openCalendarPicker,
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              key: widget.textFieldKey,
              controller: widget.controller,
              enabled: widget.enabled,
              keyboardType: TextInputType.datetime,
              onChanged: widget.onDateChanged,
              decoration: InputDecoration(
                labelText: widget.labelText,
                hintText: 'YYYY-MM-DD',
                errorText: validationError,
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  key: Key('${widget.keyPrefix}_calendar_icon'),
                  tooltip: 'Pilih tanggal dari kalender',
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  onPressed: widget.enabled ? _openCalendarPicker : null,
                  icon: const Icon(Icons.calendar_today_outlined, size: 18),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _QuickDatePill extends StatelessWidget {
  const _QuickDatePill({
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
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (icon != null) ...<Widget>[
                    Icon(
                      icon,
                      size: 15,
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
