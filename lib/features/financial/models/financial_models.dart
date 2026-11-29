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
  });

  final String id;
  final String name;
  final CategoryTransactionType transactionType;
  final bool isActive;

  factory FinancialCategory.fromJson(Map<String, dynamic> json) {
    return FinancialCategory(
      id: _reqString(json, 'id'),
      name: _reqString(json, 'name'),
      transactionType: _parseCategoryType(_reqString(json, 'transaction_type')),
      isActive: _reqBool(json, 'is_active'),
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
