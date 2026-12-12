"use client";

import { useEffect, useRef, useState } from "react";
import Link from "next/link";
import { Menu, X } from "lucide-react";

import { SakuvaLogo } from "@/components/brand/sakuva-logo";

const NAV_LINKS = [
  { href: "#beranda", label: "Beranda" },
  { href: "#fitur", label: "Fitur" },
  { href: "#tentang", label: "Tentang SAKUVA" },
  { href: "#cara-kerja", label: "Panduan" },
] as const;

export function LandingHeader() {
  const [menuOpen, setMenuOpen] = useState(false);
  const triggerRef = useRef<HTMLButtonElement>(null);

  useEffect(() => {
    if (!menuOpen) {
      return;
    }
    function handleKeyDown(event: KeyboardEvent) {
      if (event.key === "Escape") {
        setMenuOpen(false);
        triggerRef.current?.focus();
      }
    }
    window.addEventListener("keydown", handleKeyDown);
    return () => window.removeEventListener("keydown", handleKeyDown);
  }, [menuOpen]);

  return (
    <header className="sticky top-0 z-40 border-b border-border-strong/70 bg-card/95 backdrop-blur-xs">
      <div className="mx-auto flex min-h-18 w-full max-w-6xl items-center justify-between gap-4 px-4 py-2.5 sm:px-6 lg:px-8">
        <Link
          href="/"
          className="inline-flex min-h-11 shrink-0 items-center rounded-lg pr-2 no-underline focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
          aria-label="SAKUVA Beranda"
        >
          <SakuvaLogo size="md" />
        </Link>

        <nav
          aria-label="Navigasi utama halaman publik"
          className="hidden items-center gap-1 lg:flex"
        >
          {NAV_LINKS.map((item) => (
            <a
              key={item.href}
              href={item.href}
              className="inline-flex min-h-11 items-center rounded-xl px-3.5 py-2 text-[15px] font-semibold text-foreground/85 no-underline transition-colors duration-150 ease-out hover:bg-muted hover:text-primary focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
            >
              {item.label}
            </a>
          ))}
        </nav>

        <div className="hidden items-center gap-2.5 lg:flex">
          <Link
            href="/login"
            className="inline-flex min-h-11 items-center justify-center rounded-xl border border-input bg-card px-4 py-2 text-[15px] font-semibold text-foreground no-underline transition-colors duration-150 ease-out hover:border-primary hover:bg-muted focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
          >
            Masuk
          </Link>
          <Link
            href="/register"
            className="inline-flex min-h-11 items-center justify-center rounded-xl bg-primary px-5 py-2 text-[15px] font-semibold text-primary-foreground no-underline transition-[background-color,transform] duration-150 ease-out hover:bg-primary-hover active:scale-[0.97] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
          >
            Mulai Sekarang
          </Link>
        </div>

        <button
          ref={triggerRef}
          type="button"
          aria-expanded={menuOpen}
          aria-controls="landing-mobile-nav"
          aria-label={menuOpen ? "Tutup menu navigasi" : "Buka menu navigasi"}
          onClick={() => setMenuOpen((prev) => !prev)}
          className="inline-flex min-h-11 items-center gap-2 rounded-xl border border-input bg-card px-3.5 py-2 text-[15px] font-semibold text-foreground transition-colors duration-150 ease-out hover:border-primary hover:bg-muted focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2 lg:hidden"
        >
          {menuOpen ? (
            <X className="h-5 w-5" aria-hidden="true" />
          ) : (
            <Menu className="h-5 w-5" aria-hidden="true" />
          )}
          <span>Menu</span>
        </button>
      </div>

      {menuOpen ? (
        <div
          id="landing-mobile-nav"
          className="border-t border-border-strong/70 bg-card px-4 py-4 sm:px-6 lg:hidden"
        >
          <nav
            aria-label="Navigasi seluler halaman publik"
            className="flex flex-col gap-1"
          >
            {NAV_LINKS.map((item) => (
              <a
                key={item.href}
                href={item.href}
                onClick={() => setMenuOpen(false)}
                className="inline-flex min-h-11 items-center rounded-xl px-3.5 py-2.5 text-base font-semibold text-foreground no-underline transition-colors duration-150 ease-out hover:bg-muted"
              >
                {item.label}
              </a>
            ))}
          </nav>
          <div className="mt-4 flex flex-col gap-2.5 border-t border-border pt-4 sm:flex-row">
            <Link
              href="/login"
              onClick={() => setMenuOpen(false)}
              className="inline-flex min-h-12 flex-1 items-center justify-center rounded-xl border border-input bg-card px-4 py-2.5 text-base font-semibold text-foreground no-underline transition-colors hover:border-primary hover:bg-muted"
            >
              Masuk
            </Link>
            <Link
              href="/register"
              onClick={() => setMenuOpen(false)}
              className="inline-flex min-h-12 flex-1 items-center justify-center rounded-xl bg-primary px-5 py-2.5 text-base font-semibold text-primary-foreground no-underline transition-colors hover:bg-primary-hover"
            >
              Mulai Sekarang
            </Link>
          </div>
        </div>
      ) : null}
    </header>
  );
}
