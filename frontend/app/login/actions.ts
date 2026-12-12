"use server";

import { cookies } from "next/headers";
import { redirect } from "next/navigation";

import {
  extractSafeSupabaseHost,
  signIn,
  type LoginDiagnosticEvent,
} from "../../lib/auth/actions";
import { getSupabaseConfig } from "../../lib/supabase/config";
import { createServerSupabaseClient } from "../../lib/supabase/server";

function emitSafeLoginDiagnostic(entry: LoginDiagnosticEvent): void {
  console.warn(`[SAKUVA_AUTH_LOGIN_DIAG] ${JSON.stringify(entry)}`);
}

export async function login(formData: FormData): Promise<void> {
  let config;
  try {
    config = getSupabaseConfig();
  } catch {
    emitSafeLoginDiagnostic({
      event: "sakuva_auth_login_diag",
      stage: "config_missing",
      configAvailable: false,
      supabaseHost: null,
      reachedSupabaseAuth: false,
      httpStatus: null,
      errorCategory: "config_missing",
      errorCode: "supabase_env_missing",
      errorMessage: "Required public Supabase environment variables are missing",
      cookieWriteCount: 0,
      cookieWriteError: false,
      sessionVerified: false,
      resolvedRole: null,
    });
    redirect(
      `/login?error=${encodeURIComponent("Konfigurasi layanan autentikasi belum tersedia.")}`,
    );
  }

  const supabaseHost = extractSafeSupabaseHost(config.supabaseUrl);
  const cookieStore = await cookies();
  let cookieWriteCount = 0;
  let cookieWriteError = false;

  const client = createServerSupabaseClient(
    {
      getAll: () => cookieStore.getAll(),
      setAll: (values) => {
        for (const { name, value, options } of values) {
          try {
            cookieStore.set(name, value, options);
            cookieWriteCount += 1;
          } catch {
            cookieWriteError = true;
          }
        }
      },
    },
    config,
  );
  const result = await signIn(
    client,
    String(formData.get("email") ?? ""),
    String(formData.get("password") ?? ""),
    {
      supabaseHost,
      getCookieState: () => ({
        writeCount: cookieWriteCount,
        writeError: cookieWriteError,
      }),
      onDiagnostic: emitSafeLoginDiagnostic,
    },
  );

  if (!result.ok) {
    redirect(`/login?error=${encodeURIComponent(result.error)}`);
  }

  redirect(result.redirectTo);
}
