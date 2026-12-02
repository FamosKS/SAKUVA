import {
  isAdminTimeWindow,
  type AdminAggregate,
  type AdminAggregateListEnvelope,
  type AdminAggregateMeta,
  type AdminAuditLog,
  type AdminBehaviorRule,
  type AdminTimeWindow,
  type LearningModule,
  type LessonDetail,
} from "../../schemas/admin";

export type AdminGuidanceLoaderDeps = {
  listModules(page?: number, pageSize?: number): Promise<LearningModule[]>;
  listLessons(page?: number, pageSize?: number): Promise<LessonDetail[]>;
  formatError(error: unknown): string;
};

export type AdminGuidancePageData = {
  modules: LearningModule[];
  lessons: LessonDetail[];
  loadError: string | null;
};

export async function loadAdminGuidanceDataCore(
  deps: AdminGuidanceLoaderDeps,
): Promise<AdminGuidancePageData> {
  try {
    const [modules, lessons] = await Promise.all([
      deps.listModules(1, 100),
      deps.listLessons(1, 100),
    ]);
    return { modules, lessons, loadError: null };
  } catch (error) {
    return {
      modules: [],
      lessons: [],
      loadError: deps.formatError(error),
    };
  }
}

export type AdminAuditLoaderDeps = {
  listAuditLogs(page?: number, pageSize?: number): Promise<AdminAuditLog[]>;
  formatError(error: unknown): string;
};

export type AdminAuditPageData = {
  logs: AdminAuditLog[];
  page: number;
  pageSize: number;
  hasNextPage: boolean;
  loadError: string | null;
};

export function parsePositivePage(raw: string | undefined): number {
  if (!raw || !/^\d+$/.test(raw.trim())) {
    return 1;
  }
  const num = Number(raw.trim());
  return Number.isSafeInteger(num) && num >= 1 ? num : 1;
}

export async function loadAdminAuditDataCore(
  deps: AdminAuditLoaderDeps,
  rawPage: string | undefined,
  pageSize = 20,
): Promise<AdminAuditPageData> {
  const page = parsePositivePage(rawPage);
  try {
    const logs = await deps.listAuditLogs(page, pageSize);
    return {
      logs,
      page,
      pageSize,
      hasNextPage: logs.length >= pageSize,
      loadError: null,
    };
  } catch (error) {
    return {
      logs: [],
      page,
      pageSize,
      hasNextPage: false,
      loadError: deps.formatError(error),
    };
  }
}

export type AdminRulesLoaderDeps = {
  listBehaviorRules(): Promise<AdminBehaviorRule[]>;
  formatError(error: unknown): string;
};

export type AdminRulesPageData = {
  rules: AdminBehaviorRule[];
  loadError: string | null;
};

export async function loadAdminRulesDataCore(
  deps: AdminRulesLoaderDeps,
): Promise<AdminRulesPageData> {
  try {
    const rules = await deps.listBehaviorRules();
    return { rules, loadError: null };
  } catch (error) {
    return { rules: [], loadError: deps.formatError(error) };
  }
}

export type AdminAnalyticsLoaderDeps = {
  getOverviewAnalytics(window: AdminTimeWindow): Promise<AdminAggregateListEnvelope>;
  getLearningAnalytics(window: AdminTimeWindow): Promise<AdminAggregateListEnvelope>;
  formatError(error: unknown): string;
};

export type AdminAnalyticsPageData = {
  window: AdminTimeWindow;
  overview: AdminAggregate[];
  overviewMeta: AdminAggregateMeta;
  overviewError: string | null;
  learning: AdminAggregate[];
  learningMeta: AdminAggregateMeta;
  learningError: string | null;
};

export function parseAdminTimeWindow(raw: string | undefined): AdminTimeWindow {
  const normalized = (raw ?? "").trim().toUpperCase();
  return isAdminTimeWindow(normalized) ? normalized : "LAST_30_DAYS";
}

export async function loadAdminAnalyticsDataCore(
  deps: AdminAnalyticsLoaderDeps,
  rawWindow: string | undefined,
): Promise<AdminAnalyticsPageData> {
  const window = parseAdminTimeWindow(rawWindow);
  const defaultMeta: AdminAggregateMeta = {
    has_suppressed_buckets: false,
    window,
  };

  const [overviewResult, learningResult] = await Promise.allSettled([
    deps.getOverviewAnalytics(window),
    deps.getLearningAnalytics(window),
  ]);

  const overview =
    overviewResult.status === "fulfilled" ? overviewResult.value.data : [];
  const overviewMeta =
    overviewResult.status === "fulfilled"
      ? overviewResult.value.meta
      : defaultMeta;
  const overviewError =
    overviewResult.status === "rejected"
      ? deps.formatError(overviewResult.reason)
      : null;

  const learning =
    learningResult.status === "fulfilled" ? learningResult.value.data : [];
  const learningMeta =
    learningResult.status === "fulfilled"
      ? learningResult.value.meta
      : defaultMeta;
  const learningError =
    learningResult.status === "rejected"
      ? deps.formatError(learningResult.reason)
      : null;

  return {
    window,
    overview,
    overviewMeta,
    overviewError,
    learning,
    learningMeta,
    learningError,
  };
}
