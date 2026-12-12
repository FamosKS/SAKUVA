import {
  FastApiError,
  ProfileNotFoundApiError,
  createServerFastApiClient,
} from "../api/client";
import { AuthenticationRequiredError } from "../auth/guards";
import {
  isBudgetEnvelope,
  isBudgetListEnvelope,
  isCategoryEnvelope,
  isCategoryExpenseListEnvelope,
  isCategoryListEnvelope,
  isConsentEnvelope,
  isConsentListEnvelope,
  isContextualGuidanceListEnvelope,
  isDailySummaryEnvelope,
  isDailyTrackingEnvelope,
  isDashboardSummaryEnvelope,
  isExpenseCreatedEnvelope,
  isExpenseEnvelope,
  isExpenseListEnvelope,
  isForecastEnvelope,
  isForecastListEnvelope,
  isHealthCheckEnvelope,
  isIncomeEnvelope,
  isIncomeListEnvelope,
  isInsightEnvelope,
  isInsightListEnvelope,
  isLearningModuleListEnvelope,
  isLearningProgressEnvelope,
  isLearningProgressListEnvelope,
  isLessonDetailEnvelope,
  isModuleLessonListEnvelope,
  isPeriodEnvelope,
  isPeriodListEnvelope,
  isProfileEnvelope,
  isTemplateEnvelope,
  isTemplateListEnvelope,
  isTrendPointListEnvelope,
  type Budget,
  type BudgetCreate,
  type BudgetStatus,
  type BudgetUpdate,
  type Category,
  type CategoryCreate,
  type CategoryExpenseTotal,
  type CategoryUpdate,
  type ConsentCreate,
  type ConsentRecord,
  type ContextualGuidanceItem,
  type DailySummary,
  type DailySummaryCreate,
  type DailyTracking,
  type DailyTrackingUpdate,
  type DashboardSummary,
  type ExpenseCreate,
  type ExpenseCreated,
  type ExpenseTransaction,
  type Forecast,
  type ForecastRunRequest,
  type HealthCheckResult,
  type IncomeTransaction,
  type Insight,
  type InsightStatusUpdate,
  type LearningModule,
  type LearningProgress,
  type LearningProgressWrite,
  type LessonDetail,
  type ModuleLesson,
  type Period,
  type PeriodCreate,
  type PeriodUpdate,
  type Profile,
  type ProfileUpdate,
  type Template,
  type TemplateCreate,
  type TemplateUpdate,
  type TransactionCreate,
  type TransactionUpdate,
  type TrendPoint,
} from "../../schemas/financial";
import {
  CONSENT_PAGE_SIZE,
  MAX_CONSENT_PAGES,
  evaluateConsentGate,
  evaluateConsentGateFailClosed,
  isUnder18AgeGroup,
  isValidConsentRecordData,
  type ConsentGateStatus,
} from "./consent";

export type ServerFastApiClient = ReturnType<typeof createServerFastApiClient>;

export type TransactionListFilters = {
  periodId?: string;
  startDate?: string;
  endDate?: string;
  page?: number;
  pageSize?: number;
};

export type DashboardRangeFilters = {
  periodId?: string;
  startDate?: string;
  endDate?: string;
};

export type InsightListFilters = {
  periodId?: string;
  page?: number;
  pageSize?: number;
};

export function createPortalApi(client: ServerFastApiClient) {
  return {
    // Non-paginated profile & identity endpoints
    async getProfile(): Promise<Profile> {
      const response = await client.get("/api/v1/profile", {
        validate: isProfileEnvelope,
      });
      return response.data;
    },

    async updateProfile(payload: ProfileUpdate): Promise<Profile> {
      const response = await client.put("/api/v1/profile", payload, {
        validate: isProfileEnvelope,
      });
      return response.data;
    },

    // Paginated consent endpoints (backend sorts recorded_at DESC, id DESC)
    async listConsents(
      page = 1,
      pageSize = CONSENT_PAGE_SIZE,
    ): Promise<ConsentRecord[]> {
      const response = await client.get("/api/v1/consents", {
        query: { page, page_size: pageSize },
        validate: isConsentListEnvelope,
      });
      return response.data;
    },

    async recordConsent(payload: ConsentCreate): Promise<ConsentRecord> {
      const response = await client.post("/api/v1/consents", payload, {
        validate: isConsentEnvelope,
      });
      return response.data;
    },

    // Periods
    async listPeriods(): Promise<Period[]> {
      const response = await client.get("/api/v1/periods", {
        query: { page: 1, page_size: 100 },
        validate: isPeriodListEnvelope,
      });
      return response.data;
    },

    async createPeriod(payload: PeriodCreate): Promise<Period> {
      const response = await client.post("/api/v1/periods", payload, {
        validate: isPeriodEnvelope,
      });
      return response.data;
    },

    async updatePeriod(periodId: string, payload: PeriodUpdate): Promise<Period> {
      const response = await client.put(`/api/v1/periods/${periodId}`, payload, {
        validate: isPeriodEnvelope,
      });
      return response.data;
    },

    async deletePeriod(periodId: string): Promise<void> {
      await client.delete(`/api/v1/periods/${periodId}`);
    },

    // Categories
    async listCategories(): Promise<Category[]> {
      const response = await client.get("/api/v1/categories", {
        query: { page: 1, page_size: 100 },
        validate: isCategoryListEnvelope,
      });
      return response.data;
    },

    async createCategory(payload: CategoryCreate): Promise<Category> {
      const response = await client.post("/api/v1/categories", payload, {
        validate: isCategoryEnvelope,
      });
      return response.data;
    },

    async updateCategory(
      categoryId: string,
      payload: CategoryUpdate,
    ): Promise<Category> {
      const response = await client.put(
        `/api/v1/categories/${categoryId}`,
        payload,
        { validate: isCategoryEnvelope },
      );
      return response.data;
    },

    async deleteCategory(categoryId: string): Promise<void> {
      await client.delete(`/api/v1/categories/${categoryId}`);
    },

    // Incomes
    async listIncomes(
      filters: TransactionListFilters = {},
    ): Promise<IncomeTransaction[]> {
      const response = await client.get("/api/v1/incomes", {
        query: {
          page: filters.page ?? 1,
          page_size: filters.pageSize ?? 20,
          period_id: filters.periodId,
          start_date: filters.startDate,
          end_date: filters.endDate,
        },
        validate: isIncomeListEnvelope,
      });
      return response.data;
    },

    async createIncome(payload: TransactionCreate): Promise<IncomeTransaction> {
      const response = await client.post("/api/v1/incomes", payload, {
        validate: isIncomeEnvelope,
      });
      return response.data;
    },

    async updateIncome(
      incomeId: string,
      payload: TransactionUpdate,
    ): Promise<IncomeTransaction> {
      const response = await client.put(`/api/v1/incomes/${incomeId}`, payload, {
        validate: isIncomeEnvelope,
      });
      return response.data;
    },

    async deleteIncome(incomeId: string): Promise<void> {
      await client.delete(`/api/v1/incomes/${incomeId}`);
    },

    // Expenses
    async listExpenses(
      filters: TransactionListFilters = {},
    ): Promise<ExpenseTransaction[]> {
      const response = await client.get("/api/v1/expenses", {
        query: {
          page: filters.page ?? 1,
          page_size: filters.pageSize ?? 20,
          period_id: filters.periodId,
          start_date: filters.startDate,
          end_date: filters.endDate,
        },
        validate: isExpenseListEnvelope,
      });
      return response.data;
    },

    async createExpense(payload: ExpenseCreate): Promise<ExpenseCreated> {
      const response = await client.post("/api/v1/expenses", payload, {
        validate: isExpenseCreatedEnvelope,
      });
      return response.data;
    },

    async updateExpense(
      expenseId: string,
      payload: TransactionUpdate,
    ): Promise<ExpenseTransaction> {
      const response = await client.put(
        `/api/v1/expenses/${expenseId}`,
        payload,
        { validate: isExpenseEnvelope },
      );
      return response.data;
    },

    async deleteExpense(expenseId: string): Promise<void> {
      await client.delete(`/api/v1/expenses/${expenseId}`);
    },

    // Templates
    async listTemplates(): Promise<Template[]> {
      const response = await client.get("/api/v1/transaction-templates", {
        query: { page: 1, page_size: 100 },
        validate: isTemplateListEnvelope,
      });
      return response.data;
    },

    async listTemplateSuggestions(): Promise<Template[]> {
      const response = await client.get(
        "/api/v1/transaction-templates/suggestions",
        {
          query: { page: 1, page_size: 20 },
          validate: isTemplateListEnvelope,
        },
      );
      return response.data;
    },

    async createTemplate(payload: TemplateCreate): Promise<Template> {
      const response = await client.post(
        "/api/v1/transaction-templates",
        payload,
        { validate: isTemplateEnvelope },
      );
      return response.data;
    },

    async updateTemplate(
      templateId: string,
      payload: TemplateUpdate,
    ): Promise<Template> {
      const response = await client.patch(
        `/api/v1/transaction-templates/${templateId}`,
        payload,
        { validate: isTemplateEnvelope },
      );
      return response.data;
    },

    async deleteTemplate(templateId: string): Promise<void> {
      await client.delete(`/api/v1/transaction-templates/${templateId}`);
    },

    // Budgets
    async listBudgets(periodId?: string): Promise<BudgetStatus[]> {
      const response = await client.get("/api/v1/budgets", {
        query: {
          page: 1,
          page_size: 100,
          period_id: periodId,
        },
        validate: isBudgetListEnvelope,
      });
      return response.data;
    },

    async createBudget(payload: BudgetCreate): Promise<Budget> {
      const response = await client.post("/api/v1/budgets", payload, {
        validate: isBudgetEnvelope,
      });
      return response.data;
    },

    async updateBudget(budgetId: string, payload: BudgetUpdate): Promise<Budget> {
      const response = await client.put(`/api/v1/budgets/${budgetId}`, payload, {
        validate: isBudgetEnvelope,
      });
      return response.data;
    },

    async deleteBudget(budgetId: string): Promise<void> {
      await client.delete(`/api/v1/budgets/${budgetId}`);
    },

    // Dashboard (summary is NOT paginated; categories & trends are paginated)
    async getDashboardSummary(periodId?: string): Promise<DashboardSummary> {
      const response = await client.get("/api/v1/dashboard/summary", {
        ...(periodId ? { query: { period_id: periodId } } : {}),
        validate: isDashboardSummaryEnvelope,
      });
      return response.data;
    },

    async listDashboardCategories(
      filters: DashboardRangeFilters = {},
    ): Promise<CategoryExpenseTotal[]> {
      const response = await client.get("/api/v1/dashboard/categories", {
        query: {
          page: 1,
          page_size: 100,
          period_id: filters.periodId,
          start_date: filters.startDate,
          end_date: filters.endDate,
        },
        validate: isCategoryExpenseListEnvelope,
      });
      return response.data;
    },

    async listDashboardTrends(
      filters: DashboardRangeFilters = {},
    ): Promise<TrendPoint[]> {
      const response = await client.get("/api/v1/dashboard/trends", {
        query: {
          page: 1,
          page_size: 100,
          period_id: filters.periodId,
          start_date: filters.startDate,
          end_date: filters.endDate,
        },
        validate: isTrendPointListEnvelope,
      });
      return response.data;
    },

    // Daily Tracking & Daily Summary (F3-01, NOT paginated)
    async getDailyTracking(trackingDate: string): Promise<DailyTracking> {
      const response = await client.get(
        `/api/v1/tracking/days/${trackingDate}`,
        { validate: isDailyTrackingEnvelope },
      );
      return response.data;
    },

    async updateDailyTracking(
      trackingDate: string,
      payload: DailyTrackingUpdate,
    ): Promise<DailyTracking> {
      const response = await client.put(
        `/api/v1/tracking/days/${trackingDate}`,
        payload,
        { validate: isDailyTrackingEnvelope },
      );
      return response.data;
    },

    async createDailySummary(
      trackingDate: string,
      payload: DailySummaryCreate,
    ): Promise<DailySummary> {
      const response = await client.post(
        `/api/v1/tracking/days/${trackingDate}/summary`,
        payload,
        { validate: isDailySummaryEnvelope },
      );
      return response.data;
    },

    // Behavior Intelligence Engine (Ritme Saku — F3-02)
    async analyzeBehavior(periodId: string): Promise<Insight[]> {
      const response = await client.post(
        "/api/v1/intelligence/behavior/analyze",
        { period_id: periodId },
        { validate: isInsightListEnvelope },
      );
      return response.data;
    },

    async listInsights(filters: InsightListFilters = {}): Promise<Insight[]> {
      const response = await client.get(
        "/api/v1/intelligence/behavior/insights",
        {
          query: {
            period_id: filters.periodId,
            page: filters.page ?? 1,
            page_size: filters.pageSize ?? 50,
          },
          validate: isInsightListEnvelope,
        },
      );
      return response.data;
    },

    async updateInsightStatus(
      insightId: string,
      payload: InsightStatusUpdate,
    ): Promise<Insight> {
      const response = await client.patch(
        `/api/v1/intelligence/behavior/insights/${insightId}`,
        payload,
        { validate: isInsightEnvelope },
      );
      return response.data;
    },

    // Predictive Cashflow & Budget Forecasting (Prediksi Saku — F4-01 / F4-02)
    async runForecast(payload: ForecastRunRequest): Promise<Forecast> {
      const response = await client.post("/api/v1/forecast/run", payload, {
        validate: isForecastEnvelope,
      });
      return response.data;
    },

    async getLatestForecast(periodId?: string): Promise<Forecast> {
      const response = await client.get("/api/v1/forecast/latest", {
        query: periodId ? { period_id: periodId } : undefined,
        validate: isForecastEnvelope,
      });
      return response.data;
    },

    async listForecastHistory(
      filters: TransactionListFilters = {},
    ): Promise<Forecast[]> {
      const response = await client.get("/api/v1/forecast/history", {
        query: {
          page: filters.page ?? 1,
          page_size: filters.pageSize ?? 20,
          period_id: filters.periodId,
          start_date: filters.startDate,
          end_date: filters.endDate,
        },
        validate: isForecastListEnvelope,
      });
      return response.data;
    },

    async getForecastTrends(
      filters: TransactionListFilters = {},
    ): Promise<Forecast[]> {
      const response = await client.get("/api/v1/forecast/trends", {
        query: {
          page: filters.page ?? 1,
          page_size: filters.pageSize ?? 20,
          period_id: filters.periodId,
          start_date: filters.startDate,
          end_date: filters.endDate,
        },
        validate: isForecastListEnvelope,
      });
      return response.data;
    },

    // Contextual Financial Guidance (Panduan Saku — F5-01)
    async listLearningModules(
      page = 1,
      pageSize = 50,
    ): Promise<LearningModule[]> {
      const response = await client.get("/api/v1/learning/modules", {
        query: { page, page_size: pageSize },
        validate: isLearningModuleListEnvelope,
      });
      return response.data;
    },

    async listModuleLessons(moduleId: string): Promise<ModuleLesson[]> {
      const response = await client.get(
        `/api/v1/learning/modules/${moduleId}/lessons`,
        {
          validate: isModuleLessonListEnvelope,
        },
      );
      return response.data;
    },

    async getContextualGuidance(
      periodId?: string,
    ): Promise<ContextualGuidanceItem[]> {
      const response = await client.get("/api/v1/learning/contextual", {
        ...(periodId ? { query: { period_id: periodId } } : {}),
        validate: isContextualGuidanceListEnvelope,
      });
      return response.data;
    },

    async getLearningLesson(lessonId: string): Promise<LessonDetail> {
      const response = await client.get(`/api/v1/learning/lessons/${lessonId}`, {
        validate: isLessonDetailEnvelope,
      });
      return response.data;
    },

    async recordLearningProgress(
      lessonId: string,
      payload: LearningProgressWrite = { completion_status: "completed" },
    ): Promise<LearningProgress> {
      const response = await client.post(
        `/api/v1/learning/lessons/${lessonId}/complete`,
        payload,
        { validate: isLearningProgressEnvelope },
      );
      return response.data;
    },

    async listLearningProgress(
      page = 1,
      pageSize = 100,
    ): Promise<LearningProgress[]> {
      const response = await client.get("/api/v1/learning/progress", {
        query: { page, page_size: pageSize },
        validate: isLearningProgressListEnvelope,
      });
      return response.data;
    },

    // Financial Health Check — Plan 022 Read-Only Explainable MVP
    async getHealthCheck(
      filters: { periodId?: string; asOfDate?: string } = {},
    ): Promise<HealthCheckResult> {
      const response = await client.get("/api/v1/intelligence/health-check", {
        query: {
          period_id: filters.periodId,
          as_of_date: filters.asOfDate,
        },
        validate: isHealthCheckEnvelope,
      });
      return response.data;
    },
  };
}

export type PortalApi = ReturnType<typeof createPortalApi>;

export type LoadedConsentGate = {
  profile: Profile | null;
  consents: ConsentRecord[];
  gate: ConsentGateStatus;
};

/**
 * Loads profile and page 1 of consent history concurrently (continuing
 * sequential pagination up to max 5 pages of 100 when required consents remain
 * unresolved) and evaluates the fail-closed consent gate without JS timestamp
 * re-sorting.
 */
export async function loadConsentGateForApi(
  api: PortalApi,
): Promise<LoadedConsentGate> {
  const [profileOutcome, firstConsentsOutcome] = await Promise.allSettled([
    api.getProfile(),
    api.listConsents(1, CONSENT_PAGE_SIZE),
  ]);

  let profile: Profile | null = null;
  if (profileOutcome.status === "fulfilled") {
    profile = profileOutcome.value;
  } else {
    const error = profileOutcome.reason;
    if (error instanceof ProfileNotFoundApiError) {
      profile = null;
    } else if (
      error instanceof FastApiError &&
      error.errorCode === "INVALID_RESPONSE"
    ) {
      return {
        profile: null,
        consents: [],
        gate: evaluateConsentGateFailClosed("invalid_data", null),
      };
    } else {
      return {
        profile: null,
        consents: [],
        gate: evaluateConsentGateFailClosed("api_error", null),
      };
    }
  }

  const requiresGuardian = isUnder18AgeGroup(profile?.age_group);
  const collected: ConsentRecord[] = [];
  const seenTypes = new Set<string>();
  let truncated = false;

  const processBatch = (
    batch: ConsentRecord[],
    page: number,
  ): { stop: boolean; invalid: boolean } => {
    for (const record of batch) {
      if (!isValidConsentRecordData(record)) {
        return { stop: true, invalid: true };
      }
      collected.push(record);
      seenTypes.add(record.consent_type.trim().toLowerCase());
    }

    const resolvedRequired =
      seenTypes.has("privacy_notice") &&
      (!requiresGuardian || seenTypes.has("guardian_acknowledgement"));

    if (batch.length < CONSENT_PAGE_SIZE || resolvedRequired) {
      return { stop: true, invalid: false };
    }

    if (page === MAX_CONSENT_PAGES) {
      truncated = true;
    }
    return { stop: false, invalid: false };
  };

  if (firstConsentsOutcome.status === "rejected") {
    const error = firstConsentsOutcome.reason;
    const reason =
      error instanceof FastApiError && error.errorCode === "INVALID_RESPONSE"
        ? "invalid_data"
        : "api_error";
    return {
      profile,
      consents: collected,
      gate: evaluateConsentGateFailClosed(reason, profile),
    };
  }

  const firstResult = processBatch(firstConsentsOutcome.value, 1);
  if (firstResult.invalid) {
    return {
      profile,
      consents: collected,
      gate: evaluateConsentGateFailClosed("invalid_data", profile),
    };
  }

  if (!firstResult.stop) {
    try {
      for (let page = 2; page <= MAX_CONSENT_PAGES; page += 1) {
        const batch = await api.listConsents(page, CONSENT_PAGE_SIZE);
        const pageResult = processBatch(batch, page);
        if (pageResult.invalid) {
          return {
            profile,
            consents: collected,
            gate: evaluateConsentGateFailClosed("invalid_data", profile),
          };
        }
        if (pageResult.stop) {
          break;
        }
      }
    } catch (error) {
      const reason =
        error instanceof FastApiError && error.errorCode === "INVALID_RESPONSE"
          ? "invalid_data"
          : "api_error";
      return {
        profile,
        consents: collected,
        gate: evaluateConsentGateFailClosed(reason, profile),
      };
    }
  }

  return {
    profile,
    consents: collected,
    gate: evaluateConsentGate(profile, collected, { truncated }),
  };
}

export function formatPortalError(error: unknown): string {
  if (error instanceof AuthenticationRequiredError) {
    return "Sesi Anda tidak valid atau telah berakhir. Silakan masuk kembali.";
  }

  if (error instanceof ProfileNotFoundApiError) {
    return "Profil Anda belum tersedia. Silakan lengkapi pengaturan awal di halaman Onboarding.";
  }

  if (error instanceof FastApiError) {
    if (error.status === 401) {
      return "Sesi Anda telah berakhir. Silakan masuk kembali untuk melanjutkan.";
    }
    if (error.status === 403) {
      return "Anda tidak memiliki izin untuk melakukan tindakan ini.";
    }
    if (error.status === 404) {
      return "Data yang diminta tidak ditemukan atau tanggal belum tercakup oleh periode keuangan.";
    }
    if (error.status === 409) {
      return `Perubahan tidak dapat disimpan karena konflik data: ${error.userMessage}`;
    }
    if (error.status === 422 || error.status === 400) {
      return `Periksa kembali data yang dimasukkan: ${error.userMessage}`;
    }
    return "Permintaan belum dapat diproses oleh server saat ini. Silakan coba lagi nanti.";
  }

  return "Terjadi kendala saat memproses permintaan. Silakan coba lagi.";
}
