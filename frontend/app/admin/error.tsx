"use client";

import Link from "next/link";

import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { Button } from "@/components/ui/button";

export default function AdminError({
  reset,
}: Readonly<{
  error: Error & { digest?: string };
  reset: () => void;
}>) {
  return (
    <main className="auth-shell-main flex flex-col gap-4" role="alert">
      <Alert variant="destructive">
        <AlertTitle>Portal Admin Sedang Tidak Tersedia</AlertTitle>
        <AlertDescription>
          Terjadi kendala saat memverifikasi sesi atau memuat layanan
          administrasi SAKUVA. Silakan coba lagi beberapa saat.
        </AlertDescription>
      </Alert>
      <div className="flex flex-wrap items-center gap-3">
        <Button type="button" onClick={reset}>
          Coba Lagi
        </Button>
        <Link
          href="/admin"
          prefetch={false}
          className="inline-flex min-h-11 items-center rounded-lg border border-border bg-card px-4 py-2 text-sm font-medium text-sakuva-dark no-underline hover:bg-muted"
        >
          Kembali ke Beranda Admin
        </Link>
      </div>
    </main>
  );
}

