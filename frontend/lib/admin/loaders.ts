import "server-only";

import { formatAdminError, type AdminApi } from "./api";
import {
  loadAdminAnalyticsDataCore,
  loadAdminAuditDataCore,
  loadAdminGuidanceDataCore,
  loadAdminRulesDataCore,
  type AdminAnalyticsPageData,
  type AdminAuditPageData,
  type AdminGuidancePageData,
  type AdminRulesPageData,
} from "./loaders-core";

export type {
  AdminAnalyticsPageData,
  AdminAuditPageData,
  AdminGuidancePageData,
  AdminRulesPageData,
};

export function loadAdminGuidanceData(
  api: Pick<AdminApi, "listModules" | "listLessons">,
): Promise<AdminGuidancePageData> {
  return loadAdminGuidanceDataCore({
    listModules: (page, pageSize) => api.listModules(page, pageSize),
    listLessons: (page, pageSize) => api.listLessons(page, pageSize),
    formatError: formatAdminError,
  });
}

export function loadAdminAuditData(
  api: Pick<AdminApi, "listAuditLogs">,
  rawPage: string | undefined,
  pageSize = 20,
): Promise<AdminAuditPageData> {
  return loadAdminAuditDataCore(
    {
      listAuditLogs: (page, size) => api.listAuditLogs(page, size),
      formatError: formatAdminError,
    },
    rawPage,
    pageSize,
  );
}

export function loadAdminRulesData(
  api: Pick<AdminApi, "listBehaviorRules">,
): Promise<AdminRulesPageData> {
  return loadAdminRulesDataCore({
    listBehaviorRules: () => api.listBehaviorRules(),
    formatError: formatAdminError,
  });
}

export function loadAdminAnalyticsData(
  api: Pick<AdminApi, "getOverviewAnalytics" | "getLearningAnalytics">,
  rawWindow: string | undefined,
): Promise<AdminAnalyticsPageData> {
  return loadAdminAnalyticsDataCore(
    {
      getOverviewAnalytics: (window) => api.getOverviewAnalytics(window),
      getLearningAnalytics: (window) => api.getLearningAnalytics(window),
      formatError: formatAdminError,
    },
    rawWindow,
  );
}
