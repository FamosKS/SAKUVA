import Link from "next/link";
import type { ReactNode } from "react";

import { logout } from "../app/logout/actions";
import { SakuvaLogo } from "./brand/sakuva-logo";
import { NavTabLink } from "./nav-tab-link";

type AppShellProps = {
  role: "user" | "admin";
  children: ReactNode;
};

type NavItem = {
  readonly href: string;
  readonly label: string;
  readonly group: "primary" | "analysis" | "account";
};

const USER_PORTAL_NAV_ITEMS: readonly NavItem[] = [
  { href: "/dashboard", label: "Beranda", group: "primary" },
  { href: "/transactions", label: "Transaksi", group: "primary" },
  { href: "/budgets", label: "Anggaran", group: "primary" },
  { href: "/tracking", label: "Tracking Harian", group: "primary" },
  { href: "/insights", label: "Insight", group: "analysis" },
  { href: "/health-check", label: "Kesehatan", group: "analysis" },
  { href: "/forecast", label: "Prediksi", group: "analysis" },
  { href: "/what-if", label: "What If?", group: "analysis" },
  { href: "/scenario-lab", label: "Scenario Lab", group: "analysis" },
  { href: "/guidance", label: "Panduan", group: "analysis" },
  { href: "/settings", label: "Profil", group: "account" },
] as const;

const ADMIN_PORTAL_NAV_ITEMS = [
  { href: "/admin", label: "Beranda Admin" },
  { href: "/admin/analytics", label: "Analitik Agregat" },
  { href: "/admin/guidance", label: "CMS Panduan" },
  { href: "/admin/rules", label: "Aturan Perilaku" },
  { href: "/admin/audit", label: "Log Audit" },
] as const;

const USER_PRIMARY_ITEMS = USER_PORTAL_NAV_ITEMS.filter(
  (item) => item.group === "primary",
);
const USER_ANALYSIS_ITEMS = USER_PORTAL_NAV_ITEMS.filter(
  (item) => item.group === "analysis",
);
const USER_ACCOUNT_ITEMS = USER_PORTAL_NAV_ITEMS.filter(
  (item) => item.group === "account",
);

export function AppShell({ role, children }: AppShellProps) {
  return (
    <div className="app-shell min-h-dvh bg-background text-foreground lg:grid lg:grid-cols-[264px_minmax(0,1fr)]">
      <a
        href="#main-content"
        className="sr-only focus:not-sr-only focus:fixed focus:left-4 focus:top-4 focus:z-50 focus:inline-flex focus:min-h-11 focus:items-center focus:rounded-xl focus:bg-primary focus:px-4 focus:py-2 focus:text-[15px] focus:font-semibold focus:text-primary-foreground focus:outline-none focus:ring-2 focus:ring-ring focus:ring-offset-2"
      >
        Lewati ke konten utama
      </a>
      <aside className="app-shell-sidebar flex flex-col border-b border-border-strong/70 bg-card lg:sticky lg:top-0 lg:h-dvh lg:overflow-y-auto lg:border-b-0 lg:border-r">
        <div className="flex min-h-18 items-center justify-between gap-3 border-b border-border bg-surface-inverse px-4 py-3 text-surface-inverse-foreground lg:px-5">
          <Link
            href={role === "admin" ? "/admin" : "/dashboard"}
            prefetch={false}
            className="inline-flex min-h-11 shrink-0 items-center rounded-lg px-1 no-underline focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-sakuva-mint focus-visible:ring-offset-2 focus-visible:ring-offset-surface-inverse"
          >
            <SakuvaLogo
              variant="dark"
              size="sm"
              subtitle={
                role === "admin" ? "Portal Administrator" : "Uangmu, Lebih Terarah"
              }
            />
          </Link>
          <form action={logout} className="lg:hidden">
            <button
              type="submit"
              className="inline-flex min-h-11 shrink-0 items-center rounded-xl border border-white/25 bg-white/10 px-4 py-2 text-[15px] font-semibold text-white transition-colors duration-150 ease-out hover:bg-white/20 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-sakuva-mint focus-visible:ring-offset-2 focus-visible:ring-offset-surface-inverse"
            >
              Keluar
            </button>
          </form>
        </div>

        {role === "user" ? (
          <nav
            aria-label="Navigasi utama portal pengguna"
            className="flex flex-col gap-3 px-3 py-3 lg:flex-1 lg:gap-5 lg:px-4 lg:py-5"
          >
            <div
              role="group"
              aria-labelledby="nav-group-utama"
              className="flex flex-col gap-1.5"
            >
              <span
                id="nav-group-utama"
                className="px-3 text-xs font-semibold uppercase tracking-wider text-muted-foreground"
              >
                Menu Utama
              </span>
              <div className="flex max-w-full flex-nowrap items-center gap-1 overflow-x-auto pb-0.5 lg:flex-col lg:items-stretch lg:overflow-visible lg:pb-0">
                {USER_PRIMARY_ITEMS.map((item) => (
                  <NavTabLink
                    key={item.href}
                    href={item.href}
                    label={item.label}
                    prefetch={false}
                  />
                ))}
              </div>
            </div>

            <div
              role="group"
              aria-labelledby="nav-group-analisis"
              className="flex flex-col gap-1.5 border-t border-border pt-3 lg:pt-4"
            >
              <span
                id="nav-group-analisis"
                className="px-3 text-xs font-semibold uppercase tracking-wider text-muted-foreground"
              >
                Analisis &amp; Simulasi
              </span>
              <div className="flex max-w-full flex-nowrap items-center gap-1 overflow-x-auto pb-0.5 lg:flex-col lg:items-stretch lg:overflow-visible lg:pb-0">
                {USER_ANALYSIS_ITEMS.map((item) => (
                  <NavTabLink
                    key={item.href}
                    href={item.href}
                    label={item.label}
                    prefetch={false}
                  />
                ))}
              </div>
            </div>

            <div
              role="group"
              aria-labelledby="nav-group-akun"
              className="flex flex-col gap-1.5 border-t border-border pt-3 lg:mt-auto lg:pt-4"
            >
              <span
                id="nav-group-akun"
                className="px-3 text-xs font-semibold uppercase tracking-wider text-muted-foreground"
              >
                Akun
              </span>
              <div className="flex max-w-full flex-nowrap items-center gap-1 overflow-x-auto pb-0.5 lg:flex-col lg:items-stretch lg:overflow-visible lg:pb-0">
                {USER_ACCOUNT_ITEMS.map((item) => (
                  <NavTabLink
                    key={item.href}
                    href={item.href}
                    label={item.label}
                    prefetch={false}
                  />
                ))}
              </div>
            </div>
          </nav>
        ) : (
          <nav
            aria-label="Navigasi utama portal administrator"
            className="flex flex-col gap-1.5 px-3 py-3 lg:flex-1 lg:px-4 lg:py-5"
          >
            <span className="px-3 text-xs font-semibold uppercase tracking-wider text-muted-foreground">
              Tata Kelola Admin
            </span>
            <div className="flex max-w-full flex-nowrap items-center gap-1 overflow-x-auto pb-0.5 lg:flex-col lg:items-stretch lg:overflow-visible lg:pb-0">
              {ADMIN_PORTAL_NAV_ITEMS.map((item) => (
                <NavTabLink
                  key={item.href}
                  href={item.href}
                  label={item.label}
                  prefetch={false}
                />
              ))}
            </div>
          </nav>
        )}
      </aside>

      <div className="flex min-w-0 flex-col">
        <header className="app-shell-header hidden lg:flex">
          <div className="flex items-center gap-2.5 text-[15px]">
            <span className="h-2.5 w-2.5 rounded-full bg-primary" aria-hidden="true" />
            <span className="font-semibold text-foreground">
              {role === "admin" ? "Portal Administrator" : "Portal Pengguna"}
            </span>
            <span className="text-muted-foreground" aria-hidden="true">·</span>
            <span className="font-medium text-muted-foreground">SAKUVA</span>
          </div>
          <form action={logout}>
            <button
              type="submit"
              className="inline-flex min-h-11 shrink-0 items-center rounded-xl border border-input bg-card px-4 py-2 text-[15px] font-semibold text-foreground transition-colors duration-150 ease-out hover:border-primary hover:bg-muted focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
            >
              Keluar
            </button>
          </form>
        </header>
        <div
          id="main-content"
          tabIndex={-1}
          className="app-shell-main focus:outline-none"
        >
          {children}
        </div>
      </div>
    </div>
  );
}
