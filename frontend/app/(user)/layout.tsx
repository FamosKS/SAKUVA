import type { ReactNode } from "react";
import Link from "next/link";
import { redirect } from "next/navigation";

import { logout } from "../logout/actions";
import { AppShell } from "../../components/app-shell";
import { getRequestStudentRouteAccess } from "../../lib/portal/server";

export const dynamic = "force-dynamic";

export default async function UserLayout({
  children,
}: Readonly<{ children: ReactNode }>) {
  let access;
  try {
    access = await getRequestStudentRouteAccess();
  } catch {
    return (
      <main className="auth-shell-main flex flex-col gap-3" role="alert">
        <h1>Layanan autentikasi sedang tidak tersedia</h1>
        <p>
          Sesi akun belum dapat diverifikasi saat ini. Silakan coba muat ulang
          atau masuk kembali.
        </p>
        <p>
          <Link href="/login" prefetch={false}>
            Kembali ke halaman masuk
          </Link>
        </p>
      </main>
    );
  }

  if (access.status === "redirect") {
    redirect(access.location);
  }

  if (access.status === "forbidden") {
    return (
      <main className="auth-shell-main" role="alert">
        <h1>Akses terbatas</h1>
        <p>Peran akun Anda tidak dikenali atau tidak memiliki izin untuk halaman ini.</p>
        <form action={logout}>
          <button type="submit">Keluar</button>
        </form>
      </main>
    );
  }

  return <AppShell role={access.identity.role}>{children}</AppShell>;
}
