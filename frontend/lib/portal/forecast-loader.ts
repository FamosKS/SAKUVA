import "server-only";

import { FastApiError } from "../api/client";
import { formatPortalError, type PortalApi } from "./api";
import {
  loadForecastPageDataCore,
  type ForecastPageData,
} from "./forecast-loader-core";

export type { ForecastPageData };

function isNotFoundApiError(error: unknown): boolean {
  return error instanceof FastApiError && error.status === 404;
}

export function loadForecastPageData(
  api: Pick<
    PortalApi,
    | "listPeriods"
    | "getLatestForecast"
    | "listForecastHistory"
    | "getContextualGuidance"
  >,
  rawPeriodId: string | undefined,
): Promise<ForecastPageData> {
  return loadForecastPageDataCore(
    {
      listPeriods: () => api.listPeriods(),
      getLatestForecast: (periodId) => api.getLatestForecast(periodId),
      listForecastHistory: (filters) => api.listForecastHistory(filters),
      getContextualGuidance: (periodId) => api.getContextualGuidance(periodId),
      isNotFoundError: isNotFoundApiError,
      formatError: formatPortalError,
    },
    rawPeriodId,
  );
}
