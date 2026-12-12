import "server-only";

import { formatPortalError, type PortalApi } from "./api";
import {
  loadInsightsPageDataCore,
  type InsightsPageData,
} from "./insights-loader-core";

export type { InsightsPageData };

export function loadInsightsPageData(
  api: Pick<PortalApi, "listPeriods" | "listInsights" | "getContextualGuidance">,
  rawPeriodId: string | undefined,
): Promise<InsightsPageData> {
  return loadInsightsPageDataCore(
    {
      listPeriods: () => api.listPeriods(),
      listInsights: (filters) => api.listInsights(filters),
      getContextualGuidance: (periodId) => api.getContextualGuidance(periodId),
      formatError: formatPortalError,
    },
    rawPeriodId,
  );
}
