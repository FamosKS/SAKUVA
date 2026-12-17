import Link from "next/link";
import type { ReactNode } from "react";

import { logoutWithResult } from "../app/logout/actions";
import { SakuvaLogo } from "./brand/sakuva-logo";
import { LogoutConfirmButton } from "./logout-confirm-button";
import { NavTabLink, type NavIconName } from "./nav-tab-link";
import {
  ResponsiveSidebarFrame,
  SidebarNavGroup,
} from "./sidebar-shell-client";

type AppShellProps = {
  role: "user" | "admin";
  children: ReactNode;
};

type NavItem = {
  readonly href: string;
  readonly label: string;
  readonly iconName: NavIconName;
  readonly group: "primary" | "analysis" | "preferences";
};

const USER_PORTAL_NAV_ITEMS: readonly NavItem[] = [
  {
    href: "/dashboard",
    label: "Beranda",
    iconName: "dashboard",
    group: "primary",
  },
  {
    href: "/transactions",
    label: "Transaksi",
    iconName: "transactions",
    group: "primary",
  },
  {
    href: "/budgets",
    label: "Anggaran",
    iconName: "budgets",
    group: "primary",
  },
  {
    href: "/tracking",
    label: "Tracking Harian",
    iconName: "tracking",
    group: "primary",
  },
  {
    href: "/insights",
    label: "Insight",
    iconName: "insights",
    group: "analysis",
  },
  {
    href: "/health-check",
    label: "Kesehatan",
    iconName: "health-check",
    group: "analysis",
  },
  {
    href: "/forecast",
    label: "Prediksi",
    iconName: "forecast",
    group: "analysis",
  },
  {
    href: "/what-if",
    label: "What If?",
    iconName: "what-if",
    group: "analysis",
  },
  {
    href: "/scenario-lab",
    label: "Scenario Lab",
    iconName: "scenario-lab",
    group: "analysis",
  },
  {
    href: "/guidance",
    label: "Learning Companion",
    iconName: "guidance",
    group: "preferences",
  },
  {
    href: "/settings",
    label: "Profil",
    iconName: "settings",
    group: "preferences",
  },
] as const;

const ADMIN_PORTAL_NAV_ITEMS: readonly {
  readonly href: string;
  readonly label: string;
  readonly iconName: NavIconName;
}[] = [
  { href: "/admin", label: "Beranda Admin", iconName: "admin-home" },
  {
    href: "/admin/analytics",
    label: "Analitik Agregat",
    iconName: "admin-analytics",
  },
  { href: "/admin/guidance", label: "CMS Panduan", iconName: "admin-guidance" },
  { href: "/admin/rules", label: "Aturan Perilaku", iconName: "admin-rules" },
  { href: "/admin/audit", label: "Log Audit", iconName: "admin-audit" },
] as const;

const USER_PRIMARY_ITEMS = USER_PORTAL_NAV_ITEMS.filter(
  (item) => item.group === "primary",
);
const USER_ANALYSIS_ITEMS = USER_PORTAL_NAV_ITEMS.filter(
  (item) => item.group === "analysis",
);
const USER_PREFERENCES_ITEMS = USER_PORTAL_NAV_ITEMS.filter(
  (item) => item.group === "preferences",
);

export function AppShell({ role, children }: AppShellProps) {
  const brandLink = (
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
  );

  return (
    <div className="app-shell min-h-dvh bg-background text-foreground lg:grid lg:grid-cols-[264px_minmax(0,1fr)]">
      <a
        href="#main-content"
        className="sr-only focus:not-sr-only focus:fixed focus:left-4 focus:top-4 focus:z-50 focus:inline-flex focus:min-h-11 focus:items-center focus:rounded-xl focus:bg-primary focus:px-4 focus:py-2 focus:text-[15px] focus:font-semibold focus:text-primary-foreground focus:outline-none focus:ring-2 focus:ring-ring focus:ring-offset-2"
      >
        Lewati ke konten utama
      </a>

      <ResponsiveSidebarFrame
        brand={brandLink}
        drawerBrand={brandLink}
        mobileFooter={
          <LogoutConfirmButton logoutAction={logoutWithResult} variant="sidebar" />
        }
      >
        {role === "user" ? (
          <nav
            aria-label="Navigasi utama portal pengguna"
            className="flex flex-1 flex-col gap-2.5 px-3 py-3 lg:px-3.5 lg:py-3.5"
          >
            <SidebarNavGroup id="nav-group-utama" label="Menu Utama">
              {USER_PRIMARY_ITEMS.map((item) => (
                <NavTabLink
                  key={item.href}
                  href={item.href}
                  label={item.label}
                  iconName={item.iconName}
                  prefetch={false}
                />
              ))}
            </SidebarNavGroup>

            <SidebarNavGroup
              id="nav-group-analisis"
              label="Analisis & Simulasi"
              withTopDivider
            >
              {USER_ANALYSIS_ITEMS.map((item) => (
                <NavTabLink
                  key={item.href}
                  href={item.href}
                  label={item.label}
                  iconName={item.iconName}
                  prefetch={false}
                />
              ))}
            </SidebarNavGroup>

            <SidebarNavGroup
              id="nav-group-preferensi"
              label="Preferensi"
              withTopDivider
            >
              {USER_PREFERENCES_ITEMS.map((item) => (
                <NavTabLink
                  key={item.href}
                  href={item.href}
                  label={item.label}
                  iconName={item.iconName}
                  prefetch={false}
                />
              ))}
            </SidebarNavGroup>
          </nav>
        ) : (
          <nav
            aria-label="Navigasi utama portal administrator"
            className="flex flex-1 flex-col gap-2.5 px-3 py-3 lg:px-3.5 lg:py-3.5"
          >
            <SidebarNavGroup id="nav-group-admin" label="Tata Kelola Admin">
              {ADMIN_PORTAL_NAV_ITEMS.map((item) => (
                <NavTabLink
                  key={item.href}
                  href={item.href}
                  label={item.label}
                  iconName={item.iconName}
                  prefetch={false}
                />
              ))}
            </SidebarNavGroup>
          </nav>
        )}
      </ResponsiveSidebarFrame>

      <div className="flex min-w-0 flex-col">
        <header className="app-shell-header hidden lg:flex">
          <div className="flex items-center gap-2.5 text-[15px]">
            <span
              className="h-2.5 w-2.5 rounded-full bg-primary"
              aria-hidden="true"
            />
            <span className="font-semibold text-foreground">
              {role === "admin" ? "Portal Administrator" : "Portal Pengguna"}
            </span>
            <span className="text-muted-foreground" aria-hidden="true">
              ·
            </span>
            <span className="font-medium text-muted-foreground">SAKUVA</span>
          </div>
          <LogoutConfirmButton logoutAction={logoutWithResult} variant="header" />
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
