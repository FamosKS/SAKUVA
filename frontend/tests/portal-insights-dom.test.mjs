import assert from "node:assert/strict";
import { afterEach, beforeEach, test } from "node:test";
import React from "react";
import { JSDOM } from "jsdom";
import { cleanup, fireEvent, render, waitFor, within } from "@testing-library/react";

import InsightsLoadingModule from "../app/(user)/insights/loading.tsx";
import { InsightsWorkspace } from "../components/portal/insights-workspace.tsx";

const InsightsLoading =
  typeof InsightsLoadingModule === "function"
    ? InsightsLoadingModule
    : InsightsLoadingModule.default;

const PERIOD_ID = "22222222-2222-4222-8222-222222222222";
const CLOSED_PERIOD_ID = "33333333-3333-4333-8333-333333333333";
const INSIGHT_ACTIVE_ID = "44444444-4444-4444-8444-444444444444";
const INSIGHT_RESOLVED_ID = "55555555-5555-4555-8555-555555555555";
const INSIGHT_DISMISSED_ID = "66666666-6666-4666-8666-666666666666";

const DOM_GLOBAL_KEYS = [
  "IS_REACT_ACT_ENVIRONMENT",
  "window",
  "self",
  "document",
  "navigator",
  "HTMLElement",
  "Element",
  "Node",
  "Event",
  "CustomEvent",
  "SubmitEvent",
  "FormData",
  "HTMLFormElement",
  "HTMLButtonElement",
  "HTMLInputElement",
  "MutationObserver",
];

let activeDom = null;
let savedDescriptors = new Map();

function installDom() {
  savedDescriptors = new Map();
  for (const key of DOM_GLOBAL_KEYS) {
    savedDescriptors.set(
      key,
      Object.getOwnPropertyDescriptor(globalThis, key) ?? null,
    );
  }

  activeDom = new JSDOM("<!doctype html><html><body></body></html>", {
    url: "http://localhost:3000/insights",
  });

  const bindings = {
    IS_REACT_ACT_ENVIRONMENT: true,
    window: activeDom.window,
    self: activeDom.window,
    document: activeDom.window.document,
    navigator: activeDom.window.navigator,
    HTMLElement: activeDom.window.HTMLElement,
    Element: activeDom.window.Element,
    Node: activeDom.window.Node,
    Event: activeDom.window.Event,
    CustomEvent: activeDom.window.CustomEvent,
    SubmitEvent: activeDom.window.SubmitEvent,
    FormData: activeDom.window.FormData,
    HTMLFormElement: activeDom.window.HTMLFormElement,
    HTMLButtonElement: activeDom.window.HTMLButtonElement,
    HTMLInputElement: activeDom.window.HTMLInputElement,
    MutationObserver: activeDom.window.MutationObserver,
  };

  for (const [key, value] of Object.entries(bindings)) {
    Object.defineProperty(globalThis, key, {
      value,
      configurable: true,
      writable: true,
    });
  }
}

function teardownDom() {
  cleanup();
  if (activeDom) {
    activeDom.window.close();
    activeDom = null;
  }
  for (const key of DOM_GLOBAL_KEYS) {
    const descriptor = savedDescriptors.get(key);
    if (descriptor) {
      Object.defineProperty(globalThis, key, descriptor);
    } else {
      delete globalThis[key];
    }
  }
  savedDescriptors.clear();
}

function samplePeriod(overrides = {}) {
  return {
    id: PERIOD_ID,
    name: "November 2026",
    start_date: "2026-11-01",
    end_date: "2026-11-30",
    opening_balance: 500000,
    status: "ACTIVE",
    ...overrides,
  };
}

function sampleInsight(overrides = {}) {
  return {
    id: INSIGHT_ACTIVE_ID,
    period_id: PERIOD_ID,
    rule_key: "BUDGET_EXCEEDED",
    rule_version: 1,
    severity: "CRITICAL",
    status: "ACTIVE",
    metric_snapshot: {
      rule_key: "BUDGET_EXCEEDED",
      rule_version: 1,
      scope: "TOTAL",
      category_id: null,
      category_name: null,
      actual_spending: 550000,
      budget_amount: 500000,
      utilization: 1.1,
      threshold: 1.0,
      period_start: "2026-11-01",
      period_end: "2026-11-30",
    },
    recommendation:
      "Pengeluaran total telah melampaui batas anggaran periode. Pertimbangkan meninjau ulang pos pengeluaran utama.",
    generated_at: "2026-11-29T06:00:00Z",
    ...overrides,
  };
}

function createDeferred() {
  let resolve;
  let reject;
  const promise = new Promise((res, rej) => {
    resolve = res;
    reject = rej;
  });
  return { promise, resolve, reject };
}

function getDefinitionMap(container) {
  const map = {};
  const terms = container.querySelectorAll("dl dt");
  for (const dt of terms) {
    const dd = dt.parentElement?.querySelector("dd");
    if (dt.textContent && dd?.textContent) {
      map[dt.textContent.trim()] = dd.textContent.trim();
    }
  }
  return map;
}

const noopAnalyze = async () => ({
  ok: true,
  data: [],
  message: "Analisis selesai.",
});

const noopStatus = async () => ({
  ok: true,
  data: sampleInsight({ status: "RESOLVED" }),
  message: "Status diperbarui.",
});

beforeEach(() => {
  installDom();
});

afterEach(() => {
  teardownDom();
});

test("T2-01a: renders mixed ACTIVE, RESOLVED, and DISMISSED insights with correct counts, metadata, and history button isolation", () => {
  const activePeriod = samplePeriod();
  const closedPeriod = samplePeriod({
    id: CLOSED_PERIOD_ID,
    name: "Oktober 2026",
    start_date: "2026-10-01",
    end_date: "2026-10-31",
    status: "CLOSED",
  });

  const activeInsight = sampleInsight({
    id: INSIGHT_ACTIVE_ID,
    status: "ACTIVE",
  });
  const resolvedInsight = sampleInsight({
    id: INSIGHT_RESOLVED_ID,
    rule_key: "HIGH_SPENDING_PACE",
    severity: "WARNING",
    status: "RESOLVED",
    metric_snapshot: {
      rule_key: "HIGH_SPENDING_PACE",
      rule_version: 1,
      scope: "TOTAL",
      actual_spending: 350000,
      budget_amount: 500000,
      spending_ratio: 0.7,
      time_ratio: 0.3,
      pace_gap: 0.4,
      threshold_gap: 0.2,
      elapsed_days: 9,
      total_days: 30,
    },
    recommendation: "Laju pengeluaran lebih cepat dari proporsi waktu berjalan.",
  });
  const dismissedInsight = sampleInsight({
    id: INSIGHT_DISMISSED_ID,
    rule_key: "CATEGORY_SPENDING_SPIKE",
    severity: "WARNING",
    status: "DISMISSED",
    metric_snapshot: {
      rule_key: "CATEGORY_SPENDING_SPIKE",
      rule_version: 1,
      scope: "CATEGORY",
      category_name: "Transportasi",
      current_daily_average: 18000,
      previous_daily_average: 12000,
      relative_increase: 0.5,
      increase_threshold: 0.3,
      current_confirmed_days: 7,
      previous_confirmed_days: 7,
      current_spending_days: 5,
    },
    recommendation: "Pengeluaran kategori Transportasi meningkat pada 7 hari terakhir.",
  });

  const view = render(
    React.createElement(InsightsWorkspace, {
      periods: [closedPeriod, activePeriod],
      selectedPeriod: activePeriod,
      insights: [activeInsight, resolvedInsight, dismissedInsight],
      loadError: null,
      analyzeBehaviorAction: noopAnalyze,
      updateInsightStatusAction: noopStatus,
    }),
  );

  assert.ok(view.getByRole("heading", { level: 1, name: "Ritme Saku" }));
  assert.ok(view.getByText("Analisis Berbasis Aturan"));
  assert.equal(view.getByLabelText("Periode").value, activePeriod.id);
  assert.ok(view.getByRole("button", { name: "Tampilkan" }));
  assert.ok(view.getByRole("button", { name: "Analisis Ritme Saku" }));

  const activeSection = view.getByRole("region", { name: "Insight Aktif" });
  assert.ok(within(activeSection).getByText("1 aktif"));
  const activeArticles = activeSection.querySelectorAll("article");
  assert.equal(activeArticles.length, 1);

  const activeCard = activeArticles[0];
  assert.ok(within(activeCard).getByText("Perlu Perhatian Segera"));
  assert.ok(within(activeCard).getByText("Aktif"));
  assert.ok(within(activeCard).getByText("Cakupan: Total Periode"));
  assert.ok(
    within(activeCard).getByRole("heading", {
      level: 3,
      name: "Anggaran Terlampaui",
    }),
  );
  assert.ok(within(activeCard).getByText(/Dianalisis .* WIB/));
  assert.ok(within(activeCard).getByText(activeInsight.recommendation));

  const dlMap = getDefinitionMap(activeCard);
  assert.equal(dlMap["Periode berlaku"], "2026-11-01 s.d. 2026-11-30");
  assert.equal(dlMap["Kode & versi aturan"], "BUDGET_EXCEEDED (v1)");

  assert.ok(within(activeCard).getByRole("button", { name: "Tandai Selesai" }));
  assert.ok(within(activeCard).getByRole("button", { name: "Abaikan" }));

  const historySection = view.getByRole("region", { name: "Riwayat Insight" });
  assert.ok(within(historySection).getByText("2"));
  const historyArticles = historySection.querySelectorAll("article");
  assert.equal(historyArticles.length, 2);

  assert.ok(within(historyArticles[0]).getByText("Selesai"));
  assert.ok(within(historyArticles[0]).getByText("Laju Pengeluaran Tinggi"));
  assert.ok(within(historyArticles[0]).getByText(/· v1/));
  assert.ok(within(historyArticles[1]).getByText("Diabaikan"));
  assert.ok(within(historyArticles[1]).getByText("Kategori: Transportasi"));
  assert.ok(within(historyArticles[1]).getByText("Lonjakan Pengeluaran Kategori"));

  assert.equal(within(historySection).queryAllByRole("button").length, 0);
});

test("T2-01b: renders empty periods warning, empty active insights state, and loadError retry banner cleanly", () => {
  const period = samplePeriod();

  // 1) Empty periods
  const view = render(
    React.createElement(InsightsWorkspace, {
      periods: [],
      selectedPeriod: null,
      insights: [],
      loadError: null,
      analyzeBehaviorAction: noopAnalyze,
      updateInsightStatusAction: noopStatus,
    }),
  );

  assert.ok(view.getByText("Periode Keuangan Belum Tersedia"));
  const settingsLink = view.getByRole("link", { name: "Pengaturan" });
  assert.equal(settingsLink.getAttribute("href"), "/settings");
  assert.equal(
    view.queryByRole("button", { name: "Analisis Ritme Saku" }),
    null,
  );
  assert.equal(view.queryByRole("region", { name: "Insight Aktif" }), null);
  assert.equal(view.queryByRole("region", { name: "Riwayat Insight" }), null);

  // 2) Selected period with empty active insights and no error
  view.rerender(
    React.createElement(InsightsWorkspace, {
      periods: [period],
      selectedPeriod: period,
      insights: [],
      loadError: null,
      analyzeBehaviorAction: noopAnalyze,
      updateInsightStatusAction: noopStatus,
    }),
  );

  assert.equal(view.queryByText("Periode Keuangan Belum Tersedia"), null);
  assert.ok(view.getByText("0 aktif"));
  assert.ok(view.getByText("Belum ada insight aktif untuk periode ini"));
  assert.equal(view.queryByRole("region", { name: "Riwayat Insight" }), null);

  // 3) Load error hides empty-state box and shows retry link scoped to selectedPeriod
  view.rerender(
    React.createElement(InsightsWorkspace, {
      periods: [period],
      selectedPeriod: period,
      insights: [],
      loadError: "Gagal mengambil daftar insight dari server.",
      analyzeBehaviorAction: noopAnalyze,
      updateInsightStatusAction: noopStatus,
    }),
  );

  assert.ok(view.getByText("Gagal Memuat Insight Ritme Saku"));
  assert.ok(view.getByText("Gagal mengambil daftar insight dari server."));
  const reloadLink = view.getByRole("link", { name: "Muat Ulang" });
  assert.equal(
    reloadLink.getAttribute("href"),
    `/insights?period_id=${encodeURIComponent(period.id)}`,
  );
  assert.equal(
    view.queryByText("Belum ada insight aktif untuk periode ini"),
    null,
  );
});

test("T2-01c: handles missing optional fields and malformed snapshot metrics safely without throwing", () => {
  const period = samplePeriod();
  const snapshotFallbackInsight = sampleInsight({
    id: INSIGHT_ACTIVE_ID,
    rule_key: undefined,
    rule_version: null,
    recommendation: null,
    severity: "INFO",
    metric_snapshot: {
      rule_key: "CATEGORY_SPENDING_SPIKE",
      rule_version: 2,
      recommendation: "Rekomendasi cadangan dari snapshot.",
      current_daily_average: -500,
      previous_daily_average: Number.NaN,
      relative_increase: 0.35,
      increase_threshold: 0.3,
    },
  });

  const sparseFallbackInsight = sampleInsight({
    id: INSIGHT_RESOLVED_ID,
    rule_key: undefined,
    rule_version: null,
    recommendation: "",
    severity: "UNKNOWN_LEVEL",
    status: "ACTIVE",
    metric_snapshot: {},
    generated_at: "not-a-valid-timestamp",
  });

  const view = render(
    React.createElement(InsightsWorkspace, {
      periods: [period],
      selectedPeriod: period,
      insights: [snapshotFallbackInsight, sparseFallbackInsight],
      loadError: null,
      analyzeBehaviorAction: noopAnalyze,
      updateInsightStatusAction: noopStatus,
    }),
  );

  const activeSection = view.getByRole("region", { name: "Insight Aktif" });
  assert.ok(within(activeSection).getByText("2 aktif"));
  const articles = activeSection.querySelectorAll("article");
  assert.equal(articles.length, 2);

  // First card: snapshot fallbacks used, malformed negative/NaN averages omitted
  const firstDl = getDefinitionMap(articles[0]);
  assert.ok(
    within(articles[0]).getByRole("heading", {
      level: 3,
      name: "Lonjakan Pengeluaran Kategori",
    }),
  );
  assert.ok(
    within(articles[0]).getByText("Rekomendasi cadangan dari snapshot."),
  );
  assert.equal(firstDl["Rata-rata harian (7 hari terakhir)"], undefined);
  assert.equal(firstDl["Rata-rata harian (7 hari sebelumnya)"], undefined);
  assert.equal(firstDl["Kenaikan relatif"], "+35,0%");
  assert.equal(firstDl["Ambang lonjakan"], ">= 30,0%");
  assert.equal(
    firstDl["Periode berlaku"],
    "November 2026 (2026-11-01 s.d. 2026-11-30)",
  );
  assert.equal(firstDl["Kode & versi aturan"], "CATEGORY_SPENDING_SPIKE (v2)");

  // Second card: safe defaults when both top-level and snapshot metadata are absent
  const secondDl = getDefinitionMap(articles[1]);
  assert.ok(
    within(articles[1]).getByRole("heading", {
      level: 3,
      name: "BEHAVIOR_INSIGHT",
    }),
  );
  assert.ok(
    within(articles[1]).getByText(
      "Tinjau pola pengeluaran pada periode ini agar tetap selaras dengan rencanamu.",
    ),
  );
  assert.ok(within(articles[1]).getByText("Dianalisis not-a-valid-timestamp"));
  assert.equal(secondDl["Kode & versi aturan"], "BEHAVIOR_INSIGHT");
});

test("T2-01d: InsightsLoading renders accessible loading landmark", () => {
  const view = render(React.createElement(InsightsLoading));
  const statusMain = view.getByRole("status", {
    name: "Memuat halaman Ritme Saku",
  });
  assert.equal(statusMain.tagName, "MAIN");
  assert.equal(statusMain.getAttribute("aria-busy"), "true");
});

test("T2-02a: BUDGET_EXCEEDED equality boundary renders Rp500.000, 100,0%, and inclusive >= 100,0% threshold", () => {
  const period = samplePeriod();
  const boundaryInsight = sampleInsight({
    rule_key: "BUDGET_EXCEEDED",
    severity: "CRITICAL",
    metric_snapshot: {
      rule_key: "BUDGET_EXCEEDED",
      rule_version: 1,
      scope: "TOTAL",
      actual_spending: 500000,
      budget_amount: 500000,
      utilization: 1.0,
      threshold: 1.0,
      period_start: "2026-11-01",
      period_end: "2026-11-30",
    },
  });

  const view = render(
    React.createElement(InsightsWorkspace, {
      periods: [period],
      selectedPeriod: period,
      insights: [boundaryInsight],
      loadError: null,
      analyzeBehaviorAction: noopAnalyze,
      updateInsightStatusAction: noopStatus,
    }),
  );

  const card = view.container.querySelector("article");
  assert.ok(card);
  assert.ok(
    within(card).getByRole("heading", { level: 3, name: "Anggaran Terlampaui" }),
  );
  assert.ok(within(card).getByText("Perlu Perhatian Segera"));

  const dlMap = getDefinitionMap(card);
  assert.equal(dlMap["Pengeluaran aktual"], "Rp500.000");
  assert.equal(dlMap["Batas anggaran"], "Rp500.000");
  assert.equal(dlMap["Pemakaian anggaran"], "100,0%");
  assert.equal(dlMap["Ambang aturan"], ">= 100,0%");
  assert.notEqual(dlMap["Ambang aturan"], "> 100,0%");
});

test("T2-02b: HIGH_SPENDING_PACE renders combined spending/budget, ratios, pace gap, and inclusive threshold", () => {
  const period = samplePeriod();
  const paceInsight = sampleInsight({
    rule_key: "HIGH_SPENDING_PACE",
    severity: "WARNING",
    metric_snapshot: {
      rule_key: "HIGH_SPENDING_PACE",
      rule_version: 1,
      scope: "TOTAL",
      actual_spending: 350000,
      budget_amount: 500000,
      spending_ratio: 0.7,
      time_ratio: 0.3,
      pace_gap: 0.4,
      threshold_gap: 0.2,
      elapsed_days: 9,
      total_days: 30,
      period_start: "2026-11-01",
      period_end: "2026-11-30",
    },
  });

  const view = render(
    React.createElement(InsightsWorkspace, {
      periods: [period],
      selectedPeriod: period,
      insights: [paceInsight],
      loadError: null,
      analyzeBehaviorAction: noopAnalyze,
      updateInsightStatusAction: noopStatus,
    }),
  );

  const card = view.container.querySelector("article");
  assert.ok(card);
  assert.ok(
    within(card).getByRole("heading", {
      level: 3,
      name: "Laju Pengeluaran Tinggi",
    }),
  );
  assert.ok(within(card).getByText("Perlu Perhatian"));

  const dlMap = getDefinitionMap(card);
  assert.equal(dlMap["Pengeluaran / Anggaran"], "Rp350.000 / Rp500.000");
  assert.equal(dlMap["Proporsi anggaran terpakai"], "70,0%");
  assert.equal(dlMap["Proporsi waktu berjalan"], "30,0% (9/30 hari)");
  assert.equal(dlMap["Selisih laju"], "+40,0%");
  assert.equal(dlMap["Ambang selisih laju"], ">= 20,0%");
});

test("T2-02c: CATEGORY_SPENDING_SPIKE renders category scope, decimal Rupiah averages, relative increase, and window counts", () => {
  const period = samplePeriod();
  const spikeInsight = sampleInsight({
    rule_key: "CATEGORY_SPENDING_SPIKE",
    severity: "WARNING",
    metric_snapshot: {
      rule_key: "CATEGORY_SPENDING_SPIKE",
      rule_version: 1,
      scope: "CATEGORY",
      category_name: "Makan",
      current_daily_average: 21428.57,
      previous_daily_average: 14285.71,
      relative_increase: 0.5,
      increase_threshold: 0.3,
      current_confirmed_days: 7,
      previous_confirmed_days: 7,
      current_spending_days: 4,
      period_start: "2026-11-01",
      period_end: "2026-11-30",
    },
  });

  const view = render(
    React.createElement(InsightsWorkspace, {
      periods: [period],
      selectedPeriod: period,
      insights: [spikeInsight],
      loadError: null,
      analyzeBehaviorAction: noopAnalyze,
      updateInsightStatusAction: noopStatus,
    }),
  );

  const card = view.container.querySelector("article");
  assert.ok(card);
  assert.ok(
    within(card).getByRole("heading", {
      level: 3,
      name: "Lonjakan Pengeluaran Kategori",
    }),
  );
  assert.ok(within(card).getByText("Kategori: Makan"));

  const dlMap = getDefinitionMap(card);
  assert.equal(dlMap["Rata-rata harian (7 hari terakhir)"], "Rp21.428,57");
  assert.equal(dlMap["Rata-rata harian (7 hari sebelumnya)"], "Rp14.285,71");
  assert.equal(dlMap["Kenaikan relatif"], "+50,0%");
  assert.equal(dlMap["Ambang lonjakan"], ">= 30,0%");
  assert.equal(dlMap["Hari terkonfirmasi (kini / lalu)"], "7/7 & 7/7 hari");
  assert.equal(dlMap["Hari aktif belanja kategori"], "4 hari");
});

test("T2-03a: analyze form transitions through pending state, prevents duplicate pending clicks, and renders success alert", async () => {
  const period = samplePeriod();
  const deferred = createDeferred();
  const calls = [];

  const analyzeMock = async (_prevState, formData) => {
    calls.push({ periodId: formData.get("period_id") });
    return deferred.promise;
  };

  const view = render(
    React.createElement(InsightsWorkspace, {
      periods: [period],
      selectedPeriod: period,
      insights: [],
      loadError: null,
      analyzeBehaviorAction: analyzeMock,
      updateInsightStatusAction: noopStatus,
    }),
  );

  const submitButton = view.getByRole("button", { name: "Analisis Ritme Saku" });
  assert.equal(submitButton.disabled, false);

  fireEvent.click(submitButton);

  let pendingButton;
  await waitFor(() => {
    pendingButton = view.getByRole("button", { name: "Menganalisis..." });
    assert.equal(pendingButton.disabled, true);
    assert.equal(pendingButton.getAttribute("aria-busy"), "true");
  });

  // Duplicate click while disabled/pending must not trigger another invocation
  fireEvent.click(pendingButton);
  assert.deepEqual(calls, [{ periodId: period.id }]);

  deferred.resolve({
    ok: true,
    data: [],
    message: "Analisis selesai. Tidak ada pola pengeluaran yang melampaui ambang.",
  });

  await waitFor(() => {
    assert.ok(view.getByText("Analisis Selesai"));
    assert.ok(
      view.getByText(
        "Analisis selesai. Tidak ada pola pengeluaran yang melampaui ambang.",
      ),
    );
    const reenabled = view.getByRole("button", { name: "Analisis Ritme Saku" });
    assert.equal(reenabled.disabled, false);
    assert.equal(reenabled.getAttribute("aria-busy"), "false");
  });

  assert.equal(calls.length, 1);
});

test("T2-03b: analyze action error renders destructive alert and re-enables submit button", async () => {
  const period = samplePeriod();
  const deferred = createDeferred();

  const analyzeMock = async () => deferred.promise;

  const view = render(
    React.createElement(InsightsWorkspace, {
      periods: [period],
      selectedPeriod: period,
      insights: [],
      loadError: null,
      analyzeBehaviorAction: analyzeMock,
      updateInsightStatusAction: noopStatus,
    }),
  );

  fireEvent.click(view.getByRole("button", { name: "Analisis Ritme Saku" }));

  await waitFor(() => {
    assert.equal(
      view.getByRole("button", { name: "Menganalisis..." }).disabled,
      true,
    );
  });

  deferred.resolve({
    ok: false,
    code: "API_ERROR",
    error: "Periode tidak valid atau tidak ditemukan.",
  });

  await waitFor(() => {
    assert.ok(view.getByText("Analisis Belum Berhasil"));
    assert.ok(view.getByText("Periode tidak valid atau tidak ditemukan."));
    const reenabled = view.getByRole("button", { name: "Analisis Ritme Saku" });
    assert.equal(reenabled.disabled, false);
    assert.equal(reenabled.getAttribute("aria-busy"), "false");
  });
});

test("T2-04a: RESOLVED and DISMISSED status actions submit exact FormData, disable buttons while pending, and render success alerts", async () => {
  const period = samplePeriod();
  const activeInsight = sampleInsight();
  const calls = [];
  let currentDeferred = createDeferred();

  const statusMock = async (_prevState, formData) => {
    calls.push({
      insightId: formData.get("insight_id"),
      status: formData.get("status"),
    });
    return currentDeferred.promise;
  };

  const view = render(
    React.createElement(InsightsWorkspace, {
      periods: [period],
      selectedPeriod: period,
      insights: [activeInsight],
      loadError: null,
      analyzeBehaviorAction: noopAnalyze,
      updateInsightStatusAction: statusMock,
    }),
  );

  // 1) RESOLVED transition
  fireEvent.click(view.getByRole("button", { name: "Tandai Selesai" }));

  await waitFor(() => {
    const pendingButtons = view.getAllByRole("button", {
      name: "Memperbarui...",
    });
    assert.equal(pendingButtons.length, 2);
    for (const button of pendingButtons) {
      assert.equal(button.disabled, true);
      assert.equal(button.getAttribute("aria-busy"), "true");
    }
  });

  // Duplicate click while disabled must not fire another submission
  fireEvent.click(view.getAllByRole("button", { name: "Memperbarui..." })[0]);
  assert.deepEqual(calls, [
    { insightId: activeInsight.id, status: "RESOLVED" },
  ]);

  currentDeferred.resolve({
    ok: true,
    data: sampleInsight({ status: "RESOLVED" }),
    message: "Insight ditandai selesai.",
  });

  await waitFor(() => {
    assert.ok(view.getByText("Status Insight Diperbarui"));
    assert.ok(view.getByText("Insight ditandai selesai."));
    assert.equal(
      view.getByRole("button", { name: "Tandai Selesai" }).disabled,
      false,
    );
    assert.equal(view.getByRole("button", { name: "Abaikan" }).disabled, false);
  });

  // 2) DISMISSED transition
  currentDeferred = createDeferred();
  fireEvent.click(view.getByRole("button", { name: "Abaikan" }));

  await waitFor(() => {
    const pendingButtons = view.getAllByRole("button", {
      name: "Memperbarui...",
    });
    assert.equal(pendingButtons.length, 2);
  });

  currentDeferred.resolve({
    ok: true,
    data: sampleInsight({ status: "DISMISSED" }),
    message: "Insight berhasil diabaikan.",
  });

  await waitFor(() => {
    assert.ok(view.getByText("Status Insight Diperbarui"));
    assert.ok(view.getByText("Insight berhasil diabaikan."));
    assert.equal(view.getByRole("button", { name: "Abaikan" }).disabled, false);
  });

  assert.deepEqual(calls, [
    { insightId: activeInsight.id, status: "RESOLVED" },
    { insightId: activeInsight.id, status: "DISMISSED" },
  ]);
});

test("T2-04b: failed status update renders destructive alert, re-enables buttons, and keeps insight active", async () => {
  const period = samplePeriod();
  const activeInsight = sampleInsight();
  const deferred = createDeferred();

  const statusMock = async () => deferred.promise;

  const view = render(
    React.createElement(InsightsWorkspace, {
      periods: [period],
      selectedPeriod: period,
      insights: [activeInsight],
      loadError: null,
      analyzeBehaviorAction: noopAnalyze,
      updateInsightStatusAction: statusMock,
    }),
  );

  fireEvent.click(view.getByRole("button", { name: "Tandai Selesai" }));

  await waitFor(() => {
    assert.equal(
      view.getAllByRole("button", { name: "Memperbarui..." }).length,
      2,
    );
  });

  deferred.resolve({
    ok: false,
    code: "API_ERROR",
    error: "Gagal memperbarui status insight karena konflik data.",
  });

  await waitFor(() => {
    assert.ok(view.getByText("Pembaruan Status Belum Berhasil"));
    assert.ok(
      view.getByText("Gagal memperbarui status insight karena konflik data."),
    );
    assert.equal(
      view.getByRole("button", { name: "Tandai Selesai" }).disabled,
      false,
    );
    assert.equal(view.getByRole("button", { name: "Abaikan" }).disabled, false);
  });

  const activeSection = view.getByRole("region", { name: "Insight Aktif" });
  assert.ok(within(activeSection).getByText("1 aktif"));
  assert.equal(activeSection.querySelectorAll("article").length, 1);
  assert.equal(view.queryByRole("region", { name: "Riwayat Insight" }), null);
});

test("T2-04c: rerendering with RESOLVED or DISMISSED insight moves it from Insight Aktif to Riwayat Insight without action buttons", () => {
  const period = samplePeriod();
  const activeInsight = sampleInsight({ status: "ACTIVE" });

  const view = render(
    React.createElement(InsightsWorkspace, {
      periods: [period],
      selectedPeriod: period,
      insights: [activeInsight],
      loadError: null,
      analyzeBehaviorAction: noopAnalyze,
      updateInsightStatusAction: noopStatus,
    }),
  );

  assert.ok(
    within(view.getByRole("region", { name: "Insight Aktif" })).getByText(
      "1 aktif",
    ),
  );
  assert.equal(view.queryByRole("region", { name: "Riwayat Insight" }), null);

  // Transition ACTIVE -> RESOLVED
  view.rerender(
    React.createElement(InsightsWorkspace, {
      periods: [period],
      selectedPeriod: period,
      insights: [sampleInsight({ status: "RESOLVED" })],
      loadError: null,
      analyzeBehaviorAction: noopAnalyze,
      updateInsightStatusAction: noopStatus,
    }),
  );

  const activeAfterResolve = view.getByRole("region", {
    name: "Insight Aktif",
  });
  assert.ok(within(activeAfterResolve).getByText("0 aktif"));
  assert.ok(
    within(activeAfterResolve).getByText(
      "Belum ada insight aktif untuk periode ini",
    ),
  );
  assert.equal(activeAfterResolve.querySelectorAll("article").length, 0);

  const historyAfterResolve = view.getByRole("region", {
    name: "Riwayat Insight",
  });
  assert.ok(within(historyAfterResolve).getByText("1"));
  assert.ok(within(historyAfterResolve).getByText("Selesai"));
  assert.equal(within(historyAfterResolve).queryAllByRole("button").length, 0);

  // Transition to DISMISSED
  view.rerender(
    React.createElement(InsightsWorkspace, {
      periods: [period],
      selectedPeriod: period,
      insights: [sampleInsight({ status: "DISMISSED" })],
      loadError: null,
      analyzeBehaviorAction: noopAnalyze,
      updateInsightStatusAction: noopStatus,
    }),
  );

  const historyAfterDismiss = view.getByRole("region", {
    name: "Riwayat Insight",
  });
  assert.ok(within(historyAfterDismiss).getByText("Diabaikan"));
  assert.equal(within(historyAfterDismiss).queryAllByRole("button").length, 0);
});
