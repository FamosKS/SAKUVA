import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { InsightsWorkspace } from "@/components/portal/insights-workspace";
import { loadOptionalContextualGuidance } from "@/lib/portal/guidance-loader";
import { loadInsightsPageData } from "@/lib/portal/insights-loader";
import { requireOnboardingComplete } from "@/lib/portal/server";

import {
  analyzeBehaviorAction,
  updateInsightStatusAction,
} from "./actions";

export const dynamic = "force-dynamic";

type SearchParams = Promise<Record<string, string | string[] | undefined>>;

function getParam(
  params: Record<string, string | string[] | undefined>,
  key: string,
): string | undefined {
  const value = params[key];
  return typeof value === "string" ? value : undefined;
}

export default async function InsightsPage({
  searchParams,
}: {
  searchParams: SearchParams;
}) {
  const access = await requireOnboardingComplete();
  if (!access.ready) {
    return (
      <main className="flex flex-col gap-4">
        <h1 className="text-2xl font-bold text-sakuva-dark">Ritme Saku</h1>
        <Alert variant="destructive">
          <AlertTitle>Data Belum Dapat Diverifikasi</AlertTitle>
          <AlertDescription>{access.errorMessage}</AlertDescription>
        </Alert>
      </main>
    );
  }

  const resolvedParams = await searchParams;
  const rawPeriodId = getParam(resolvedParams, "period_id");
  const { periods, selectedPeriod, insights, loadError } =
    await loadInsightsPageData(access.api, rawPeriodId);
  const contextualGuidance = await loadOptionalContextualGuidance(
    access.api,
    selectedPeriod?.id,
  );

  return (
    <InsightsWorkspace
      periods={periods}
      selectedPeriod={selectedPeriod}
      insights={insights}
      contextualGuidance={contextualGuidance}
      loadError={loadError}
      analyzeBehaviorAction={analyzeBehaviorAction}
      updateInsightStatusAction={updateInsightStatusAction}
    />
  );
}
