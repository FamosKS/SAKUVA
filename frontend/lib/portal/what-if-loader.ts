import "server-only";

import { formatPortalError, type PortalApi } from "./api";
import {
  loadWhatIfPageDataCore,
  type WhatIfPageData,
} from "./what-if-loader-core";

export type { WhatIfPageData } from "./what-if-loader-core";

export async function loadWhatIfPageData(
  api: PortalApi,
  requestedPeriodId?: string | null,
): Promise<WhatIfPageData> {
  return loadWhatIfPageDataCore(
    {
      listPeriods: () => api.listPeriods(),
      getDashboardSummary: (periodId) => api.getDashboardSummary(periodId),
      listDashboardCategories: (params) => api.listDashboardCategories(params),
      formatError: formatPortalError,
    },
    requestedPeriodId,
  );
}
