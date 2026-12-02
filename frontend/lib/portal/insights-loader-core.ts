import { isValidUuid } from "./forms";
import type { Insight, Period } from "../../schemas/financial";

export type InsightsPageLoaderDeps = {
  listPeriods(): Promise<Period[]>;
  listInsights(filters: {
    periodId?: string;
    page?: number;
    pageSize?: number;
  }): Promise<Insight[]>;
  formatError(error: unknown): string;
};

export type InsightsPageData = {
  periods: Period[];
  selectedPeriod: Period | null;
  insights: Insight[];
  loadError: string | null;
};

/**
 * Pure dependency-injected loader for the Ritme Saku `/insights` Server
 * Component. Contains zero server-only or API-client imports so it remains
 * directly testable in Node without weakening Next.js server/client isolation.
 */
export async function loadInsightsPageDataCore(
  deps: InsightsPageLoaderDeps,
  rawPeriodId: string | undefined,
): Promise<InsightsPageData> {
  const requestedPeriodId =
    rawPeriodId && isValidUuid(rawPeriodId) ? rawPeriodId : undefined;

  let periods: Period[] = [];
  let selectedPeriod: Period | null = null;
  let insights: Insight[] = [];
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

    if (selectedPeriod) {
      insights = await deps.listInsights({
        periodId: selectedPeriod.id,
        page: 1,
        pageSize: 50,
      });
    }
  } catch (error) {
    loadError = deps.formatError(error);
  }

  return {
    periods,
    selectedPeriod,
    insights,
    loadError,
  };
}
