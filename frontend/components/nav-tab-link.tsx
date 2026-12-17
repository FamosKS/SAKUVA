"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { useState } from "react";
import {
  ArrowLeftRight,
  BarChart3,
  BookOpen,
  CalendarCheck,
  FlaskConical,
  HeartPulse,
  LayoutDashboard,
  PieChart,
  ScrollText,
  ShieldCheck,
  SlidersHorizontal,
  TrendingUp,
  UserRound,
  type LucideIcon,
} from "lucide-react";

import { useSidebarDrawer } from "./sidebar-shell-client";

export type NavIconName =
  | "dashboard"
  | "transactions"
  | "budgets"
  | "tracking"
  | "insights"
  | "health-check"
  | "forecast"
  | "what-if"
  | "scenario-lab"
  | "guidance"
  | "settings"
  | "admin-home"
  | "admin-analytics"
  | "admin-guidance"
  | "admin-rules"
  | "admin-audit";

const NAV_ICONS: Record<NavIconName, LucideIcon> = {
  dashboard: LayoutDashboard,
  transactions: ArrowLeftRight,
  budgets: PieChart,
  tracking: CalendarCheck,
  insights: BarChart3,
  "health-check": HeartPulse,
  forecast: TrendingUp,
  "what-if": SlidersHorizontal,
  "scenario-lab": FlaskConical,
  guidance: BookOpen,
  settings: UserRound,
  "admin-home": ShieldCheck,
  "admin-analytics": BarChart3,
  "admin-guidance": BookOpen,
  "admin-rules": SlidersHorizontal,
  "admin-audit": ScrollText,
};

type NavTabLinkProps = {
  href: string;
  label: string;
  iconName?: NavIconName;
  prefetch?: boolean;
};

export function isNavTabActive(pathname: string | null, href: string): boolean {
  if (!pathname) {
    return false;
  }
  if (href === "/" || href === "/dashboard" || href === "/admin") {
    return pathname === href;
  }
  return pathname === href || pathname.startsWith(`${href}/`);
}

export function NavTabLink({
  href,
  label,
  iconName,
  prefetch = false,
}: NavTabLinkProps) {
  const pathname = usePathname();
  const { closeDrawer } = useSidebarDrawer();
  const [prevPathname, setPrevPathname] = useState(pathname);
  const [pendingFromPath, setPendingFromPath] = useState<string | null>(null);
  if (pathname !== prevPathname) {
    setPrevPathname(pathname);
    if (pendingFromPath !== null) {
      setPendingFromPath(null);
    }
  }
  const active = isNavTabActive(pathname, href);
  const isPending =
    !active && pendingFromPath !== null && pendingFromPath === pathname;
  const Icon = iconName ? NAV_ICONS[iconName] : null;

  return (
    <Link
      href={href}
      prefetch={prefetch}
      aria-current={active ? "page" : undefined}
      data-active={active ? "true" : undefined}
      data-pending={isPending ? "true" : undefined}
      onClick={() => {
        if (!active) {
          setPendingFromPath(pathname ?? "");
        }
        closeDrawer();
      }}
      className={
        active
          ? "group relative inline-flex min-h-11 w-full shrink-0 items-center justify-between gap-2.5 whitespace-nowrap rounded-xl bg-primary px-3 py-2 text-[15px] font-semibold text-primary-foreground no-underline transition-[background-color,color,transform] duration-150 ease-out active:scale-[0.98] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
          : isPending
            ? "group relative inline-flex min-h-11 w-full shrink-0 items-center justify-between gap-2.5 whitespace-nowrap rounded-xl border border-primary/35 bg-secondary px-3 py-2 text-[15px] font-semibold text-primary no-underline transition-[background-color,color,transform] duration-150 ease-out focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
            : "group relative inline-flex min-h-11 w-full shrink-0 items-center justify-between gap-2.5 whitespace-nowrap rounded-xl border border-transparent px-3 py-2 text-[15px] font-medium text-foreground/85 no-underline transition-[background-color,color,transform] duration-150 ease-out hover:bg-muted hover:text-foreground active:scale-[0.98] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
      }
    >
      <span className="flex min-w-0 items-center gap-2.5">
        {Icon ? (
          <Icon
            className={
              active
                ? "h-[18px] w-[18px] shrink-0 text-sakuva-mint"
                : isPending
                  ? "h-[18px] w-[18px] shrink-0 text-primary"
                  : "h-[18px] w-[18px] shrink-0 text-muted-foreground transition-colors group-hover:text-primary"
            }
            strokeWidth={1.9}
            aria-hidden="true"
          />
        ) : null}
        <span className="truncate">{label}</span>
      </span>
      {active ? (
        <span
          className="h-2 w-2 shrink-0 rounded-full bg-sakuva-mint"
          aria-hidden="true"
        />
      ) : null}
    </Link>
  );
}
