import {
  ProfileNotFoundApiError,
  getMeForCurrentSession,
} from "../../lib/api/server";
import { getServerSupabaseClient } from "../../lib/supabase/server";

export const dynamic = "force-dynamic";

export default async function UserHomePage() {
  let displayName: string | null = null;
  let statusNotice: string | null = null;

  try {
    const identity = await getMeForCurrentSession(
      await getServerSupabaseClient(),
      process.env.FASTAPI_BASE_URL ?? "http://localhost:8000",
    );
    displayName = identity.data.profile.display_name;
  } catch (error) {
    if (error instanceof ProfileNotFoundApiError) {
      statusNotice =
        "Profil Anda belum tersedia. Pengaturan profil awal akan dilanjutkan pada tahap onboarding.";
    } else {
      statusNotice =
        "Profil Anda belum dapat dimuat saat ini. Silakan coba lagi nanti.";
    }
  }

  return (
    <main>
      <h1>SAKUVA</h1>
      <p>Uangmu, Lebih Terarah.</p>
      {statusNotice ? (
        <p role="status">{statusNotice}</p>
      ) : (
        <p>Halo, {displayName ?? "pengguna"}.</p>
      )}
    </main>
  );
}
