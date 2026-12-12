import { isValidUuid } from "./forms";
import type {
  ContextualGuidanceItem,
  Insight,
  Period,
} from "../../schemas/financial";

export type InsightsPageLoaderDeps = {
  listPeriods(): Promise<Period[]>;
  listInsights(filters: {
    periodId?: string;
    page?: number;
    pageSize?: number;
  }): Promise<Insight[]>;
  getContextualGuidance?(periodId?: string): Promise<ContextualGuidanceItem[]>;
  formatError(error: unknown): string;
};

export type InsightsPageData = {
  periods: Period[];
  selectedPeriod: Period | null;
  insights: Insight[];
  contextualGuidance?: ContextualGuidanceItem[];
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
  let contextualGuidance: ContextualGuidanceItem[] = [];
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
      const [insightsResult, guidanceResult] = await Promise.all([
        deps.listInsights({
          periodId: selectedPeriod.id,
          page: 1,
          pageSize: 50,
        }),
        deps.getContextualGuidance
          ? deps
              .getContextualGuidance(selectedPeriod.id)
              .catch(() => [] as ContextualGuidanceItem[])
          : Promise.resolve([] as ContextualGuidanceItem[]),
      ]);
      insights = insightsResult;
      contextualGuidance = guidanceResult;
    }
  } catch (error) {
    loadError = deps.formatError(error);
  }

  return {
    periods,
    selectedPeriod,
    insights,
    ...(deps.getContextualGuidance ? { contextualGuidance } : {}),
    loadError,
  };
}
