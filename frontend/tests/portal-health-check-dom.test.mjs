import assert from "node:assert/strict";
import { afterEach, beforeEach, test } from "node:test";
import React from "react";
import { JSDOM } from "jsdom";
import { cleanup, render } from "@testing-library/react";

import HealthCheckLoadingModule from "../app/(user)/health-check/loading.tsx";
import { HealthCheckWorkspace } from "../components/portal/health-check-workspace.tsx";

const HealthCheckLoading =
  typeof HealthCheckLoadingModule === "function"
    ? HealthCheckLoadingModule
    : HealthCheckLoadingModule.default;

const PERIOD_ID = "11111111-1111-4111-8111-111111111111";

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
    url: "http://localhost:3000/health-check",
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

function samplePeriod() {
  return {
    id: PERIOD_ID,
    name: "November 2026",
    start_date: "2026-11-01",
    end_date: "2026-11-30",
    opening_balance: 500000,
    status: "ACTIVE",
  };
}

function sampleResult(overrides = {}) {
  return {
    algorithm_version: "HEALTH_CHECK_V1",
    as_of_date: "2026-11-10",
    period_id: PERIOD_ID,
    period_name: "November 2026",
    evaluation_start_date: "2026-11-01",
    evaluation_end_date: "2026-11-10",
    readiness_status: "SUFFICIENT",
    confirmed_days: 8,
    elapsed_days: 10,
    detail_confirmed_days: 7,
    summary_confirmed_days: 1,
    unconfirmed_days: 2,
    overall_score: 84,
    score_band: "Kebiasaan Terjaga Baik",
    score_suppressed: false,
    has_limitation_banner: false,
    suppression_reason: null,
    summary_explanation: "Data periode ini cukup lengkap.",
    indicators: [
      {
        key: "FINANCIAL_CONSISTENCY",
        title: "Konsistensi Pencatatan",
        status: "EVALUATED",
        score: 80,
        effective_weight: 0.25,
        metric_value: 80,
        metric_unit: "%",
        metric_label: "8 dari 10 hari terkonfirmasi",
        explanation: "Kamu mencatat dengan konsisten.",
        formula_basis: "confirmed_days / elapsed_days * 100",
        limitations: [],
      },
      {
        key: "BUDGET_DISCIPLINE",
        title: "Kedisiplinan Anggaran",
        status: "EVALUATED",
        score: 100,
        effective_weight: 0.25,
        metric_value: 90,
        metric_unit: "%",
        metric_label: "1 dari 1 pos <=100%",
        explanation: "Sesuai batas.",
        formula_basis: "Skor batas anggaran",
        limitations: [
          "Aturan kesehatan memberi skor penuh pada <=100%; peringatan Ritme Saku (BUDGET_EXCEEDED) aktif mulai >=100%.",
        ],
      },
    ],
    limitations: ["Evaluasi informasional, bukan skor kredit."],
    recommendations: [
      {
        key: "OPEN_TRACKING",
        title: "Konfirmasi hari kosong",
        description: "Gunakan Tracking Harian untuk menandai hari Rp0.",
        action_target: "TRACKING",
        priority: "MEDIUM",
      },
    ],
    ...overrides,
  };
}

beforeEach(() => {
  installDom();
});

afterEach(() => {
  teardownDom();
});

test("HealthCheckLoading renders accessible busy skeleton", () => {
  const view = render(React.createElement(HealthCheckLoading));
  const status = view.getByRole("status");
  assert.equal(status.getAttribute("aria-busy"), "true");
});

test("SUFFICIENT renders composite score, band, indicators, BUDGET_EXCEEDED disclosure, and recommendation link", () => {
  const view = render(
    React.createElement(HealthCheckWorkspace, {
      periods: [samplePeriod()],
      selectedPeriod: samplePeriod(),
      healthCheck: sampleResult(),
      loadError: null,
    }),
  );

  assert.ok(view.getByTestId("health-check-score-panel"));
  assert.equal(view.queryByTestId("health-check-suppressed-panel"), null);
  assert.ok(view.getByText("84"));
  assert.ok(view.getByText("Kebiasaan Terjaga Baik"));
  assert.ok(view.getByText(/BUDGET_EXCEEDED/));
  const link = view.getByRole("link", { name: /Buka Tracking Harian/i });
  assert.equal(link.getAttribute("href"), "/tracking");
});

test("LIMITED renders qualified score alongside limitation banner", () => {
  const view = render(
    React.createElement(HealthCheckWorkspace, {
      periods: [samplePeriod()],
      selectedPeriod: samplePeriod(),
      healthCheck: sampleResult({
        readiness_status: "LIMITED",
        has_limitation_banner: true,
        overall_score: 71,
        score_band: "Cukup Terarah",
      }),
      loadError: null,
    }),
  );

  assert.ok(view.getByText("Skor Ditampilkan dengan Keterbatasan Data"));
  assert.ok(view.getByTestId("health-check-score-panel"));
  assert.ok(view.getByText("71"));
});

test("INSUFFICIENT suppresses overall score while rendering factual FINANCIAL_CONSISTENCY diagnostic", () => {
  const view = render(
    React.createElement(HealthCheckWorkspace, {
      periods: [samplePeriod()],
      selectedPeriod: samplePeriod(),
      healthCheck: sampleResult({
        readiness_status: "INSUFFICIENT",
        confirmed_days: 4,
        overall_score: null,
        score_band: null,
        score_suppressed: true,
        suppression_reason: "Minimal 5 hari terkonfirmasi dibutuhkan.",
        indicators: [
          {
            key: "FINANCIAL_CONSISTENCY",
            title: "Konsistensi Pencatatan",
            status: "EVALUATED",
            score: 40,
            effective_weight: null,
            metric_value: 40,
            metric_unit: "%",
            metric_label: "4 dari 10 hari terkonfirmasi",
            explanation: "Faktual cakupan data.",
            formula_basis: "4 / 10 * 100",
            limitations: [],
          },
          {
            key: "SPENDING_AWARENESS",
            title: "Kesadaran Pengeluaran",
            status: "INSUFFICIENT_DATA",
            score: null,
            effective_weight: null,
            metric_value: null,
            metric_unit: "%",
            metric_label: "Menunggu minimal 5 hari",
            explanation: "Belum dievaluasi.",
            formula_basis: "Awareness ratio",
            limitations: [],
          },
        ],
      }),
      loadError: null,
    }),
  );

  assert.ok(view.getByTestId("health-check-suppressed-panel"));
  assert.equal(view.queryByTestId("health-check-score-panel"), null);
  assert.ok(view.getByText("40/100"));
  assert.ok(view.getByText("Data Belum Cukup"));
});

test("UNKNOWN suppresses score panel and renders unavailable baseline copy cleanly", () => {
  const view = render(
    React.createElement(HealthCheckWorkspace, {
      periods: [],
      selectedPeriod: null,
      healthCheck: sampleResult({
        period_id: null,
        period_name: null,
        readiness_status: "UNKNOWN",
        confirmed_days: 0,
        detail_confirmed_days: 0,
        summary_confirmed_days: 0,
        unconfirmed_days: 0,
        overall_score: null,
        score_band: null,
        score_suppressed: true,
        suppression_reason: "Belum ada hari terkonfirmasi pada periode ini.",
        indicators: [
          {
            key: "FINANCIAL_CONSISTENCY",
            title: "Konsistensi Pencatatan",
            status: "UNAVAILABLE",
            score: null,
            effective_weight: null,
            metric_value: null,
            metric_unit: "%",
            metric_label: "Belum ada hari terkonfirmasi",
            explanation: "Hari tanpa catatan tidak dianggap Rp0.",
            formula_basis: "confirmed_days / elapsed_days * 100",
            limitations: [],
          },
        ],
      }),
      loadError: null,
    }),
  );

  assert.ok(view.getByTestId("health-check-suppressed-panel"));
  assert.equal(view.queryByTestId("health-check-score-panel"), null);
  assert.ok(view.getByText("Data Belum Tersedia (UNKNOWN)"));
  assert.ok(view.getByText("Belum Tersedia"));
});

test("Load error renders retry alert cleanly", () => {
  const view = render(
    React.createElement(HealthCheckWorkspace, {
      periods: [samplePeriod()],
      selectedPeriod: samplePeriod(),
      healthCheck: null,
      loadError: "Konflik data harian terdeteksi.",
    }),
  );

  assert.ok(view.getByText("Gagal Memuat Cek Kesehatan Keuangan"));
  assert.ok(view.getByText("Konflik data harian terdeteksi."));
  const reload = view.getByRole("link", { name: /Muat Ulang/i });
  assert.equal(reload.getAttribute("href"), `/health-check?period_id=${PERIOD_ID}`);
});
