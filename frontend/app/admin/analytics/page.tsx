import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { AdminAnalyticsWorkspace } from "@/components/admin/admin-analytics-workspace";
import { loadAdminAnalyticsData } from "@/lib/admin/loaders";
import { requireAdminApi } from "@/lib/admin/server";

export const dynamic = "force-dynamic";

type AdminAnalyticsPageProps = {
  searchParams: Promise<{ window?: string | string[] }>;
};

export default async function AdminAnalyticsPage({
  searchParams,
}: AdminAnalyticsPageProps) {
  const access = await requireAdminApi();
  if (!access.ready) {
    return (
      <main className="flex flex-col gap-4">
        <h1 className="text-2xl font-bold text-sakuva-dark">
          Analitik Agregat Admin
        </h1>
        <Alert variant="destructive">
          <AlertTitle>
            {access.forbidden ? "Akses Terbatas" : "Data Belum Dapat Diverifikasi"}
          </AlertTitle>
          <AlertDescription>{access.errorMessage}</AlertDescription>
        </Alert>
      </main>
    );
  }

  const resolvedParams = await searchParams;
  const rawWindow = Array.isArray(resolvedParams.window)
    ? resolvedParams.window[0]
    : resolvedParams.window;

  const data = await loadAdminAnalyticsData(access.api, rawWindow);

  return (
    <AdminAnalyticsWorkspace
      window={data.window}
      overview={data.overview}
      overviewMeta={data.overviewMeta}
      overviewError={data.overviewError}
      learning={data.learning}
      learningMeta={data.learningMeta}
      learningError={data.learningError}
    />
  );
}

