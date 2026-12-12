import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import { resolve } from "node:path";
import { afterEach, test } from "node:test";
import React from "react";
import { JSDOM } from "jsdom";

const dom = new JSDOM("<!doctype html><html><body></body></html>", {
  url: "http://localhost:3000/",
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

const { cleanup, fireEvent, render } = await import("@testing-library/react");
const { default: LandingPage } = await import("../app/page.tsx");
const { LandingHeader } = await import(
  "../components/landing/landing-header.tsx"
);
const { SakuvaLogo } = await import("../components/brand/sakuva-logo.tsx");
const {
  ExpenseTrendChart,
  computeNiceAxisTicks,
  formatCompactRupiahAxis,
  formatShortDateId,
} = await import("../components/portal/expense-trend-chart.tsx");

const frontendRoot = resolve(import.meta.dirname, "..");

afterEach(() => {
  cleanup();
});

test("LP-01: public landing page / renders without authentication and includes required sections, copy, and login/register CTAs", () => {
  const pageSrc = readFileSync(resolve(frontendRoot, "app/page.tsx"), "utf8");
  assert.equal(pageSrc.includes("requireUser"), false);
  assert.equal(pageSrc.includes("getRequestStudentRouteAccess"), false);
  assert.equal(existsSync(resolve(frontendRoot, "app/(user)/page.tsx")), false);
  assert.equal(
    existsSync(resolve(frontendRoot, "app/(user)/dashboard/page.tsx")),
    true,
  );

  const { container, getAllByRole, getByRole } = render(
    React.createElement(LandingPage),
  );
  const text = container.textContent ?? "";

  assert.equal(
    getByRole("heading", { level: 1 }).textContent,
    "Uangmu, Lebih Terarah.",
  );
  assert.match(
    text,
    /Kenali kondisi keuanganmu, buat keputusan yang lebih bijak, dan rencanakan masa depan finansial dengan lebih percaya diri bersama SAKUVA\./,
  );
  assert.match(text, /Dashboard Keuangan/);
  assert.match(text, /Cek Kondisi Keuangan/);
  assert.match(text, /Simulasi What If\?/);
  assert.match(text, /Scenario Lab/);
  assert.match(text, /Learning Companion/);
  assert.match(text, /Insight & Rekomendasi/);
  assert.match(text, /tanpa kuis/i);
  assert.match(text, /Mulai Perjalanan Finansialmu Bersama SAKUVA\./);
  assert.match(text, /17–20 tahun/);

  const registerLinks = getAllByRole("link").filter(
    (link) => link.getAttribute("href") === "/register",
  );
  const loginLinks = getAllByRole("link").filter(
    (link) => link.getAttribute("href") === "/login",
  );
  assert.ok(registerLinks.length >= 2, "Landing page must link to /register");
  assert.ok(loginLinks.length >= 2, "Landing page must link to /login");
});

test("LP-02: LandingHeader mobile menu toggles via click and Escape key with accessible aria-expanded", () => {
  const { container, getByRole } = render(React.createElement(LandingHeader));

  const menuBtn = getByRole("button", { name: "Buka menu navigasi" });
  assert.equal(menuBtn.getAttribute("aria-expanded"), "false");
  assert.equal(container.querySelector("#landing-mobile-nav"), null);

  fireEvent.click(menuBtn);
  assert.equal(menuBtn.getAttribute("aria-expanded"), "true");
  assert.ok(container.querySelector("#landing-mobile-nav"));

  fireEvent.keyDown(window, { key: "Escape" });
  assert.equal(menuBtn.getAttribute("aria-expanded"), "false");
  assert.equal(container.querySelector("#landing-mobile-nav"), null);
});

test("BRAND-01: official recovered SAKUVA logo assets and favicon exist and SakuvaLogo renders them without fabricated SVG logos", () => {
  for (const relPath of [
    "app/icon.png",
    "public/brand/sakuva_logo.png",
    "public/brand/sakuva_icon.png",
    "app/fonts/PlusJakartaSans-Regular.ttf",
    "app/fonts/PlusJakartaSans-Medium.ttf",
    "app/fonts/PlusJakartaSans-SemiBold.ttf",
    "app/fonts/PlusJakartaSans-Bold.ttf",
  ]) {
    assert.equal(
      existsSync(resolve(frontendRoot, relPath)),
      true,
      `${relPath} must exist`,
    );
  }

  // Ensure previously rejected generated SVG logos are removed
  for (const removedPath of [
    "app/icon.svg",
    "public/brand/sakuva-mark.svg",
    "public/brand/sakuva-logo-light.svg",
    "public/brand/sakuva-logo-dark.svg",
  ]) {
    assert.equal(
      existsSync(resolve(frontendRoot, removedPath)),
      false,
      `${removedPath} must be removed`,
    );
  }

  const { container } = render(
    React.createElement(
      "div",
      null,
      React.createElement(SakuvaLogo, { variant: "light" }),
      React.createElement(SakuvaLogo, { variant: "dark", subtitle: "Portal" }),
    ),
  );
  const imgs = Array.from(container.querySelectorAll("img"));
  assert.equal(imgs.length, 2);
  assert.equal(imgs[0].getAttribute("src"), "/brand/sakuva_logo.png");
  assert.equal(imgs[1].getAttribute("src"), "/brand/sakuva_icon.png");
  assert.equal(container.querySelectorAll("svg").length, 0);
  assert.match(container.textContent ?? "", /SAKUVA/);
});

test("CHART-01: ExpenseTrendChart computes clean zero-anchored Rupiah ticks and Indonesian short dates", () => {
  assert.deepEqual(computeNiceAxisTicks(0, 4), [0, 25000, 50000, 75000]);
  const ticks = computeNiceAxisTicks(135000, 4);
  assert.equal(ticks[0], 0);
  assert.ok(ticks[ticks.length - 1] >= 135000);
  assert.equal(formatCompactRupiahAxis(0), "Rp0");
  assert.equal(formatCompactRupiahAxis(50000), "Rp50rb");
  assert.equal(formatCompactRupiahAxis(1500000), "Rp1,5jt");
  assert.equal(formatShortDateId("2026-12-08"), "8 Des");
});

test("CHART-02: ExpenseTrendChart renders smooth SVG line, summary KPIs, keyboard interactive readout, and accessible table", () => {
  const sampleTrends = [
    { date: "2026-12-01", total_expense: 35000 },
    { date: "2026-12-02", total_expense: 52000 },
    { date: "2026-12-04", total_expense: 0 },
    { date: "2026-12-05", total_expense: 88000 },
  ];
  const { container, getByRole, getByTestId } = render(
    React.createElement(ExpenseTrendChart, { trends: sampleTrends }),
  );

  const text = container.textContent ?? "";
  assert.match(text, /Tren Pengeluaran Harian/);
  assert.match(text, /Data aktual/);
  assert.match(text, /Rp175\.000/);
  assert.match(text, /Rp88\.000/);

  // Smooth spline path and area path rendered in SVG
  const paths = container.querySelectorAll("svg path");
  assert.ok(paths.length >= 2, "Expected area path and monotone line path");

  // Accessible tabular fallback present
  const tableRows = container.querySelectorAll("table tbody tr");
  assert.equal(tableRows.length, 4);

  // Keyboard interaction reveals active point readout
  const figure = getByRole("figure");
  fireEvent.focus(figure);
  assert.match(getByTestId("trend-active-readout").textContent ?? "", /5 Des/);
  fireEvent.keyDown(figure, { key: "Home" });
  assert.match(getByTestId("trend-active-readout").textContent ?? "", /1 Des/);
  fireEvent.keyDown(figure, { key: "ArrowRight" });
  assert.match(getByTestId("trend-active-readout").textContent ?? "", /2 Des/);
});

test("CHART-03: ExpenseTrendChart handles empty trend list cleanly without broken SVG", () => {
  const { container } = render(
    React.createElement(ExpenseTrendChart, { trends: [] }),
  );
  assert.match(
    container.textContent ?? "",
    /Belum ada titik tren pengeluaran untuk periode ini\./,
  );
  assert.equal(container.querySelector("svg"), null);
});

test("TYPO-01 & PERF-05: readable typography scale, local font loading, and proxy cookie fast-path are enforced", () => {
  const css = readFileSync(resolve(frontendRoot, "app/globals.css"), "utf8");
  assert.match(css, /font-size:\s*16px/);
  assert.match(css, /line-height:\s*1\.6/);
  assert.match(css, /-webkit-tap-highlight-color:\s*transparent/);

  const inputSrc = readFileSync(
    resolve(frontendRoot, "components/ui/input.tsx"),
    "utf8",
  );
  assert.equal(inputSrc.includes("text-base"), true);

  const navTabSrc = readFileSync(
    resolve(frontendRoot, "components/nav-tab-link.tsx"),
    "utf8",
  );
  assert.equal(navTabSrc.includes("text-[15px]"), true);

  const proxySrc = readFileSync(resolve(frontendRoot, "proxy.ts"), "utf8");
  assert.equal(proxySrc.includes('startsWith("sb-")'), true);
  assert.equal(proxySrc.includes("svg|png"), true);

  const adminLoadingPath = resolve(frontendRoot, "app/admin/loading.tsx");
  assert.equal(existsSync(adminLoadingPath), true);
});
