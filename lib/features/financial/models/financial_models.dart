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
  final value = json[key];
  if (value is! String) {
    throw const InvalidResponseApiException();
  }
  return value;
}

String? _optString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) {
    return null;
  }
  if (value is! String) {
    throw const InvalidResponseApiException();
  }
  return value;
}

bool _reqBool(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! bool) {
    throw const InvalidResponseApiException();
  }
  return value;
}

/// Strictly parses integer Rupiah fields, rejecting floating-point doubles.
int _reqInt(Map<String, dynamic> json, String key, {int? min}) {
  final value = json[key];
  if (value is! int) {
    throw const InvalidResponseApiException();
  }
  if (min != null && value < min) {
    throw const InvalidResponseApiException();
  }
  return value;
}

int? _optInt(Map<String, dynamic> json, String key, {int? min}) {
  final value = json[key];
  if (value == null) {
    return null;
  }
  if (value is! int) {
    throw const InvalidResponseApiException();
  }
  if (min != null && value < min) {
    throw const InvalidResponseApiException();
  }
  return value;
}

double _reqNonNegativeDouble(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! num) {
    throw const InvalidResponseApiException();
  }
  final parsed = value.toDouble();
  if (!parsed.isFinite || parsed < 0) {
    throw const InvalidResponseApiException();
  }
  return parsed;
}

T parseSuccessEnvelope<T>(
  Map<String, dynamic> json,
  T Function(Object? data) parseData,
) {
  if (json['success'] != true || json['message'] is! String) {
    throw const InvalidResponseApiException();
  }
  return parseData(json['data']);
}

List<T> parseListEnvelope<T>(
  Map<String, dynamic> json,
  T Function(Map<String, dynamic> item) parseItem,
) {
  return parseSuccessEnvelope(json, (data) {
    return _asList(data).map((item) => parseItem(_asMap(item))).toList();
  });
}

class UserProfile {
  const UserProfile({
    required this.id,
    required this.displayName,
    required this.educationLevel,
    required this.ageGroup,
    required this.createdAt,
  });

  final String id;
  final String? displayName;
  final String? educationLevel;
  final String? ageGroup;
  final String createdAt;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: _reqString(json, 'id'),
      displayName: _optString(json, 'display_name'),
      educationLevel: _optString(json, 'education_level'),
      ageGroup: _optString(json, 'age_group'),
      createdAt: _reqString(json, 'created_at'),
    );
  }
}

class ConsentRecord {
  const ConsentRecord({
    required this.id,
    required this.consentType,
    required this.status,
    required this.policyVersion,
    required this.recordedAt,
  });

  final String id;
  final String consentType;
  final String status;
  final String policyVersion;
  final String recordedAt;

  factory ConsentRecord.fromJson(Map<String, dynamic> json) {
    return ConsentRecord(
      id: _reqString(json, 'id'),
      consentType: _reqString(json, 'consent_type'),
      status: _reqString(json, 'status'),
      policyVersion: _reqString(json, 'policy_version'),
      recordedAt: _reqString(json, 'recorded_at'),
    );
  }
}

class FinancialPeriod {
  const FinancialPeriod({
    required this.id,
    required this.name,
    required this.startDate,
    required this.endDate,
    required this.openingBalance,
    required this.status,
  });

  final String id;
  final String name;
  final String startDate;
  final String endDate;
  final int openingBalance;
  final String status;

  factory FinancialPeriod.fromJson(Map<String, dynamic> json) {
    return FinancialPeriod(
      id: _reqString(json, 'id'),
      name: _reqString(json, 'name'),
      startDate: _reqString(json, 'start_date'),
      endDate: _reqString(json, 'end_date'),
      openingBalance: _reqInt(json, 'opening_balance'),
      status: _reqString(json, 'status'),
    );
  }
}

enum CategoryTransactionType { income, expense }

CategoryTransactionType _parseCategoryType(String raw) {
  return switch (raw) {
    'INCOME' => CategoryTransactionType.income,
    'EXPENSE' => CategoryTransactionType.expense,
    _ => throw const InvalidResponseApiException(),
  };
}

String serializeCategoryType(CategoryTransactionType type) {
  return switch (type) {
    CategoryTransactionType.income => 'INCOME',
    CategoryTransactionType.expense => 'EXPENSE',
  };
}

class FinancialCategory {
  const FinancialCategory({
    required this.id,
    required this.name,
    required this.transactionType,
    required this.isActive,
    this.isSystem = false,
  });

  final String id;
  final String name;
  final CategoryTransactionType transactionType;
  final bool isActive;
  final bool isSystem;

  factory FinancialCategory.fromJson(Map<String, dynamic> json) {
    final Object? rawIsSystem = json['is_system'];
    return FinancialCategory(
      id: _reqString(json, 'id'),
      name: _reqString(json, 'name'),
      transactionType: _parseCategoryType(_reqString(json, 'transaction_type')),
      isActive: _reqBool(json, 'is_active'),
      isSystem: rawIsSystem is bool ? rawIsSystem : false,
    );
  }
}

class IncomeTransaction {
  const IncomeTransaction({
    required this.id,
    required this.periodId,
    required this.categoryId,
    required this.amount,
    required this.transactionDate,
    required this.note,
    required this.createdAt,
  });

  final String id;
  final String periodId;
  final String categoryId;
  final int amount;
  final String transactionDate;
  final String? note;
  final String createdAt;

  factory IncomeTransaction.fromJson(Map<String, dynamic> json) {
    return IncomeTransaction(
      id: _reqString(json, 'id'),
      periodId: _reqString(json, 'period_id'),
      categoryId: _reqString(json, 'category_id'),
      amount: _reqInt(json, 'amount', min: 1),
      transactionDate: _reqString(json, 'transaction_date'),
      note: _optString(json, 'note'),
      createdAt: _reqString(json, 'created_at'),
    );
  }
}

class ExpenseTransaction {
  const ExpenseTransaction({
    required this.id,
    required this.periodId,
    required this.categoryId,
    required this.amount,
    required this.transactionDate,
    required this.note,
    required this.entryMode,
    required this.createdAt,
  });

  final String id;
  final String periodId;
  final String categoryId;
  final int amount;
  final String transactionDate;
  final String? note;
  final String entryMode;
  final String createdAt;

  factory ExpenseTransaction.fromJson(Map<String, dynamic> json) {
    return ExpenseTransaction(
      id: _reqString(json, 'id'),
      periodId: _reqString(json, 'period_id'),
      categoryId: _reqString(json, 'category_id'),
      amount: _reqInt(json, 'amount', min: 1),
      transactionDate: _reqString(json, 'transaction_date'),
      note: _optString(json, 'note'),
      entryMode: _reqString(json, 'entry_mode'),
      createdAt: _reqString(json, 'created_at'),
    );
  }
}

class ExpenseCreated {
  const ExpenseCreated({
    required this.transactionId,
    required this.amount,
    required this.category,
    required this.transactionDate,
    required this.entryMode,
    required this.createdAt,
  });

  final String transactionId;
  final int amount;
  final FinancialCategory category;
  final String transactionDate;
  final String entryMode;
  final String createdAt;

  factory ExpenseCreated.fromJson(Map<String, dynamic> json) {
    return ExpenseCreated(
      transactionId: _reqString(json, 'transaction_id'),
      amount: _reqInt(json, 'amount', min: 1),
      category: FinancialCategory.fromJson(_asMap(json['category'])),
      transactionDate: _reqString(json, 'transaction_date'),
      entryMode: _reqString(json, 'entry_mode'),
      createdAt: _reqString(json, 'created_at'),
    );
  }
}

class TransactionTemplate {
  const TransactionTemplate({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.suggestedAmount,
    required this.lastUsedAt,
    required this.useCount,
  });

  final String id;
  final String name;
  final String categoryId;
  final int? suggestedAmount;
  final String? lastUsedAt;
  final int useCount;

  factory TransactionTemplate.fromJson(Map<String, dynamic> json) {
    return TransactionTemplate(
      id: _reqString(json, 'id'),
      name: _reqString(json, 'name'),
      categoryId: _reqString(json, 'category_id'),
      suggestedAmount: _optInt(json, 'suggested_amount', min: 1),
      lastUsedAt: _optString(json, 'last_used_at'),
      useCount: _reqInt(json, 'use_count', min: 0),
    );
  }
}

class Budget {
  const Budget({
    required this.id,
    required this.periodId,
    required this.categoryId,
    required this.budgetAmount,
  });

  final String id;
  final String periodId;
  final String? categoryId;
  final int budgetAmount;

  factory Budget.fromJson(Map<String, dynamic> json) {
    return Budget(
      id: _reqString(json, 'id'),
      periodId: _reqString(json, 'period_id'),
      categoryId: _optString(json, 'category_id'),
      budgetAmount: _reqInt(json, 'budget_amount', min: 1),
    );
  }
}

class BudgetStatus {
  const BudgetStatus({
    required this.id,
    required this.periodId,
    required this.categoryId,
    required this.configured,
    required this.budgetAmount,
    required this.actualExpense,
    required this.utilization,
  });

  final String? id;
  final String periodId;
  final String? categoryId;
  final bool configured;
  final int? budgetAmount;
  final int actualExpense;
  final double? utilization;

  factory BudgetStatus.fromJson(Map<String, dynamic> json) {
    final configured = _reqBool(json, 'configured');
    if (configured) {
      return BudgetStatus(
        id: _reqString(json, 'id'),
        periodId: _reqString(json, 'period_id'),
        categoryId: _optString(json, 'category_id'),
        configured: true,
        budgetAmount: _reqInt(json, 'budget_amount', min: 1),
        actualExpense: _reqInt(json, 'actual_expense', min: 0),
        utilization: _reqNonNegativeDouble(json, 'utilization'),
      );
    }

    if (json['budget_amount'] != null || json['utilization'] != null) {
      throw const InvalidResponseApiException();
    }
    return BudgetStatus(
      id: null,
      periodId: _reqString(json, 'period_id'),
      categoryId: _optString(json, 'category_id'),
      configured: false,
      budgetAmount: null,
      actualExpense: _reqInt(json, 'actual_expense', min: 0),
      utilization: null,
    );
  }
}

enum TrackingStatus { complete, noSpending, dailySummary, incomplete, unknown }

TrackingStatus parseTrackingStatus(String raw) {
  return switch (raw) {
    'COMPLETE' => TrackingStatus.complete,
    'NO_SPENDING' => TrackingStatus.noSpending,
    'DAILY_SUMMARY' => TrackingStatus.dailySummary,
    'INCOMPLETE' => TrackingStatus.incomplete,
    'UNKNOWN' => TrackingStatus.unknown,
    _ => throw const InvalidResponseApiException(),
  };
}

String serializeTrackingStatus(TrackingStatus status) {
  return switch (status) {
    TrackingStatus.complete => 'COMPLETE',
    TrackingStatus.noSpending => 'NO_SPENDING',
    TrackingStatus.dailySummary => 'DAILY_SUMMARY',
    TrackingStatus.incomplete => 'INCOMPLETE',
    TrackingStatus.unknown => 'UNKNOWN',
  };
}

class DailySummary {
  const DailySummary({
    required this.id,
    required this.periodId,
    required this.trackingDate,
    required this.totalAmount,
    required this.note,
  });

  final String id;
  final String periodId;
  final String trackingDate;
  final int totalAmount;
  final String? note;

  factory DailySummary.fromJson(Map<String, dynamic> json) {
    return DailySummary(
      id: _reqString(json, 'id'),
      periodId: _reqString(json, 'period_id'),
      trackingDate: _reqString(json, 'tracking_date'),
      totalAmount: _reqInt(json, 'total_amount', min: 1),
      note: _optString(json, 'note'),
    );
  }
}

class DailyTracking {
  const DailyTracking({
    required this.trackingDate,
    required this.status,
    required this.confirmedAt,
    this.detailTransactionIds = const <String>[],
    this.summary,
  });

  final String trackingDate;
  final TrackingStatus status;
  final String? confirmedAt;
  final List<String> detailTransactionIds;
  final DailySummary? summary;

  factory DailyTracking.fromJson(Map<String, dynamic> json) {
    final trackingDate = _reqString(json, 'tracking_date');
    final status = parseTrackingStatus(_reqString(json, 'status'));

    switch (status) {
      case TrackingStatus.complete:
      case TrackingStatus.noSpending:
        final confirmedAt = _reqString(json, 'confirmed_at');
        final rawIds = _asList(json['detail_transaction_ids']);
        final ids = rawIds.map((id) {
          if (id is! String) {
            throw const InvalidResponseApiException();
          }
          return id;
        }).toList();
        return DailyTracking(
          trackingDate: trackingDate,
          status: status,
          confirmedAt: confirmedAt,
          detailTransactionIds: ids,
        );
      case TrackingStatus.dailySummary:
        return DailyTracking(
          trackingDate: trackingDate,
          status: status,
          confirmedAt: _reqString(json, 'confirmed_at'),
          summary: DailySummary.fromJson(_asMap(json['summary'])),
        );
      case TrackingStatus.incomplete:
      case TrackingStatus.unknown:
        if (json['confirmed_at'] != null) {
          throw const InvalidResponseApiException();
        }
        return DailyTracking(
          trackingDate: trackingDate,
          status: status,
          confirmedAt: null,
        );
    }
  }
}

class DashboardSummary {
  const DashboardSummary({
    required this.periodId,
    required this.openingBalance,
    required this.totalIncome,
    required this.totalExpense,
    required this.availableBalance,
    required this.budgetStatus,
    required this.trackingStatus,
  });

  final String? periodId;
  final int? openingBalance;
  final int totalIncome;
  final int totalExpense;
  final int availableBalance;
  final List<BudgetStatus> budgetStatus;
  final TrackingStatus trackingStatus;

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    final rawBudgets = _asList(json['budget_status']);
    return DashboardSummary(
      periodId: _optString(json, 'period_id'),
      openingBalance: _optInt(json, 'opening_balance'),
      totalIncome: _reqInt(json, 'total_income', min: 0),
      totalExpense: _reqInt(json, 'total_expense', min: 0),
      availableBalance: _reqInt(json, 'available_balance'),
      budgetStatus: rawBudgets
          .map((item) => BudgetStatus.fromJson(_asMap(item)))
          .toList(),
      trackingStatus: parseTrackingStatus(_reqString(json, 'tracking_status')),
    );
  }
}

class CategoryExpenseTotal {
  const CategoryExpenseTotal({
    required this.categoryId,
    required this.categoryName,
    required this.totalAmount,
  });

  final String categoryId;
  final String categoryName;
  final int totalAmount;

  factory CategoryExpenseTotal.fromJson(Map<String, dynamic> json) {
    return CategoryExpenseTotal(
      categoryId: _reqString(json, 'category_id'),
      categoryName: _reqString(json, 'category_name'),
      totalAmount: _reqInt(json, 'total_amount', min: 0),
    );
  }
}

class TrendPoint {
  const TrendPoint({required this.date, required this.totalExpense});

  final String date;
  final int totalExpense;

  factory TrendPoint.fromJson(Map<String, dynamic> json) {
    return TrendPoint(
      date: _reqString(json, 'date'),
      totalExpense: _reqInt(json, 'total_expense', min: 0),
    );
  }
}

enum BehaviorInsightStatus { active, resolved, dismissed }

BehaviorInsightStatus parseBehaviorInsightStatus(String raw) {
  return switch (raw) {
    'ACTIVE' => BehaviorInsightStatus.active,
    'RESOLVED' => BehaviorInsightStatus.resolved,
    'DISMISSED' => BehaviorInsightStatus.dismissed,
    _ => throw const InvalidResponseApiException(),
  };
}

String serializeBehaviorInsightStatus(BehaviorInsightStatus status) {
  return switch (status) {
    BehaviorInsightStatus.active => 'ACTIVE',
    BehaviorInsightStatus.resolved => 'RESOLVED',
    BehaviorInsightStatus.dismissed => 'DISMISSED',
  };
}

enum BehaviorInsightStatusUpdate { resolved, dismissed }

String serializeBehaviorInsightStatusUpdate(
  BehaviorInsightStatusUpdate status,
) {
  return switch (status) {
    BehaviorInsightStatusUpdate.resolved => 'RESOLVED',
    BehaviorInsightStatusUpdate.dismissed => 'DISMISSED',
  };
}

class BehaviorInsight {
  const BehaviorInsight({
    required this.id,
    required this.ruleId,
    required this.ruleKey,
    required this.periodId,
    required this.severity,
    required this.status,
    required this.metricSnapshot,
    required this.ruleVersion,
    required this.recommendation,
    required this.fingerprint,
    required this.generatedAt,
  });

  final String id;
  final String? ruleId;
  final String ruleKey;
  final String periodId;
  final String severity;
  final BehaviorInsightStatus status;
  final Map<String, Object?> metricSnapshot;
  final int? ruleVersion;
  final String? recommendation;
  final String? fingerprint;
  final String generatedAt;

  BehaviorInsight copyWith({BehaviorInsightStatus? status}) {
    return BehaviorInsight(
      id: id,
      ruleId: ruleId,
      ruleKey: ruleKey,
      periodId: periodId,
      severity: severity,
      status: status ?? this.status,
      metricSnapshot: metricSnapshot,
      ruleVersion: ruleVersion,
      recommendation: recommendation,
      fingerprint: fingerprint,
      generatedAt: generatedAt,
    );
  }

  factory BehaviorInsight.fromJson(Map<String, dynamic> json) {
    final snapshot = Map<String, Object?>.unmodifiable(
      _asMap(json['metric_snapshot']),
    );
    final topRuleKey = _optString(json, 'rule_key')?.trim();
    final snapshotRuleKey = snapshot['rule_key'] is String
        ? (snapshot['rule_key']! as String).trim()
        : null;
    final resolvedRuleKey = (topRuleKey != null && topRuleKey.isNotEmpty)
        ? topRuleKey
        : (snapshotRuleKey != null && snapshotRuleKey.isNotEmpty)
        ? snapshotRuleKey
        : 'UNKNOWN_RULE';

    return BehaviorInsight(
      id: _reqString(json, 'id'),
      ruleId: _optString(json, 'rule_id'),
      ruleKey: resolvedRuleKey,
      periodId: _reqString(json, 'period_id'),
      severity: _reqString(json, 'severity'),
      status: parseBehaviorInsightStatus(_reqString(json, 'status')),
      metricSnapshot: snapshot,
      ruleVersion: _optInt(json, 'rule_version', min: 1),
      recommendation: _optString(json, 'recommendation'),
      fingerprint: _optString(json, 'fingerprint'),
      generatedAt: _reqString(json, 'generated_at'),
    );
  }
}

int _reqWindowDays(Map<String, dynamic> json, String key) {
  final value = _reqInt(json, key, min: 0);
  if (value > 7) {
    throw const InvalidResponseApiException();
  }
  return value;
}

int? _optWindowDays(Map<String, dynamic> json, String key) {
  final value = _optInt(json, key, min: 0);
  if (value != null && value > 7) {
    throw const InvalidResponseApiException();
  }
  return value;
}

double? _optFiniteDouble(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) {
    return null;
  }
  if (value is! num) {
    throw const InvalidResponseApiException();
  }
  final parsed = value.toDouble();
  if (!parsed.isFinite) {
    throw const InvalidResponseApiException();
  }
  return parsed;
}

double? _optNonNegativeFiniteDouble(Map<String, dynamic> json, String key) {
  final parsed = _optFiniteDouble(json, key);
  if (parsed != null && parsed < 0) {
    throw const InvalidResponseApiException();
  }
  return parsed;
}

List<String> _reqStringList(Map<String, dynamic> json, String key) {
  final raw = _asList(json[key]);
  final result = <String>[];
  for (final item in raw) {
    if (item is! String) {
      throw const InvalidResponseApiException();
    }
    result.add(item);
  }
  return List<String>.unmodifiable(result);
}

enum ForecastDataQuality { high, medium, low, insufficient }

ForecastDataQuality parseForecastDataQuality(String raw) {
  return switch (raw) {
    'HIGH' => ForecastDataQuality.high,
    'MEDIUM' => ForecastDataQuality.medium,
    'LOW' => ForecastDataQuality.low,
    'INSUFFICIENT' => ForecastDataQuality.insufficient,
    _ => throw const InvalidResponseApiException(),
  };
}

enum ForecastTrendStatus { insufficientHistory, newBaseline, insufficient }

ForecastTrendStatus parseForecastTrendStatus(String raw) {
  return switch (raw) {
    'INSUFFICIENT_HISTORY' => ForecastTrendStatus.insufficientHistory,
    'NEW_BASELINE' => ForecastTrendStatus.newBaseline,
    'INSUFFICIENT' => ForecastTrendStatus.insufficient,
    _ => throw const InvalidResponseApiException(),
  };
}

/// Immutable forecast result matching `contracts/openapi.json` (`Forecast`).
///
/// All Rupiah values are strictly parsed as integers; floating-point or
/// malformed financial values fail closed with [InvalidResponseApiException].
class ForecastResult {
  const ForecastResult({
    required this.periodId,
    required this.asOfDate,
    required this.algorithmVersion,
    required this.dataQuality,
    required this.confirmedDaysCurrentWindow,
    required this.confirmedDaysPreviousWindow,
    required this.trendStatus,
    required this.currentMa7,
    required this.previousMa7,
    required this.trendChangePercent,
    required this.actualExpensesToDate,
    required this.remainingDays,
    required this.projectedPeriodExpenses,
    required this.budgetTotal,
    required this.projectedBudgetVariance,
    required this.currentAvailableBalance,
    required this.projectedEndingBalance,
    required this.cashRunwayDays,
    required this.assumptions,
    required this.calculatedAt,
  });

  final String periodId;
  final String asOfDate;
  final String algorithmVersion;
  final ForecastDataQuality dataQuality;
  final int confirmedDaysCurrentWindow;
  final int? confirmedDaysPreviousWindow;
  final ForecastTrendStatus? trendStatus;
  final int? currentMa7;
  final int? previousMa7;
  final double? trendChangePercent;
  final int actualExpensesToDate;
  final int remainingDays;
  final int? projectedPeriodExpenses;
  final int? budgetTotal;
  final int? projectedBudgetVariance;
  final int currentAvailableBalance;
  final int? projectedEndingBalance;
  final double? cashRunwayDays;
  final List<String> assumptions;
  final String calculatedAt;

  factory ForecastResult.fromJson(Map<String, dynamic> json) {
    final rawTrendStatus = _optString(json, 'trend_status');
    return ForecastResult(
      periodId: _reqString(json, 'period_id'),
      asOfDate: _reqString(json, 'as_of_date'),
      algorithmVersion: _reqString(json, 'algorithm_version'),
      dataQuality: parseForecastDataQuality(_reqString(json, 'data_quality')),
      confirmedDaysCurrentWindow: _reqWindowDays(
        json,
        'confirmed_days_current_window',
      ),
      confirmedDaysPreviousWindow: _optWindowDays(
        json,
        'confirmed_days_previous_window',
      ),
      trendStatus: rawTrendStatus == null
          ? null
          : parseForecastTrendStatus(rawTrendStatus),
      currentMa7: _optInt(json, 'current_ma7', min: 0),
      previousMa7: _optInt(json, 'previous_ma7', min: 0),
      trendChangePercent: _optFiniteDouble(json, 'trend_change_percent'),
      actualExpensesToDate: _reqInt(json, 'actual_expenses_to_date', min: 0),
      remainingDays: _reqInt(json, 'remaining_days', min: 0),
      projectedPeriodExpenses: _optInt(
        json,
        'projected_period_expenses',
        min: 0,
      ),
      budgetTotal: _optInt(json, 'budget_total', min: 0),
      projectedBudgetVariance: _optInt(json, 'projected_budget_variance'),
      currentAvailableBalance: _reqInt(json, 'current_available_balance'),
      projectedEndingBalance: _optInt(json, 'projected_ending_balance'),
      cashRunwayDays: _optNonNegativeFiniteDouble(json, 'cash_runway_days'),
      assumptions: _reqStringList(json, 'assumptions'),
      calculatedAt: _reqString(json, 'calculated_at'),
    );
  }
}

// ---------------------------------------------------------------------------
// F5-01 Contextual Financial Guidance (Panduan Saku)
// ---------------------------------------------------------------------------

enum GuidanceActionTarget {
  budgets,
  tracking,
  transactions,
  forecast,
  insights,
  none,
}

GuidanceActionTarget parseGuidanceActionTarget(String raw) {
  return switch (raw) {
    'BUDGETS' => GuidanceActionTarget.budgets,
    'TRACKING' => GuidanceActionTarget.tracking,
    'TRANSACTIONS' => GuidanceActionTarget.transactions,
    'FORECAST' => GuidanceActionTarget.forecast,
    'INSIGHTS' => GuidanceActionTarget.insights,
    'NONE' => GuidanceActionTarget.none,
    _ => throw const InvalidResponseApiException(),
  };
}

enum GuidanceContextType { behaviorRule, forecastQuality }

GuidanceContextType parseGuidanceContextType(String raw) {
  return switch (raw) {
    'BEHAVIOR_RULE' => GuidanceContextType.behaviorRule,
    'FORECAST_QUALITY' => GuidanceContextType.forecastQuality,
    _ => throw const InvalidResponseApiException(),
  };
}

const Set<String> _allowedBehaviorContextKeys = <String>{
  'BUDGET_EXCEEDED',
  'HIGH_SPENDING_PACE',
  'CATEGORY_SPENDING_SPIKE',
};

const Set<String> _allowedForecastContextKeys = <String>{
  'INSUFFICIENT',
  'LOW',
  'OVER_BUDGET_PROJECTION',
};

String _validateGuidanceContextKey(GuidanceContextType type, String rawKey) {
  final bool valid = switch (type) {
    GuidanceContextType.behaviorRule => _allowedBehaviorContextKeys.contains(
      rawKey,
    ),
    GuidanceContextType.forecastQuality => _allowedForecastContextKeys.contains(
      rawKey,
    ),
  };
  if (!valid) {
    throw const InvalidResponseApiException();
  }
  return rawKey;
}

/// Strict F5-01 completion status (`C-05`: strictly `'read'` or `'completed'`).
enum LearningCompletionStatus { read, completed }

LearningCompletionStatus parseLearningCompletionStatus(String raw) {
  return switch (raw) {
    'read' => LearningCompletionStatus.read,
    'completed' => LearningCompletionStatus.completed,
    _ => throw const InvalidResponseApiException(),
  };
}

String serializeLearningCompletionStatus(LearningCompletionStatus status) {
  return switch (status) {
    LearningCompletionStatus.read => 'read',
    LearningCompletionStatus.completed => 'completed',
  };
}

class LearningModuleItem {
  const LearningModuleItem({
    required this.id,
    required this.title,
    required this.description,
    required this.isPublished,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String? description;
  final bool isPublished;
  final String createdAt;

  factory LearningModuleItem.fromJson(Map<String, dynamic> json) {
    return LearningModuleItem(
      id: _reqString(json, 'id'),
      title: _reqString(json, 'title'),
      description: _optString(json, 'description'),
      isPublished: _reqBool(json, 'is_published'),
      createdAt: _reqString(json, 'created_at'),
    );
  }
}

class GuidanceContextMappingItem {
  const GuidanceContextMappingItem({
    this.id,
    required this.contextType,
    required this.contextKey,
  });

  final String? id;
  final GuidanceContextType contextType;
  final String contextKey;

  factory GuidanceContextMappingItem.fromJson(Map<String, dynamic> json) {
    final GuidanceContextType type = parseGuidanceContextType(
      _reqString(json, 'context_type'),
    );
    final String key = _validateGuidanceContextKey(
      type,
      _reqString(json, 'context_key'),
    );
    return GuidanceContextMappingItem(
      id: _optString(json, 'id'),
      contextType: type,
      contextKey: key,
    );
  }
}

class LessonDetailItem {
  const LessonDetailItem({
    required this.id,
    required this.moduleId,
    required this.title,
    required this.content,
    required this.sequenceNumber,
    required this.actionTarget,
    required this.contextMappings,
  });

  final String id;
  final String moduleId;
  final String title;
  final String content;
  final int sequenceNumber;
  final GuidanceActionTarget actionTarget;
  final List<GuidanceContextMappingItem> contextMappings;

  factory LessonDetailItem.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('quiz_questions')) {
      throw const InvalidResponseApiException();
    }
    final List<Object?> rawMappings = _asList(json['context_mappings']);
    return LessonDetailItem(
      id: _reqString(json, 'id'),
      moduleId: _reqString(json, 'module_id'),
      title: _reqString(json, 'title'),
      content: _reqString(json, 'content'),
      sequenceNumber: _reqInt(json, 'sequence_number', min: 1),
      actionTarget: parseGuidanceActionTarget(
        _reqString(json, 'action_target'),
      ),
      contextMappings: rawMappings
          .map((item) => GuidanceContextMappingItem.fromJson(_asMap(item)))
          .toList(growable: false),
    );
  }
}

class LearningProgressItem {
  const LearningProgressItem({
    required this.lessonId,
    required this.completionStatus,
    required this.completedAt,
  });

  final String lessonId;
  final LearningCompletionStatus completionStatus;
  final String? completedAt;

  factory LearningProgressItem.fromJson(Map<String, dynamic> json) {
    return LearningProgressItem(
      lessonId: _reqString(json, 'lesson_id'),
      completionStatus: parseLearningCompletionStatus(
        _reqString(json, 'completion_status'),
      ),
      completedAt: _optString(json, 'completed_at'),
    );
  }
}

class ContextualGuidanceMatch {
  const ContextualGuidanceMatch({
    required this.contextType,
    required this.contextKey,
    required this.reason,
  });

  final GuidanceContextType contextType;
  final String contextKey;
  final String reason;

  factory ContextualGuidanceMatch.fromJson(Map<String, dynamic> json) {
    final GuidanceContextType type = parseGuidanceContextType(
      _reqString(json, 'context_type'),
    );
    final String key = _validateGuidanceContextKey(
      type,
      _reqString(json, 'context_key'),
    );
    final String reason = _reqString(json, 'reason').trim();
    if (reason.isEmpty) {
      throw const InvalidResponseApiException();
    }
    return ContextualGuidanceMatch(
      contextType: type,
      contextKey: key,
      reason: reason,
    );
  }
}

class ContextualGuidanceItem {
  const ContextualGuidanceItem({
    required this.lessonId,
    required this.moduleId,
    required this.title,
    required this.summary,
    required this.matchedContext,
    required this.actionTarget,
    required this.completionStatus,
  });

  final String lessonId;
  final String moduleId;
  final String title;
  final String summary;
  final ContextualGuidanceMatch matchedContext;
  final GuidanceActionTarget actionTarget;
  final LearningCompletionStatus? completionStatus;

  factory ContextualGuidanceItem.fromJson(Map<String, dynamic> json) {
    final String? rawStatus = _optString(json, 'completion_status');
    return ContextualGuidanceItem(
      lessonId: _reqString(json, 'lesson_id'),
      moduleId: _reqString(json, 'module_id'),
      title: _reqString(json, 'title'),
      summary: _reqString(json, 'summary'),
      matchedContext: ContextualGuidanceMatch.fromJson(
        _asMap(json['matched_context']),
      ),
      actionTarget: parseGuidanceActionTarget(
        _reqString(json, 'action_target'),
      ),
      completionStatus: rawStatus == null
          ? null
          : parseLearningCompletionStatus(rawStatus),
    );
  }
}

class ModuleLessonItem {
  const ModuleLessonItem({
    required this.id,
    required this.moduleId,
    required this.title,
    required this.sequenceNumber,
    required this.actionTarget,
    required this.completionStatus,
  });

  final String id;
  final String moduleId;
  final String title;
  final int sequenceNumber;
  final GuidanceActionTarget actionTarget;
  final LearningCompletionStatus? completionStatus;

  factory ModuleLessonItem.fromJson(Map<String, dynamic> json) {
    final String? rawStatus = _optString(json, 'completion_status');
    return ModuleLessonItem(
      id: _reqString(json, 'id'),
      moduleId: _reqString(json, 'module_id'),
      title: _reqString(json, 'title'),
      sequenceNumber: _reqInt(json, 'sequence_number', min: 1),
      actionTarget: parseGuidanceActionTarget(
        _reqString(json, 'action_target'),
      ),
      completionStatus: rawStatus == null
          ? null
          : parseLearningCompletionStatus(rawStatus),
    );
  }
}
