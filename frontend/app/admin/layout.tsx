import type { ReactNode } from "react";
import Link from "next/link";
import { redirect } from "next/navigation";

import { AppShell } from "../../components/app-shell";
import {
  AuthenticationRequiredError,
  ForbiddenError,
  requireAdmin,
} from "../../lib/auth/guards";
import { getServerSupabaseClient } from "../../lib/supabase/server";

export const dynamic = "force-dynamic";

export default async function AdminLayout({
  children,
}: Readonly<{ children: ReactNode }>) {
  try {
    await requireAdmin(await getServerSupabaseClient());
  } catch (error) {
    if (error instanceof AuthenticationRequiredError) {
      redirect("/login");
    }
    if (error instanceof ForbiddenError) {
      return (
        <main className="auth-shell-main" role="alert">
          <h1>Akses terbatas</h1>
          <p>Halaman ini hanya tersedia untuk administrator yang berwenang.</p>
          <p>
            <Link href="/">Kembali ke beranda</Link>
          </p>
        </main>
      );
    }
    throw error;
  }

  return <AppShell role="admin">{children}</AppShell>;
}
