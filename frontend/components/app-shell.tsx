import Link from "next/link";
import type { ReactNode } from "react";

import { logout } from "../app/logout/actions";

type AppShellProps = {
  role: "user" | "admin";
  children: ReactNode;
};

const USER_PORTAL_NAV_ITEMS = [
  { href: "/", label: "Dashboard" },
  { href: "/transactions", label: "Transaksi" },
  { href: "/budgets", label: "Anggaran" },
  { href: "/tracking", label: "Tracking Harian" },
  { href: "/insights", label: "Insight" },
  { href: "/forecast", label: "Prediksi" },
  { href: "/guidance", label: "Panduan" },
  { href: "/settings", label: "Pengaturan" },
] as const;

const ADMIN_PORTAL_NAV_ITEMS = [
  { href: "/admin", label: "Beranda Admin" },
  { href: "/admin/analytics", label: "Analitik Agregat" },
  { href: "/admin/guidance", label: "CMS Panduan" },
  { href: "/admin/rules", label: "Aturan Perilaku" },
  { href: "/admin/audit", label: "Log Audit" },
] as const;

export function AppShell({ role, children }: AppShellProps) {
  return (
    <div className="app-shell min-h-screen bg-background">
      <header className="app-shell-header">
        <div className="flex flex-wrap items-center gap-3">
          <Link
            href={role === "admin" ? "/admin" : "/"}
            className="inline-flex min-h-11 items-center gap-2 text-base font-bold tracking-tight text-white no-underline"
          >
            <span>SAKUVA</span>
            <span className="rounded-full bg-sakuva-mint/20 px-2.5 py-0.5 text-xs font-medium text-sakuva-mint">
              {role === "admin" ? "Admin Portal" : "Portal Pengguna"}
            </span>
          </Link>
          {role === "user" ? (
            <nav
              aria-label="Navigasi utama portal pengguna"
              className="flex flex-wrap items-center gap-1"
            >
              {USER_PORTAL_NAV_ITEMS.map((item) => (
                <Link
                  key={item.href}
                  href={item.href}
                  className="inline-flex min-h-11 items-center rounded-lg px-3 py-2 text-sm font-medium text-white/90 transition-colors hover:bg-white/10 hover:text-white"
                >
                  {item.label}
                </Link>
              ))}
            </nav>
          ) : (
            <nav
              aria-label="Navigasi utama portal administrator"
              className="flex flex-wrap items-center gap-1"
            >
              {ADMIN_PORTAL_NAV_ITEMS.map((item) => (
                <Link
                  key={item.href}
                  href={item.href}
                  className="inline-flex min-h-11 items-center rounded-lg px-3 py-2 text-sm font-medium text-white/90 transition-colors hover:bg-white/10 hover:text-white"
                >
                  {item.label}
                </Link>
              ))}
            </nav>
          )}
        </div>
        <form action={logout}>
          <button
            type="submit"
            className="inline-flex min-h-11 items-center rounded-lg border border-white/25 px-4 py-2 text-sm font-medium text-white transition-colors hover:bg-white/10"
          >
            Keluar
          </button>
        </form>
      </header>
      <div className="app-shell-main">{children}</div>
    </div>
  );
}
