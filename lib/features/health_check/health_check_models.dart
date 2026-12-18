import '../../../core/network/api_error.dart';

Map<String, dynamic> _asMap(Object? value) {
  if (value is! Map<String, dynamic>) {
    throw const InvalidResponseApiException();
  }
  return value;
}

List<Object?> _asList(Object? value) {
  if (value is! List<Object?>) {
    throw const InvalidResponseApiException();
  }
  return value;
}

String _reqString(Map<String, dynamic> json, String key) {
  final Object? value = json[key];
  if (value is! String) {
    throw const InvalidResponseApiException();
  }
  return value;
}

String? _optString(Map<String, dynamic> json, String key) {
  final Object? value = json[key];
  if (value == null) {
    return null;
  }
  if (value is! String) {
    throw const InvalidResponseApiException();
  }
  return value;
}

bool _reqBool(Map<String, dynamic> json, String key) {
  final Object? value = json[key];
  if (value is! bool) {
    throw const InvalidResponseApiException();
  }
  return value;
}

int _reqInt(Map<String, dynamic> json, String key, {int min = 0}) {
  final Object? value = json[key];
  if (value is! int || value < min) {
    throw const InvalidResponseApiException();
  }
  return value;
}

int? _optInt(Map<String, dynamic> json, String key, {int? min, int? max}) {
  final Object? value = json[key];
  if (value == null) {
    return null;
  }
  if (value is! int) {
    throw const InvalidResponseApiException();
  }
  if (min != null && value < min) {
    throw const InvalidResponseApiException();
  }
  if (max != null && value > max) {
    throw const InvalidResponseApiException();
  }
  return value;
}

double? _optFiniteDouble(Map<String, dynamic> json, String key) {
  final Object? value = json[key];
  if (value == null) {
    return null;
  }
  if (value is! num) {
    throw const InvalidResponseApiException();
  }
  final double parsed = value.toDouble();
  if (!parsed.isFinite) {
    throw const InvalidResponseApiException();
  }
  return parsed;
}

List<String> _reqStringList(Map<String, dynamic> json, String key) {
  final List<Object?> raw = _asList(json[key]);
  final List<String> out = <String>[];
  for (final Object? item in raw) {
    if (item is! String) {
      throw const InvalidResponseApiException();
    }
    out.add(item);
  }
  return List<String>.unmodifiable(out);
}

enum HealthCheckReadinessStatus { unknown, insufficient, limited, sufficient }

HealthCheckReadinessStatus parseHealthCheckReadinessStatus(String raw) {
  return switch (raw) {
    'UNKNOWN' => HealthCheckReadinessStatus.unknown,
    'INSUFFICIENT' => HealthCheckReadinessStatus.insufficient,
    'LIMITED' => HealthCheckReadinessStatus.limited,
    'SUFFICIENT' => HealthCheckReadinessStatus.sufficient,
    _ => throw const InvalidResponseApiException(),
  };
}

enum HealthCheckIndicatorKey {
  financialConsistency,
  spendingAwareness,
  budgetDiscipline,
  savingHabit,
  emergencyReadiness,
}

HealthCheckIndicatorKey parseHealthCheckIndicatorKey(String raw) {
  return switch (raw) {
    'FINANCIAL_CONSISTENCY' => HealthCheckIndicatorKey.financialConsistency,
    'SPENDING_AWARENESS' => HealthCheckIndicatorKey.spendingAwareness,
    'BUDGET_DISCIPLINE' => HealthCheckIndicatorKey.budgetDiscipline,
    'SAVING_HABIT' => HealthCheckIndicatorKey.savingHabit,
    'EMERGENCY_READINESS' => HealthCheckIndicatorKey.emergencyReadiness,
    _ => throw const InvalidResponseApiException(),
  };
}

enum HealthCheckIndicatorStatus {
  evaluated,
  unavailable,
  insufficientData,
  notConfigured,
  unavailableNoIncomeBaseline,
  noExpenseBaseline,
}

HealthCheckIndicatorStatus parseHealthCheckIndicatorStatus(String raw) {
  return switch (raw) {
    'EVALUATED' => HealthCheckIndicatorStatus.evaluated,
    'UNAVAILABLE' => HealthCheckIndicatorStatus.unavailable,
    'INSUFFICIENT_DATA' => HealthCheckIndicatorStatus.insufficientData,
    'NOT_CONFIGURED' => HealthCheckIndicatorStatus.notConfigured,
    'UNAVAILABLE_NO_INCOME_BASELINE' =>
      HealthCheckIndicatorStatus.unavailableNoIncomeBaseline,
    'NO_EXPENSE_BASELINE' => HealthCheckIndicatorStatus.noExpenseBaseline,
    _ => throw const InvalidResponseApiException(),
  };
}

enum HealthCheckActionTarget {
  tracking,
  budgets,
  transactions,
  forecast,
  insights,
  guidance,
  whatIf,
  scenarioLab,
  none,
}

HealthCheckActionTarget parseHealthCheckActionTarget(String raw) {
  return switch (raw) {
    'TRACKING' => HealthCheckActionTarget.tracking,
    'BUDGETS' => HealthCheckActionTarget.budgets,
    'TRANSACTIONS' => HealthCheckActionTarget.transactions,
    'FORECAST' => HealthCheckActionTarget.forecast,
    'INSIGHTS' => HealthCheckActionTarget.insights,
    'GUIDANCE' => HealthCheckActionTarget.guidance,
    'WHAT_IF' => HealthCheckActionTarget.whatIf,
    'SCENARIO_LAB' => HealthCheckActionTarget.scenarioLab,
    'NONE' => HealthCheckActionTarget.none,
    _ => throw const InvalidResponseApiException(),
  };
}

enum HealthCheckRecommendationPriority { high, medium, low }

HealthCheckRecommendationPriority parseHealthCheckRecommendationPriority(
  String raw,
) {
  return switch (raw) {
    'HIGH' => HealthCheckRecommendationPriority.high,
    'MEDIUM' => HealthCheckRecommendationPriority.medium,
    'LOW' => HealthCheckRecommendationPriority.low,
    _ => throw const InvalidResponseApiException(),
  };
}

typedef HealthCheckActionRoute = ({String route, String label});

HealthCheckActionRoute? resolveHealthCheckActionRoute(
  HealthCheckActionTarget target, {
  String? periodId,
}) {
  final String encodedPeriod = periodId != null
      ? '?period_id=${Uri.encodeQueryComponent(periodId)}'
      : '';
  return switch (target) {
    HealthCheckActionTarget.tracking => (
      route: '/app/tracking',
      label: 'Buka Tracking Harian',
    ),
    HealthCheckActionTarget.budgets => (
      route: '/app/budgets',
      label: 'Buka Anggaran',
    ),
    HealthCheckActionTarget.transactions => (
      route: '/app/transactions',
      label: 'Buka Transaksi',
    ),
    HealthCheckActionTarget.forecast => (
      route: '/app/forecast$encodedPeriod',
      label: 'Buka Prediksi Saku',
    ),
    HealthCheckActionTarget.insights => (
      route: '/app/insights$encodedPeriod',
      label: 'Buka Ritme Saku',
    ),
    HealthCheckActionTarget.guidance => (
      route: '/app/guidance$encodedPeriod',
      label: 'Buka Panduan Saku',
    ),
    HealthCheckActionTarget.whatIf => (
      route: '/app/what-if$encodedPeriod',
      label: 'Buka What If?',
    ),
    // Keep parsing the legacy server target, but route it to the single
    // promoted simulation so older recommendations remain actionable.
    HealthCheckActionTarget.scenarioLab => (
      route: '/app/what-if$encodedPeriod',
      label: 'Buka What If?',
    ),
    HealthCheckActionTarget.none => null,
  };
}

class HealthCheckIndicator {
  const HealthCheckIndicator({
    required this.key,
    required this.title,
    required this.status,
    required this.score,
    required this.effectiveWeight,
    required this.metricValue,
    required this.metricUnit,
    required this.metricLabel,
    required this.explanation,
    required this.formulaBasis,
    required this.limitations,
  });

  final HealthCheckIndicatorKey key;
  final String title;
  final HealthCheckIndicatorStatus status;
  final int? score;
  final double? effectiveWeight;
  final double? metricValue;
  final String metricUnit;
  final String metricLabel;
  final String explanation;
  final String formulaBasis;
  final List<String> limitations;

  factory HealthCheckIndicator.fromJson(Map<String, dynamic> json) {
    return HealthCheckIndicator(
      key: parseHealthCheckIndicatorKey(_reqString(json, 'key')),
      title: _reqString(json, 'title'),
      status: parseHealthCheckIndicatorStatus(_reqString(json, 'status')),
      score: _optInt(json, 'score', min: 0, max: 100),
      effectiveWeight: _optFiniteDouble(json, 'effective_weight'),
      metricValue: _optFiniteDouble(json, 'metric_value'),
      metricUnit: _reqString(json, 'metric_unit'),
      metricLabel: _reqString(json, 'metric_label'),
      explanation: _reqString(json, 'explanation'),
      formulaBasis: _reqString(json, 'formula_basis'),
      limitations: _reqStringList(json, 'limitations'),
    );
  }
}

class HealthCheckRecommendation {
  const HealthCheckRecommendation({
    required this.key,
    required this.title,
    required this.description,
    required this.actionTarget,
    required this.priority,
  });

  final String key;
  final String title;
  final String description;
  final HealthCheckActionTarget actionTarget;
  final HealthCheckRecommendationPriority priority;

  factory HealthCheckRecommendation.fromJson(Map<String, dynamic> json) {
    return HealthCheckRecommendation(
      key: _reqString(json, 'key'),
      title: _reqString(json, 'title'),
      description: _reqString(json, 'description'),
      actionTarget: parseHealthCheckActionTarget(
        _reqString(json, 'action_target'),
      ),
      priority: parseHealthCheckRecommendationPriority(
        _reqString(json, 'priority'),
      ),
    );
  }
}

class HealthCheckResult {
  const HealthCheckResult({
    required this.algorithmVersion,
    required this.asOfDate,
    required this.periodId,
    required this.periodName,
    required this.evaluationStartDate,
    required this.evaluationEndDate,
    required this.readinessStatus,
    required this.confirmedDays,
    required this.elapsedDays,
    required this.detailConfirmedDays,
    required this.summaryConfirmedDays,
    required this.unconfirmedDays,
    required this.overallScore,
    required this.scoreBand,
    required this.scoreSuppressed,
    required this.hasLimitationBanner,
    required this.suppressionReason,
    required this.summaryExplanation,
    required this.indicators,
    required this.limitations,
    required this.recommendations,
  });

  final String algorithmVersion;
  final String asOfDate;
  final String? periodId;
  final String? periodName;
  final String? evaluationStartDate;
  final String? evaluationEndDate;
  final HealthCheckReadinessStatus readinessStatus;
  final int confirmedDays;
  final int elapsedDays;
  final int detailConfirmedDays;
  final int summaryConfirmedDays;
  final int unconfirmedDays;
  final int? overallScore;
  final String? scoreBand;
  final bool scoreSuppressed;
  final bool hasLimitationBanner;
  final String? suppressionReason;
  final String summaryExplanation;
  final List<HealthCheckIndicator> indicators;
  final List<String> limitations;
  final List<HealthCheckRecommendation> recommendations;

  factory HealthCheckResult.fromJson(Map<String, dynamic> json) {
    final List<Object?> rawIndicators = _asList(json['indicators']);
    final List<Object?> rawRecommendations = _asList(json['recommendations']);
    return HealthCheckResult(
      algorithmVersion: _reqString(json, 'algorithm_version'),
      asOfDate: _reqString(json, 'as_of_date'),
      periodId: _optString(json, 'period_id'),
      periodName: _optString(json, 'period_name'),
      evaluationStartDate: _optString(json, 'evaluation_start_date'),
      evaluationEndDate: _optString(json, 'evaluation_end_date'),
      readinessStatus: parseHealthCheckReadinessStatus(
        _reqString(json, 'readiness_status'),
      ),
      confirmedDays: _reqInt(json, 'confirmed_days', min: 0),
      elapsedDays: _reqInt(json, 'elapsed_days', min: 0),
      detailConfirmedDays: _reqInt(json, 'detail_confirmed_days', min: 0),
      summaryConfirmedDays: _reqInt(json, 'summary_confirmed_days', min: 0),
      unconfirmedDays: _reqInt(json, 'unconfirmed_days', min: 0),
      overallScore: _optInt(json, 'overall_score', min: 0, max: 100),
      scoreBand: _optString(json, 'score_band'),
      scoreSuppressed: _reqBool(json, 'score_suppressed'),
      hasLimitationBanner: _reqBool(json, 'has_limitation_banner'),
      suppressionReason: _optString(json, 'suppression_reason'),
      summaryExplanation: _reqString(json, 'summary_explanation'),
      indicators: rawIndicators
          .map((Object? e) => HealthCheckIndicator.fromJson(_asMap(e)))
          .toList(growable: false),
      limitations: _reqStringList(json, 'limitations'),
      recommendations: rawRecommendations
          .map((Object? e) => HealthCheckRecommendation.fromJson(_asMap(e)))
          .toList(growable: false),
    );
  }
}
