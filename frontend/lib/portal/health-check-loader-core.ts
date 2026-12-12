import { isValidUuid } from "./forms";
import type { HealthCheckResult, Period } from "../../schemas/financial";

export type HealthCheckPageLoaderDeps = {
  listPeriods(): Promise<Period[]>;
  getHealthCheck(filters: {
    periodId?: string;
    asOfDate?: string;
  }): Promise<HealthCheckResult>;
  formatError(error: unknown): string;
};

export type HealthCheckPageData = {
  periods: Period[];
  selectedPeriod: Period | null;
  healthCheck: HealthCheckResult | null;
  loadError: string | null;
};

/**
 * Pure dependency-injected server loader for the `/health-check` User Portal page.
 * Fetches the authoritative FastAPI evaluation without duplicating any scoring logic.
 */
export async function loadHealthCheckPageDataCore(
  deps: HealthCheckPageLoaderDeps,
  rawPeriodId: string | undefined,
): Promise<HealthCheckPageData> {
  const requestedPeriodId =
    rawPeriodId && isValidUuid(rawPeriodId) ? rawPeriodId : undefined;

  let periods: Period[] = [];
  let selectedPeriod: Period | null = null;
  let healthCheck: HealthCheckResult | null = null;
  let loadError: string | null = null;

  try {
    periods = await deps.listPeriods();
    selectedPeriod =
      (requestedPeriodId
        ? periods.find((period) => period.id === requestedPeriodId)
        : undefined) ??
      periods.find((period) => period.status === "ACTIVE") ??
      periods[0] ??
      null;

    healthCheck = await deps.getHealthCheck({
      periodId: selectedPeriod?.id,
    });
  } catch (error) {
    loadError = deps.formatError(error);
  }

  return {
    periods,
    selectedPeriod,
    healthCheck,
    loadError,
  };
}
