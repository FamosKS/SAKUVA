import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import test from "node:test";
import React from "react";

import { AppShell } from "../components/app-shell.tsx";
import { isNavTabActive } from "../components/nav-tab-link.tsx";

const frontendRoot = resolve(import.meta.dirname, "..");

function collectElements(node, predicate, out = []) {
  if (!node || typeof node !== "object") {
    return out;
  }
  if (Array.isArray(node)) {
    for (const item of node) {
      collectElements(item, predicate, out);
    }
    return out;
  }
  if (React.isValidElement(node)) {
    if (predicate(node)) {
      out.push(node);
    }
    if (node.props && "children" in node.props) {
      collectElements(node.props.children, predicate, out);
    }
  }
  return out;
}

test("DS-W1-01: globals.css defines all authoritative SAKUVA Design System v1.0 light semantic tokens and reduced-motion rules", () => {
  const css = readFileSync(resolve(frontendRoot, "app/globals.css"), "utf8");
  for (const token of [
    "#F7F9F7",
    "#172B27",
    "#FFFFFF",
    "#143D35",
    "#E2F6EB",
    "#FFF2D8",
    "#52665F",
    "#DFE8E2",
    "#B7C7BD",
    "#71877B",
    "#237A5D",
    "#16794A",
    "#A16207",
    "#B42318",
    "#175CD3",
    "tabular-nums lining-nums",
    "prefers-reduced-motion: reduce",
  ]) {
    assert.equal(css.includes(token), true, `globals.css must include ${token}`);
  }
});

test("DS-W1-02: layout.tsx configures Plus Jakarta Sans locally with weights 400, 500, 600, 700", () => {
  const layoutSrc = readFileSync(resolve(frontendRoot, "app/layout.tsx"), "utf8");
  assert.equal(layoutSrc.includes("PlusJakartaSans"), true);
  assert.equal(layoutSrc.includes("next/font/local"), true);
  for (const weight of ['"400"', '"500"', '"600"', '"700"']) {
    assert.equal(layoutSrc.includes(weight), true, `layout.tsx must configure weight ${weight}`);
  }
});

test("DS-W1-03: UI primitives enforce semantic input border contrast, 48px input height, and shadowless 16px cards", () => {
  const inputSrc = readFileSync(resolve(frontendRoot, "components/ui/input.tsx"), "utf8");
  const selectSrc = readFileSync(resolve(frontendRoot, "components/ui/select.tsx"), "utf8");
  const textareaSrc = readFileSync(resolve(frontendRoot, "components/ui/textarea.tsx"), "utf8");
  const buttonSrc = readFileSync(resolve(frontendRoot, "components/ui/button.tsx"), "utf8");
  const cardSrc = readFileSync(resolve(frontendRoot, "components/ui/card.tsx"), "utf8");

  assert.equal(inputSrc.includes("border-input") && inputSrc.includes("min-h-12") && inputSrc.includes("rounded-xl"), true);
  assert.equal(selectSrc.includes("border-input") && selectSrc.includes("min-h-12") && selectSrc.includes("rounded-xl"), true);
  assert.equal(textareaSrc.includes("border-input") && textareaSrc.includes("min-h-24") && textareaSrc.includes("rounded-xl"), true);
  assert.equal(buttonSrc.includes("border-input") && buttonSrc.includes("rounded-xl"), true);
  assert.equal(cardSrc.includes("rounded-2xl") && cardSrc.includes("border-border"), true);
  assert.equal(cardSrc.includes("shadow-xs"), false, "Standard Card must not apply permanent shadow by default");
});

test("DS-W1-04: AppShell groups user destinations into Menu Utama, Analisis & Simulasi, and Preferensi groups without dropping routes", () => {
  const userTree = AppShell({ role: "user", children: null });
  const groups = collectElements(
    userTree,
    (el) =>
      typeof el.props?.id === "string" &&
      el.props.id.startsWith("nav-group-") &&
      typeof el.props?.label === "string",
  );
  assert.deepEqual(
    groups.map((el) => el.props.id),
    ["nav-group-utama", "nav-group-analisis", "nav-group-preferensi"],
  );
  assert.equal(isNavTabActive("/admin", "/admin"), true);
  assert.equal(isNavTabActive("/admin/rules", "/admin"), false);
  assert.equal(isNavTabActive("/admin/rules", "/admin/rules"), true);
});

test("DS-W1-05: Web Dashboard promotes only Ritme Saku and What If? while preserving Safe-to-Spend placeholder", () => {
  const dashboardSrc = readFileSync(resolve(frontendRoot, "app/(user)/dashboard/page.tsx"), "utf8");
  for (const target of [
    "Ritme Saku",
    "/insights",
    "Simulasi Keputusan (What If?)",
    "/what-if",
    "Belum tersedia — anggaran fleksibel belum dikonfigurasi",
    "Data aktual",
  ]) {
    assert.equal(dashboardSrc.includes(target), true, `Dashboard must include ${target}`);
  }
  for (const deferredTarget of ["/health-check", "/scenario-lab", "/forecast", "/guidance"]) {
    assert.equal(
      dashboardSrc.includes(deferredTarget),
      false,
      `Dashboard must not promote deferred destination ${deferredTarget}`,
    );
  }
});

test("DS-VA-01: AppShell provides keyboard skip-to-content link and focus-visible rings on logout confirmation controls", () => {
  const userTree = AppShell({ role: "user", children: null });
  const skipLinks = collectElements(
    userTree,
    (el) => el.type === "a" && el.props?.href === "#main-content",
  );
  assert.equal(skipLinks.length, 1);

  const mainContainers = collectElements(
    userTree,
    (el) => el.props?.id === "main-content",
  );
  assert.equal(mainContainers.length, 1);

  const logoutTriggers = collectElements(
    userTree,
    (el) => typeof el.props?.logoutAction === "function",
  );
  const mobileFooterLogout = collectElements(
    userTree,
    (el) =>
      React.isValidElement(el.props?.mobileFooter) &&
      typeof el.props.mobileFooter.props?.logoutAction === "function",
  );
  assert.equal(logoutTriggers.length + mobileFooterLogout.length, 2);

  const logoutSrc = readFileSync(
    resolve(frontendRoot, "components/logout-confirm-button.tsx"),
    "utf8",
  );
  assert.equal(
    logoutSrc.includes("focus-visible:ring-2"),
    true,
    "Logout confirmation controls must expose a visible keyboard focus ring",
  );
});
