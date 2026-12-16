"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { useState } from "react";

type NavTabLinkProps = {
  href: string;
  label: string;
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
  prefetch = false,
}: NavTabLinkProps) {
  const pathname = usePathname();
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
      }}
      className={
        active
          ? "inline-flex min-h-11 shrink-0 items-center justify-between gap-2 whitespace-nowrap rounded-xl bg-primary px-3.5 py-2.5 text-[15px] font-semibold text-primary-foreground no-underline transition-[background-color,color,transform] duration-150 ease-out active:scale-[0.98] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2 lg:w-full"
          : isPending
            ? "inline-flex min-h-11 shrink-0 items-center justify-between gap-2 whitespace-nowrap rounded-xl border border-primary/35 bg-secondary px-3.5 py-2.5 text-[15px] font-semibold text-primary no-underline transition-[background-color,color,transform] duration-150 ease-out focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2 lg:w-full"
            : "inline-flex min-h-11 shrink-0 items-center justify-between gap-2 whitespace-nowrap rounded-xl border border-transparent px-3.5 py-2.5 text-[15px] font-medium text-foreground/80 no-underline transition-[background-color,color,transform] duration-150 ease-out hover:bg-muted hover:text-foreground active:scale-[0.98] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2 lg:w-full"
      }
    >
      <span>{label}</span>
      {active ? (
        <span
          className="h-2 w-2 shrink-0 rounded-full bg-sakuva-mint"
          aria-hidden="true"
        />
      ) : null}
    </Link>
  );
}
