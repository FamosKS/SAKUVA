import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { HealthCheckWorkspace } from "@/components/portal/health-check-workspace";
import { loadHealthCheckPageData } from "@/lib/portal/health-check-loader";
import { requireOnboardingComplete } from "@/lib/portal/server";

export const dynamic = "force-dynamic";

type SearchParams = Promise<Record<string, string | string[] | undefined>>;

function getParam(
  params: Record<string, string | string[] | undefined>,
  key: string,
): string | undefined {
  const value = params[key];
  return typeof value === "string" ? value : undefined;
}

export default async function HealthCheckPage({
  searchParams,
}: {
  searchParams: SearchParams;
}) {
  const access = await requireOnboardingComplete();
  if (!access.ready) {
    return (
      <main className="flex flex-col gap-4">
        <h1 className="text-2xl font-bold text-sakuva-dark">
          Cek Kesehatan Keuangan
        </h1>
        <Alert variant="destructive">
          <AlertTitle>Data Belum Dapat Diverifikasi</AlertTitle>
          <AlertDescription>{access.errorMessage}</AlertDescription>
        </Alert>
      </main>
    );
  }

  const resolvedParams = await searchParams;
  const rawPeriodId = getParam(resolvedParams, "period_id");
  const { periods, selectedPeriod, healthCheck, loadError } =
    await loadHealthCheckPageData(access.api, rawPeriodId);

  return (
    <HealthCheckWorkspace
      periods={periods}
      selectedPeriod={selectedPeriod}
      healthCheck={healthCheck}
      loadError={loadError}
    />
  );
}
