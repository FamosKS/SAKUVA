import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { AdminRulesViewer } from "@/components/admin/admin-rules-viewer";
import { loadAdminRulesData } from "@/lib/admin/loaders";
import { requireAdminApi } from "@/lib/admin/server";

import { updateAdminBehaviorRuleAction } from "./actions";

export const dynamic = "force-dynamic";

export default async function AdminRulesPage() {
  const access = await requireAdminApi();
  if (!access.ready) {
    return (
      <main className="flex flex-col gap-4">
        <h1 className="text-2xl font-bold text-sakuva-dark">
          Aturan Perilaku Ritme Saku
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

  const { rules, loadError } = await loadAdminRulesData(access.api);

  return (
    <AdminRulesViewer
      rules={rules}
      loadError={loadError}
      updateRuleAction={updateAdminBehaviorRuleAction}
    />
  );
}
