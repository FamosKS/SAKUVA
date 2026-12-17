"use client";

import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useRef,
  useState,
  type ReactNode,
} from "react";
import { ChevronDown, Menu, X } from "lucide-react";

type SidebarDrawerContextValue = {
  closeDrawer: () => void;
};

const SidebarDrawerContext = createContext<SidebarDrawerContextValue>({
  closeDrawer: () => {},
});

export function useSidebarDrawer(): SidebarDrawerContextValue {
  return useContext(SidebarDrawerContext);
}

type ResponsiveSidebarFrameProps = {
  brand: ReactNode;
  drawerBrand: ReactNode;
  mobileFooter?: ReactNode;
  children: ReactNode;
};

export function ResponsiveSidebarFrame({
  brand,
  drawerBrand,
  mobileFooter,
  children,
}: ResponsiveSidebarFrameProps) {
  const [drawerOpen, setDrawerOpen] = useState(false);
  const toggleRef = useRef<HTMLButtonElement>(null);

  const closeDrawer = useCallback(() => {
    setDrawerOpen(false);
  }, []);

  useEffect(() => {
    if (!drawerOpen) {
      return;
    }
    function handleKeyDown(event: KeyboardEvent) {
      if (event.key === "Escape") {
        setDrawerOpen(false);
        toggleRef.current?.focus();
      }
    }
    window.addEventListener("keydown", handleKeyDown);
    return () => window.removeEventListener("keydown", handleKeyDown);
  }, [drawerOpen]);

  return (
    <SidebarDrawerContext.Provider value={{ closeDrawer }}>
      {/* Mobile top bar */}
      <div className="sticky top-0 z-30 flex min-h-16 items-center justify-between gap-3 border-b border-white/10 bg-surface-inverse px-4 py-2.5 text-surface-inverse-foreground lg:hidden">
        {brand}
        <button
          ref={toggleRef}
          type="button"
          aria-expanded={drawerOpen}
          aria-controls="portal-sidebar-drawer"
          aria-label={drawerOpen ? "Tutup menu navigasi" : "Buka menu navigasi"}
          onClick={() => setDrawerOpen((prev) => !prev)}
          className="inline-flex min-h-11 shrink-0 items-center gap-2 rounded-xl border border-white/25 bg-white/10 px-3.5 py-2 text-[15px] font-semibold text-white transition-colors duration-150 ease-out hover:bg-white/20 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-sakuva-mint focus-visible:ring-offset-2 focus-visible:ring-offset-surface-inverse"
        >
          {drawerOpen ? (
            <X className="h-5 w-5" aria-hidden="true" />
          ) : (
            <Menu className="h-5 w-5" aria-hidden="true" />
          )}
          <span>Menu</span>
        </button>
      </div>

      {/* Mobile drawer backdrop */}
      {drawerOpen ? (
        <div
          aria-hidden="true"
          data-testid="sidebar-drawer-backdrop"
          onClick={closeDrawer}
          className="fixed inset-0 z-40 bg-sakuva-dark/50 lg:hidden"
        />
      ) : null}

      {/* Single responsive sidebar container (fixed drawer on < lg, sticky rail on >= lg) */}
      <aside
        id="portal-sidebar-drawer"
        data-open={drawerOpen ? "true" : "false"}
        className={`app-shell-sidebar fixed inset-y-0 left-0 z-50 flex w-[276px] max-w-[85vw] flex-col border-r border-border-strong/70 bg-card shadow-[var(--shadow-sakuva-md)] transition-transform duration-200 ease-out lg:sticky lg:top-0 lg:z-auto lg:max-h-dvh lg:w-full lg:max-w-none lg:translate-x-0 lg:shadow-none ${
          drawerOpen ? "translate-x-0" : "-translate-x-full pointer-events-none lg:pointer-events-auto"
        }`}
      >
        <div className="flex min-h-16 shrink-0 items-center justify-between gap-3 border-b border-border bg-surface-inverse px-4 py-2.5 text-surface-inverse-foreground lg:min-h-[68px] lg:px-5">
          {drawerBrand}
          <button
            type="button"
            aria-label="Tutup menu navigasi"
            onClick={() => {
              setDrawerOpen(false);
              toggleRef.current?.focus();
            }}
            className="inline-flex min-h-11 min-w-11 items-center justify-center rounded-xl border border-white/20 bg-white/10 text-white transition-colors hover:bg-white/20 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-sakuva-mint lg:hidden"
          >
            <X className="h-5 w-5" aria-hidden="true" />
          </button>
        </div>

        <div
          data-testid="sidebar-nav-scroll"
          className="sakuva-nav-scroll flex min-h-0 flex-1 flex-col overflow-y-auto overflow-x-hidden overscroll-contain"
        >
          {children}
        </div>

        {mobileFooter ? (
          <div className="shrink-0 border-t border-border p-3 lg:hidden">
            {mobileFooter}
          </div>
        ) : null}
      </aside>
    </SidebarDrawerContext.Provider>
  );
}

type SidebarNavGroupProps = {
  id: string;
  label: string;
  defaultOpen?: boolean;
  withTopDivider?: boolean;
  children: ReactNode;
};

export function SidebarNavGroup({
  id,
  label,
  defaultOpen = true,
  withTopDivider = false,
  children,
}: SidebarNavGroupProps) {
  const [open, setOpen] = useState(defaultOpen);
  const contentId = `${id}-items`;

  return (
    <div
      role="group"
      aria-labelledby={id}
      className={
        withTopDivider
          ? "flex flex-col gap-1 border-t border-border/85 pt-2.5"
          : "flex flex-col gap-1"
      }
    >
      <button
        type="button"
        id={id}
        aria-expanded={open}
        aria-controls={contentId}
        onClick={() => setOpen((prev) => !prev)}
        className="flex min-h-11 w-full items-center justify-between rounded-lg px-2.5 py-1.5 text-left text-[11px] font-bold uppercase tracking-[0.08em] text-muted-foreground transition-colors duration-150 hover:bg-muted/70 hover:text-foreground focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
      >
        <span>{label}</span>
        <ChevronDown
          className={`h-3.5 w-3.5 shrink-0 text-muted-foreground transition-transform duration-150 ${
            open ? "rotate-0" : "-rotate-90"
          }`}
          aria-hidden="true"
        />
      </button>
      <div
        id={contentId}
        hidden={!open}
        className={open ? "flex flex-col gap-0.5" : "hidden"}
      >
        {children}
      </div>
    </div>
  );
}
