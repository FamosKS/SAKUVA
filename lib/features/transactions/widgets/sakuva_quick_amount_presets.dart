import 'package:flutter/material.dart';

import '../../../app/theme/sakuva_theme.dart';
import '../../../core/format/rupiah_formatter.dart';

/// Standard integer Rupiah quick-amount presets for SAKUVA transaction entry.
const List<int> kQuickAmountPresets = <int>[
  5000,
  10000,
  20000,
  50000,
  100000,
  200000,
];

/// Reusable quick nominal selector for both expense and income entry forms.
///
/// Selecting a preset replaces the current value in [amountController] with
/// the integer Rupiah value (never adds/accumulates), keeps manual editing
/// functional, and reflects the active selection state whenever the current
/// input matches a preset.
class SakuvaQuickAmountPresets extends StatelessWidget {
  const SakuvaQuickAmountPresets({
    super.key,
    required this.amountController,
    this.keyPrefix = 'quick_amount',
    this.enabled = true,
    this.presets = kQuickAmountPresets,
    this.onPresetSelected,
  });

  final TextEditingController amountController;
  final String keyPrefix;
  final bool enabled;
  final List<int> presets;
  final ValueChanged<int>? onPresetSelected;

  void _applyPreset(int amount) {
    if (!enabled) {
      return;
    }
    final nextText = amount.toString();
    amountController.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: nextText.length),
    );
    onPresetSelected?.call(amount);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: amountController,
      builder: (context, value, _) {
        final currentParsed = RupiahFormatter.parse(value.text);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Nominal cepat',
              style: theme.textTheme.labelMedium?.copyWith(
                color: SakuvaTheme.mutedForeground,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: presets.map((preset) {
                final bool selected = currentParsed == preset;
                final String label = RupiahFormatter.format(preset);
                return Semantics(
                  button: true,
                  selected: selected,
                  label: label,
                  child: Material(
                    color: selected
                        ? colorScheme.secondaryContainer
                        : SakuvaTheme.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(
                        color: selected
                            ? SakuvaTheme.deepForest
                            : SakuvaTheme.border,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      key: Key('${keyPrefix}_$preset'),
                      onTap: enabled ? () => _applyPreset(preset) : null,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 44),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                label,
                                style: SakuvaTheme.tabularNumStyle(
                                  theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                  ),
                                  color: selected
                                      ? SakuvaTheme.deepForest
                                      : SakuvaTheme.darkNeutral,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        );
      },
    );
  }
}
