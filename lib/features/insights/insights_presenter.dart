import '../../core/format/rupiah_formatter.dart';
import '../financial/models/financial_models.dart';

/// Upper magnitude bound for decimal Rupiah presentation (`1e12`, Rp1 triliun).
///
/// At `1e12`, IEEE-754 binary64 has ULP ~= 0.000122 << 0.005, avoiding the
/// cent-scaling precision drift that occurs near 2^53 / 100. Values outside
/// `[-kMaxSupportedDecimalRupiah, kMaxSupportedDecimalRupiah]` or non-finite
/// values fail closed to `null`.
const double kMaxSupportedDecimalRupiah = 1000000000000.0;

class InsightMetricRow {
  const InsightMetricRow({required this.label, required this.value});

  final String label;
  final String value;
}

/// Formats a bounded finite decimal Rupiah metric for presentation using
/// single-step `toStringAsFixed(2)` and untouched [RupiahFormatter.format].
///
/// Returns `null` (fail-closed row omission) for `null`, non-finite values, or
/// values with `abs() > kMaxSupportedDecimalRupiah`.
String? formatDecimalRupiah(num? value) {
  if (value == null) {
    return null;
  }
  final double d = value.toDouble();
  if (!d.isFinite || d.abs() > kMaxSupportedDecimalRupiah) {
    return null;
  }
  if (d == 0) {
    return RupiahFormatter.format(0);
  }

  final bool isNegative = d < 0;
  final String fixed = d.abs().toStringAsFixed(2);
  final List<String> parts = fixed.split('.');
  if (parts.length != 2) {
    return null;
  }

  final int wholeInt = int.parse(parts[0]);
  final String fracPart = parts[1];
  if (wholeInt == 0 && fracPart == '00') {
    return RupiahFormatter.format(0);
  }

  final String formattedWhole = RupiahFormatter.format(wholeInt);
  final String unsignedFormatted;
  if (fracPart == '00') {
    unsignedFormatted = formattedWhole;
  } else if (fracPart.endsWith('0')) {
    unsignedFormatted = '$formattedWhole,${fracPart[0]}';
  } else {
    unsignedFormatted = '$formattedWhole,$fracPart';
  }

  return isNegative ? '-$unsignedFormatted' : unsignedFormatted;
}

/// Strictly formats integer Rupiah metric values, rejecting floating-point or
/// non-numeric inputs.
String? formatSafeIntegerRupiah(Object? value) {
  if (value is int) {
    return RupiahFormatter.format(value);
  }
  return null;
}

String? formatPercentMetric(Object? value) {
  if (value is! num) {
    return null;
  }
  final double d = value.toDouble();
  if (!d.isFinite) {
    return null;
  }
  final String pct = (d * 100).toStringAsFixed(1).replaceAll('.', ',');
  return '$pct%';
}

String? formatIntegerCount(Object? value, {String? suffix}) {
  if (value is! int) {
    return null;
  }
  return suffix != null ? '$value $suffix' : '$value';
}

const List<String> _indonesianMonths = <String>[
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

String formatInsightTimestamp(String iso) {
  final DateTime? parsed = DateTime.tryParse(iso);
  if (parsed == null) {
    return iso;
  }
  final DateTime wib = parsed.toUtc().add(const Duration(hours: 7));
  final String month = _indonesianMonths[wib.month - 1];
  final String hh = wib.hour.toString().padLeft(2, '0');
  final String mm = wib.minute.toString().padLeft(2, '0');
  return '${wib.day} $month ${wib.year}, $hh:$mm WIB';
}

String resolveRuleKey(BehaviorInsight insight) {
  final String direct = insight.ruleKey.trim();
  if (direct.isNotEmpty) {
    return direct;
  }
  final Object? snap = insight.metricSnapshot['rule_key'];
  if (snap is String && snap.trim().isNotEmpty) {
    return snap.trim();
  }
  return 'BEHAVIOR_INSIGHT';
}

int? resolveRuleVersion(BehaviorInsight insight) {
  if (insight.ruleVersion != null && insight.ruleVersion! >= 1) {
    return insight.ruleVersion;
  }
  final Object? snap = insight.metricSnapshot['rule_version'];
  if (snap is int && snap >= 1) {
    return snap;
  }
  return null;
}

String resolveRecommendation(BehaviorInsight insight) {
  final String? direct = insight.recommendation?.trim();
  if (direct != null && direct.isNotEmpty) {
    return direct;
  }
  final Object? snap = insight.metricSnapshot['recommendation'];
  if (snap is String && snap.trim().isNotEmpty) {
    return snap.trim();
  }
  return 'Tinjau pola pengeluaran pada periode ini agar tetap selaras dengan rencanamu.';
}

String ruleTitle(String ruleKey) {
  return switch (ruleKey) {
    'BUDGET_EXCEEDED' => 'Anggaran Terlampaui',
    'HIGH_SPENDING_PACE' => 'Laju Pengeluaran Tinggi',
    'CATEGORY_SPENDING_SPIKE' => 'Lonjakan Pengeluaran Kategori',
    _ => ruleKey,
  };
}

String severityLabel(String severity) {
  return switch (severity.toUpperCase()) {
    'CRITICAL' => 'Perlu Perhatian Segera',
    'WARNING' => 'Perlu Perhatian',
    _ => severity.trim().isNotEmpty ? severity.trim() : 'Informasi',
  };
}

String statusLabel(BehaviorInsightStatus status) {
  return switch (status) {
    BehaviorInsightStatus.active => 'Aktif',
    BehaviorInsightStatus.resolved => 'Selesai',
    BehaviorInsightStatus.dismissed => 'Diabaikan',
  };
}

String? scopeLabel(Map<String, Object?> snapshot) {
  final Object? categoryName = snapshot['category_name'];
  if (categoryName is String && categoryName.trim().isNotEmpty) {
    return 'Kategori: ${categoryName.trim()}';
  }
  final Object? scope = snapshot['scope'];
  if (scope == 'TOTAL') {
    return 'Cakupan: Total Periode';
  }
  if (scope == 'CATEGORY') {
    return 'Cakupan: Kategori';
  }
  return null;
}

String periodRangeLabel(
  Map<String, Object?> snapshot,
  FinancialPeriod? fallbackPeriod,
) {
  final Object? start = snapshot['period_start'];
  final Object? end = snapshot['period_end'];
  if (start is String &&
      start.trim().isNotEmpty &&
      end is String &&
      end.trim().isNotEmpty) {
    return '${start.trim()} s.d. ${end.trim()}';
  }
  if (fallbackPeriod != null) {
    return '${fallbackPeriod.name} '
        '(${fallbackPeriod.startDate} s.d. ${fallbackPeriod.endDate})';
  }
  return 'Periode terpilih';
}

/// Extracts explainable metric and threshold rows for an insight.
///
/// Any invalid, non-finite, or out-of-range decimal Rupiah metric returns
/// `null` from [formatDecimalRupiah] and omits only that row (fail-closed)
/// without hiding the rest of the insight card.
List<InsightMetricRow> extractMetricRows(BehaviorInsight insight) {
  final Map<String, Object?> s = insight.metricSnapshot;
  final String key = resolveRuleKey(insight);
  final List<InsightMetricRow> rows = <InsightMetricRow>[];

  if (key == 'BUDGET_EXCEEDED') {
    final String? actual = formatSafeIntegerRupiah(s['actual_spending']);
    final String? budget = formatSafeIntegerRupiah(s['budget_amount']);
    final String? utilization = formatPercentMetric(s['utilization']);
    final String? threshold = formatPercentMetric(s['threshold']);

    if (actual != null) {
      rows.add(InsightMetricRow(label: 'Pengeluaran aktual', value: actual));
    }
    if (budget != null) {
      rows.add(InsightMetricRow(label: 'Batas anggaran', value: budget));
    }
    if (utilization != null) {
      rows.add(
        InsightMetricRow(label: 'Pemakaian anggaran', value: utilization),
      );
    }
    if (threshold != null) {
      rows.add(
        InsightMetricRow(label: 'Ambang aturan', value: '>= $threshold'),
      );
    }
  } else if (key == 'HIGH_SPENDING_PACE') {
    final String? actual = formatSafeIntegerRupiah(s['actual_spending']);
    final String? budget = formatSafeIntegerRupiah(s['budget_amount']);
    final String? spendingRatio = formatPercentMetric(s['spending_ratio']);
    final String? timeRatio = formatPercentMetric(s['time_ratio']);
    final String? paceGap = formatPercentMetric(s['pace_gap']);
    final String? thresholdGap = formatPercentMetric(s['threshold_gap']);
    final String? elapsedDays = formatIntegerCount(s['elapsed_days']);
    final String? totalDays = formatIntegerCount(s['total_days']);

    if (actual != null && budget != null) {
      rows.add(
        InsightMetricRow(
          label: 'Pengeluaran / Anggaran',
          value: '$actual / $budget',
        ),
      );
    } else {
      if (actual != null) {
        rows.add(InsightMetricRow(label: 'Pengeluaran aktual', value: actual));
      }
      if (budget != null) {
        rows.add(InsightMetricRow(label: 'Batas anggaran', value: budget));
      }
    }
    if (spendingRatio != null) {
      rows.add(
        InsightMetricRow(
          label: 'Proporsi anggaran terpakai',
          value: spendingRatio,
        ),
      );
    }
    if (timeRatio != null) {
      final String daysDetail = elapsedDays != null && totalDays != null
          ? ' ($elapsedDays/$totalDays hari)'
          : '';
      rows.add(
        InsightMetricRow(
          label: 'Proporsi waktu berjalan',
          value: '$timeRatio$daysDetail',
        ),
      );
    }
    if (paceGap != null) {
      rows.add(InsightMetricRow(label: 'Selisih laju', value: '+$paceGap'));
    }
    if (thresholdGap != null) {
      rows.add(
        InsightMetricRow(
          label: 'Ambang selisih laju',
          value: '>= $thresholdGap',
        ),
      );
    }
  } else if (key == 'CATEGORY_SPENDING_SPIKE') {
    final Object? rawCurrent = s['current_daily_average'];
    final Object? rawPrevious = s['previous_daily_average'];
    final String? currentAvg = rawCurrent is num
        ? formatDecimalRupiah(rawCurrent)
        : null;
    final String? prevAvg = rawPrevious is num
        ? formatDecimalRupiah(rawPrevious)
        : null;
    final String? relIncrease = formatPercentMetric(s['relative_increase']);
    final String? threshold = formatPercentMetric(s['increase_threshold']);
    final String? curDays = formatIntegerCount(s['current_confirmed_days']);
    final String? prevDays = formatIntegerCount(s['previous_confirmed_days']);
    final String? spendingDays = formatIntegerCount(
      s['current_spending_days'],
      suffix: 'hari',
    );

    if (currentAvg != null) {
      rows.add(
        InsightMetricRow(
          label: 'Rata-rata harian (7 hari terakhir)',
          value: currentAvg,
        ),
      );
    }
    if (prevAvg != null) {
      rows.add(
        InsightMetricRow(
          label: 'Rata-rata harian (7 hari sebelumnya)',
          value: prevAvg,
        ),
      );
    }
    if (relIncrease != null) {
      rows.add(
        InsightMetricRow(label: 'Kenaikan relatif', value: '+$relIncrease'),
      );
    }
    if (threshold != null) {
      rows.add(
        InsightMetricRow(label: 'Ambang lonjakan', value: '>= $threshold'),
      );
    }
    if (curDays != null && prevDays != null) {
      rows.add(
        InsightMetricRow(
          label: 'Hari terkonfirmasi (kini / lalu)',
          value: '$curDays/7 & $prevDays/7 hari',
        ),
      );
    }
    if (spendingDays != null) {
      rows.add(
        InsightMetricRow(
          label: 'Hari aktif belanja kategori',
          value: spendingDays,
        ),
      );
    }
  }

  return rows;
}

({List<BehaviorInsight> active, List<BehaviorInsight> history})
partitionInsights(List<BehaviorInsight> insights) {
  final List<BehaviorInsight> active = <BehaviorInsight>[];
  final List<BehaviorInsight> history = <BehaviorInsight>[];
  for (final BehaviorInsight item in insights) {
    if (item.status == BehaviorInsightStatus.active) {
      active.add(item);
    } else {
      history.add(item);
    }
  }
  return (active: active, history: history);
}
