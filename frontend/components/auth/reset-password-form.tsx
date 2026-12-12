"use client";

import { useEffect, useRef, useState, type FormEvent } from "react";
import Link from "next/link";

import { PasswordInput } from "@/components/auth/password-input";
import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { Button } from "@/components/ui/button";
import { Label } from "@/components/ui/label";
import {
  parseRecoveryHashState,
  updateRecoveredPassword,
  validateNewPasswordInput,
  type PasswordUpdateClient,
} from "@/lib/auth/recovery";
import { createBrowserSupabaseClient } from "@/lib/supabase/browser";
import { getSupabaseConfig } from "@/lib/supabase/config";

type RecoverySessionBrowserClient = PasswordUpdateClient & {
  auth: PasswordUpdateClient["auth"] & {
    getUser(): Promise<{ data: { user: { id: string } | null }; error: unknown }>;
    onAuthStateChange(
      callback: (event: string, session: unknown | null) => void,
    ): { data: { subscription: { unsubscribe(): void } } };
  };
};

type ResetPasswordFormProps = {
  initialErrorCode?: string | null;
  initialSessionReady?: boolean;
  createClient?: () => RecoverySessionBrowserClient;
};

function createDefaultBrowserClient(): RecoverySessionBrowserClient {
  const config = getSupabaseConfig({
    NEXT_PUBLIC_SUPABASE_URL: process.env.NEXT_PUBLIC_SUPABASE_URL,
    NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY:
      process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY,
  });
  return createBrowserSupabaseClient(
    config,
  ) as unknown as RecoverySessionBrowserClient;
}

function mapRecoveryLinkError(code: string | null | undefined): string | null {
  if (!code) {
    return null;
  }
  if (code === "unavailable") {
    return "Konfigurasi layanan autentikasi belum tersedia saat ini.";
  }
  if (code === "expired") {
    return "Tautan pemulihan kata sandi sudah kedaluwarsa. Silakan minta tautan pemulihan baru.";
  }
  return "Tautan pemulihan kata sandi tidak valid atau sudah pernah digunakan. Silakan minta tautan pemulihan baru.";
}

export function ResetPasswordForm({
  initialErrorCode = null,
  initialSessionReady = false,
  createClient = createDefaultBrowserClient,
}: ResetPasswordFormProps) {
  const [sessionState, setSessionState] = useState<
    "checking" | "ready" | "invalid"
  >(
    initialErrorCode
      ? "invalid"
      : initialSessionReady
        ? "ready"
        : "checking",
  );
  const [password, setPassword] = useState("");
  const [confirmPassword, setConfirmPassword] = useState("");
  const [fieldErrors, setFieldErrors] = useState<{
    password?: string;
    confirmPassword?: string;
  }>({});
  const [formError, setFormError] = useState<string | null>(
    mapRecoveryLinkError(initialErrorCode),
  );
  const [successMessage, setSuccessMessage] = useState<string | null>(null);
  const [isSubmitting, setIsSubmitting] = useState(false);
  const submitLockRef = useRef(false);

  useEffect(() => {
    if (initialErrorCode) {
      return;
    }

    let cancelled = false;
    let hashFallbackTimer: ReturnType<typeof setTimeout> | null = null;
    let unsubscribe: (() => void) | null = null;

    const hashState =
      typeof window !== "undefined"
        ? parseRecoveryHashState(window.location.hash)
        : { kind: "none" as const };

    async function verifySession() {
      // Hash errors (e.g. #error=access_denied&error_code=otp_expired) are
      // invisible to the server; always fail closed immediately even if an
      // older unrelated session cookie existed.
      if (hashState.kind === "error") {
        if (!cancelled) {
          setSessionState("invalid");
          setFormError(mapRecoveryLinkError(hashState.code));
        }
        return;
      }

      if (initialSessionReady && hashState.kind !== "recovery_tokens") {
        return;
      }

      let client: RecoverySessionBrowserClient;
      try {
        client = createClient();
      } catch {
        if (!cancelled) {
          setSessionState("invalid");
          setFormError(
            "Konfigurasi layanan autentikasi belum tersedia saat ini.",
          );
        }
        return;
      }

      const { data: listenerData } = client.auth.onAuthStateChange(
        (event, session) => {
          if (cancelled) {
            return;
          }
          if ((event === "PASSWORD_RECOVERY" || event === "SIGNED_IN") && session) {
            if (hashFallbackTimer) {
              clearTimeout(hashFallbackTimer);
              hashFallbackTimer = null;
            }
            if (typeof window !== "undefined" && window.location.hash) {
              window.history.replaceState(
                null,
                "",
                window.location.pathname + window.location.search,
              );
            }
            setSessionState("ready");
            setFormError(null);
          }
        },
      );
      unsubscribe = () => listenerData.subscription.unsubscribe();

      try {
        const { data, error } = await client.auth.getUser();
        if (cancelled) {
          return;
        }
        if (!error && data.user) {
          setSessionState("ready");
          setFormError(null);
        } else if (hashState.kind === "recovery_tokens") {
          hashFallbackTimer = setTimeout(() => {
            if (!cancelled) {
              setSessionState((current) =>
                current === "checking" ? "invalid" : current,
              );
              setFormError(mapRecoveryLinkError("expired"));
            }
          }, 4000);
        } else {
          setSessionState("invalid");
          setFormError(
            "Sesi pemulihan kata sandi tidak ditemukan, tidak valid, atau sudah kedaluwarsa. Silakan minta tautan pemulihan baru.",
          );
        }
      } catch {
        if (cancelled) {
          return;
        }
        setSessionState("invalid");
        setFormError(
          "Layanan autentikasi sedang tidak dapat dijangkau. Coba muat ulang halaman.",
        );
      }
    }

    void verifySession();

    return () => {
      cancelled = true;
      if (hashFallbackTimer) {
        clearTimeout(hashFallbackTimer);
      }
      unsubscribe?.();
    };
  }, [createClient, initialErrorCode, initialSessionReady]);

  async function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (submitLockRef.current || isSubmitting || sessionState !== "ready") {
      return;
    }

    const validation = validateNewPasswordInput(password, confirmPassword);
    if (!validation.ok) {
      setFieldErrors(validation.fieldErrors);
      setFormError("Periksa kembali kata sandi baru Anda.");
      return;
    }

    setFieldErrors({});
    setFormError(null);

    let client: RecoverySessionBrowserClient;
    try {
      client = createClient();
    } catch {
      setFormError(
        "Konfigurasi layanan autentikasi belum tersedia saat ini.",
      );
      return;
    }

    submitLockRef.current = true;
    setIsSubmitting(true);

    try {
      const result = await updateRecoveredPassword(
        client,
        password,
        confirmPassword,
      );
      if (!result.ok) {
        setFieldErrors(result.fieldErrors ?? {});
        setFormError(result.error);
        return;
      }
      setPassword("");
      setConfirmPassword("");
      setSuccessMessage(result.message);
    } finally {
      submitLockRef.current = false;
      setIsSubmitting(false);
    }
  }

  if (successMessage) {
    return (
      <div className="flex flex-col gap-5">
        <Alert variant="success" role="status">
          <AlertTitle>Kata Sandi Berhasil Diperbarui</AlertTitle>
          <AlertDescription>{successMessage}</AlertDescription>
        </Alert>
        <Link
          href="/login"
          className="inline-flex min-h-12 w-full items-center justify-center rounded-xl bg-primary px-5 py-2.5 text-base font-semibold text-primary-foreground no-underline transition-colors hover:bg-primary-hover focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
        >
          Masuk ke SAKUVA
        </Link>
      </div>
    );
  }

  if (sessionState === "checking") {
    return (
      <div
        role="status"
        aria-busy="true"
        className="rounded-xl border border-border bg-background px-4 py-5 text-center text-[15px] text-muted-foreground"
      >
        Memverifikasi tautan pemulihan kata sandi Anda...
      </div>
    );
  }

  if (sessionState === "invalid") {
    return (
      <div className="flex flex-col gap-5">
        <Alert variant="destructive" role="alert">
          <AlertTitle>Tautan Pemulihan Tidak Valid</AlertTitle>
          <AlertDescription>
            {formError ??
              "Tautan pemulihan kata sandi tidak valid atau sudah kedaluwarsa."}
          </AlertDescription>
        </Alert>
        <div className="flex flex-col gap-2.5">
          <Link
            href="/forgot-password"
            className="inline-flex min-h-12 w-full items-center justify-center rounded-xl bg-primary px-5 py-2.5 text-base font-semibold text-primary-foreground no-underline transition-colors hover:bg-primary-hover focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
          >
            Minta Tautan Pemulihan Baru
          </Link>
          <Link
            href="/login"
            className="inline-flex min-h-11 w-full items-center justify-center rounded-xl border border-input bg-card px-4 py-2 text-[15px] font-semibold text-foreground no-underline transition-colors hover:border-primary hover:bg-muted"
          >
            Kembali ke Halaman Masuk
          </Link>
        </div>
      </div>
    );
  }

  return (
    <form onSubmit={handleSubmit} className="flex flex-col gap-4" noValidate>
      <div className="flex flex-col gap-1.5">
        <Label htmlFor="reset-password">Kata sandi baru</Label>
        <PasswordInput
          id="reset-password"
          name="password"
          autoComplete="new-password"
          placeholder="Minimal 6 karakter"
          value={password}
          onChange={(event) => {
            setPassword(event.target.value);
            if (fieldErrors.password) {
              setFieldErrors((prev) => ({ ...prev, password: undefined }));
            }
          }}
          aria-invalid={fieldErrors.password ? true : undefined}
          disabled={isSubmitting}
          required
        />
        {fieldErrors.password ? (
          <p className="text-sm font-medium text-danger" role="alert">
            {fieldErrors.password}
          </p>
        ) : (
          <p className="text-xs text-muted-foreground">
            Gunakan minimal 6 karakter yang kuat dan belum pernah dipakai.
          </p>
        )}
      </div>

      <div className="flex flex-col gap-1.5">
        <Label htmlFor="reset-confirm-password">Konfirmasi kata sandi baru</Label>
        <PasswordInput
          id="reset-confirm-password"
          name="confirmPassword"
          autoComplete="new-password"
          placeholder="Ulangi kata sandi baru"
          value={confirmPassword}
          onChange={(event) => {
            setConfirmPassword(event.target.value);
            if (fieldErrors.confirmPassword) {
              setFieldErrors((prev) => ({
                ...prev,
                confirmPassword: undefined,
              }));
            }
          }}
          aria-invalid={fieldErrors.confirmPassword ? true : undefined}
          disabled={isSubmitting}
          required
        />
        {fieldErrors.confirmPassword ? (
          <p className="text-sm font-medium text-danger" role="alert">
            {fieldErrors.confirmPassword}
          </p>
        ) : null}
      </div>

      {formError ? (
        <Alert variant="destructive" role="alert">
          <AlertDescription>{formError}</AlertDescription>
        </Alert>
      ) : null}

      <Button
        type="submit"
        size="lg"
        className="mt-1 w-full"
        disabled={isSubmitting}
      >
        {isSubmitting ? "Menyimpan Kata Sandi..." : "Simpan Kata Sandi Baru"}
      </Button>
    </form>
  );
}
