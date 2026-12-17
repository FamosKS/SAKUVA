import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { afterEach, test } from "node:test";
import React from "react";
import { JSDOM } from "jsdom";

const dom = new JSDOM("<!doctype html><html><body></body></html>", {
  url: "http://localhost:3001/",
});
globalThis.IS_REACT_ACT_ENVIRONMENT = true;
globalThis.window = dom.window;
globalThis.self = dom.window;
globalThis.document = dom.window.document;
globalThis.HTMLElement = dom.window.HTMLElement;
globalThis.Element = dom.window.Element;
globalThis.HTMLButtonElement = dom.window.HTMLButtonElement;
globalThis.HTMLAnchorElement = dom.window.HTMLAnchorElement;
globalThis.Node = dom.window.Node;
globalThis.Event = dom.window.Event;
globalThis.KeyboardEvent = dom.window.KeyboardEvent;
globalThis.CustomEvent = dom.window.CustomEvent;
globalThis.MutationObserver = dom.window.MutationObserver;
Object.defineProperty(globalThis, "navigator", {
  value: dom.window.navigator,
  configurable: true,
});

const { act, cleanup, fireEvent, render } = await import(
  "@testing-library/react"
);
const { default: LandingPage } = await import("../app/page.tsx");
const { LANDING_NAV_LINKS, LandingHeader } = await import(
  "../components/landing/landing-header.tsx"
);
const { LogoutConfirmButton } = await import(
  "../components/logout-confirm-button.tsx"
);
const { ResponsiveSidebarFrame, SidebarNavGroup } = await import(
  "../components/sidebar-shell-client.tsx"
);

const frontendRoot = resolve(import.meta.dirname, "..");

afterEach(() => {
  cleanup();
  dom.window.history.replaceState(null, "", "/");
  delete dom.window.scrollTo;
  delete dom.window.matchMedia;
  delete globalThis.IntersectionObserver;
});

function mockMatchMedia(reduced) {
  dom.window.matchMedia = (query) => ({
    matches: query.includes("prefers-reduced-motion: reduce") ? reduced : false,
    media: query,
    onchange: null,
    addListener() {},
    removeListener() {},
    addEventListener() {},
    removeEventListener() {},
    dispatchEvent() {
      return false;
    },
  });
}

test("UX-01 & UX-02: Landing floating pill navbar enforces exact 4-item nav order on desktop and mobile, and scrolls cleanly to #tentang without jumping to top", () => {
  mockMatchMedia(false);
  const scrollCalls = [];
  dom.window.scrollTo = (options) => {
    scrollCalls.push(options);
  };

  assert.deepEqual(
    LANDING_NAV_LINKS.map((item) => [item.label, item.href]),
    [
      ["Beranda", "#beranda"],
      ["Tentang SAKUVA", "#tentang"],
      ["Fitur", "#fitur"],
      ["Panduan", "#cara-kerja"],
    ],
  );

  const { container, getByRole, getByTestId } = render(
    React.createElement(LandingPage),
  );

  // Pill navbar structure
  const pillBar = getByTestId("landing-pill-navbar");
  assert.ok(pillBar.className.includes("rounded-full"));

  // Desktop nav order matches mandatory sequence
  const desktopNav = container.querySelector(
    'nav[aria-label="Navigasi utama halaman publik"]',
  );
  assert.ok(desktopNav);
  const desktopLabels = Array.from(desktopNav.querySelectorAll("a")).map((a) =>
    a.textContent?.trim(),
  );
  assert.deepEqual(desktopLabels, [
    "Beranda",
    "Tentang SAKUVA",
    "Fitur",
    "Panduan",
  ]);

  // All anchored sections declare scroll-margin-top offset for floating pill navbar
  for (const id of ["beranda", "tentang", "fitur", "cara-kerja", "privasi"]) {
    const section = container.querySelector(`section#${id}`);
    assert.ok(section, `Expected section#${id}`);
    assert.ok(
      section.className.includes("scroll-mt-"),
      `section#${id} must include scroll-mt-* offset`,
    );
  }

  // Clicking "Tentang SAKUVA" scrolls to #tentang with navbar offset (not top 0) and updates hash
  const tentangSection = container.querySelector("section#tentang");
  tentangSection.getBoundingClientRect = () => ({
    top: 760,
    bottom: 1360,
    left: 0,
    right: 1200,
    width: 1200,
    height: 600,
    x: 0,
    y: 760,
    toJSON() {},
  });

  const tentangLink = desktopNav.querySelector('a[href="#tentang"]');
  fireEvent.click(tentangLink);

  assert.equal(scrollCalls.length, 1);
  assert.ok(
    scrollCalls[0].top > 500,
    `Expected scroll to #tentang (>500px), got ${scrollCalls[0].top}`,
  );
  assert.equal(scrollCalls[0].behavior, "smooth");
  assert.equal(dom.window.location.hash, "#tentang");
  assert.equal(tentangLink.getAttribute("aria-current"), "location");

  // Mobile menu preserves exact same 4-item order
  const menuBtn = getByRole("button", { name: "Buka menu navigasi" });
  fireEvent.click(menuBtn);
  const mobileNav = container.querySelector(
    'nav[aria-label="Navigasi seluler halaman publik"]',
  );
  assert.ok(mobileNav);
  const mobileLabels = Array.from(mobileNav.querySelectorAll("a")).map((a) =>
    a.textContent?.trim(),
  );
  assert.deepEqual(mobileLabels, [
    "Beranda",
    "Tentang SAKUVA",
    "Fitur",
    "Panduan",
  ]);
});

test("UX-01B: Landing section click respects prefers-reduced-motion with instant scroll behavior", () => {
  mockMatchMedia(true);
  const scrollCalls = [];
  dom.window.scrollTo = (options) => {
    scrollCalls.push(options);
  };

  const { container } = render(
    React.createElement(
      "div",
      null,
      React.createElement(LandingHeader),
      React.createElement("section", { id: "fitur" }, "Fitur"),
    ),
  );

  const fiturSection = container.querySelector("section#fitur");
  fiturSection.getBoundingClientRect = () => ({
    top: 1200,
    bottom: 1800,
    left: 0,
    right: 1200,
    width: 1200,
    height: 600,
    x: 0,
    y: 1200,
    toJSON() {},
  });

  const fiturLink = container.querySelector('a[href="#fitur"]');
  fireEvent.click(fiturLink);

  assert.equal(scrollCalls.length, 1);
  assert.equal(scrollCalls[0].behavior, "auto");
  assert.equal(dom.window.location.hash, "#fitur");
});

test("UX-03: Grouped user sidebar defines MENU UTAMA, ANALISIS & SIMULASI, and PREFERENSI with collapsible groups and mobile drawer toggle", () => {
  const appShellSrc = readFileSync(
    resolve(frontendRoot, "components/app-shell.tsx"),
    "utf8",
  );
  assert.equal(appShellSrc.includes('label="Menu Utama"'), true);
  assert.equal(appShellSrc.includes('label="Analisis & Simulasi"'), true);
  assert.equal(appShellSrc.includes('label="Preferensi"'), true);
  assert.equal(appShellSrc.includes('label: "Learning Companion"'), true);
  assert.equal(appShellSrc.includes("LogoutConfirmButton"), true);
  assert.equal(appShellSrc.includes("<form action={logout}"), false);

  const { container, getByRole } = render(
    React.createElement(
      ResponsiveSidebarFrame,
      {
        brand: React.createElement("span", null, "SAKUVA"),
        drawerBrand: React.createElement("span", null, "SAKUVA"),
      },
      React.createElement(
        SidebarNavGroup,
        { id: "group-utama", label: "Menu Utama" },
        React.createElement("a", { href: "/dashboard" }, "Beranda"),
      ),
    ),
  );

  // Group is expanded by default and collapses/re-expands on click
  const groupToggle = getByRole("button", { name: "Menu Utama" });
  assert.equal(groupToggle.getAttribute("aria-expanded"), "true");
  const groupItems = container.querySelector("#group-utama-items");
  assert.equal(groupItems.hidden, false);

  fireEvent.click(groupToggle);
  assert.equal(groupToggle.getAttribute("aria-expanded"), "false");
  assert.equal(groupItems.hidden, true);

  fireEvent.click(groupToggle);
  assert.equal(groupToggle.getAttribute("aria-expanded"), "true");
  assert.equal(groupItems.hidden, false);

  // Mobile drawer opens via Menu button and closes via Escape
  const menuToggle = getByRole("button", { name: "Buka menu navigasi" });
  const drawer = container.querySelector("#portal-sidebar-drawer");
  assert.equal(drawer.getAttribute("data-open"), "false");

  fireEvent.click(menuToggle);
  assert.equal(drawer.getAttribute("data-open"), "true");

  fireEvent.keyDown(window, { key: "Escape" });
  assert.equal(drawer.getAttribute("data-open"), "false");
});

test("UX-04: LogoutConfirmButton opens accessible confirmation modal, respects Batal, executes logout once on Ya, Keluar, and surfaces errors cleanly", async () => {
  let logoutCalls = 0;
  let resolveLogout;
  const controlledLogout = () =>
    new Promise((resolve) => {
      logoutCalls += 1;
      resolveLogout = resolve;
    });

  const { getByRole, queryByRole } = render(
    React.createElement(LogoutConfirmButton, {
      logoutAction: controlledLogout,
    }),
  );

  // Clicking Keluar opens confirmation dialog without calling logout
  const trigger = getByRole("button", { name: "Keluar" });
  fireEvent.click(trigger);

  const dialog = getByRole("dialog");
  assert.ok(dialog);
  assert.match(dialog.textContent ?? "", /Keluar dari akun\?/);
  assert.match(
    dialog.textContent ?? "",
    /Apakah kamu yakin ingin keluar dari akun SAKUVA\? Kamu perlu masuk kembali untuk mengakses fitur akunmu\./,
  );
  assert.equal(logoutCalls, 0);

  // Clicking Batal closes dialog without logging out
  fireEvent.click(getByRole("button", { name: "Batal" }));
  assert.equal(queryByRole("dialog"), null);
  assert.equal(logoutCalls, 0);

  // Re-open and test single-flight Ya, Keluar preventing duplicate submits
  fireEvent.click(trigger);
  const confirmBtn = getByRole("button", { name: "Ya, Keluar" });
  fireEvent.click(confirmBtn);
  fireEvent.click(confirmBtn);
  assert.equal(logoutCalls, 1);

  await act(async () => {
    resolveLogout({ ok: false, error: "Logout gagal. Silakan coba lagi." });
  });

  // On failure, dialog remains open and shows error alert
  assert.ok(getByRole("dialog"));
  assert.match(
    getByRole("alert").textContent ?? "",
    /Logout gagal\. Silakan coba lagi\./,
  );

  // Retry succeeds and closes dialog
  fireEvent.click(getByRole("button", { name: "Ya, Keluar" }));
  assert.equal(logoutCalls, 2);
  await act(async () => {
    resolveLogout({ ok: true });
  });
  assert.equal(queryByRole("dialog"), null);
});

test("UX-05: Sidebar navigation scroll container uses scoped subtle Fresh Mint scrollbar styling, hides on touch devices, and leaves page-level scrollbars untouched", () => {
  const { getByTestId } = render(
    React.createElement(
      ResponsiveSidebarFrame,
      {
        brand: React.createElement("span", null, "SAKUVA"),
        drawerBrand: React.createElement("span", null, "SAKUVA"),
      },
      React.createElement("nav", { "aria-label": "Test nav" }, "Items"),
    ),
  );

  const scrollContainer = getByTestId("sidebar-nav-scroll");
  for (const cls of [
    "sakuva-nav-scroll",
    "min-h-0",
    "flex-1",
    "overflow-y-auto",
    "overflow-x-hidden",
    "overscroll-contain",
  ]) {
    assert.ok(
      scrollContainer.className.includes(cls),
      `sidebar-nav-scroll must include class "${cls}"`,
    );
  }

  const css = readFileSync(resolve(frontendRoot, "app/globals.css"), "utf8");
  assert.ok(css.includes(".sakuva-nav-scroll {"), "globals.css must define .sakuva-nav-scroll");
  assert.ok(css.includes("scrollbar-gutter: stable;"), "desktop nav scroll must reserve stable scrollbar gutter to avoid layout shifts");
  assert.ok(css.includes("background: transparent;"), "nav scrollbar track must be transparent");
  assert.ok(
    css.includes("color-mix(in srgb, var(--fresh-mint) 32%, transparent)"),
    "nav scrollbar thumb must use subtle Fresh Mint (#64D8A3)",
  );
  assert.ok(
    css.includes("@media (hover: none) and (pointer: coarse)") &&
      css.includes("scrollbar-width: none;") &&
      css.includes(".sakuva-nav-scroll::-webkit-scrollbar {\n      display: none;"),
    "touch devices must hide the visual scrollbar while retaining touch scrolling",
  );
  assert.ok(
    css.includes(".sakuva-nav-scroll {\n      scroll-behavior: auto !important;\n    }"),
    "reduced-motion media query must keep nav scrolling instant",
  );
  assert.equal(
    /(?:html|body|\*)::-webkit-scrollbar/.test(css),
    false,
    "page-level scrollbars must remain untouched",
  );
});
