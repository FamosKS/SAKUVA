import type { Metadata } from "next";
import { redirect } from "next/navigation";

import { AuthShell } from "@/components/auth-shell";
import { ResetPasswordForm } from "@/components/auth/reset-password-form";
import { buildResetCallbackForwardUrl } from "@/lib/auth/recovery";
import { getServerSupabaseClient } from "@/lib/supabase/server";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "Atur Ulang Kata Sandi",
  description: "Tetapkan kata sandi baru untuk akun SAKUVA Anda.",
};

type ResetPasswordPageProps = {
  searchParams?: Promise<{
    code?: string | string[];
    token_hash?: string | string[];
    type?: string | string[];
    error?: string | string[];
    error_code?: string | string[];
  }>;
};

function firstParam(value: string | string[] | undefined): string | null {
  if (typeof value === "string" && value.trim().length > 0) {
    return value.trim();
  }
  if (Array.isArray(value) && typeof value[0] === "string" && value[0].trim()) {
    return value[0].trim();
  }
  return null;
}

export default async function ResetPasswordPage({
  searchParams,
}: ResetPasswordPageProps) {
  const params = searchParams ? await searchParams : undefined;
  const code = firstParam(params?.code);
  const tokenHash = firstParam(params?.token_hash);
  const type = firstParam(params?.type);
  const rawError = firstParam(params?.error);
  const rawErrorCode = firstParam(params?.error_code);

  // If Supabase redirects directly to /reset-password?code=... or
  // /reset-password?token_hash=...&type=recovery, forward once to the
  // server-side /auth/callback Route Handler so the one-time token/code is
  // verified safely on the server, session cookies are written, and the code
  // is stripped from the browser URL.
  if (!rawError && !rawErrorCode) {
    const callbackForward = buildResetCallbackForwardUrl({
      code,
      tokenHash,
      type,
    });
    if (callbackForward) {
      redirect(callbackForward);
    }
  }

  const effectiveErrorCode =
    rawErrorCode === "otp_expired" || rawError === "expired"
      ? "expired"
      : rawError || rawErrorCode
        ? rawError === "unavailable"
          ? "unavailable"
          : "invalid"
        : null;

  let hasServerSession = false;
  if (!effectiveErrorCode) {
    try {
      const supabase = await getServerSupabaseClient();
      const { data, error } = await supabase.auth.getUser();
      hasServerSession = !error && Boolean(data.user);
    } catch {
      hasServerSession = false;
    }
  }

  return (
    <AuthShell
      title="Atur Ulang Kata Sandi"
      subtitle="Masukkan kata sandi baru untuk mengamankan kembali akses akun SAKUVA Anda."
    >
      <ResetPasswordForm
        initialErrorCode={effectiveErrorCode}
        initialSessionReady={hasServerSession}
      />
    </AuthShell>
  );
}
