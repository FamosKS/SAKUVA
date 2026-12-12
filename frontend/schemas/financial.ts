export type ApiSuccessEnvelope<T> = {
  success: true;
  message: string;
  data: T;
};

export type ApiErrorEnvelope = {
  success: false;
  message: string;
  error_code: string;
};

export type Profile = {
  id: string;
  display_name: string | null;
  education_level: string | null;
  age_group: string | null;
  created_at: string;
};

export type ProfileUpdate = {
  display_name?: string | null;
  education_level?: string | null;
  age_group?: string | null;
};

export type IdentityData = {
  id: string;
  role: string;
  profile: Profile;
};

export type IdentityEnvelope = ApiSuccessEnvelope<IdentityData>;
export type ProfileEnvelope = ApiSuccessEnvelope<Profile>;

export type ConsentType = "privacy_notice" | "guardian_acknowledgement";
export type ConsentStatus = "accepted" | "declined" | "revoked";

export type ConsentRecord = {
  id: string;
  consent_type: string;
  status: string;
  policy_version: string;
  recorded_at: string;
};

export type ConsentCreate = {
  consent_type: ConsentType;
  status: ConsentStatus;
  policy_version: string;
};

export type ConsentEnvelope = ApiSuccessEnvelope<ConsentRecord>;
export type ConsentListEnvelope = ApiSuccessEnvelope<ConsentRecord[]>;

export type PeriodStatus = "ACTIVE" | "CLOSED" | "ARCHIVED";

export type Period = {
  id: string;
  name: string;
  start_date: string;
  end_date: string;
  opening_balance: number;
  status: string;
};

export type PeriodCreate = {
  name: string;
  start_date: string;
  end_date: string;
  opening_balance: number;
};

export type PeriodUpdate = {
  name?: string;
  start_date?: string;
  end_date?: string;
  opening_balance?: number;
  status?: PeriodStatus;
};

export type PeriodEnvelope = ApiSuccessEnvelope<Period>;
export type PeriodListEnvelope = ApiSuccessEnvelope<Period[]>;

export type CategoryTransactionType = "INCOME" | "EXPENSE";

export type Category = {
  id: string;
  name: string;
  transaction_type: CategoryTransactionType;
  is_active: boolean;
  is_system?: boolean;
};

export type CategoryCreate = {
  name: string;
  transaction_type: CategoryTransactionType;
};

export type CategoryUpdate = {
  name?: string;
  transaction_type?: CategoryTransactionType;
  is_active?: boolean;
};

export type CategoryEnvelope = ApiSuccessEnvelope<Category>;
export type CategoryListEnvelope = ApiSuccessEnvelope<Category[]>;

export type IncomeTransaction = {
  id: string;
  period_id: string;
  category_id: string;
  amount: number;
  transaction_date: string;
  note: string | null;
  created_at: string;
};

export type TransactionCreate = {
  period_id: string;
  category_id: string;
  amount: number;
  transaction_date: string;
  note?: string | null;
};

export type TransactionUpdate = {
  period_id?: string;
  category_id?: string;
  amount?: number;
  transaction_date?: string;
  note?: string | null;
};

export type IncomeEnvelope = ApiSuccessEnvelope<IncomeTransaction>;
export type IncomeListEnvelope = ApiSuccessEnvelope<IncomeTransaction[]>;

export type ExpenseTransaction = {
  id: string;
  period_id: string;
  category_id: string;
  amount: number;
  transaction_date: string;
  note: string | null;
  entry_mode: string;
  created_at: string;
};

export type ExpenseCreate = {
  period_id: string;
  category_id: string;
  amount: number;
  transaction_date: string;
  description?: string | null;
  entry_mode?: string;
  template_id?: string | null;
};

export type ExpenseCreated = {
  transaction_id: string;
  amount: number;
  category: Category;
  transaction_date: string;
  entry_mode: string;
  created_at: string;
};

export type ExpenseEnvelope = ApiSuccessEnvelope<ExpenseTransaction>;
export type ExpenseListEnvelope = ApiSuccessEnvelope<ExpenseTransaction[]>;
export type ExpenseCreatedEnvelope = ApiSuccessEnvelope<ExpenseCreated>;

export type Template = {
  id: string;
  name: string;
  category_id: string;
  suggested_amount: number | null;
  last_used_at: string | null;
  use_count: number;
};

export type TemplateCreate = {
  name: string;
  category_id: string;
  suggested_amount?: number;
};

export type TemplateUpdate = {
  name?: string;
  category_id?: string;
  suggested_amount?: number;
};

export type TemplateEnvelope = ApiSuccessEnvelope<Template>;
export type TemplateListEnvelope = ApiSuccessEnvelope<Template[]>;

export type Budget = {
  id: string;
  period_id: string;
  category_id: string | null;
  budget_amount: number;
};

export type BudgetCreate = {
  period_id: string;
  category_id?: string | null;
  budget_amount: number;
};

export type BudgetUpdate = {
  period_id?: string;
  category_id?: string | null;
  budget_amount?: number;
};

export type ConfiguredBudgetStatus = {
  id: string;
  period_id: string;
  category_id: string | null;
  configured: true;
  budget_amount: number;
  actual_expense: number;
  utilization: number;
};

export type UnconfiguredBudgetStatus = {
  period_id: string;
  category_id: string | null;
  configured: false;
  budget_amount: null;
  actual_expense: number;
  utilization: null;
};

export type BudgetStatus = ConfiguredBudgetStatus | UnconfiguredBudgetStatus;

export type BudgetEnvelope = ApiSuccessEnvelope<Budget>;
export type BudgetListEnvelope = ApiSuccessEnvelope<BudgetStatus[]>;

export type TrackingStatus =
  | "COMPLETE"
  | "NO_SPENDING"
  | "DAILY_SUMMARY"
  | "INCOMPLETE"
  | "UNKNOWN";

export type DailySummary = {
  id: string;
  period_id: string;
  tracking_date: string;
  total_amount: number;
  note: string | null;
};

export type DailySummaryCreate = {
  period_id: string;
  total_amount: number;
  note?: string | null;
};

export type DailyTrackingUpdate = {
  status: TrackingStatus;
};

export type DailyDetailTracking = {
  tracking_date: string;
  status: "COMPLETE" | "NO_SPENDING";
  confirmed_at: string;
  detail_transaction_ids: string[];
};

export type DailySummaryTracking = {
  tracking_date: string;
  status: "DAILY_SUMMARY";
  confirmed_at: string;
  summary: DailySummary;
};

export type DailyUnconfirmedTracking = {
  tracking_date: string;
  status: "INCOMPLETE" | "UNKNOWN";
  confirmed_at: null;
};

export type DailyTracking =
  | DailyDetailTracking
  | DailySummaryTracking
  | DailyUnconfirmedTracking;

export type DailyTrackingEnvelope = ApiSuccessEnvelope<DailyTracking>;
export type DailySummaryEnvelope = ApiSuccessEnvelope<DailySummary>;

export type InsightStatus = "ACTIVE" | "RESOLVED" | "DISMISSED";
export type InsightStatusUpdateValue = "RESOLVED" | "DISMISSED";

export type Insight = {
  id: string;
  rule_id?: string | null;
  rule_key?: string;
  period_id: string;
  severity: string;
  status: InsightStatus;
  metric_snapshot: Record<string, unknown>;
  rule_version?: number | null;
  recommendation?: string | null;
  fingerprint?: string | null;
  generated_at: string;
};

export type BehaviorAnalysisRequest = {
  period_id: string;
};

export type InsightStatusUpdate = {
  status: InsightStatusUpdateValue;
};

export type InsightEnvelope = ApiSuccessEnvelope<Insight>;
export type InsightListEnvelope = ApiSuccessEnvelope<Insight[]>;

export type ForecastDataQuality = "HIGH" | "MEDIUM" | "LOW" | "INSUFFICIENT";
export type ForecastTrendStatus =
  | "INSUFFICIENT_HISTORY"
  | "NEW_BASELINE"
  | "INSUFFICIENT";

export type ForecastRunRequest = {
  period_id: string;
  as_of_date: string;
};

export type Forecast = {
  period_id: string;
  as_of_date: string;
  algorithm_version: string;
  data_quality: ForecastDataQuality;
  confirmed_days_current_window: number;
  confirmed_days_previous_window: number | null;
  trend_status: ForecastTrendStatus | null;
  current_ma7: number | null;
  previous_ma7: number | null;
  trend_change_percent: number | null;
  actual_expenses_to_date: number;
  remaining_days: number;
  projected_period_expenses: number | null;
  budget_total: number | null;
  projected_budget_variance: number | null;
  current_available_balance: number;
  projected_ending_balance: number | null;
  cash_runway_days: number | null;
  assumptions: string[];
  calculated_at: string;
};

export type ForecastEnvelope = ApiSuccessEnvelope<Forecast>;
export type ForecastListEnvelope = ApiSuccessEnvelope<Forecast[]>;

export type ActionTarget =
  | "BUDGETS"
  | "TRACKING"
  | "TRANSACTIONS"
  | "FORECAST"
  | "INSIGHTS"
  | "NONE";

export type GuidanceContextType = "BEHAVIOR_RULE" | "FORECAST_QUALITY";

export type LearningCompletionStatus = "read" | "completed";

export type LearningModule = {
  id: string;
  title: string;
  description: string | null;
  is_published: boolean;
  created_at: string;
};

export type GuidanceContextMapping = {
  id?: string;
  context_type: GuidanceContextType;
  context_key: string;
};

export type LessonDetail = {
  id: string;
  module_id: string;
  title: string;
  content: string;
  sequence_number: number;
  action_target: ActionTarget;
  context_mappings: GuidanceContextMapping[];
};

export type LearningProgress = {
  lesson_id: string;
  completion_status: LearningCompletionStatus;
  completed_at: string | null;
};

export type LearningProgressWrite = {
  completion_status: LearningCompletionStatus;
};

export type ContextualGuidanceMatch = {
  context_type: GuidanceContextType;
  context_key: string;
  reason: string;
};

export type ContextualGuidanceItem = {
  lesson_id: string;
  module_id: string;
  title: string;
  summary: string;
  matched_context: ContextualGuidanceMatch;
  action_target: ActionTarget;
  completion_status: LearningCompletionStatus | null;
};

export type LearningModuleListEnvelope = ApiSuccessEnvelope<LearningModule[]>;

export type ModuleLesson = {
  id: string;
  module_id: string;
  title: string;
  sequence_number: number;
  action_target: ActionTarget;
  completion_status: LearningCompletionStatus | null;
};

export type ModuleLessonListEnvelope = ApiSuccessEnvelope<ModuleLesson[]>;
export type LessonDetailEnvelope = ApiSuccessEnvelope<LessonDetail>;
export type LearningProgressEnvelope = ApiSuccessEnvelope<LearningProgress>;
export type LearningProgressListEnvelope = ApiSuccessEnvelope<
  LearningProgress[]
>;
export type ContextualGuidanceListEnvelope = ApiSuccessEnvelope<
  ContextualGuidanceItem[]
>;

export type HealthCheckReadinessStatus =
  | "UNKNOWN"
  | "INSUFFICIENT"
  | "LIMITED"
  | "SUFFICIENT";

export type HealthCheckIndicatorKey =
  | "FINANCIAL_CONSISTENCY"
  | "SPENDING_AWARENESS"
  | "BUDGET_DISCIPLINE"
  | "SAVING_HABIT"
  | "EMERGENCY_READINESS";

export type HealthCheckIndicatorStatus =
  | "EVALUATED"
  | "UNAVAILABLE"
  | "INSUFFICIENT_DATA"
  | "NOT_CONFIGURED"
  | "UNAVAILABLE_NO_INCOME_BASELINE"
  | "NO_EXPENSE_BASELINE";

export type HealthCheckActionTarget =
  | "TRACKING"
  | "BUDGETS"
  | "TRANSACTIONS"
  | "FORECAST"
  | "INSIGHTS"
  | "GUIDANCE"
  | "WHAT_IF"
  | "SCENARIO_LAB"
  | "NONE";

export type HealthCheckRecommendationPriority = "HIGH" | "MEDIUM" | "LOW";

export type HealthCheckScoreBand =
  | "Kebiasaan Terjaga Baik"
  | "Cukup Terarah"
  | "Perlu Penyesuaian Ringan"
  | "Fokus Membangun Dasar";

export type HealthCheckIndicator = {
  key: HealthCheckIndicatorKey;
  title: string;
  status: HealthCheckIndicatorStatus;
  score: number | null;
  effective_weight: number | null;
  metric_value: number | null;
  metric_unit: string;
  metric_label: string;
  explanation: string;
  formula_basis: string;
  limitations: string[];
};

export type HealthCheckRecommendation = {
  key: string;
  title: string;
  description: string;
  action_target: HealthCheckActionTarget;
  priority: HealthCheckRecommendationPriority;
};

export type HealthCheckResult = {
  algorithm_version: "HEALTH_CHECK_V1";
  as_of_date: string;
  period_id: string | null;
  period_name: string | null;
  evaluation_start_date: string | null;
  evaluation_end_date: string | null;
  readiness_status: HealthCheckReadinessStatus;
  confirmed_days: number;
  elapsed_days: number;
  detail_confirmed_days: number;
  summary_confirmed_days: number;
  unconfirmed_days: number;
  overall_score: number | null;
  score_band: HealthCheckScoreBand | null;
  score_suppressed: boolean;
  has_limitation_banner: boolean;
  suppression_reason: string | null;
  summary_explanation: string;
  indicators: HealthCheckIndicator[];
  limitations: string[];
  recommendations: HealthCheckRecommendation[];
};

export type HealthCheckEnvelope = ApiSuccessEnvelope<HealthCheckResult>;

export type DashboardSummary = {
  period_id: string | null;
  opening_balance: number | null;
  total_income: number;
  total_expense: number;
  available_balance: number;
  budget_status: BudgetStatus[];
  tracking_status: TrackingStatus;
};

export type CategoryExpenseTotal = {
  category_id: string;
  category_name: string;
  total_amount: number;
};

export type TrendPoint = {
  date: string;
  total_expense: number;
};

export type DashboardSummaryEnvelope = ApiSuccessEnvelope<DashboardSummary>;
export type CategoryExpenseListEnvelope = ApiSuccessEnvelope<
  CategoryExpenseTotal[]
>;
export type TrendPointListEnvelope = ApiSuccessEnvelope<TrendPoint[]>;

const TRACKING_STATUSES: ReadonlySet<string> = new Set([
  "COMPLETE",
  "NO_SPENDING",
  "DAILY_SUMMARY",
  "INCOMPLETE",
  "UNKNOWN",
]);

export function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function isNullableString(value: unknown): value is string | null {
  return typeof value === "string" || value === null;
}

function isNonNegativeSafeInteger(value: unknown): value is number {
  return typeof value === "number" && Number.isSafeInteger(value) && value >= 0;
}

function isPositiveSafeInteger(value: unknown): value is number {
  return typeof value === "number" && Number.isSafeInteger(value) && value >= 1;
}

function isSafeInteger(value: unknown): value is number {
  return typeof value === "number" && Number.isSafeInteger(value);
}

function isFiniteNonNegativeNumber(value: unknown): value is number {
  return typeof value === "number" && Number.isFinite(value) && value >= 0;
}

export function isApiErrorEnvelope(value: unknown): value is ApiErrorEnvelope {
  return (
    isRecord(value) &&
    value.success === false &&
    typeof value.message === "string" &&
    typeof value.error_code === "string"
  );
}

export function isSuccessEnvelope<T>(
  value: unknown,
  dataGuard: (data: unknown) => data is T,
): value is ApiSuccessEnvelope<T> {
  return (
    isRecord(value) &&
    value.success === true &&
    typeof value.message === "string" &&
    dataGuard(value.data)
  );
}

export function isListEnvelope<T>(
  value: unknown,
  itemGuard: (item: unknown) => item is T,
): value is ApiSuccessEnvelope<T[]> {
  return isSuccessEnvelope(
    value,
    (data): data is T[] => Array.isArray(data) && data.every(itemGuard),
  );
}

export function isProfile(value: unknown): value is Profile {
  return (
    isRecord(value) &&
    typeof value.id === "string" &&
    isNullableString(value.display_name) &&
    isNullableString(value.education_level) &&
    isNullableString(value.age_group) &&
    typeof value.created_at === "string"
  );
}

export function isIdentityEnvelope(value: unknown): value is IdentityEnvelope {
  return isSuccessEnvelope(
    value,
    (data): data is IdentityData =>
      isRecord(data) &&
      typeof data.id === "string" &&
      typeof data.role === "string" &&
      isProfile(data.profile),
  );
}

export function isProfileEnvelope(value: unknown): value is ProfileEnvelope {
  return isSuccessEnvelope(value, isProfile);
}

export function isConsentRecord(value: unknown): value is ConsentRecord {
  return (
    isRecord(value) &&
    typeof value.id === "string" &&
    typeof value.consent_type === "string" &&
    typeof value.status === "string" &&
    typeof value.policy_version === "string" &&
    typeof value.recorded_at === "string"
  );
}

export function isConsentEnvelope(value: unknown): value is ConsentEnvelope {
  return isSuccessEnvelope(value, isConsentRecord);
}

export function isConsentListEnvelope(
  value: unknown,
): value is ConsentListEnvelope {
  return isListEnvelope(value, isConsentRecord);
}

export function isPeriod(value: unknown): value is Period {
  return (
    isRecord(value) &&
    typeof value.id === "string" &&
    typeof value.name === "string" &&
    typeof value.start_date === "string" &&
    typeof value.end_date === "string" &&
    isSafeInteger(value.opening_balance) &&
    typeof value.status === "string"
  );
}

export function isPeriodEnvelope(value: unknown): value is PeriodEnvelope {
  return isSuccessEnvelope(value, isPeriod);
}

export function isPeriodListEnvelope(
  value: unknown,
): value is PeriodListEnvelope {
  return isListEnvelope(value, isPeriod);
}

export function isCategory(value: unknown): value is Category {
  return (
    isRecord(value) &&
    typeof value.id === "string" &&
    typeof value.name === "string" &&
    (value.transaction_type === "INCOME" ||
      value.transaction_type === "EXPENSE") &&
    typeof value.is_active === "boolean" &&
    (value.is_system === undefined || typeof value.is_system === "boolean")
  );
}

export function isCategoryEnvelope(value: unknown): value is CategoryEnvelope {
  return isSuccessEnvelope(value, isCategory);
}

export function isCategoryListEnvelope(
  value: unknown,
): value is CategoryListEnvelope {
  return isListEnvelope(value, isCategory);
}

export function isIncomeTransaction(value: unknown): value is IncomeTransaction {
  return (
    isRecord(value) &&
    typeof value.id === "string" &&
    typeof value.period_id === "string" &&
    typeof value.category_id === "string" &&
    isPositiveSafeInteger(value.amount) &&
    typeof value.transaction_date === "string" &&
    isNullableString(value.note) &&
    typeof value.created_at === "string"
  );
}

export function isIncomeEnvelope(value: unknown): value is IncomeEnvelope {
  return isSuccessEnvelope(value, isIncomeTransaction);
}

export function isIncomeListEnvelope(
  value: unknown,
): value is IncomeListEnvelope {
  return isListEnvelope(value, isIncomeTransaction);
}

export function isExpenseTransaction(
  value: unknown,
): value is ExpenseTransaction {
  return (
    isRecord(value) &&
    typeof value.id === "string" &&
    typeof value.period_id === "string" &&
    typeof value.category_id === "string" &&
    isPositiveSafeInteger(value.amount) &&
    typeof value.transaction_date === "string" &&
    isNullableString(value.note) &&
    typeof value.entry_mode === "string" &&
    typeof value.created_at === "string"
  );
}

export function isExpenseCreated(value: unknown): value is ExpenseCreated {
  return (
    isRecord(value) &&
    typeof value.transaction_id === "string" &&
    isPositiveSafeInteger(value.amount) &&
    isCategory(value.category) &&
    typeof value.transaction_date === "string" &&
    typeof value.entry_mode === "string" &&
    typeof value.created_at === "string"
  );
}

export function isExpenseEnvelope(value: unknown): value is ExpenseEnvelope {
  return isSuccessEnvelope(value, isExpenseTransaction);
}

export function isExpenseListEnvelope(
  value: unknown,
): value is ExpenseListEnvelope {
  return isListEnvelope(value, isExpenseTransaction);
}

export function isExpenseCreatedEnvelope(
  value: unknown,
): value is ExpenseCreatedEnvelope {
  return isSuccessEnvelope(value, isExpenseCreated);
}

export function isTemplate(value: unknown): value is Template {
  return (
    isRecord(value) &&
    typeof value.id === "string" &&
    typeof value.name === "string" &&
    typeof value.category_id === "string" &&
    (value.suggested_amount === null ||
      isPositiveSafeInteger(value.suggested_amount)) &&
    isNullableString(value.last_used_at) &&
    isNonNegativeSafeInteger(value.use_count)
  );
}

export function isTemplateEnvelope(value: unknown): value is TemplateEnvelope {
  return isSuccessEnvelope(value, isTemplate);
}

export function isTemplateListEnvelope(
  value: unknown,
): value is TemplateListEnvelope {
  return isListEnvelope(value, isTemplate);
}

export function isBudget(value: unknown): value is Budget {
  return (
    isRecord(value) &&
    typeof value.id === "string" &&
    typeof value.period_id === "string" &&
    isNullableString(value.category_id) &&
    isPositiveSafeInteger(value.budget_amount)
  );
}

export function isBudgetStatus(value: unknown): value is BudgetStatus {
  if (!isRecord(value)) {
    return false;
  }
  if (value.configured === true) {
    return (
      typeof value.id === "string" &&
      typeof value.period_id === "string" &&
      isNullableString(value.category_id) &&
      isPositiveSafeInteger(value.budget_amount) &&
      isNonNegativeSafeInteger(value.actual_expense) &&
      isFiniteNonNegativeNumber(value.utilization)
    );
  }
  if (value.configured === false) {
    return (
      typeof value.period_id === "string" &&
      isNullableString(value.category_id) &&
      value.budget_amount === null &&
      isNonNegativeSafeInteger(value.actual_expense) &&
      value.utilization === null
    );
  }
  return false;
}

export function isBudgetEnvelope(value: unknown): value is BudgetEnvelope {
  return isSuccessEnvelope(value, isBudget);
}

export function isBudgetListEnvelope(
  value: unknown,
): value is BudgetListEnvelope {
  return isListEnvelope(value, isBudgetStatus);
}

export function isTrackingStatus(value: unknown): value is TrackingStatus {
  return typeof value === "string" && TRACKING_STATUSES.has(value);
}

export function isDailySummary(value: unknown): value is DailySummary {
  return (
    isRecord(value) &&
    typeof value.id === "string" &&
    typeof value.period_id === "string" &&
    typeof value.tracking_date === "string" &&
    isPositiveSafeInteger(value.total_amount) &&
    isNullableString(value.note)
  );
}

export function isDailyTracking(value: unknown): value is DailyTracking {
  if (!isRecord(value) || typeof value.tracking_date !== "string") {
    return false;
  }
  if (value.status === "COMPLETE" || value.status === "NO_SPENDING") {
    return (
      typeof value.confirmed_at === "string" &&
      Array.isArray(value.detail_transaction_ids) &&
      value.detail_transaction_ids.every((id) => typeof id === "string")
    );
  }
  if (value.status === "DAILY_SUMMARY") {
    return (
      typeof value.confirmed_at === "string" && isDailySummary(value.summary)
    );
  }
  if (value.status === "INCOMPLETE" || value.status === "UNKNOWN") {
    return value.confirmed_at === null;
  }
  return false;
}

export function isDailyTrackingEnvelope(
  value: unknown,
): value is DailyTrackingEnvelope {
  return isSuccessEnvelope(value, isDailyTracking);
}

export function isDailySummaryEnvelope(
  value: unknown,
): value is DailySummaryEnvelope {
  return isSuccessEnvelope(value, isDailySummary);
}

export function isDashboardSummary(value: unknown): value is DashboardSummary {
  return (
    isRecord(value) &&
    isNullableString(value.period_id) &&
    (value.opening_balance === null || isSafeInteger(value.opening_balance)) &&
    isNonNegativeSafeInteger(value.total_income) &&
    isNonNegativeSafeInteger(value.total_expense) &&
    isSafeInteger(value.available_balance) &&
    Array.isArray(value.budget_status) &&
    value.budget_status.every(isBudgetStatus) &&
    isTrackingStatus(value.tracking_status)
  );
}

export function isDashboardSummaryEnvelope(
  value: unknown,
): value is DashboardSummaryEnvelope {
  return isSuccessEnvelope(value, isDashboardSummary);
}

export function isCategoryExpenseTotal(
  value: unknown,
): value is CategoryExpenseTotal {
  return (
    isRecord(value) &&
    typeof value.category_id === "string" &&
    typeof value.category_name === "string" &&
    isNonNegativeSafeInteger(value.total_amount)
  );
}

export function isCategoryExpenseListEnvelope(
  value: unknown,
): value is CategoryExpenseListEnvelope {
  return isListEnvelope(value, isCategoryExpenseTotal);
}

export function isTrendPoint(value: unknown): value is TrendPoint {
  return (
    isRecord(value) &&
    typeof value.date === "string" &&
    isNonNegativeSafeInteger(value.total_expense)
  );
}

export function isTrendPointListEnvelope(
  value: unknown,
): value is TrendPointListEnvelope {
  return isListEnvelope(value, isTrendPoint);
}

export function isInsight(value: unknown): value is Insight {
  return (
    isRecord(value) &&
    typeof value.id === "string" &&
    (value.rule_id === undefined || isNullableString(value.rule_id)) &&
    (value.rule_key === undefined || typeof value.rule_key === "string") &&
    typeof value.period_id === "string" &&
    typeof value.severity === "string" &&
    (value.status === "ACTIVE" ||
      value.status === "RESOLVED" ||
      value.status === "DISMISSED") &&
    isRecord(value.metric_snapshot) &&
    (value.rule_version === undefined ||
      value.rule_version === null ||
      isPositiveSafeInteger(value.rule_version)) &&
    (value.recommendation === undefined ||
      isNullableString(value.recommendation)) &&
    (value.fingerprint === undefined || isNullableString(value.fingerprint)) &&
    typeof value.generated_at === "string"
  );
}

export function isInsightEnvelope(value: unknown): value is InsightEnvelope {
  return isSuccessEnvelope(value, isInsight);
}

export function isInsightListEnvelope(
  value: unknown,
): value is InsightListEnvelope {
  return isListEnvelope(value, isInsight);
}

function isWindowDayCount(value: unknown): value is number {
  return isNonNegativeSafeInteger(value) && value <= 7;
}

function isNullableSafeInteger(value: unknown): value is number | null {
  return value === null || isSafeInteger(value);
}

function isNullableNonNegativeSafeInteger(
  value: unknown,
): value is number | null {
  return value === null || isNonNegativeSafeInteger(value);
}

function isNullableFiniteNumber(value: unknown): value is number | null {
  return (
    value === null || (typeof value === "number" && Number.isFinite(value))
  );
}

export function isForecastDataQuality(
  value: unknown,
): value is ForecastDataQuality {
  return (
    value === "HIGH" ||
    value === "MEDIUM" ||
    value === "LOW" ||
    value === "INSUFFICIENT"
  );
}

export function isForecastTrendStatus(
  value: unknown,
): value is ForecastTrendStatus {
  return (
    value === "INSUFFICIENT_HISTORY" ||
    value === "NEW_BASELINE" ||
    value === "INSUFFICIENT"
  );
}

export function isForecast(value: unknown): value is Forecast {
  return (
    isRecord(value) &&
    typeof value.period_id === "string" &&
    typeof value.as_of_date === "string" &&
    typeof value.algorithm_version === "string" &&
    isForecastDataQuality(value.data_quality) &&
    isWindowDayCount(value.confirmed_days_current_window) &&
    (value.confirmed_days_previous_window === null ||
      isWindowDayCount(value.confirmed_days_previous_window)) &&
    (value.trend_status === null ||
      isForecastTrendStatus(value.trend_status)) &&
    isNullableNonNegativeSafeInteger(value.current_ma7) &&
    isNullableNonNegativeSafeInteger(value.previous_ma7) &&
    isNullableFiniteNumber(value.trend_change_percent) &&
    isNonNegativeSafeInteger(value.actual_expenses_to_date) &&
    isNonNegativeSafeInteger(value.remaining_days) &&
    isNullableNonNegativeSafeInteger(value.projected_period_expenses) &&
    isNullableNonNegativeSafeInteger(value.budget_total) &&
    isNullableSafeInteger(value.projected_budget_variance) &&
    isSafeInteger(value.current_available_balance) &&
    isNullableSafeInteger(value.projected_ending_balance) &&
    (value.cash_runway_days === null ||
      (typeof value.cash_runway_days === "number" &&
        Number.isFinite(value.cash_runway_days) &&
        value.cash_runway_days >= 0)) &&
    Array.isArray(value.assumptions) &&
    value.assumptions.every((item) => typeof item === "string") &&
    typeof value.calculated_at === "string"
  );
}

export function isForecastEnvelope(value: unknown): value is ForecastEnvelope {
  return isSuccessEnvelope(value, isForecast);
}

export function isForecastListEnvelope(
  value: unknown,
): value is ForecastListEnvelope {
  return isListEnvelope(value, isForecast);
}

const ALLOWED_ACTION_TARGETS: ReadonlySet<string> = new Set([
  "BUDGETS",
  "TRACKING",
  "TRANSACTIONS",
  "FORECAST",
  "INSIGHTS",
  "NONE",
]);

const ALLOWED_BEHAVIOR_CONTEXT_KEYS: ReadonlySet<string> = new Set([
  "BUDGET_EXCEEDED",
  "HIGH_SPENDING_PACE",
  "CATEGORY_SPENDING_SPIKE",
]);

const ALLOWED_FORECAST_CONTEXT_KEYS: ReadonlySet<string> = new Set([
  "INSUFFICIENT",
  "LOW",
  "OVER_BUDGET_PROJECTION",
]);

export function isActionTarget(value: unknown): value is ActionTarget {
  return typeof value === "string" && ALLOWED_ACTION_TARGETS.has(value);
}

export function isGuidanceContextType(
  value: unknown,
): value is GuidanceContextType {
  return value === "BEHAVIOR_RULE" || value === "FORECAST_QUALITY";
}

function isAllowedContextKey(
  contextType: GuidanceContextType,
  contextKey: unknown,
): contextKey is string {
  if (typeof contextKey !== "string") {
    return false;
  }
  return contextType === "BEHAVIOR_RULE"
    ? ALLOWED_BEHAVIOR_CONTEXT_KEYS.has(contextKey)
    : ALLOWED_FORECAST_CONTEXT_KEYS.has(contextKey);
}

export function isLearningCompletionStatus(
  value: unknown,
): value is LearningCompletionStatus {
  return value === "read" || value === "completed";
}

export function isLearningModule(value: unknown): value is LearningModule {
  return (
    isRecord(value) &&
    typeof value.id === "string" &&
    typeof value.title === "string" &&
    isNullableString(value.description) &&
    typeof value.is_published === "boolean" &&
    typeof value.created_at === "string"
  );
}

export function isLearningModuleListEnvelope(
  value: unknown,
): value is LearningModuleListEnvelope {
  return isListEnvelope(value, isLearningModule);
}

export function isGuidanceContextMapping(
  value: unknown,
): value is GuidanceContextMapping {
  return (
    isRecord(value) &&
    (value.id === undefined || typeof value.id === "string") &&
    isGuidanceContextType(value.context_type) &&
    isAllowedContextKey(value.context_type, value.context_key)
  );
}

export function isLessonDetail(value: unknown): value is LessonDetail {
  return (
    isRecord(value) &&
    !("quiz_questions" in value) &&
    typeof value.id === "string" &&
    typeof value.module_id === "string" &&
    typeof value.title === "string" &&
    typeof value.content === "string" &&
    isPositiveSafeInteger(value.sequence_number) &&
    isActionTarget(value.action_target) &&
    Array.isArray(value.context_mappings) &&
    value.context_mappings.every(isGuidanceContextMapping)
  );
}

export function isLessonDetailEnvelope(
  value: unknown,
): value is LessonDetailEnvelope {
  return isSuccessEnvelope(value, isLessonDetail);
}

export function isLearningProgress(value: unknown): value is LearningProgress {
  return (
    isRecord(value) &&
    typeof value.lesson_id === "string" &&
    isLearningCompletionStatus(value.completion_status) &&
    isNullableString(value.completed_at)
  );
}

export function isLearningProgressEnvelope(
  value: unknown,
): value is LearningProgressEnvelope {
  return isSuccessEnvelope(value, isLearningProgress);
}

export function isLearningProgressListEnvelope(
  value: unknown,
): value is LearningProgressListEnvelope {
  return isListEnvelope(value, isLearningProgress);
}

export function isContextualGuidanceMatch(
  value: unknown,
): value is ContextualGuidanceMatch {
  return (
    isRecord(value) &&
    isGuidanceContextType(value.context_type) &&
    isAllowedContextKey(value.context_type, value.context_key) &&
    typeof value.reason === "string" &&
    value.reason.trim().length > 0
  );
}

export function isContextualGuidanceItem(
  value: unknown,
): value is ContextualGuidanceItem {
  return (
    isRecord(value) &&
    typeof value.lesson_id === "string" &&
    typeof value.module_id === "string" &&
    typeof value.title === "string" &&
    typeof value.summary === "string" &&
    isContextualGuidanceMatch(value.matched_context) &&
    isActionTarget(value.action_target) &&
    (value.completion_status === null ||
      isLearningCompletionStatus(value.completion_status))
  );
}

export function isContextualGuidanceListEnvelope(
  value: unknown,
): value is ContextualGuidanceListEnvelope {
  return isListEnvelope(value, isContextualGuidanceItem);
}

export function isModuleLesson(value: unknown): value is ModuleLesson {
  return (
    isRecord(value) &&
    typeof value.id === "string" &&
    typeof value.module_id === "string" &&
    typeof value.title === "string" &&
    isPositiveSafeInteger(value.sequence_number) &&
    isActionTarget(value.action_target) &&
    (value.completion_status === null ||
      isLearningCompletionStatus(value.completion_status))
  );
}

export function isModuleLessonListEnvelope(
  value: unknown,
): value is ModuleLessonListEnvelope {
  return isListEnvelope(value, isModuleLesson);
}

const HEALTH_CHECK_READINESS_STATUSES: ReadonlySet<string> = new Set([
  "UNKNOWN",
  "INSUFFICIENT",
  "LIMITED",
  "SUFFICIENT",
]);

const HEALTH_CHECK_INDICATOR_KEYS: ReadonlySet<string> = new Set([
  "FINANCIAL_CONSISTENCY",
  "SPENDING_AWARENESS",
  "BUDGET_DISCIPLINE",
  "SAVING_HABIT",
  "EMERGENCY_READINESS",
]);

const HEALTH_CHECK_INDICATOR_STATUSES: ReadonlySet<string> = new Set([
  "EVALUATED",
  "UNAVAILABLE",
  "INSUFFICIENT_DATA",
  "NOT_CONFIGURED",
  "UNAVAILABLE_NO_INCOME_BASELINE",
  "NO_EXPENSE_BASELINE",
]);

const HEALTH_CHECK_ACTION_TARGETS: ReadonlySet<string> = new Set([
  "TRACKING",
  "BUDGETS",
  "TRANSACTIONS",
  "FORECAST",
  "INSIGHTS",
  "GUIDANCE",
  "WHAT_IF",
  "SCENARIO_LAB",
  "NONE",
]);

const HEALTH_CHECK_PRIORITIES: ReadonlySet<string> = new Set([
  "HIGH",
  "MEDIUM",
  "LOW",
]);

const HEALTH_CHECK_SCORE_BANDS: ReadonlySet<string> = new Set([
  "Kebiasaan Terjaga Baik",
  "Cukup Terarah",
  "Perlu Penyesuaian Ringan",
  "Fokus Membangun Dasar",
]);

function isNullableScoreInt(value: unknown): value is number | null {
  return (
    value === null ||
    (typeof value === "number" &&
      Number.isSafeInteger(value) &&
      value >= 0 &&
      value <= 100)
  );
}

function isStringArray(value: unknown): value is string[] {
  return (
    Array.isArray(value) && value.every((item) => typeof item === "string")
  );
}

export function isHealthCheckIndicator(
  value: unknown,
): value is HealthCheckIndicator {
  return (
    isRecord(value) &&
    typeof value.key === "string" &&
    HEALTH_CHECK_INDICATOR_KEYS.has(value.key) &&
    typeof value.title === "string" &&
    typeof value.status === "string" &&
    HEALTH_CHECK_INDICATOR_STATUSES.has(value.status) &&
    isNullableScoreInt(value.score) &&
    isNullableFiniteNumber(value.effective_weight) &&
    isNullableFiniteNumber(value.metric_value) &&
    typeof value.metric_unit === "string" &&
    typeof value.metric_label === "string" &&
    typeof value.explanation === "string" &&
    typeof value.formula_basis === "string" &&
    isStringArray(value.limitations)
  );
}

export function isHealthCheckRecommendation(
  value: unknown,
): value is HealthCheckRecommendation {
  return (
    isRecord(value) &&
    typeof value.key === "string" &&
    typeof value.title === "string" &&
    typeof value.description === "string" &&
    typeof value.action_target === "string" &&
    HEALTH_CHECK_ACTION_TARGETS.has(value.action_target) &&
    typeof value.priority === "string" &&
    HEALTH_CHECK_PRIORITIES.has(value.priority)
  );
}

export function isHealthCheckResult(
  value: unknown,
): value is HealthCheckResult {
  if (
    !isRecord(value) ||
    value.algorithm_version !== "HEALTH_CHECK_V1" ||
    typeof value.as_of_date !== "string" ||
    !isNullableString(value.period_id) ||
    !isNullableString(value.period_name) ||
    !isNullableString(value.evaluation_start_date) ||
    !isNullableString(value.evaluation_end_date) ||
    typeof value.readiness_status !== "string" ||
    !HEALTH_CHECK_READINESS_STATUSES.has(value.readiness_status) ||
    !isNonNegativeSafeInteger(value.confirmed_days) ||
    !isNonNegativeSafeInteger(value.elapsed_days) ||
    !isNonNegativeSafeInteger(value.detail_confirmed_days) ||
    !isNonNegativeSafeInteger(value.summary_confirmed_days) ||
    !isNonNegativeSafeInteger(value.unconfirmed_days) ||
    !isNullableScoreInt(value.overall_score) ||
    (value.score_band !== null &&
      (typeof value.score_band !== "string" ||
        !HEALTH_CHECK_SCORE_BANDS.has(value.score_band))) ||
    typeof value.score_suppressed !== "boolean" ||
    typeof value.has_limitation_banner !== "boolean" ||
    !isNullableString(value.suppression_reason) ||
    typeof value.summary_explanation !== "string" ||
    !Array.isArray(value.indicators) ||
    !value.indicators.every(isHealthCheckIndicator) ||
    !isStringArray(value.limitations) ||
    !Array.isArray(value.recommendations) ||
    !value.recommendations.every(isHealthCheckRecommendation)
  ) {
    return false;
  }

  const mustSuppress =
    value.readiness_status === "UNKNOWN" ||
    value.readiness_status === "INSUFFICIENT";
  if (mustSuppress && !value.score_suppressed) {
    return false;
  }
  if (value.score_suppressed) {
    return value.overall_score === null && value.score_band === null;
  }
  return value.overall_score !== null && value.score_band !== null;
}

export function isHealthCheckEnvelope(
  value: unknown,
): value is HealthCheckEnvelope {
  return isSuccessEnvelope(value, isHealthCheckResult);
}
