"use client";

import Link from "next/link";

import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { Button } from "@/components/ui/button";

export default function UserPortalError({
  reset,
}: Readonly<{
  error: Error & { digest?: string };
  reset: () => void;
}>) {
  return (
    <main className="auth-shell-main flex flex-col gap-4" role="alert">
      <Alert variant="destructive">
        <AlertTitle>Halaman Portal Belum Dapat Dimuat</AlertTitle>
        <AlertDescription>
          Terjadi kendala sementara saat memuat layanan SAKUVA. Data keuangan
          Anda tidak diubah. Silakan coba muat ulang halaman ini.
        </AlertDescription>
      </Alert>
      <div className="flex flex-wrap items-center gap-3">
        <Button type="button" onClick={reset}>
          Coba Lagi
        </Button>
        <Link
          href="/dashboard"
          prefetch={false}
          className="inline-flex min-h-11 items-center rounded-xl border border-input bg-card px-4 py-2 text-[15px] font-semibold text-foreground no-underline transition-colors hover:border-primary hover:bg-muted"
        >
          Kembali ke Beranda
        </Link>
      </div>
    </main>
  );
}

