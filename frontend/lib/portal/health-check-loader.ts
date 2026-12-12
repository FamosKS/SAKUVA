import "server-only";

import { formatPortalError, type PortalApi } from "./api";
import {
  loadHealthCheckPageDataCore,
  type HealthCheckPageData,
} from "./health-check-loader-core";

export type { HealthCheckPageData };

export function loadHealthCheckPageData(
  api: Pick<PortalApi, "listPeriods" | "getHealthCheck">,
  rawPeriodId: string | undefined,
): Promise<HealthCheckPageData> {
  return loadHealthCheckPageDataCore(
    {
      listPeriods: () => api.listPeriods(),
      getHealthCheck: (filters) => api.getHealthCheck(filters),
      formatError: formatPortalError,
    },
    rawPeriodId,
  );
}
