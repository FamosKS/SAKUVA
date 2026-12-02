import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { AdminGuidanceWorkspace } from "@/components/admin/admin-guidance-workspace";
import { loadAdminGuidanceData } from "@/lib/admin/loaders";
import { requireAdminApi } from "@/lib/admin/server";

import {
  archiveAdminLessonAction,
  archiveAdminModuleAction,
  createAdminLessonAction,
  createAdminModuleAction,
  updateAdminLessonAction,
  updateAdminModuleAction,
} from "./actions";

export const dynamic = "force-dynamic";

export default async function AdminGuidancePage() {
  const access = await requireAdminApi();
  if (!access.ready) {
    return (
      <main className="flex flex-col gap-4">
        <h1 className="text-2xl font-bold text-sakuva-dark">
          CMS Panduan Kontekstual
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

  const { modules, lessons, loadError } = await loadAdminGuidanceData(access.api);

  return (
    <AdminGuidanceWorkspace
      modules={modules}
      lessons={lessons}
      loadError={loadError}
      createModuleAction={createAdminModuleAction}
      updateModuleAction={updateAdminModuleAction}
      archiveModuleAction={archiveAdminModuleAction}
      createLessonAction={createAdminLessonAction}
      updateLessonAction={updateAdminLessonAction}
      archiveLessonAction={archiveAdminLessonAction}
    />
  );
}
