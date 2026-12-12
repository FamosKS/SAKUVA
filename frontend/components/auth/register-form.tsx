"use client";

import { useRef, useState, type FormEvent } from "react";
import Link from "next/link";

import { PasswordInput } from "@/components/auth/password-input";
import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import {
  registerWithSupabase,
  validateRegistrationInput,
  type RegistrationFieldErrors,
  type SignUpClient,
} from "@/lib/auth/register";
import { createBrowserSupabaseClient } from "@/lib/supabase/browser";
import { getSupabaseConfig } from "@/lib/supabase/config";

type RegisterFormProps = {
  createClient?: () => SignUpClient;
};

type RegistrationSuccessState = {
  title: string;
  message: string;
  requiresEmailConfirmation: boolean;
};

function createDefaultBrowserClient(): SignUpClient {
  // Static NEXT_PUBLIC_* reads allow Next.js client bundler replacement while
  // delegating validation and instantiation to the shared Supabase helpers.
  const config = getSupabaseConfig({
    NEXT_PUBLIC_SUPABASE_URL: process.env.NEXT_PUBLIC_SUPABASE_URL,
    NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY:
      process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY,
  });
  return createBrowserSupabaseClient(config) as unknown as SignUpClient;
}

export function RegisterForm({
  createClient = createDefaultBrowserClient,
}: RegisterFormProps) {
  const [fullName, setFullName] = useState("");
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [confirmPassword, setConfirmPassword] = useState("");
  const [fieldErrors, setFieldErrors] = useState<RegistrationFieldErrors>({});
  const [formError, setFormError] = useState<string | null>(null);
  const [successState, setSuccessState] =
    useState<RegistrationSuccessState | null>(null);
  const [isSubmitting, setIsSubmitting] = useState(false);
  const inFlightRef = useRef(false);

  function clearFieldError(field: keyof RegistrationFieldErrors) {
    setFieldErrors((prev) => {
      if (!prev[field]) {
        return prev;
      }
      const next = { ...prev };
      delete next[field];
      return next;
    });
  }

  async function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();

    if (inFlightRef.current) {
      return;
    }

    setFormError(null);
    setSuccessState(null);

    const validation = validateRegistrationInput({
      fullName,
      email,
      password,
      confirmPassword,
    });
    if (!validation.ok) {
      setFieldErrors(validation.fieldErrors);
      return;
    }

    setFieldErrors({});
    inFlightRef.current = true;
    setIsSubmitting(true);

    try {
      let client: SignUpClient;
      try {
        client = createClient();
      } catch {
        setFormError(
          "Konfigurasi autentikasi belum tersedia. Silakan muat ulang halaman atau hubungi pengelola lokal.",
        );
        return;
      }

      const emailRedirectTo =
        typeof window !== "undefined" && window.location?.origin
          ? `${window.location.origin}/login`
          : undefined;

      const result = await registerWithSupabase(
        client,
        {
          fullName,
          email,
          password,
          confirmPassword,
        },
        { emailRedirectTo },
      );

      if (!result.ok) {
        if (result.fieldErrors) {
          setFieldErrors(result.fieldErrors);
        } else {
          setFieldErrors({});
          setFormError(result.error);
        }
        return;
      }

      setFieldErrors({});
      setPassword("");
      setConfirmPassword("");
      setSuccessState({
        title: result.requiresEmailConfirmation
          ? "Periksa Email Anda"
          : "Akun Berhasil Dibuat",
        message: result.message,
        requiresEmailConfirmation: result.requiresEmailConfirmation,
      });
    } finally {
      inFlightRef.current = false;
      setIsSubmitting(false);
    }
  }

  if (successState) {
    return (
      <div className="flex flex-col gap-5">
        <Alert variant="success" role="status">
          <AlertTitle>{successState.title}</AlertTitle>
          <AlertDescription>{successState.message}</AlertDescription>
        </Alert>

        <Link
          href="/login"
          className="inline-flex min-h-12 w-full items-center justify-center rounded-xl bg-primary px-6 py-3 text-sm font-semibold text-primary-foreground no-underline transition-colors duration-150 ease-out hover:bg-primary-hover focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
        >
          Masuk ke SAKUVA
        </Link>
      </div>
    );
  }

  return (
    <div className="flex flex-col gap-5">

      <form
        onSubmit={handleSubmit}
        noValidate
        aria-busy={isSubmitting}
        className="flex flex-col gap-4"
      >
        <div className="flex flex-col gap-1.5">
          <Label htmlFor="register-full-name">Nama lengkap</Label>
          <Input
            id="register-full-name"
            name="fullName"
            type="text"
            autoComplete="name"
            placeholder="Masukkan nama lengkap"
            value={fullName}
            disabled={isSubmitting}
            aria-required="true"
            aria-invalid={Boolean(fieldErrors.fullName)}
            aria-describedby={
              fieldErrors.fullName ? "register-full-name-error" : undefined
            }
            onChange={(event) => {
              setFullName(event.target.value);
              clearFieldError("fullName");
            }}
          />
          {fieldErrors.fullName ? (
            <p
              id="register-full-name-error"
              role="alert"
              className="text-xs font-medium text-danger"
            >
              {fieldErrors.fullName}
            </p>
          ) : null}
        </div>

        <div className="flex flex-col gap-1.5">
          <Label htmlFor="register-email">Email</Label>
          <Input
            id="register-email"
            name="email"
            type="email"
            autoComplete="email"
            placeholder="nama@email.com"
            value={email}
            disabled={isSubmitting}
            aria-required="true"
            aria-invalid={Boolean(fieldErrors.email)}
            aria-describedby={
              fieldErrors.email ? "register-email-error" : undefined
            }
            onChange={(event) => {
              setEmail(event.target.value);
              clearFieldError("email");
            }}
          />
          {fieldErrors.email ? (
            <p
              id="register-email-error"
              role="alert"
              className="text-xs font-medium text-danger"
            >
              {fieldErrors.email}
            </p>
          ) : null}
        </div>

        <div className="flex flex-col gap-1.5">
          <Label htmlFor="register-password">Password</Label>
          <PasswordInput
            id="register-password"
            name="password"
            autoComplete="new-password"
            placeholder="Minimal 6 karakter"
            value={password}
            disabled={isSubmitting}
            aria-required="true"
            aria-invalid={Boolean(fieldErrors.password)}
            aria-describedby={
              fieldErrors.password
                ? "register-password-error"
                : "register-password-hint"
            }
            onChange={(event) => {
              setPassword(event.target.value);
              clearFieldError("password");
            }}
          />
          {fieldErrors.password ? (
            <p
              id="register-password-error"
              role="alert"
              className="text-xs font-medium text-danger"
            >
              {fieldErrors.password}
            </p>
          ) : (
            <p
              id="register-password-hint"
              className="text-xs text-muted-foreground"
            >
              Gunakan minimal 6 karakter agar akunmu tetap aman.
            </p>
          )}
        </div>

        <div className="flex flex-col gap-1.5">
          <Label htmlFor="register-confirm-password">Konfirmasi password</Label>
          <PasswordInput
            id="register-confirm-password"
            name="confirmPassword"
            autoComplete="new-password"
            placeholder="Ulangi kata sandi"
            value={confirmPassword}
            disabled={isSubmitting}
            aria-required="true"
            aria-invalid={Boolean(fieldErrors.confirmPassword)}
            aria-describedby={
              fieldErrors.confirmPassword
                ? "register-confirm-password-error"
                : undefined
            }
            onChange={(event) => {
              setConfirmPassword(event.target.value);
              clearFieldError("confirmPassword");
            }}
          />
          {fieldErrors.confirmPassword ? (
            <p
              id="register-confirm-password-error"
              role="alert"
              className="text-xs font-medium text-danger"
            >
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
          disabled={isSubmitting}
          className="mt-1 w-full"
        >
          {isSubmitting ? "Membuat Akun..." : "Buat Akun"}
        </Button>
      </form>

      <p className="text-center text-sm text-muted-foreground">
        Sudah punya akun?{" "}
        <Link
          href="/login"
          className="inline-flex min-h-11 items-center font-semibold text-primary underline-offset-4 hover:underline"
        >
          Masuk
        </Link>
      </p>
    </div>
  );
}
