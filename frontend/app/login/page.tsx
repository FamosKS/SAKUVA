import Link from "next/link";

import { AuthShell } from "../../components/auth-shell";
import { PasswordInput } from "../../components/auth/password-input";
import { Alert, AlertDescription } from "../../components/ui/alert";
import { Button } from "../../components/ui/button";
import { Input } from "../../components/ui/input";
import { Label } from "../../components/ui/label";
import { login } from "./actions";

type LoginPageProps = {
  searchParams?: Promise<{ error?: string | string[] }>;
};

export default async function LoginPage({ searchParams }: LoginPageProps) {
  const params = searchParams ? await searchParams : undefined;
  const errorMessage =
    typeof params?.error === "string" && params.error.trim().length > 0
      ? params.error
      : null;

  return (
    <AuthShell title="Masuk ke SAKUVA">
      <form action={login} className="flex flex-col gap-4">
        <div className="flex flex-col gap-1.5">
          <Label htmlFor="login-email">Email</Label>
          <Input
            id="login-email"
            name="email"
            type="email"
            autoComplete="email"
            placeholder="nama@email.com"
            required
          />
        </div>
        <div className="flex flex-col gap-1.5">
          <div className="flex items-center justify-between gap-2">
            <Label htmlFor="login-password">Password</Label>
            <Link
              href="/forgot-password"
              className="inline-flex min-h-9 items-center text-sm font-semibold text-primary underline-offset-4 hover:underline"
            >
              Lupa password?
            </Link>
          </div>
          <PasswordInput
            id="login-password"
            name="password"
            autoComplete="current-password"
            placeholder="Masukkan kata sandi"
            required
          />
        </div>
        {errorMessage ? (
          <Alert variant="destructive" role="alert">
            <AlertDescription>{errorMessage}</AlertDescription>
          </Alert>
        ) : null}
        <Button type="submit" size="lg" className="mt-1 w-full">
          Masuk ke SAKUVA
        </Button>
      </form>
      <p className="text-center text-sm text-muted-foreground">
        Belum punya akun?{" "}
        <Link
          href="/register"
          className="inline-flex min-h-11 items-center font-semibold text-primary underline-offset-4 hover:underline"
        >
          Daftar
        </Link>
      </p>
    </AuthShell>
  );
}
