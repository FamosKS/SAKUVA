"use client";

import { useRef, useState, type FormEvent } from "react";
import Link from "next/link";

import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import {
  requestPasswordRecovery,
  resolveRecoveryOrigin,
  type RecoveryRequestClient,
} from "@/lib/auth/recovery";
import { createBrowserSupabaseClient } from "@/lib/supabase/browser";
import { getSupabaseConfig } from "@/lib/supabase/config";

type ForgotPasswordFormProps = {
  createClient?: () => RecoveryRequestClient;
  getOrigin?: () => string;
};

function createDefaultBrowserClient(): RecoveryRequestClient {
  const config = getSupabaseConfig({
    NEXT_PUBLIC_SUPABASE_URL: process.env.NEXT_PUBLIC_SUPABASE_URL,
    NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY:
      process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY,
  });
  return createBrowserSupabaseClient(config) as unknown as RecoveryRequestClient;
}

function getDefaultOrigin(): string {
  return resolveRecoveryOrigin(
    typeof window !== "undefined" ? window.location.origin : "",
    process.env.NEXT_PUBLIC_APP_URL,
  );
}

export function ForgotPasswordForm({
  createClient = createDefaultBrowserClient,
  getOrigin = getDefaultOrigin,
}: ForgotPasswordFormProps) {
  const [email, setEmail] = useState("");
  const [errorMessage, setErrorMessage] = useState<string | null>(null);
  const [successState, setSuccessState] = useState<{
    message: string;
    redirectTo: string;
  } | null>(null);
  const [isSubmitting, setIsSubmitting] = useState(false);
  const submitLockRef = useRef(false);

  async function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (submitLockRef.current || isSubmitting) {
      return;
    }

    setErrorMessage(null);
    setSuccessState(null);

    let origin: string;
    try {
      origin = getOrigin();
    } catch {
      setErrorMessage("Alamat origin SAKUVA tidak tersedia.");
      return;
    }

    let client: RecoveryRequestClient;
    try {
      client = createClient();
    } catch {
      setErrorMessage(
        "Konfigurasi layanan autentikasi belum tersedia. Hubungi administrator.",
      );
      return;
    }

    submitLockRef.current = true;
    setIsSubmitting(true);

    try {
      const result = await requestPasswordRecovery(client, email, origin);
      if (!result.ok) {
        setErrorMessage(result.error);
        return;
      }
      setSuccessState({
        message: result.message,
        redirectTo: result.redirectTo,
      });
    } finally {
      submitLockRef.current = false;
      setIsSubmitting(false);
    }
  }

  if (successState) {
    return (
      <div className="flex flex-col gap-5">
        <Alert variant="success" role="status">
          <AlertTitle>Tautan Pemulihan Dikirim</AlertTitle>
          <AlertDescription>{successState.message}</AlertDescription>
        </Alert>
        <p className="rounded-xl border border-border bg-background px-3.5 py-2.5 text-xs leading-relaxed text-muted-foreground">
          Tujuan verifikasi SAKUVA:{" "}
          <code className="font-semibold text-foreground">
            {successState.redirectTo}
          </code>
        </p>
        <div className="flex flex-col gap-2.5">
          <Link
            href="/login"
            className="inline-flex min-h-12 w-full items-center justify-center rounded-xl bg-primary px-5 py-2.5 text-base font-semibold text-primary-foreground no-underline transition-colors hover:bg-primary-hover focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
          >
            Kembali ke Halaman Masuk
          </Link>
          <Button
            type="button"
            variant="outline"
            size="lg"
            className="w-full"
            onClick={() => {
              setSuccessState(null);
              setErrorMessage(null);
            }}
          >
            Kirim Ulang ke Email Lain
          </Button>
        </div>
      </div>
    );
  }

  return (
    <div className="flex flex-col gap-5">
      <form onSubmit={handleSubmit} className="flex flex-col gap-4" noValidate>
        <div className="flex flex-col gap-1.5">
          <Label htmlFor="recovery-email">Email</Label>
          <Input
            id="recovery-email"
            name="email"
            type="email"
            autoComplete="email"
            placeholder="nama@email.com"
            value={email}
            onChange={(event) => {
              setEmail(event.target.value);
              if (errorMessage) {
                setErrorMessage(null);
              }
            }}
            disabled={isSubmitting}
            required
          />
        </div>

        {errorMessage ? (
          <Alert variant="destructive" role="alert">
            <AlertDescription>{errorMessage}</AlertDescription>
          </Alert>
        ) : null}

        <Button
          type="submit"
          size="lg"
          className="mt-1 w-full"
          disabled={isSubmitting}
        >
          {isSubmitting ? "Mengirim Tautan..." : "Kirim Tautan Pemulihan"}
        </Button>
      </form>

      <p className="text-center text-sm text-muted-foreground">
        Ingat kata sandi Anda?{" "}
        <Link
          href="/login"
          className="inline-flex min-h-11 items-center font-semibold text-primary underline-offset-4 hover:underline"
        >
          Masuk ke SAKUVA
        </Link>
      </p>
    </div>
  );
}
