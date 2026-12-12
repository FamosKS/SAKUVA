import type { ReactNode } from "react";
import Link from "next/link";
import { redirect } from "next/navigation";

import { AppShell } from "../../components/app-shell";
import { getRequestAdminRouteAccess } from "../../lib/portal/server";
import { logout } from "../logout/actions";

export const dynamic = "force-dynamic";

export default async function AdminLayout({
  children,
}: Readonly<{ children: ReactNode }>) {
  let access;
  try {
    access = await getRequestAdminRouteAccess();
  } catch {
    return (
      <main className="auth-shell-main flex flex-col gap-4" role="alert">
        <h1 className="text-2xl font-bold tracking-tight text-foreground">
          Layanan autentikasi sedang tidak tersedia
        </h1>
        <p className="text-[15px] leading-relaxed text-muted-foreground">
          Sesi administrator belum dapat diverifikasi saat ini. Periksa koneksi
          layanan autentikasi lalu coba muat ulang.
        </p>
        <div className="flex flex-wrap gap-3 pt-1">
          <Link
            href="/login"
            prefetch={false}
            className="inline-flex min-h-11 items-center rounded-xl bg-primary px-4 py-2 text-[15px] font-semibold text-primary-foreground no-underline transition-colors hover:bg-primary-hover"
          >
            Kembali ke halaman masuk
          </Link>
        </div>
      </main>
    );
  }

  if (access.status === "redirect") {
    redirect(access.location);
  }

  if (access.status === "forbidden") {
    return (
      <main className="auth-shell-main flex flex-col gap-4" role="alert">
        <h1 className="text-2xl font-bold tracking-tight text-foreground">
          Akses terbatas
        </h1>
        <p className="text-[15px] leading-relaxed text-muted-foreground">
          Halaman ini hanya tersedia untuk administrator yang berwenang.
        </p>
        <div className="flex flex-wrap items-center gap-3 pt-1">
          <Link
            href="/dashboard"
            prefetch={false}
            className="inline-flex min-h-11 items-center rounded-xl bg-primary px-4 py-2 text-[15px] font-semibold text-primary-foreground no-underline transition-colors hover:bg-primary-hover"
          >
            Kembali ke beranda
          </Link>
          <form action={logout}>
            <button
              type="submit"
              className="inline-flex min-h-11 items-center rounded-xl border border-input bg-card px-4 py-2 text-[15px] font-semibold text-foreground transition-colors hover:border-primary hover:bg-muted focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
            >
              Keluar &amp; Ganti Akun
            </button>
          </form>
        </div>
      </main>
    );
  }

  return <AppShell role="admin">{children}</AppShell>;
}
