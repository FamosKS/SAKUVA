import '../../../core/network/api_error.dart';
import '../../../core/network/sakuva_api_client.dart';
import '../../health_check/health_check_models.dart';
import '../models/financial_models.dart';

/// Flat, direct wrapper over [SakuvaApiClient] covering all PH-02 endpoints.
///
/// Preserves exact backend field contracts (`description` on POST /expenses vs
/// `note` on POST /incomes and PUT endpoints) and sends `page`/`page_size` only
/// on endpoints whose backend contract supports pagination.
class SakuvaFinancialApi {
  const SakuvaFinancialApi(this._client);

  final SakuvaApiClient _client;

  Map<String, dynamic> _asMap(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const InvalidResponseApiException();
    }
    return value;
  }

  // Profile (non-paginated)
  Future<UserProfile> getProfile() async {
    final json = await _client.getJson('/api/v1/profile');
    return parseSuccessEnvelope(
      json,
      (data) => UserProfile.fromJson(_asMap(data)),
    );
  }

  Future<UserProfile> updateProfile({
    required String displayName,
    required String educationLevel,
    required String ageGroup,
  }) async {
    final json = await _client.putJson(
      '/api/v1/profile',
      body: <String, Object?>{
        'display_name': displayName,
        'education_level': educationLevel,
        'age_group': ageGroup,
      },
    );
    return parseSuccessEnvelope(
      json,
      (data) => UserProfile.fromJson(_asMap(data)),
    );
  }

  // Consents (paginated; backend orders recorded_at DESC, id DESC)
  Future<List<ConsentRecord>> listConsents({
    int page = 1,
    int pageSize = 100,
  }) async {
    final json = await _client.getJson(
      '/api/v1/consents',
      queryParameters: <String, String>{
        'page': '$page',
        'page_size': '$pageSize',
      },
    );
    return parseListEnvelope(json, ConsentRecord.fromJson);
  }

  Future<ConsentRecord> recordConsent({
    required String consentType,
    required String status,
    required String policyVersion,
  }) async {
    final json = await _client.postJson(
      '/api/v1/consents',
      body: <String, Object?>{
        'consent_type': consentType,
        'status': status,
        'policy_version': policyVersion,
      },
    );
    return parseSuccessEnvelope(
      json,
      (data) => ConsentRecord.fromJson(_asMap(data)),
    );
  }

  // Periods
  Future<List<FinancialPeriod>> listPeriods({
    int page = 1,
    int pageSize = 100,
  }) async {
    final json = await _client.getJson(
      '/api/v1/periods',
      queryParameters: <String, String>{
        'page': '$page',
        'page_size': '$pageSize',
      },
    );
    return parseListEnvelope(json, FinancialPeriod.fromJson);
  }

  Future<FinancialPeriod> createPeriod({
    required String name,
    required String startDate,
    required String endDate,
    required int openingBalance,
  }) async {
    final json = await _client.postJson(
      '/api/v1/periods',
      body: <String, Object?>{
        'name': name,
        'start_date': startDate,
        'end_date': endDate,
        'opening_balance': openingBalance,
      },
    );
    return parseSuccessEnvelope(
      json,
      (data) => FinancialPeriod.fromJson(_asMap(data)),
    );
  }

  Future<FinancialPeriod> updatePeriod({
    required String periodId,
    required String name,
    required String startDate,
    required String endDate,
    required int openingBalance,
    String? status,
  }) async {
    final json = await _client.putJson(
      '/api/v1/periods/$periodId',
      body: <String, Object?>{
        'name': name,
        'start_date': startDate,
        'end_date': endDate,
        'opening_balance': openingBalance,
        'status': ?status,
      },
    );
    return parseSuccessEnvelope(
      json,
      (data) => FinancialPeriod.fromJson(_asMap(data)),
    );
  }

  Future<void> deletePeriod(String periodId) {
    return _client.deleteNoContent('/api/v1/periods/$periodId');
  }

  // Categories
  Future<List<FinancialCategory>> listCategories({
    int page = 1,
    int pageSize = 100,
  }) async {
    final json = await _client.getJson(
      '/api/v1/categories',
      queryParameters: <String, String>{
        'page': '$page',
        'page_size': '$pageSize',
      },
    );
    return parseListEnvelope(json, FinancialCategory.fromJson);
  }

  Future<FinancialCategory> createCategory({
    required String name,
    required CategoryTransactionType transactionType,
  }) async {
    final json = await _client.postJson(
      '/api/v1/categories',
      body: <String, Object?>{
        'name': name,
        'transaction_type': serializeCategoryType(transactionType),
      },
    );
    return parseSuccessEnvelope(
      json,
      (data) => FinancialCategory.fromJson(_asMap(data)),
    );
  }

  Future<FinancialCategory> updateCategory({
    required String categoryId,
    required String name,
    required CategoryTransactionType transactionType,
    bool? isActive,
  }) async {
    final json = await _client.putJson(
      '/api/v1/categories/$categoryId',
      body: <String, Object?>{
        'name': name,
        'transaction_type': serializeCategoryType(transactionType),
        'is_active': ?isActive,
      },
    );
    return parseSuccessEnvelope(
      json,
      (data) => FinancialCategory.fromJson(_asMap(data)),
    );
  }

  Future<void> deleteCategory(String categoryId) {
    return _client.deleteNoContent('/api/v1/categories/$categoryId');
  }

  // Incomes
  Future<List<IncomeTransaction>> listIncomes({
    String? periodId,
    String? startDate,
    String? endDate,
    int page = 1,
    int pageSize = 20,
  }) async {
    final json = await _client.getJson(
      '/api/v1/incomes',
      queryParameters: <String, String>{
        'page': '$page',
        'page_size': '$pageSize',
        'period_id': ?periodId,
        'start_date': ?startDate,
        'end_date': ?endDate,
      },
    );
    return parseListEnvelope(json, IncomeTransaction.fromJson);
  }

  Future<IncomeTransaction> createIncome({
    required String periodId,
    required String categoryId,
    required int amount,
    required String transactionDate,
    String? note,
  }) async {
    final json = await _client.postJson(
      '/api/v1/incomes',
      body: <String, Object?>{
        'period_id': periodId,
        'category_id': categoryId,
        'amount': amount,
        'transaction_date': transactionDate,
        'note': note,
      },
    );
    return parseSuccessEnvelope(
      json,
      (data) => IncomeTransaction.fromJson(_asMap(data)),
    );
  }

  Future<IncomeTransaction> updateIncome({
    required String incomeId,
    required String periodId,
    required String categoryId,
    required int amount,
    required String transactionDate,
    String? note,
  }) async {
    final json = await _client.putJson(
      '/api/v1/incomes/$incomeId',
      body: <String, Object?>{
        'period_id': periodId,
        'category_id': categoryId,
        'amount': amount,
        'transaction_date': transactionDate,
        'note': note,
      },
    );
    return parseSuccessEnvelope(
      json,
      (data) => IncomeTransaction.fromJson(_asMap(data)),
    );
  }

  Future<void> deleteIncome(String incomeId) {
    return _client.deleteNoContent('/api/v1/incomes/$incomeId');
  }

  // Expenses (POST uses `description` + `entry_mode`; PUT uses `note`)
  Future<List<ExpenseTransaction>> listExpenses({
    String? periodId,
    String? startDate,
    String? endDate,
    int page = 1,
    int pageSize = 20,
  }) async {
    final json = await _client.getJson(
      '/api/v1/expenses',
      queryParameters: <String, String>{
        'page': '$page',
        'page_size': '$pageSize',
        'period_id': ?periodId,
        'start_date': ?startDate,
        'end_date': ?endDate,
      },
    );
    return parseListEnvelope(json, ExpenseTransaction.fromJson);
  }

  Future<ExpenseCreated> createExpense({
    required String periodId,
    required String categoryId,
    required int amount,
    required String transactionDate,
    String? description,
    String entryMode = 'QUICK_ADD',
    String? templateId,
  }) async {
    final normalizedMode = entryMode.trim().toUpperCase();
    if (normalizedMode == 'DAILY_SUMMARY') {
      throw ArgumentError(
        'DAILY_SUMMARY is reserved for /tracking/days/{date}/summary.',
      );
    }

    final json = await _client.postJson(
      '/api/v1/expenses',
      body: <String, Object?>{
        'period_id': periodId,
        'category_id': categoryId,
        'amount': amount,
        'transaction_date': transactionDate,
        'description': description,
        'entry_mode': normalizedMode,
        'template_id': ?templateId,
      },
    );
    return parseSuccessEnvelope(
      json,
      (data) => ExpenseCreated.fromJson(_asMap(data)),
    );
  }

  Future<ExpenseTransaction> updateExpense({
    required String expenseId,
    required String periodId,
    required String categoryId,
    required int amount,
    required String transactionDate,
    String? note,
  }) async {
    final json = await _client.putJson(
      '/api/v1/expenses/$expenseId',
      body: <String, Object?>{
        'period_id': periodId,
        'category_id': categoryId,
        'amount': amount,
        'transaction_date': transactionDate,
        'note': note,
      },
    );
    return parseSuccessEnvelope(
      json,
      (data) => ExpenseTransaction.fromJson(_asMap(data)),
    );
  }

  Future<void> deleteExpense(String expenseId) {
    return _client.deleteNoContent('/api/v1/expenses/$expenseId');
  }

  // Templates
  Future<List<TransactionTemplate>> listTemplates({
    int page = 1,
    int pageSize = 100,
  }) async {
    final json = await _client.getJson(
      '/api/v1/transaction-templates',
      queryParameters: <String, String>{
        'page': '$page',
        'page_size': '$pageSize',
      },
    );
    return parseListEnvelope(json, TransactionTemplate.fromJson);
  }

  Future<List<TransactionTemplate>> listTemplateSuggestions({
    int page = 1,
    int pageSize = 20,
  }) async {
    final json = await _client.getJson(
      '/api/v1/transaction-templates/suggestions',
      queryParameters: <String, String>{
        'page': '$page',
        'page_size': '$pageSize',
      },
    );
    return parseListEnvelope(json, TransactionTemplate.fromJson);
  }

  Future<TransactionTemplate> createTemplate({
    required String name,
    required String categoryId,
    int? suggestedAmount,
  }) async {
    final json = await _client.postJson(
      '/api/v1/transaction-templates',
      body: <String, Object?>{
        'name': name,
        'category_id': categoryId,
        'suggested_amount': ?suggestedAmount,
      },
    );
    return parseSuccessEnvelope(
      json,
      (data) => TransactionTemplate.fromJson(_asMap(data)),
    );
  }

  Future<TransactionTemplate> updateTemplate({
    required String templateId,
    required String name,
    required String categoryId,
    int? suggestedAmount,
  }) async {
    final json = await _client.patchJson(
      '/api/v1/transaction-templates/$templateId',
      body: <String, Object?>{
        'name': name,
        'category_id': categoryId,
        'suggested_amount': ?suggestedAmount,
      },
    );
    return parseSuccessEnvelope(
      json,
      (data) => TransactionTemplate.fromJson(_asMap(data)),
    );
  }

  Future<void> deleteTemplate(String templateId) {
    return _client.deleteNoContent('/api/v1/transaction-templates/$templateId');
  }

  // Budgets
  Future<List<BudgetStatus>> listBudgets({
    String? periodId,
    int page = 1,
    int pageSize = 100,
  }) async {
    final json = await _client.getJson(
      '/api/v1/budgets',
      queryParameters: <String, String>{
        'page': '$page',
        'page_size': '$pageSize',
        'period_id': ?periodId,
      },
    );
    return parseListEnvelope(json, BudgetStatus.fromJson);
  }

  Future<Budget> createBudget({
    required String periodId,
    String? categoryId,
    required int budgetAmount,
  }) async {
    final json = await _client.postJson(
      '/api/v1/budgets',
      body: <String, Object?>{
        'period_id': periodId,
        'category_id': categoryId,
        'budget_amount': budgetAmount,
      },
    );
    return parseSuccessEnvelope(json, (data) => Budget.fromJson(_asMap(data)));
  }

  Future<Budget> updateBudget({
    required String budgetId,
    required String periodId,
    String? categoryId,
    required int budgetAmount,
  }) async {
    final json = await _client.putJson(
      '/api/v1/budgets/$budgetId',
      body: <String, Object?>{
        'period_id': periodId,
        'category_id': categoryId,
        'budget_amount': budgetAmount,
      },
    );
    return parseSuccessEnvelope(json, (data) => Budget.fromJson(_asMap(data)));
  }

  Future<void> deleteBudget(String budgetId) {
    return _client.deleteNoContent('/api/v1/budgets/$budgetId');
  }

  // Dashboard (summary is NOT paginated; categories & trends are paginated)
  Future<DashboardSummary> getDashboardSummary({String? periodId}) async {
    final json = await _client.getJson(
      '/api/v1/dashboard/summary',
      queryParameters: periodId != null
          ? <String, String>{'period_id': periodId}
          : null,
    );
    return parseSuccessEnvelope(
      json,
      (data) => DashboardSummary.fromJson(_asMap(data)),
    );
  }

  Future<List<CategoryExpenseTotal>> listDashboardCategories({
    String? periodId,
    String? startDate,
    String? endDate,
    int page = 1,
    int pageSize = 100,
  }) async {
    final json = await _client.getJson(
      '/api/v1/dashboard/categories',
      queryParameters: <String, String>{
        'page': '$page',
        'page_size': '$pageSize',
        'period_id': ?periodId,
        'start_date': ?startDate,
        'end_date': ?endDate,
      },
    );
    return parseListEnvelope(json, CategoryExpenseTotal.fromJson);
  }

  Future<List<TrendPoint>> listDashboardTrends({
    String? periodId,
    String? startDate,
    String? endDate,
    int page = 1,
    int pageSize = 100,
  }) async {
    final json = await _client.getJson(
      '/api/v1/dashboard/trends',
      queryParameters: <String, String>{
        'page': '$page',
        'page_size': '$pageSize',
        'period_id': ?periodId,
        'start_date': ?startDate,
        'end_date': ?endDate,
      },
    );
    return parseListEnvelope(json, TrendPoint.fromJson);
  }

  // Daily Tracking & Daily Summary (F3-01, NOT paginated)
  Future<DailyTracking> getDailyTracking(String trackingDate) async {
    final json = await _client.getJson('/api/v1/tracking/days/$trackingDate');
    return parseSuccessEnvelope(
      json,
      (data) => DailyTracking.fromJson(_asMap(data)),
    );
  }

  Future<DailyTracking> updateDailyTracking({
    required String trackingDate,
    required TrackingStatus status,
  }) async {
    if (status == TrackingStatus.dailySummary) {
      throw ArgumentError(
        'Use createDailySummary for DAILY_SUMMARY status transitions.',
      );
    }
    final json = await _client.putJson(
      '/api/v1/tracking/days/$trackingDate',
      body: <String, Object?>{'status': serializeTrackingStatus(status)},
    );
    return parseSuccessEnvelope(
      json,
      (data) => DailyTracking.fromJson(_asMap(data)),
    );
  }

  Future<DailySummary> createDailySummary({
    required String trackingDate,
    required String periodId,
    required int totalAmount,
    String? note,
  }) async {
    final json = await _client.postJson(
      '/api/v1/tracking/days/$trackingDate/summary',
      body: <String, Object?>{
        'period_id': periodId,
        'total_amount': totalAmount,
        'note': note,
      },
    );
    return parseSuccessEnvelope(
      json,
      (data) => DailySummary.fromJson(_asMap(data)),
    );
  }

  // Behavior Insights — F3-02 Ritme Saku
  // Backend orders by generated_at.desc,id.desc with page_size <= 100.
  Future<List<BehaviorInsight>> listBehaviorInsights({
    String? periodId,
    int page = 1,
    int pageSize = 50,
  }) async {
    final json = await _client.getJson(
      '/api/v1/intelligence/behavior/insights',
      queryParameters: <String, String>{
        'page': '$page',
        'page_size': '$pageSize',
        'period_id': ?periodId,
      },
    );
    return parseListEnvelope(json, BehaviorInsight.fromJson);
  }

  Future<List<BehaviorInsight>> analyzeBehavior({
    required String periodId,
  }) async {
    final json = await _client.postJson(
      '/api/v1/intelligence/behavior/analyze',
      body: <String, Object?>{'period_id': periodId},
    );
    return parseListEnvelope(json, BehaviorInsight.fromJson);
  }

  Future<BehaviorInsight> updateBehaviorInsightStatus({
    required String insightId,
    required BehaviorInsightStatusUpdate status,
  }) async {
    final json = await _client.patchJson(
      '/api/v1/intelligence/behavior/insights/$insightId',
      body: <String, Object?>{
        'status': serializeBehaviorInsightStatusUpdate(status),
      },
    );
    return parseSuccessEnvelope(
      json,
      (data) => BehaviorInsight.fromJson(_asMap(data)),
    );
  }

  // Predictive Cashflow & Budget Forecasting — F4-01 / F4-02 Prediksi Saku
  Future<ForecastResult> runForecast({
    required String periodId,
    required String asOfDate,
  }) async {
    final json = await _client.postJson(
      '/api/v1/forecast/run',
      body: <String, Object?>{'period_id': periodId, 'as_of_date': asOfDate},
    );
    return parseSuccessEnvelope(
      json,
      (data) => ForecastResult.fromJson(_asMap(data)),
    );
  }

  Future<ForecastResult> getLatestForecast({String? periodId}) async {
    final json = await _client.getJson(
      '/api/v1/forecast/latest',
      queryParameters: periodId != null
          ? <String, String>{'period_id': periodId}
          : null,
    );
    return parseSuccessEnvelope(
      json,
      (data) => ForecastResult.fromJson(_asMap(data)),
    );
  }

  Future<List<ForecastResult>> listForecastHistory({
    String? periodId,
    String? startDate,
    String? endDate,
    int page = 1,
    int pageSize = 20,
  }) async {
    final json = await _client.getJson(
      '/api/v1/forecast/history',
      queryParameters: <String, String>{
        'page': '$page',
        'page_size': '$pageSize',
        'period_id': ?periodId,
        'start_date': ?startDate,
        'end_date': ?endDate,
      },
    );
    return parseListEnvelope(json, ForecastResult.fromJson);
  }

  Future<List<ForecastResult>> getForecastTrends({
    String? periodId,
    String? startDate,
    String? endDate,
    int page = 1,
    int pageSize = 20,
  }) async {
    final json = await _client.getJson(
      '/api/v1/forecast/trends',
      queryParameters: <String, String>{
        'page': '$page',
        'page_size': '$pageSize',
        'period_id': ?periodId,
        'start_date': ?startDate,
        'end_date': ?endDate,
      },
    );
    return parseListEnvelope(json, ForecastResult.fromJson);
  }

  // Contextual Financial Guidance — F5-01 Panduan Saku
  Future<List<LearningModuleItem>> listLearningModules({
    int page = 1,
    int pageSize = 50,
  }) async {
    final json = await _client.getJson(
      '/api/v1/learning/modules',
      queryParameters: <String, String>{
        'page': '$page',
        'page_size': '$pageSize',
      },
    );
    return parseListEnvelope(json, LearningModuleItem.fromJson);
  }

  Future<List<ModuleLessonItem>> listModuleLessons(String moduleId) async {
    final json = await _client.getJson(
      '/api/v1/learning/modules/$moduleId/lessons',
    );
    return parseListEnvelope(json, ModuleLessonItem.fromJson);
  }

  Future<List<ContextualGuidanceItem>> getContextualGuidance({
    String? periodId,
  }) async {
    final json = await _client.getJson(
      '/api/v1/learning/contextual',
      queryParameters: periodId != null
          ? <String, String>{'period_id': periodId}
          : null,
    );
    return parseListEnvelope(json, ContextualGuidanceItem.fromJson);
  }

  Future<LessonDetailItem> getLearningLesson(String lessonId) async {
    final json = await _client.getJson('/api/v1/learning/lessons/$lessonId');
    return parseSuccessEnvelope(
      json,
      (data) => LessonDetailItem.fromJson(_asMap(data)),
    );
  }

  Future<LearningProgressItem> recordLearningProgress({
    required String lessonId,
    LearningCompletionStatus completionStatus =
        LearningCompletionStatus.completed,
  }) async {
    final json = await _client.postJson(
      '/api/v1/learning/lessons/$lessonId/complete',
      body: <String, Object?>{
        'completion_status': serializeLearningCompletionStatus(
          completionStatus,
        ),
      },
    );
    return parseSuccessEnvelope(
      json,
      (data) => LearningProgressItem.fromJson(_asMap(data)),
    );
  }

  Future<List<LearningProgressItem>> listLearningProgress({
    int page = 1,
    int pageSize = 100,
  }) async {
    final json = await _client.getJson(
      '/api/v1/learning/progress',
      queryParameters: <String, String>{
        'page': '$page',
        'page_size': '$pageSize',
      },
    );
    return parseListEnvelope(json, LearningProgressItem.fromJson);
  }

  // Financial Health Check — Plan 022 Read-Only Explainable MVP
  Future<HealthCheckResult> getHealthCheck({
    String? periodId,
    String? asOfDate,
  }) async {
    final json = await _client.getJson(
      '/api/v1/intelligence/health-check',
      queryParameters: <String, String>{
        'period_id': ?periodId,
        'as_of_date': ?asOfDate,
      },
    );
    return parseSuccessEnvelope(
      json,
      (data) => HealthCheckResult.fromJson(_asMap(data)),
    );
  }
}
