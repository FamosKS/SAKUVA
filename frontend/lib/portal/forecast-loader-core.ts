import { isValidUuid } from "./forms";
import type {
  ContextualGuidanceItem,
  Forecast,
  Period,
} from "../../schemas/financial";

export type ForecastPageLoaderDeps = {
  listPeriods(): Promise<Period[]>;
  getLatestForecast(periodId?: string): Promise<Forecast>;
  listForecastHistory(filters: {
    periodId?: string;
    page?: number;
    pageSize?: number;
  }): Promise<Forecast[]>;
  getContextualGuidance?(periodId?: string): Promise<ContextualGuidanceItem[]>;
  isNotFoundError(error: unknown): boolean;
  formatError(error: unknown): string;
};

export type ForecastPageData = {
  periods: Period[];
  selectedPeriod: Period | null;
  latestForecast: Forecast | null;
  history: Forecast[];
  contextualGuidance?: ContextualGuidanceItem[];
  loadError: string | null;
};

/**
 * Pure dependency-injected loader for the Prediksi Saku `/forecast` Server
 * Component. Treats HTTP 404 on `/forecast/latest` as a clean empty forecast
 * state while preserving genuine API/auth failures in `loadError`.
 */
export async function loadForecastPageDataCore(
  deps: ForecastPageLoaderDeps,
  rawPeriodId: string | undefined,
): Promise<ForecastPageData> {
  const requestedPeriodId =
    rawPeriodId && isValidUuid(rawPeriodId) ? rawPeriodId : undefined;

  let periods: Period[] = [];
  let selectedPeriod: Period | null = null;
  let latestForecast: Forecast | null = null;
  let history: Forecast[] = [];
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
      const [latestResult, historyResult, guidanceResult] = await Promise.all([
        deps.getLatestForecast(selectedPeriod.id).catch((error: unknown) => {
          if (deps.isNotFoundError(error)) {
            return null;
          }
          throw error;
        }),
        deps.listForecastHistory({
          periodId: selectedPeriod.id,
          page: 1,
          pageSize: 20,
        }),
        deps.getContextualGuidance
          ? deps
              .getContextualGuidance(selectedPeriod.id)
              .catch(() => [] as ContextualGuidanceItem[])
          : Promise.resolve([] as ContextualGuidanceItem[]),
      ]);
      latestForecast = latestResult;
      history = historyResult;
      contextualGuidance = guidanceResult;
    }
  } catch (error) {
    loadError = deps.formatError(error);
  }

  return {
    periods,
    selectedPeriod,
    latestForecast,
    history,
    ...(deps.getContextualGuidance ? { contextualGuidance } : {}),
    loadError,
  };
}
