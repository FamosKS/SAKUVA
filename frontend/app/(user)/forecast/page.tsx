import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { ForecastWorkspace } from "@/components/portal/forecast-workspace";
import { loadForecastPageData } from "@/lib/portal/forecast-loader";
import { loadOptionalContextualGuidance } from "@/lib/portal/guidance-loader";
import { getDefaultAsOfDate } from "@/lib/portal/forecast-view";
import { requireOnboardingComplete } from "@/lib/portal/server";

import { runForecastAction } from "./actions";

export const dynamic = "force-dynamic";

type SearchParams = Promise<Record<string, string | string[] | undefined>>;

function getParam(
  params: Record<string, string | string[] | undefined>,
  key: string,
): string | undefined {
  const value = params[key];
  return typeof value === "string" ? value : undefined;
}

export default async function ForecastPage({
  searchParams,
}: {
  searchParams: SearchParams;
}) {
  const access = await requireOnboardingComplete();
  if (!access.ready) {
    return (
      <main className="flex flex-col gap-4">
        <h1 className="text-2xl font-bold text-sakuva-dark">Prediksi Saku</h1>
        <Alert variant="destructive">
          <AlertTitle>Data Belum Dapat Diverifikasi</AlertTitle>
          <AlertDescription>{access.errorMessage}</AlertDescription>
        </Alert>
      </main>
    );
  }

  const resolvedParams = await searchParams;
  const rawPeriodId = getParam(resolvedParams, "period_id");
  const { periods, selectedPeriod, latestForecast, history, loadError } =
    await loadForecastPageData(access.api, rawPeriodId);
  const contextualGuidance = await loadOptionalContextualGuidance(
    access.api,
    selectedPeriod?.id,
  );

  return (
    <ForecastWorkspace
      periods={periods}
      selectedPeriod={selectedPeriod}
      latestForecast={latestForecast}
      history={history}
      contextualGuidance={contextualGuidance}
      loadError={loadError}
      defaultAsOfDate={getDefaultAsOfDate(selectedPeriod)}
      runForecastAction={runForecastAction}
    />
  );
}
