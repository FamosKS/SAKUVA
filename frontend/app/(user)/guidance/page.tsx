import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { GuidanceWorkspace } from "@/components/portal/guidance-workspace";
import { loadGuidancePageData } from "@/lib/portal/guidance-loader";
import { requireOnboardingComplete } from "@/lib/portal/server";

import { recordLearningProgressAction } from "./actions";

export const dynamic = "force-dynamic";

type SearchParams = Promise<Record<string, string | string[] | undefined>>;

function getParam(
  params: Record<string, string | string[] | undefined>,
  key: string,
): string | undefined {
  const value = params[key];
  return typeof value === "string" ? value : undefined;
}

export default async function GuidancePage({
  searchParams,
}: {
  searchParams: SearchParams;
}) {
  const access = await requireOnboardingComplete();
  if (!access.ready) {
    return (
      <main className="flex flex-col gap-4">
        <h1 className="text-2xl font-bold text-sakuva-dark">Panduan Saku</h1>
        <Alert variant="destructive">
          <AlertTitle>Data Belum Dapat Diverifikasi</AlertTitle>
          <AlertDescription>{access.errorMessage}</AlertDescription>
        </Alert>
      </main>
    );
  }

  const resolvedParams = await searchParams;
  const rawPeriodId = getParam(resolvedParams, "period_id");
  const rawLessonId = getParam(resolvedParams, "lesson");
  const data = await loadGuidancePageData(access.api, rawPeriodId, rawLessonId);

  return (
    <GuidanceWorkspace
      periods={data.periods}
      selectedPeriod={data.selectedPeriod}
      contextualGuidance={data.contextualGuidance}
      modules={data.modules}
      moduleLessonsByModuleId={data.moduleLessonsByModuleId}
      progress={data.progress}
      selectedLesson={data.selectedLesson}
      lessonNotFound={data.lessonNotFound}
      loadError={data.loadError}
      recordProgressAction={recordLearningProgressAction}
    />
  );
}
