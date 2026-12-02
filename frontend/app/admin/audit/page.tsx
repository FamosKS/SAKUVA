import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { AdminAuditViewer } from "@/components/admin/admin-audit-viewer";
import { loadAdminAuditData } from "@/lib/admin/loaders";
import { requireAdminApi } from "@/lib/admin/server";

export const dynamic = "force-dynamic";

type SearchParams = Promise<Record<string, string | string[] | undefined>>;

function getParam(
  params: Record<string, string | string[] | undefined>,
  key: string,
): string | undefined {
  const value = params[key];
  return typeof value === "string" ? value : undefined;
}

export default async function AdminAuditPage({
  searchParams,
}: {
  searchParams: SearchParams;
}) {
  const access = await requireAdminApi();
  if (!access.ready) {
    return (
      <main className="flex flex-col gap-4">
        <h1 className="text-2xl font-bold text-sakuva-dark">
          Log Audit Administratif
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
  const rawPage = getParam(resolvedParams, "page");
  const data = await loadAdminAuditData(access.api, rawPage, 20);

  return (
    <AdminAuditViewer
      logs={data.logs}
      page={data.page}
      pageSize={data.pageSize}
      hasNextPage={data.hasNextPage}
      loadError={data.loadError}
    />
  );
}
