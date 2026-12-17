import 'package:flutter/material.dart';

import '../../../app/theme/sakuva_theme.dart';
import '../../../app/widgets/sakuva_ui.dart';
import '../../financial/models/financial_models.dart';

/// Mobile-first interactive category picker for SAKUVA transactions.
///
/// Displays only categories matching the active [transactionType], clearly
/// highlights the selected category, handles loading/empty/error states, and
/// safely discloses inactive or missing legacy categories during edits.
class SakuvaCategorySelector extends StatelessWidget {
  const SakuvaCategorySelector({
    super.key,
    required this.transactionType,
    required this.categories,
    required this.selectedCategoryId,
    required this.onChanged,
    this.keyPrefix = 'category_option',
    this.isLoading = false,
    this.enabled = true,
    this.errorText,
    this.legacyCategory,
    this.legacyMissingCategoryId,
    this.onRetry,
    this.onCreateCategory,
  });

  final CategoryTransactionType transactionType;
  final List<FinancialCategory> categories;
  final String? selectedCategoryId;
  final ValueChanged<String> onChanged;
  final String keyPrefix;
  final bool isLoading;
  final bool enabled;
  final String? errorText;
  final FinancialCategory? legacyCategory;
  final String? legacyMissingCategoryId;
  final VoidCallback? onRetry;
  final VoidCallback? onCreateCategory;

  bool get _isIncome => transactionType == CategoryTransactionType.income;

  String get _label =>
      _isIncome ? 'Kategori Pemasukan' : 'Kategori Pengeluaran';

  FinancialCategory? _selectedCategory() {
    if (selectedCategoryId == null) {
      return null;
    }
    for (final FinancialCategory category in categories) {
      if (category.id == selectedCategoryId) {
        return category;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final SakuvaSemanticColors semantic = SakuvaTheme.semanticOf(context);
    final FinancialCategory? selected = _selectedCategory();
    final bool hasLegacyNotice =
        selected == null &&
        (legacyCategory != null || legacyMissingCategoryId != null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                _label,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: SakuvaTheme.darkNeutral,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (onCreateCategory != null)
              TextButton.icon(
                key: Key('${keyPrefix}_add_btn'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(44, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  tapTargetSize: MaterialTapTargetSize.padded,
                ),
                onPressed: enabled ? onCreateCategory : null,
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Kategori'),
              ),
          ],
        ),
        if (selected != null) ...<Widget>[
          const SizedBox(height: 2),
          Text(
            'Dipilih: ${selected.name}',
            key: Key('${keyPrefix}_selected_label'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: SakuvaTheme.deepForest,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 8),
        if (hasLegacyNotice) ...<Widget>[
          Container(
            key: Key('${keyPrefix}_legacy_notice'),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: semantic.warningSoft,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: SakuvaTheme.warmAmber.withValues(alpha: 0.7),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: semantic.warningSoftForeground,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    legacyCategory != null
                        ? 'Kategori sebelumnya "${legacyCategory!.name}" sudah nonaktif. Pilih kategori aktif di bawah untuk menyimpan perubahan.'
                        : 'Kategori sebelumnya tidak lagi tersedia. Pilih kategori aktif di bawah untuk menyimpan perubahan.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: semantic.warningSoftForeground,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (isLoading && categories.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            decoration: BoxDecoration(
              color: SakuvaTheme.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: SakuvaTheme.border),
            ),
            child: Row(
              children: <Widget>[
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Memuat kategori ${_isIncome ? 'pemasukan' : 'pengeluaran'}...',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          )
        else if (categories.isEmpty)
          Container(
            key: Key('${keyPrefix}_empty'),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: SakuvaTheme.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: SakuvaTheme.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  'Belum ada kategori ${_isIncome ? 'pemasukan' : 'pengeluaran'} aktif.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: SakuvaTheme.darkNeutral,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Muat ulang daftar kategori atau tambahkan kategori baru agar transaksi dapat dikelompokkan dengan rapi.',
                  style: theme.textTheme.bodySmall,
                ),
                if (onRetry != null || onCreateCategory != null) ...<Widget>[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      if (onRetry != null)
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(44, 44),
                          ),
                          onPressed: enabled ? onRetry : null,
                          icon: const Icon(Icons.refresh_rounded, size: 16),
                          label: const Text('Muat Ulang'),
                        ),
                      if (onCreateCategory != null)
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(44, 44),
                          ),
                          onPressed: enabled ? onCreateCategory : null,
                          icon: const Icon(Icons.add_rounded, size: 16),
                          label: Text(
                            'Tambah Kategori ${_isIncome ? 'Pemasukan' : 'Pengeluaran'}',
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: categories.map((FinancialCategory category) {
              final bool isSelected = category.id == selectedCategoryId;
              final Color bgColor = isSelected
                  ? colorScheme.secondaryContainer
                  : SakuvaTheme.surface;
              final Color borderColor = isSelected
                  ? SakuvaTheme.deepForest
                  : SakuvaTheme.border;
              final Color textColor = isSelected
                  ? SakuvaTheme.deepForest
                  : SakuvaTheme.darkNeutral;

              return Semantics(
                button: true,
                selected: isSelected,
                label: '${category.name}${isSelected ? ', dipilih' : ''}',
                child: Material(
                  key: Key('${keyPrefix}_${category.id}'),
                  color: bgColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: borderColor,
                      width: isSelected ? 1.6 : 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: enabled ? () => onChanged(category.id) : null,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              SakuvaCategoryAvatar.iconForCategory(
                                category.name,
                                isIncome: _isIncome,
                              ),
                              size: 16,
                              color: isSelected
                                  ? SakuvaTheme.deepForest
                                  : SakuvaTheme.mutedForeground,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                category.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: textColor,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                            if (isSelected) ...<Widget>[
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.check_circle_rounded,
                                size: 16,
                                color: SakuvaTheme.deepForest,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        if (errorText != null && errorText!.trim().isNotEmpty) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            errorText!,
            key: Key('${keyPrefix}_error'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.error,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}
