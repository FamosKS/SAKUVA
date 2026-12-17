"use client";

import { useCallback, useEffect, useRef, useState, type MouseEvent } from "react";
import Link from "next/link";
import { Menu, X } from "lucide-react";

import { SakuvaLogo } from "@/components/brand/sakuva-logo";

export const LANDING_NAV_LINKS = [
  { href: "#beranda", id: "beranda", label: "Beranda" },
  { href: "#tentang", id: "tentang", label: "Tentang SAKUVA" },
  { href: "#fitur", id: "fitur", label: "Fitur" },
  { href: "#cara-kerja", id: "cara-kerja", label: "Panduan" },
] as const;

export type LandingNavHref = (typeof LANDING_NAV_LINKS)[number]["href"];

function isLandingNavHref(value: string): value is LandingNavHref {
  return LANDING_NAV_LINKS.some((item) => item.href === value);
}

function prefersReducedMotion(): boolean {
  if (typeof window === "undefined" || typeof window.matchMedia !== "function") {
    return false;
  }
  return window.matchMedia("(prefers-reduced-motion: reduce)").matches;
}

export function LandingHeader() {
  const [menuOpen, setMenuOpen] = useState(false);
  const [activeHref, setActiveHref] = useState<LandingNavHref>("#beranda");
  const [scrolled, setScrolled] = useState(false);
  const headerRef = useRef<HTMLElement>(null);
  const triggerRef = useRef<HTMLButtonElement>(null);
  const scrollLockUntilRef = useRef<number>(0);

  const scrollToSection = useCallback(
    (sectionId: string, updateHash: boolean) => {
      if (typeof window === "undefined" || typeof document === "undefined") {
        return false;
      }
      const target = document.getElementById(sectionId);
      if (!target) {
        return false;
      }

      const href = `#${sectionId}`;
      if (isLandingNavHref(href)) {
        setActiveHref(href);
      }

      const headerHeight = headerRef.current?.getBoundingClientRect().height ?? 84;
      const topOffset =
        sectionId === "beranda"
          ? 0
          : Math.max(
              0,
              Math.round(
                target.getBoundingClientRect().top +
                  window.scrollY -
                  (headerHeight + 16),
              ),
            );

      scrollLockUntilRef.current = Date.now() + 750;
      const behavior: ScrollBehavior = prefersReducedMotion()
        ? "auto"
        : "smooth";

      if (typeof window.scrollTo === "function") {
        window.scrollTo({ top: topOffset, behavior });
      }

      if (updateHash && window.location.hash !== href) {
        window.history.pushState(null, "", href);
      }
      return true;
    },
    [],
  );

  const handleNavClick = useCallback(
    (
      event: MouseEvent<HTMLAnchorElement>,
      href: LandingNavHref,
      sectionId: string,
    ) => {
      if (
        event.metaKey ||
        event.ctrlKey ||
        event.shiftKey ||
        event.altKey ||
        event.button !== 0
      ) {
        return;
      }
      const handled = scrollToSection(sectionId, true);
      if (handled) {
        event.preventDefault();
      } else {
        setActiveHref(href);
      }
      setMenuOpen(false);
    },
    [scrollToSection],
  );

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

  useEffect(() => {
    if (typeof window === "undefined") {
      return;
    }

    const syncFromHash = () => {
      const currentHash = window.location.hash;
      if (isLandingNavHref(currentHash)) {
        setActiveHref(currentHash);
      }
    };

    const handleHashChange = () => {
      const currentHash = window.location.hash;
      if (isLandingNavHref(currentHash)) {
        const targetId = currentHash.slice(1);
        scrollToSection(targetId, false);
      }
    };

    const handleScroll = () => {
      const y = window.scrollY;
      setScrolled(y > 12);
      if (y < 48 && Date.now() >= scrollLockUntilRef.current) {
        setActiveHref("#beranda");
      }
    };

    syncFromHash();
    handleScroll();

    window.addEventListener("hashchange", handleHashChange);
    window.addEventListener("scroll", handleScroll, { passive: true });

    let observer: IntersectionObserver | null = null;
    if (typeof IntersectionObserver !== "undefined") {
      const sections = LANDING_NAV_LINKS.map((item) =>
        document.getElementById(item.id),
      ).filter((el): el is HTMLElement => el !== null);

      if (sections.length > 0) {
        observer = new IntersectionObserver(
          (entries) => {
            if (Date.now() < scrollLockUntilRef.current) {
              return;
            }
            const visible = entries
              .filter((entry) => entry.isIntersecting)
              .sort((a, b) => b.intersectionRatio - a.intersectionRatio);
            const primary = visible[0];
            if (primary?.target?.id) {
              const matchedHref = `#${primary.target.id}`;
              if (isLandingNavHref(matchedHref)) {
                setActiveHref(matchedHref);
              }
            }
          },
          {
            rootMargin: "-18% 0px -62% 0px",
            threshold: [0.05, 0.25, 0.5],
          },
        );
        for (const section of sections) {
          observer.observe(section);
        }
      }
    }

    return () => {
      window.removeEventListener("hashchange", handleHashChange);
      window.removeEventListener("scroll", handleScroll);
      observer?.disconnect();
    };
  }, [scrollToSection]);

  return (
    <header
      ref={headerRef}
      className="pointer-events-none sticky top-0 z-40 px-3 pt-3 sm:px-6 sm:pt-4"
    >
      <div
        data-testid="landing-pill-navbar"
        data-scrolled={scrolled ? "true" : "false"}
        className={`pointer-events-auto mx-auto flex min-h-[60px] w-full max-w-5xl items-center justify-between gap-3 rounded-full border bg-card/95 px-3.5 py-1.5 backdrop-blur-md transition-[box-shadow,border-color] duration-200 sm:px-5 ${
          scrolled
            ? "border-border-strong/90 shadow-[var(--shadow-sakuva-md)]"
            : "border-border-strong/70 shadow-[var(--shadow-sakuva-sm)]"
        }`}
      >
        <Link
          href="/#beranda"
          onClick={(event) => handleNavClick(event, "#beranda", "beranda")}
          className="inline-flex min-h-11 shrink-0 items-center rounded-full pl-0.5 pr-2 no-underline focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
          aria-label="SAKUVA Beranda"
        >
          <SakuvaLogo size="sm" />
        </Link>

        <nav
          aria-label="Navigasi utama halaman publik"
          className="hidden items-center gap-1 rounded-full bg-muted/65 p-1 lg:flex"
        >
          {LANDING_NAV_LINKS.map((item) => {
            const isActive = activeHref === item.href;
            return (
              <a
                key={item.href}
                href={item.href}
                aria-current={isActive ? "location" : undefined}
                data-active={isActive ? "true" : undefined}
                onClick={(event) => handleNavClick(event, item.href, item.id)}
                className={
                  isActive
                    ? "inline-flex min-h-11 items-center rounded-full bg-primary px-4 py-2 text-[15px] font-semibold text-primary-foreground no-underline shadow-xs transition-colors duration-150 ease-out focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
                    : "inline-flex min-h-11 items-center rounded-full px-4 py-2 text-[15px] font-semibold text-foreground/85 no-underline transition-colors duration-150 ease-out hover:bg-card hover:text-primary focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
                }
              >
                {item.label}
              </a>
            );
          })}
        </nav>

        <div className="hidden items-center gap-2 lg:flex">
          <Link
            href="/login"
            className="inline-flex min-h-11 items-center justify-center rounded-full border border-input/85 bg-card px-4 py-2 text-[15px] font-semibold text-foreground no-underline transition-colors duration-150 ease-out hover:border-primary hover:bg-muted focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
          >
            Masuk
          </Link>
          <Link
            href="/register"
            className="inline-flex min-h-11 items-center justify-center rounded-full bg-primary px-5 py-2 text-[15px] font-semibold text-primary-foreground no-underline transition-[background-color,transform] duration-150 ease-out hover:bg-primary-hover active:scale-[0.97] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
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
          className="inline-flex min-h-11 items-center gap-2 rounded-full border border-input bg-card px-4 py-2 text-[15px] font-semibold text-foreground transition-colors duration-150 ease-out hover:border-primary hover:bg-muted focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2 lg:hidden"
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
          className="pointer-events-auto mx-auto mt-2.5 max-w-5xl rounded-2xl border border-border-strong/80 bg-card p-4 shadow-[var(--shadow-sakuva-md)] lg:hidden"
        >
          <nav
            aria-label="Navigasi seluler halaman publik"
            className="flex flex-col gap-1"
          >
            {LANDING_NAV_LINKS.map((item) => {
              const isActive = activeHref === item.href;
              return (
                <a
                  key={item.href}
                  href={item.href}
                  aria-current={isActive ? "location" : undefined}
                  data-active={isActive ? "true" : undefined}
                  onClick={(event) => handleNavClick(event, item.href, item.id)}
                  className={
                    isActive
                      ? "inline-flex min-h-11 items-center justify-between rounded-xl bg-primary px-4 py-2.5 text-base font-semibold text-primary-foreground no-underline transition-colors duration-150 ease-out"
                      : "inline-flex min-h-11 items-center justify-between rounded-xl px-4 py-2.5 text-base font-semibold text-foreground no-underline transition-colors duration-150 ease-out hover:bg-muted"
                  }
                >
                  <span>{item.label}</span>
                  {isActive ? (
                    <span
                      className="h-2 w-2 rounded-full bg-sakuva-mint"
                      aria-hidden="true"
                    />
                  ) : null}
                </a>
              );
            })}
          </nav>
          <div className="mt-4 flex flex-col gap-2.5 border-t border-border pt-4 sm:flex-row">
            <Link
              href="/login"
              onClick={() => setMenuOpen(false)}
              className="inline-flex min-h-12 flex-1 items-center justify-center rounded-full border border-input bg-card px-4 py-2.5 text-base font-semibold text-foreground no-underline transition-colors hover:border-primary hover:bg-muted"
            >
              Masuk
            </Link>
            <Link
              href="/register"
              onClick={() => setMenuOpen(false)}
              className="inline-flex min-h-12 flex-1 items-center justify-center rounded-full bg-primary px-5 py-2.5 text-base font-semibold text-primary-foreground no-underline transition-colors hover:bg-primary-hover"
            >
              Mulai Sekarang
            </Link>
          </div>
        </div>
      ) : null}
    </header>
  );
}
