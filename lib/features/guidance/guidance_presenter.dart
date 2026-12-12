import '../financial/models/financial_models.dart';

typedef GuidanceActionRoute = ({String route, String label});

/// Maps an allowlisted F5-01 `action_target` to its internal Flutter `GoRouter`
/// path and Indonesian CTA label. Never resolves external URLs.
GuidanceActionRoute? resolveGuidanceActionRoute(
  GuidanceActionTarget target, {
  String? periodId,
}) {
  final String encodedPeriod = periodId != null && periodId.trim().isNotEmpty
      ? '?period_id=${Uri.encodeQueryComponent(periodId.trim())}'
      : '';
  return switch (target) {
    GuidanceActionTarget.budgets => (
      route: '/app/budgets',
      label: 'Buka Anggaran',
    ),
    GuidanceActionTarget.tracking => (
      route: '/app/tracking',
      label: 'Buka Tracking Harian',
    ),
    GuidanceActionTarget.transactions => (
      route: '/app/transactions',
      label: 'Buka Transaksi',
    ),
    GuidanceActionTarget.forecast => (
      route: '/app/forecast$encodedPeriod',
      label: 'Buka Prediksi Saku',
    ),
    GuidanceActionTarget.insights => (
      route: '/app/insights$encodedPeriod',
      label: 'Buka Ritme Saku',
    ),
    GuidanceActionTarget.none => null,
  };
}

String guidanceContextSourceLabel(GuidanceContextType type) {
  return switch (type) {
    GuidanceContextType.behaviorRule => 'Ritme Saku',
    GuidanceContextType.forecastQuality => 'Prediksi Saku',
  };
}

String guidanceContextKeyLabel(GuidanceContextType type, String key) {
  if (type == GuidanceContextType.behaviorRule) {
    return switch (key) {
      'BUDGET_EXCEEDED' => 'Anggaran Terlampaui',
      'HIGH_SPENDING_PACE' => 'Laju Pengeluaran Tinggi',
      'CATEGORY_SPENDING_SPIKE' => 'Lonjakan Kategori',
      _ => key,
    };
  }
  return switch (key) {
    'OVER_BUDGET_PROJECTION' => 'Proyeksi Melebihi Anggaran',
    'INSUFFICIENT' => 'Data Harian Belum Cukup',
    'LOW' => 'Kualitas Data Rendah',
    _ => key,
  };
}

String completionStatusLabel(LearningCompletionStatus? status) {
  return switch (status) {
    LearningCompletionStatus.completed => 'Selesai dipelajari',
    LearningCompletionStatus.read => 'Sudah dibaca',
    null => 'Belum dibaca',
  };
}

/// Resolves monotonic status progression (`null -> read -> completed`) so
/// completed items never silently downgrade to `read`.
LearningCompletionStatus resolveMonotonicStatus(
  LearningCompletionStatus? existing,
  LearningCompletionStatus requested,
) {
  if (existing == LearningCompletionStatus.completed) {
    return LearningCompletionStatus.completed;
  }
  return requested;
}
