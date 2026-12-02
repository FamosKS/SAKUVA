import assert from "node:assert/strict";
import { afterEach, beforeEach, test } from "node:test";
import React from "react";
import { JSDOM } from "jsdom";
import { cleanup, fireEvent, render, waitFor, within } from "@testing-library/react";

import ForecastLoadingModule from "../app/(user)/forecast/loading.tsx";
import { ForecastWorkspace } from "../components/portal/forecast-workspace.tsx";

const ForecastLoading =
  typeof ForecastLoadingModule === "function"
    ? ForecastLoadingModule
    : ForecastLoadingModule.default;

const PERIOD_ID = "22222222-2222-4222-8222-222222222222";
const CLOSED_PERIOD_ID = "33333333-3333-4333-8333-333333333333";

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
    url: "http://localhost:3000/forecast",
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

function sampleForecast(overrides = {}) {
  return {
    period_id: PERIOD_ID,
    as_of_date: "2026-11-16",
    algorithm_version: "sma7_v1",
    data_quality: "HIGH",
    confirmed_days_current_window: 7,
    confirmed_days_previous_window: 7,
    trend_status: null,
    current_ma7: 25000,
    previous_ma7: 20000,
    trend_change_percent: 25.0,
    actual_expenses_to_date: 315000,
    remaining_days: 15,
    projected_period_expenses: 690000,
    budget_total: 650000,
    projected_budget_variance: 40000,
    current_available_balance: 685000,
    projected_ending_balance: 310000,
    cash_runway_days: 27.4,
    assumptions: [
      "Proyeksi menggunakan rata-rata 7 hari terkonfirmasi (SMA-7) sebelum tanggal acuan.",
      "Hasil ini adalah estimasi dan tidak menyertakan pemasukan masa depan yang belum dicatat.",
    ],
    calculated_at: "2026-11-16T03:00:00Z",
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

const noopRunForecast = async () => ({
  ok: true,
  data: sampleForecast(),
  message: "Prediksi Saku berhasil dihitung.",
});

beforeEach(() => {
  installDom();
});

afterEach(() => {
  teardownDom();
});

test("FC-DOM-01: renders eligible HIGH, MEDIUM, and LOW forecasts with distinct Data Aktual vs Estimasi Prediksi sections and full metadata", () => {
  const activePeriod = samplePeriod();
  const closedPeriod = samplePeriod({
    id: CLOSED_PERIOD_ID,
    name: "Oktober 2026",
    start_date: "2026-10-01",
    end_date: "2026-10-31",
    status: "CLOSED",
  });

  const highForecast = sampleForecast();
  const view = render(
    React.createElement(ForecastWorkspace, {
      periods: [closedPeriod, activePeriod],
      selectedPeriod: activePeriod,
      latestForecast: highForecast,
      history: [highForecast],
      loadError: null,
      defaultAsOfDate: "2026-11-16",
      runForecastAction: noopRunForecast,
    }),
  );

  assert.ok(view.getByRole("heading", { level: 1, name: "Prediksi Saku" }));
  assert.equal(view.getByLabelText("Periode").value, activePeriod.id);
  assert.equal(view.getByLabelText("Tanggal Acuan").value, "2026-11-16");

  // 1) Actual Financial Section
  const actualSection = view.getByRole("region", { name: "Data Aktual" });
  assert.ok(within(actualSection).getByText("Tercatat Sebelum 2026-11-16"));
  const actualMap = getDefinitionMap(actualSection);
  assert.equal(actualMap["Saldo Tersedia Aktual"], "Rp685.000");
  assert.equal(actualMap["Pengeluaran Aktual"], "Rp315.000");
  assert.equal(actualMap["Pemasukan Aktual Tercatat"], "Rp500.000");
  assert.equal(actualMap["Sisa Hari Periode"], "15 hari");
  assert.equal(actualMap["Anggaran Total Periode"], "Rp650.000");
  assert.equal(
    actualMap["Rata-Rata Harian Terkonfirmasi (Jendela Kini / Lalu)"],
    "Rp25.000 / Rp20.000",
  );

  // 2) Forecast Estimate Section
  const estimateSection = view.getByRole("region", {
    name: "Estimasi Prediksi",
  });
  assert.ok(within(estimateSection).getByText("Estimasi — Bukan Kepastian"));
  assert.ok(within(estimateSection).getByText("Kualitas Tinggi (HIGH)"));
  assert.ok(within(estimateSection).getByText("Tanggal acuan: 2026-11-16"));
  assert.ok(within(estimateSection).getByText(/Dihitung .* WIB/));
  assert.ok(within(estimateSection).getByText("sma7_v1"));
  assert.ok(within(estimateSection).getByText("7/7 kini & 7/7 lalu"));
  assert.ok(within(estimateSection).getByText("Naik +25,0%"));
  assert.ok(
    within(estimateSection).getByText(
      "Rata-rata pengeluaran meningkat dibanding jendela sebelumnya",
    ),
  );
  assert.ok(
    within(estimateSection).getByText(
      "Proyeksi menggunakan rata-rata 7 hari terkonfirmasi (SMA-7) sebelum tanggal acuan.",
    ),
  );

  const estimateMap = getDefinitionMap(estimateSection);
  assert.equal(
    estimateMap["Proyeksi Pengeluaran Periode (Estimasi)"],
    "Rp690.000",
  );
  assert.equal(estimateMap["Proyeksi Saldo Akhir (Estimasi)"], "Rp310.000");
  assert.equal(
    estimateMap["Proyeksi Selisih Anggaran (Estimasi)"],
    "Estimasi Rp40.000 di atas anggaran",
  );
  assert.equal(estimateMap["Estimasi Daya Tahan Kas (Runway)"], "27,4 hari");

  // 3) History section renders the persisted run
  const historySection = view.getByRole("region", {
    name: "Riwayat Perhitungan Prediksi",
  });
  assert.ok(within(historySection).getByText("Acuan 2026-11-16"));
  assert.ok(within(historySection).getByText("Rp310.000"));

  // 4) MEDIUM and eligible LOW quality badges render cleanly
  view.rerender(
    React.createElement(ForecastWorkspace, {
      periods: [activePeriod],
      selectedPeriod: activePeriod,
      latestForecast: sampleForecast({
        data_quality: "MEDIUM",
        confirmed_days_current_window: 6,
        confirmed_days_previous_window: 6,
        trend_change_percent: -10.5,
        projected_budget_variance: -50000,
      }),
      history: [],
      loadError: null,
      defaultAsOfDate: "2026-11-16",
      runForecastAction: noopRunForecast,
    }),
  );
  assert.ok(view.getByText("Kualitas Sedang (MEDIUM)"));
  assert.ok(view.getByText("Turun -10,5%"));
  assert.ok(view.getByText("Estimasi Rp50.000 di bawah anggaran"));

  view.rerender(
    React.createElement(ForecastWorkspace, {
      periods: [activePeriod],
      selectedPeriod: activePeriod,
      latestForecast: sampleForecast({
        data_quality: "LOW",
        confirmed_days_current_window: 5,
        confirmed_days_previous_window: 5,
        trend_change_percent: 0,
        budget_total: null,
        projected_budget_variance: null,
      }),
      history: [],
      loadError: null,
      defaultAsOfDate: "2026-11-16",
      runForecastAction: noopRunForecast,
    }),
  );
  assert.ok(view.getByText("Kualitas Rendah (LOW)"));
  assert.ok(view.getByText("Stabil 0,0%"));
  assert.ok(view.getByText("Anggaran total belum diatur"));
});

test("FC-DOM-02: REM-01 INSUFFICIENT state suppresses all 4 projections without Rp0 substitution while preserving valid actuals", () => {
  const period = samplePeriod();
  const insufficient = sampleForecast({
    data_quality: "INSUFFICIENT",
    confirmed_days_current_window: 3,
    confirmed_days_previous_window: 2,
    trend_status: "INSUFFICIENT",
    current_ma7: null,
    previous_ma7: null,
    trend_change_percent: null,
    actual_expenses_to_date: 120000,
    remaining_days: 20,
    projected_period_expenses: null,
    budget_total: 500000,
    projected_budget_variance: null,
    current_available_balance: 380000,
    projected_ending_balance: null,
    cash_runway_days: null,
  });

  const view = render(
    React.createElement(ForecastWorkspace, {
      periods: [period],
      selectedPeriod: period,
      latestForecast: insufficient,
      history: [insufficient],
      loadError: null,
      defaultAsOfDate: "2026-11-10",
      runForecastAction: noopRunForecast,
    }),
  );

  // Actuals preserved
  const actualSection = view.getByRole("region", { name: "Data Aktual" });
  const actualMap = getDefinitionMap(actualSection);
  assert.equal(actualMap["Saldo Tersedia Aktual"], "Rp380.000");
  assert.equal(actualMap["Pengeluaran Aktual"], "Rp120.000");
  assert.equal(actualMap["Sisa Hari Periode"], "20 hari");
  assert.equal(
    actualMap["Rata-Rata Harian Terkonfirmasi (Jendela Kini / Lalu)"],
    "Belum tersedia / Belum tersedia",
  );

  // Projections suppressed, no fake Rp0 projection cards, no trend direction
  const estimateSection = view.getByRole("region", {
    name: "Estimasi Prediksi",
  });
  assert.ok(within(estimateSection).getByText("Data Belum Cukup (INSUFFICIENT)"));
  assert.ok(
    within(estimateSection).getByText(
      "Proyeksi Belum Tersedia — Data Jendela Terkini Belum Cukup",
    ),
  );
  assert.equal(
    within(estimateSection).queryByText("Proyeksi Pengeluaran Periode (Estimasi)"),
    null,
  );
  assert.equal(
    within(estimateSection).queryByText("Proyeksi Saldo Akhir (Estimasi)"),
    null,
  );
  assert.equal(
    within(estimateSection).queryByText("Estimasi Daya Tahan Kas (Runway)"),
    null,
  );
  assert.ok(
    within(estimateSection).getByText("Tren Belum Tersedia (INSUFFICIENT)"),
  );
  assert.equal(
    within(estimateSection).queryByText(/Rata-rata pengeluaran (meningkat|menurun|stabil)/),
    null,
  );

  // History row explicitly labels suppressed ending balance
  const historySection = view.getByRole("region", {
    name: "Riwayat Perhitungan Prediksi",
  });
  assert.ok(within(historySection).getByText("Proyeksi belum tersedia"));
});

test("FC-DOM-03: REM-03 Forecast 3 regression (5 cur / 1 prev) suppresses projections & trend direction while preserving actuals and LOW quality", () => {
  const period = samplePeriod({
    name: "April 2026",
    start_date: "2026-04-01",
    end_date: "2026-04-30",
    opening_balance: 500000,
  });
  const forecast3 = sampleForecast({
    as_of_date: "2026-04-06",
    algorithm_version: "sma7_v1",
    data_quality: "LOW",
    confirmed_days_current_window: 5,
    confirmed_days_previous_window: 1,
    trend_status: "INSUFFICIENT_HISTORY",
    current_ma7: 10800,
    previous_ma7: null,
    trend_change_percent: null,
    actual_expenses_to_date: 64000,
    remaining_days: 25,
    projected_period_expenses: null,
    budget_total: 500000,
    projected_budget_variance: null,
    current_available_balance: 1436000,
    projected_ending_balance: null,
    cash_runway_days: null,
    assumptions: [
      "Jendela pembanding 7 hari sebelumnya memiliki kurang dari 5 hari terkonfirmasi sehingga proyeksi dan tren ditahan.",
    ],
  });

  const view = render(
    React.createElement(ForecastWorkspace, {
      periods: [period],
      selectedPeriod: period,
      latestForecast: forecast3,
      history: [forecast3],
      loadError: null,
      defaultAsOfDate: "2026-04-06",
      runForecastAction: noopRunForecast,
    }),
  );

  const actualSection = view.getByRole("region", { name: "Data Aktual" });
  const actualMap = getDefinitionMap(actualSection);
  assert.equal(actualMap["Saldo Tersedia Aktual"], "Rp1.436.000");
  assert.equal(actualMap["Pengeluaran Aktual"], "Rp64.000");
  assert.equal(actualMap["Anggaran Total Periode"], "Rp500.000");
  assert.equal(actualMap["Sisa Hari Periode"], "25 hari");
  assert.equal(
    actualMap["Rata-Rata Harian Terkonfirmasi (Jendela Kini / Lalu)"],
    "Rp10.800 / Belum tersedia",
  );

  const estimateSection = view.getByRole("region", {
    name: "Estimasi Prediksi",
  });
  assert.ok(within(estimateSection).getByText("Kualitas Rendah (LOW)"));
  assert.ok(within(estimateSection).getByText("5/7 kini & 1/7 lalu"));
  assert.ok(
    within(estimateSection).getByText(
      "Proyeksi Belum Tersedia — Riwayat Jendela Pembanding Belum Cukup",
    ),
  );
  assert.ok(
    within(estimateSection).getByText(
      "Riwayat Pembanding Belum Cukup (INSUFFICIENT_HISTORY)",
    ),
  );
  // Zero projection cards rendered
  assert.equal(estimateSection.querySelectorAll("dl").length, 0);
  assert.equal(
    within(estimateSection).queryByText(/Rata-rata pengeluaran (meningkat|menurun|stabil)/),
    null,
  );
});

test("FC-DOM-04: REM-02 Case A (NEW_BASELINE with projections) and Case B (current_ma7 = 0 suppression for both S3 and S4) render accurately", () => {
  const period = samplePeriod();

  // Case A: previous_ma7 == 0, current_ma7 == 20000, eligible -> NEW_BASELINE, no % trend, projections displayed
  const caseA = sampleForecast({
    current_ma7: 20000,
    previous_ma7: 0,
    trend_status: "NEW_BASELINE",
    trend_change_percent: null,
    projected_period_expenses: 615000,
    projected_ending_balance: 385000,
    projected_budget_variance: -35000,
    cash_runway_days: 34.3,
  });

  const view = render(
    React.createElement(ForecastWorkspace, {
      periods: [period],
      selectedPeriod: period,
      latestForecast: caseA,
      history: [],
      loadError: null,
      defaultAsOfDate: "2026-11-16",
      runForecastAction: noopRunForecast,
    }),
  );

  const estimateA = view.getByRole("region", { name: "Estimasi Prediksi" });
  assert.ok(within(estimateA).getByText("Baseline Baru (NEW_BASELINE)"));
  assert.equal(within(estimateA).queryByText(/[+-]\d+,\d+%/), null);
  const estimateAMap = getDefinitionMap(estimateA);
  assert.equal(
    estimateAMap["Proyeksi Pengeluaran Periode (Estimasi)"],
    "Rp615.000",
  );
  assert.equal(estimateAMap["Proyeksi Saldo Akhir (Estimasi)"], "Rp385.000");
  assert.equal(estimateAMap["Estimasi Daya Tahan Kas (Runway)"], "34,3 hari");

  // Case B (S3): both current_ma7 == 0 and previous_ma7 == 0 -> suppressed + NEW_BASELINE
  const caseBS3 = sampleForecast({
    current_ma7: 0,
    previous_ma7: 0,
    trend_status: "NEW_BASELINE",
    trend_change_percent: null,
    projected_period_expenses: null,
    projected_ending_balance: null,
    projected_budget_variance: null,
    cash_runway_days: null,
  });

  view.rerender(
    React.createElement(ForecastWorkspace, {
      periods: [period],
      selectedPeriod: period,
      latestForecast: caseBS3,
      history: [],
      loadError: null,
      defaultAsOfDate: "2026-11-16",
      runForecastAction: noopRunForecast,
    }),
  );

  const estimateS3 = view.getByRole("region", { name: "Estimasi Prediksi" });
  assert.ok(
    within(estimateS3).getByText(
      "Proyeksi Ditahan — Rata-Rata Jendela Terkini Rp0",
    ),
  );
  assert.ok(within(estimateS3).getByText("Baseline Baru (NEW_BASELINE)"));
  assert.equal(estimateS3.querySelectorAll("dl").length, 0);

  // Case B (S4): current_ma7 == 0, previous_ma7 == 20000 -> suppressed + -100,0%
  const caseBS4 = sampleForecast({
    current_ma7: 0,
    previous_ma7: 20000,
    trend_status: null,
    trend_change_percent: -100.0,
    projected_period_expenses: null,
    projected_ending_balance: null,
    projected_budget_variance: null,
    cash_runway_days: null,
  });

  view.rerender(
    React.createElement(ForecastWorkspace, {
      periods: [period],
      selectedPeriod: period,
      latestForecast: caseBS4,
      history: [],
      loadError: null,
      defaultAsOfDate: "2026-11-16",
      runForecastAction: noopRunForecast,
    }),
  );

  const estimateS4 = view.getByRole("region", { name: "Estimasi Prediksi" });
  assert.ok(
    within(estimateS4).getByText(
      "Proyeksi Ditahan — Rata-Rata Jendela Terkini Rp0",
    ),
  );
  assert.ok(within(estimateS4).getByText("Turun -100,0%"));
  assert.equal(estimateS4.querySelectorAll("dl").length, 0);
});

test("FC-DOM-05: useActionState handles pending state, duplicate-click prevention, FormData submission, success DOM update, and error recovery", async () => {
  const period = samplePeriod();
  const deferred1 = createDeferred();
  const calls = [];

  let currentPromise = deferred1.promise;
  const runMock = async (_prevState, formData) => {
    calls.push({
      periodId: formData.get("period_id"),
      asOfDate: formData.get("as_of_date"),
    });
    return currentPromise;
  };

  const view = render(
    React.createElement(ForecastWorkspace, {
      periods: [period],
      selectedPeriod: period,
      latestForecast: null,
      history: [],
      loadError: null,
      defaultAsOfDate: "2026-11-16",
      runForecastAction: runMock,
    }),
  );

  // Initially empty forecast state
  assert.ok(
    view.getByText("Belum ada hasil Prediksi Saku untuk periode ini"),
  );

  const submitButton = view.getByRole("button", {
    name: "Hitung Prediksi Saku",
  });
  assert.equal(submitButton.disabled, false);

  fireEvent.click(submitButton);

  let pendingButton;
  await waitFor(() => {
    pendingButton = view.getByRole("button", { name: "Menghitung..." });
    assert.equal(pendingButton.disabled, true);
    assert.equal(pendingButton.getAttribute("aria-busy"), "true");
  });

  // Duplicate click while pending must not invoke action a second time
  fireEvent.click(pendingButton);
  assert.deepEqual(calls, [{ periodId: PERIOD_ID, asOfDate: "2026-11-16" }]);

  // Resolve with fresh eligible forecast
  deferred1.resolve({
    ok: true,
    data: sampleForecast({ projected_ending_balance: 420000 }),
    message: "Prediksi Saku berhasil dihitung.",
  });

  await waitFor(() => {
    assert.ok(view.getByText("Prediksi Diperbarui"));
    assert.ok(view.getByText("Prediksi Saku berhasil dihitung."));
    assert.ok(view.getByText("Rp420.000"));
    const reenabled = view.getByRole("button", {
      name: "Hitung Prediksi Saku",
    });
    assert.equal(reenabled.disabled, false);
    assert.equal(reenabled.getAttribute("aria-busy"), "false");
  });

  // Now trigger an error response and verify destructive alert + re-enabled button
  const deferred2 = createDeferred();
  currentPromise = deferred2.promise;

  fireEvent.click(view.getByRole("button", { name: "Hitung Prediksi Saku" }));
  await waitFor(() => {
    assert.equal(
      view.getByRole("button", { name: "Menghitung..." }).disabled,
      true,
    );
  });

  deferred2.resolve({
    ok: false,
    code: "API_ERROR",
    error: "Perubahan tidak dapat disimpan karena konflik data.",
  });

  await waitFor(() => {
    assert.ok(view.getByText("Prediksi Belum Berhasil"));
    assert.ok(
      view.getByText("Perubahan tidak dapat disimpan karena konflik data."),
    );
    const reenabled = view.getByRole("button", {
      name: "Hitung Prediksi Saku",
    });
    assert.equal(reenabled.disabled, false);
    assert.equal(reenabled.getAttribute("aria-busy"), "false");
  });

  assert.equal(calls.length, 2);
});

test("FC-DOM-06: renders empty periods warning, empty forecast/history states, loadError retry banner, and accessible ForecastLoading landmark", () => {
  const period = samplePeriod();

  // 1) Empty periods
  const view = render(
    React.createElement(ForecastWorkspace, {
      periods: [],
      selectedPeriod: null,
      latestForecast: null,
      history: [],
      loadError: null,
      runForecastAction: noopRunForecast,
    }),
  );

  assert.ok(view.getByText("Periode Keuangan Belum Tersedia"));
  const settingsLink = view.getByRole("link", { name: "Pengaturan" });
  assert.equal(settingsLink.getAttribute("href"), "/settings");
  assert.equal(
    view.queryByRole("button", { name: "Hitung Prediksi Saku" }),
    null,
  );

  // 2) Selected period with empty forecast and empty history
  view.rerender(
    React.createElement(ForecastWorkspace, {
      periods: [period],
      selectedPeriod: period,
      latestForecast: null,
      history: [],
      loadError: null,
      defaultAsOfDate: "2026-11-16",
      runForecastAction: noopRunForecast,
    }),
  );

  assert.ok(
    view.getByText("Belum ada hasil Prediksi Saku untuk periode ini"),
  );
  assert.ok(
    view.getByText(
      "Belum ada riwayat perhitungan prediksi untuk periode ini.",
    ),
  );

  // 3) Load error hides empty-state box and shows retry link scoped to selectedPeriod
  view.rerender(
    React.createElement(ForecastWorkspace, {
      periods: [period],
      selectedPeriod: period,
      latestForecast: null,
      history: [],
      loadError: "Permintaan belum dapat diproses oleh server saat ini.",
      defaultAsOfDate: "2026-11-16",
      runForecastAction: noopRunForecast,
    }),
  );

  assert.ok(view.getByText("Gagal Memuat Prediksi Saku"));
  assert.ok(
    view.getByText("Permintaan belum dapat diproses oleh server saat ini."),
  );
  const reloadLink = view.getByRole("link", { name: "Muat Ulang" });
  assert.equal(
    reloadLink.getAttribute("href"),
    `/forecast?period_id=${encodeURIComponent(period.id)}`,
  );
  assert.equal(
    view.queryByText("Belum ada hasil Prediksi Saku untuk periode ini"),
    null,
  );

  // 4) ForecastLoading accessible landmark
  cleanup();
  const loadingView = render(React.createElement(ForecastLoading));
  const statusMain = loadingView.getByRole("status", {
    name: "Memuat halaman Prediksi Saku",
  });
  assert.equal(statusMain.tagName, "MAIN");
  assert.equal(statusMain.getAttribute("aria-busy"), "true");
});
