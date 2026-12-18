import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import { resolve } from "node:path";
import test from "node:test";
import React from "react";

import { AppShell } from "../components/app-shell.tsx";
import { isNavTabActive } from "../components/nav-tab-link.tsx";
import DashboardLoading from "../app/(user)/dashboard/loading.tsx";
import TransactionsLoading from "../app/(user)/transactions/loading.tsx";
import BudgetsLoading from "../app/(user)/budgets/loading.tsx";
import TrackingLoading from "../app/(user)/tracking/loading.tsx";
import SettingsLoading from "../app/(user)/settings/loading.tsx";
import WhatIfLoading from "../app/(user)/what-if/loading.tsx";
import ScenarioLabLoading from "../app/(user)/scenario-lab/loading.tsx";
import { loadForecastPageDataCore } from "../lib/portal/forecast-loader-core.ts";
import { loadGuidancePageDataCore } from "../lib/portal/guidance-loader-core.ts";
import { loadInsightsPageDataCore } from "../lib/portal/insights-loader-core.ts";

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

test("PERF-01: all 11 user portal routes have accessible loading.tsx boundaries without synthetic financial numbers", () => {
  const requiredLoadingFiles = [
    "app/(user)/dashboard/loading.tsx",
    "app/(user)/transactions/loading.tsx",
    "app/(user)/budgets/loading.tsx",
    "app/(user)/tracking/loading.tsx",
    "app/(user)/settings/loading.tsx",
    "app/(user)/insights/loading.tsx",
    "app/(user)/health-check/loading.tsx",
    "app/(user)/forecast/loading.tsx",
    "app/(user)/what-if/loading.tsx",
    "app/(user)/scenario-lab/loading.tsx",
    "app/(user)/guidance/loading.tsx",
  ];

  for (const relPath of requiredLoadingFiles) {
    const absPath = resolve(frontendRoot, relPath);
    assert.equal(existsSync(absPath), true, `${relPath} must exist`);
    const src = readFileSync(absPath, "utf8");
    assert.equal(src.includes('role="status"'), true, `${relPath} must set role="status"`);
    assert.equal(src.includes('aria-busy="true"'), true, `${relPath} must set aria-busy="true"`);
    assert.equal(/Rp\s?\d/.test(src), false, `${relPath} must not display synthetic Rupiah values`);
  }

  for (const LoaderMod of [
    DashboardLoading,
    TransactionsLoading,
    BudgetsLoading,
    TrackingLoading,
    SettingsLoading,
    WhatIfLoading,
    ScenarioLabLoading,
  ]) {
    const Loader = typeof LoaderMod === "function" ? LoaderMod : LoaderMod.default;
    const el = Loader();
    assert.equal(el.props.role, "status");
    assert.equal(el.props["aria-busy"], "true");
  }
});

test("PERF-02: AppShell exposes only the 7 core user navigation links and disables automatic prefetch", () => {
  const userTree = AppShell({ role: "user", children: null });
  const navElements = collectElements(
    userTree,
    (el) => el.type === "nav" && el.props["aria-label"] === "Navigasi utama portal pengguna",
  );
  assert.equal(navElements.length, 1);

  const navLinks = collectElements(
    navElements[0],
    (el) => typeof el.props?.href === "string",
  );
  assert.equal(navLinks.length, 7);
  assert.deepEqual(
    navLinks.map((link) => link.props.href).sort(),
    ["/budgets", "/dashboard", "/insights", "/settings", "/tracking", "/transactions", "/what-if"].sort(),
  );
  for (const link of navLinks) {
    assert.equal(
      link.props.prefetch,
      false,
      `User nav link ${link.props.href} must set prefetch={false}`,
    );
  }
});

test("PERF-03: isNavTabActive matches exact root, dashboard, admin, and route prefixes cleanly", () => {
  assert.equal(isNavTabActive("/", "/"), true);
  assert.equal(isNavTabActive("/dashboard", "/dashboard"), true);
  assert.equal(isNavTabActive("/transactions", "/dashboard"), false);
  assert.equal(isNavTabActive("/transactions", "/"), false);
  assert.equal(isNavTabActive("/transactions", "/transactions"), true);
  assert.equal(isNavTabActive("/transactions/new", "/transactions"), true);
  assert.equal(isNavTabActive("/tracking", "/transactions"), false);
  assert.equal(isNavTabActive(null, "/dashboard"), false);
});

test("PERF-04: Insights, Forecast, and Guidance loaders parallelize independent calls and fail soft on contextual guidance errors", async () => {
  const period = {
    id: "22222222-2222-4222-8222-222222222222",
    name: "Desember 2026",
    start_date: "2026-11-18",
    end_date: "2026-12-17",
    opening_balance: 200000,
    status: "ACTIVE",
  };

  // Insights: contextual guidance runs in parallel with listInsights and fails soft
  let insightsActive = 0;
  let insightsMaxParallel = 0;
  const insightsRes = await loadInsightsPageDataCore(
    {
      listPeriods: async () => [period],
      listInsights: async () => {
        insightsActive += 1;
        insightsMaxParallel = Math.max(insightsMaxParallel, insightsActive);
        await new Promise((r) => setTimeout(r, 10));
        insightsActive -= 1;
        return [];
      },
      getContextualGuidance: async () => {
        insightsActive += 1;
        insightsMaxParallel = Math.max(insightsMaxParallel, insightsActive);
        await new Promise((r) => setTimeout(r, 10));
        insightsActive -= 1;
        throw new Error("transient guidance outage");
      },
      formatError: (e) => String(e),
    },
    undefined,
  );
  assert.equal(insightsMaxParallel, 2);
  assert.deepEqual(insightsRes.contextualGuidance, []);
  assert.equal(insightsRes.loadError, null);

  // Forecast: contextual guidance runs in parallel with latest + history
  let forecastActive = 0;
  let forecastMaxParallel = 0;
  const forecastRes = await loadForecastPageDataCore(
    {
      listPeriods: async () => [period],
      getLatestForecast: async () => {
        forecastActive += 1;
        forecastMaxParallel = Math.max(forecastMaxParallel, forecastActive);
        await new Promise((r) => setTimeout(r, 10));
        forecastActive -= 1;
        throw new Error("not found");
      },
      listForecastHistory: async () => {
        forecastActive += 1;
        forecastMaxParallel = Math.max(forecastMaxParallel, forecastActive);
        await new Promise((r) => setTimeout(r, 10));
        forecastActive -= 1;
        return [];
      },
      getContextualGuidance: async () => {
        forecastActive += 1;
        forecastMaxParallel = Math.max(forecastMaxParallel, forecastActive);
        await new Promise((r) => setTimeout(r, 10));
        forecastActive -= 1;
        return [];
      },
      isNotFoundError: () => true,
      formatError: (e) => String(e),
    },
    undefined,
  );
  assert.equal(forecastMaxParallel, 3);
  assert.equal(forecastRes.latestForecast, null);
  assert.equal(forecastRes.loadError, null);

  // Guidance: periods, modules, and progress load in parallel in Stage 1
  let guidanceStage1Active = 0;
  let guidanceStage1Max = 0;
  const guidanceRes = await loadGuidancePageDataCore(
    {
      listPeriods: async () => {
        guidanceStage1Active += 1;
        guidanceStage1Max = Math.max(guidanceStage1Max, guidanceStage1Active);
        await new Promise((r) => setTimeout(r, 10));
        guidanceStage1Active -= 1;
        return [period];
      },
      listLearningModules: async () => {
        guidanceStage1Active += 1;
        guidanceStage1Max = Math.max(guidanceStage1Max, guidanceStage1Active);
        await new Promise((r) => setTimeout(r, 10));
        guidanceStage1Active -= 1;
        return [];
      },
      listLearningProgress: async () => {
        guidanceStage1Active += 1;
        guidanceStage1Max = Math.max(guidanceStage1Max, guidanceStage1Active);
        await new Promise((r) => setTimeout(r, 10));
        guidanceStage1Active -= 1;
        return [];
      },
      getContextualGuidance: async () => [],
      getLearningLesson: async () => {
        throw new Error("unused");
      },
      isNotFoundError: () => false,
      formatError: (e) => String(e),
    },
    undefined,
  );
  assert.equal(guidanceStage1Max, 3);
  assert.equal(guidanceRes.loadError, null);
});
