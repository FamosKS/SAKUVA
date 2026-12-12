import { WhatIfWorkspace } from "../../../components/portal/what-if-workspace";
import { requireOnboardingComplete } from "../../../lib/portal/server";
import { loadWhatIfPageData } from "../../../lib/portal/what-if-loader";

export const dynamic = "force-dynamic";

type WhatIfPageProps = {
  searchParams?: Promise<{
    period_id?: string | string[];
  }>;
};

function firstQueryValue(value: string | string[] | undefined): string | null {
  if (typeof value === "string") {
    return value.trim() || null;
  }
  if (Array.isArray(value) && value.length > 0) {
    return value[0]?.trim() || null;
  }
  return null;
}

export default async function WhatIfPage({ searchParams }: WhatIfPageProps) {
  const access = await requireOnboardingComplete();
  if (!access.ready) {
    return (
      <main className="mx-auto max-w-4xl py-6" role="alert">
        <div className="rounded-xl border border-destructive/40 bg-destructive/5 p-6">
          <h1 className="text-lg font-semibold text-sakuva-dark">
            What If? Belum Dapat Dimuat
          </h1>
          <p className="mt-2 text-sm text-muted-foreground">
            {access.errorMessage}
          </p>
        </div>
      </main>
    );
  }

  const resolvedParams = searchParams ? await searchParams : undefined;
  const requestedPeriodId = firstQueryValue(resolvedParams?.period_id);
  const data = await loadWhatIfPageData(access.api, requestedPeriodId);

  return (
    <WhatIfWorkspace
      periods={data.periods}
      selectedPeriod={data.selectedPeriod}
      actual={data.actual}
      loadError={data.loadError}
    />
  );
}
