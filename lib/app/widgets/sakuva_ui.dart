import 'package:flutter/material.dart';

import '../theme/sakuva_theme.dart';

/// Official SAKUVA brand mark rendered from bundled logo assets.
///
/// Uses the official horizontal lockup (`sakuva_logo.png`) on light surfaces
/// when [showWordmark] is true, and the official rounded app icon
/// (`sakuva_icon.png`) for icon-only or dark-surface placements.
class SakuvaBrandMark extends StatelessWidget {
  const SakuvaBrandMark({
    super.key,
    this.showWordmark = true,
    this.size = 34,
    this.onDark = false,
  });

  static const String logoAssetPath = 'assets/images/logo/sakuva_logo.png';
  static const String iconAssetPath = 'assets/images/logo/sakuva_icon.png';

  final bool showWordmark;
  final double size;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    if (showWordmark && !onDark) {
      return Semantics(
        label: 'SAKUVA — Uangmu, Lebih Terarah.',
        image: true,
        child: Align(
          alignment: Alignment.centerLeft,
          widthFactor: 1.0,
          child: Image.asset(
            logoAssetPath,
            key: const Key('sakuva_official_logo_asset'),
            height: size,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
          ),
        ),
      );
    }

    final Widget iconWidget = ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.24),
      child: Image.asset(
        iconAssetPath,
        key: const Key('sakuva_official_icon_asset'),
        width: size,
        height: size,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium,
      ),
    );

    if (!showWordmark) {
      return Semantics(
        label: 'SAKUVA',
        image: true,
        child: Align(
          alignment: Alignment.centerLeft,
          widthFactor: 1.0,
          child: iconWidget,
        ),
      );
    }

    return Semantics(
      label: 'SAKUVA',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          iconWidget,
          const SizedBox(width: 10),
          Text(
            'SAKUVA',
            style: theme.textTheme.titleMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.25,
            ),
          ),
        ],
      ),
    );
  }
}

/// Centered responsive container ensuring clean mobile padding and readable
/// width across phones, foldables, and tablets (`flutter-build-responsive-layout`).
class SakuvaPageFrame extends StatelessWidget {
  const SakuvaPageFrame({
    super.key,
    required this.child,
    this.maxWidth = 760,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Soft mint rounded square icon container matching M-02, M-03, and M-04.
class SakuvaCategoryAvatar extends StatelessWidget {
  const SakuvaCategoryAvatar({
    super.key,
    required this.categoryName,
    this.isIncome = false,
    this.size = 42,
  });

  final String categoryName;
  final bool isIncome;
  final double size;

  static IconData iconForCategory(String name, {bool isIncome = false}) {
    final String lower = name.toLowerCase();
    if (isIncome ||
        lower.contains('uang saku') ||
        lower.contains('gaji') ||
        lower.contains('beasiswa') ||
        lower.contains('transfer') ||
        lower.contains('pemasukan')) {
      return Icons.account_balance_wallet_outlined;
    }
    if (lower.contains('makan') ||
        lower.contains('minum') ||
        lower.contains('kopi') ||
        lower.contains('kantin') ||
        lower.contains('food')) {
      return Icons.local_cafe_outlined;
    }
    if (lower.contains('transport') ||
        lower.contains('ojek') ||
        lower.contains('mrt') ||
        lower.contains('bus') ||
        lower.contains('bensin')) {
      return Icons.directions_car_outlined;
    }
    if (lower.contains('kuliah') ||
        lower.contains('buku') ||
        lower.contains('pendidik') ||
        lower.contains('kampus') ||
        lower.contains('tugas')) {
      return Icons.menu_book_outlined;
    }
    if (lower.contains('hibur') ||
        lower.contains('nonton') ||
        lower.contains('game') ||
        lower.contains('hangout')) {
      return Icons.confirmation_number_outlined;
    }
    if (lower.contains('tabung') || lower.contains('simpan')) {
      return Icons.savings_outlined;
    }
    if (lower.contains('sehat') || lower.contains('obat')) {
      return Icons.medical_services_outlined;
    }
    if (lower.contains('belanja') || lower.contains('kebutuhan')) {
      return Icons.shopping_bag_outlined;
    }
    if (lower.contains('total') || lower.contains('periode')) {
      return Icons.pie_chart_outline_rounded;
    }
    return Icons.receipt_long_outlined;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: SakuvaTheme.secondary,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        iconForCategory(categoryName, isIncome: isIncome),
        size: size * 0.5,
        color: SakuvaTheme.deepForest,
      ),
    );
  }
}

/// Non-color-only semantic status pill (icon + text + soft surface).
class SakuvaStatusPill extends StatelessWidget {
  const SakuvaStatusPill({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    this.icon,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 14, color: foregroundColor),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: foregroundColor,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Smooth pill-rounded progress bar matching M-04 Anggaran & M-02 Beranda.
class SakuvaRoundedProgressBar extends StatelessWidget {
  const SakuvaRoundedProgressBar({
    super.key,
    required this.value,
    this.color = SakuvaTheme.freshMint,
    this.backgroundColor = SakuvaTheme.surfaceMuted,
    this.height = 8,
  });

  final double value;
  final Color color;
  final Color backgroundColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        minHeight: height,
        color: color,
        backgroundColor: backgroundColor,
      ),
    );
  }
}

/// Computes clean 1-2 character uppercase initials for the M-06 Profile avatar.
String sakuvaInitials(String? displayName) {
  final String trimmed = (displayName ?? '').trim();
  if (trimmed.isEmpty) {
    return 'S';
  }
  final List<String> parts = trimmed
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.length == 1) {
    return parts.first.substring(0, 1).toUpperCase();
  }
  return '${parts.first.substring(0, 1)}${parts[1].substring(0, 1)}'
      .toUpperCase();
}
