import assert from "node:assert/strict";
import { afterEach, beforeEach, test } from "node:test";
import React from "react";
import { JSDOM } from "jsdom";
import { cleanup, fireEvent, render, waitFor } from "@testing-library/react";

import GuidanceLoadingModule from "../app/(user)/guidance/loading.tsx";
import { ForecastWorkspace } from "../components/portal/forecast-workspace.tsx";
import { GuidanceWorkspace } from "../components/portal/guidance-workspace.tsx";
import { InsightsWorkspace } from "../components/portal/insights-workspace.tsx";

const GuidanceLoading =
  typeof GuidanceLoadingModule === "function"
    ? GuidanceLoadingModule
    : GuidanceLoadingModule.default;

const PERIOD_ID = "22222222-2222-4222-8222-222222222222";
const MODULE_ID = "90000000-0000-4000-8000-000000000001";
const LESSON_BUDGET = "a0000000-0000-4000-8000-000000000001";
const LESSON_TRACKING = "a0000000-0000-4000-8000-000000000002";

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
    url: "http://localhost:3000/guidance",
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

function sampleContextualItems() {
  return [
    {
      lesson_id: LESSON_BUDGET,
      module_id: MODULE_ID,
      title: "Menata Ulang Anggaran Saat Batas Tercapai",
      summary: "Tinjau kategori utama dan sesuaikan prioritas anggaran periode berjalan.",
      matched_context: {
        context_type: "BEHAVIOR_RULE",
        context_key: "BUDGET_EXCEEDED",
        reason: "Pengeluaran pada periode aktif telah melebihi batas anggaran.",
      },
      action_target: "BUDGETS",
      completion_status: null,
    },
    {
      lesson_id: LESSON_TRACKING,
      module_id: MODULE_ID,
      title: "Menjaga Kelengkapan Check-in Harian",
      summary: "Konfirmasi minimal 5 hari agar estimasi Prediksi Saku lebih akurat.",
      matched_context: {
        context_type: "FORECAST_QUALITY",
        context_key: "INSUFFICIENT",
        reason: "Hari terkonfirmasi pada jendela 7 hari belum mencukupi.",
      },
      action_target: "TRACKING",
      completion_status: "read",
    },
  ];
}

function sampleModules() {
  return [
    {
      id: MODULE_ID,
      title: "Dasar Mengatur Uang Saku",
      description: "Panduan praktis mengatur uang saku mingguan dan bulanan.",
      is_published: true,
      created_at: "2026-11-20T08:00:00+00:00",
    },
  ];
}

beforeEach(() => {
  installDom();
});

afterEach(() => {
  teardownDom();
});

test("GuidanceLoading renders accessible loading skeleton", () => {
  const { getByRole } = render(React.createElement(GuidanceLoading));
  const main = getByRole("status");
  assert.equal(main.getAttribute("aria-busy"), "true");
});

test("GuidanceWorkspace renders contextual guidance, allowlisted action links, zero quiz UI, and saves progress via useActionState", async () => {
  const submissions = [];
  const recordProgressAction = async (_prevState, formData) => {
    const lessonId = formData.get("lesson_id");
    const status = formData.get("completion_status");
    submissions.push({ lessonId, status });
    return {
      ok: true,
      message:
        status === "completed"
          ? "Panduan berhasil ditandai selesai dipelajari."
          : "Panduan berhasil ditandai sudah dibaca.",
      data: {
        lesson_id: lessonId,
        completion_status: status,
        completed_at: status === "completed" ? "2026-11-24T12:00:00+00:00" : null,
      },
    };
  };

  const { getByText, getAllByRole, queryByText, container } = render(
    React.createElement(GuidanceWorkspace, {
      periods: [samplePeriod()],
      selectedPeriod: samplePeriod(),
      contextualGuidance: sampleContextualItems(),
      modules: sampleModules(),
      progress: [
        {
          lesson_id: LESSON_TRACKING,
          completion_status: "read",
          completed_at: null,
        },
      ],
      selectedLesson: null,
      lessonNotFound: false,
      loadError: null,
      recordProgressAction,
    }),
  );

  assert.ok(getByText("Panduan Saku"));
  assert.ok(getByText("Menata Ulang Anggaran Saat Batas Tercapai"));
  assert.ok(getByText("Menjaga Kelengkapan Check-in Harian"));
  assert.ok(getByText("Dasar Mengatur Uang Saku"));
  assert.equal(queryByText(/kuis/i), null);

  // Allowlisted internal action links
  const budgetLink = container.querySelector('a[href="/budgets"]');
  const trackingLink = container.querySelector('a[href="/tracking"]');
  assert.ok(budgetLink, "Expected /budgets internal CTA link");
  assert.ok(trackingLink, "Expected /tracking internal CTA link");

  // Submit 'Tandai Selesai' on first card via React 19 useActionState
  const completeButtons = getAllByRole("button", { name: /Tandai Selesai/i });
  fireEvent.click(completeButtons[0]);

  await waitFor(
    () => {
      assert.equal(submissions.length, 1);
      assert.ok(getByText("Panduan berhasil ditandai selesai dipelajari."));
    },
    { timeout: 3000 },
  );
  assert.equal(submissions[0].lessonId, LESSON_BUDGET);
  assert.equal(submissions[0].status, "completed");
});

test("GuidanceWorkspace renders selected lesson detail, empty state, and error state cleanly", () => {
  const { getByText, container } = render(
    React.createElement(GuidanceWorkspace, {
      periods: [samplePeriod()],
      selectedPeriod: samplePeriod(),
      contextualGuidance: [],
      modules: [],
      progress: [],
      selectedLesson: {
        id: LESSON_BUDGET,
        module_id: MODULE_ID,
        title: "Menata Ulang Anggaran Saat Batas Tercapai",
        content: "Isi lengkap panduan menata anggaran harian secara bertahap.",
        sequence_number: 1,
        action_target: "BUDGETS",
        context_mappings: [
          { context_type: "BEHAVIOR_RULE", context_key: "BUDGET_EXCEEDED" },
        ],
      },
      lessonNotFound: false,
      loadError: "Gagal memuat sebagian data.",
      recordProgressAction: async () => ({
        ok: false,
        code: "API_ERROR",
        error: "error",
      }),
    }),
  );

  assert.ok(getByText("Detail Panduan"));
  assert.ok(getByText("Isi lengkap panduan menata anggaran harian secara bertahap."));
  assert.ok(getByText("Gagal Memuat Panduan Saku"));
  assert.ok(container.querySelector('a[href="/budgets"]'));
});

test("GuidanceWorkspace detail panel hides redundant buttons monotonically when read or completed", () => {
  const lesson = {
    id: LESSON_BUDGET,
    module_id: MODULE_ID,
    title: "Menata Ulang Anggaran Saat Batas Tercapai",
    content: "Isi lengkap panduan menata anggaran harian.",
    sequence_number: 1,
    action_target: "FORECAST",
    context_mappings: [],
  };

  const completedView = render(
    React.createElement(GuidanceWorkspace, {
      periods: [samplePeriod()],
      selectedPeriod: samplePeriod(),
      contextualGuidance: [],
      modules: [],
      progress: [
        {
          lesson_id: LESSON_BUDGET,
          completion_status: "completed",
          completed_at: "2026-11-24T12:00:00+00:00",
        },
      ],
      selectedLesson: lesson,
      lessonNotFound: false,
      loadError: null,
      recordProgressAction: async () => ({
        ok: true,
        message: "ok",
        data: null,
      }),
    }),
  );

  assert.equal(
    completedView.queryByRole("button", { name: /Tandai Dibaca/i }),
    null,
  );
  assert.equal(
    completedView.queryByRole("button", { name: /Tandai Selesai/i }),
    null,
  );
  assert.ok(
    completedView.container.querySelector(
      `a[href="/forecast?period_id=${PERIOD_ID}"]`,
    ),
  );
});

test("InsightsWorkspace and ForecastWorkspace render non-breaking contextual guidance entry points", () => {
  const items = sampleContextualItems();
  const insightsView = render(
    React.createElement(InsightsWorkspace, {
      periods: [samplePeriod()],
      selectedPeriod: samplePeriod(),
      insights: [],
      contextualGuidance: items,
      loadError: null,
      analyzeBehaviorAction: async () => ({ ok: true, message: "ok", data: [] }),
      updateInsightStatusAction: async () => ({ ok: false, code: "API_ERROR", error: "err" }),
    }),
  );
  assert.ok(insightsView.getByText("Panduan Kontekstual dari Ritme Saku"));
  assert.ok(insightsView.getByText("Menata Ulang Anggaran Saat Batas Tercapai"));
  assert.ok(
    insightsView.container.querySelector(
      `a[href="/guidance?period_id=${PERIOD_ID}&lesson=${LESSON_BUDGET}"]`,
    ),
  );
  cleanup();

  const forecastView = render(
    React.createElement(ForecastWorkspace, {
      periods: [samplePeriod()],
      selectedPeriod: samplePeriod(),
      latestForecast: null,
      history: [],
      contextualGuidance: items,
      loadError: null,
      runForecastAction: async () => ({ ok: false, code: "API_ERROR", error: "err" }),
    }),
  );
  assert.ok(forecastView.getByText("Panduan Kontekstual dari Prediksi Saku"));
  assert.ok(forecastView.getByText("Menjaga Kelengkapan Check-in Harian"));
  assert.ok(
    forecastView.container.querySelector(
      `a[href="/guidance?period_id=${PERIOD_ID}&lesson=${LESSON_TRACKING}"]`,
    ),
  );
});

test("GuidanceWorkspace renders browsable published module lessons when contextual guidance is empty", () => {
  const { getByText, container } = render(
    React.createElement(GuidanceWorkspace, {
      periods: [samplePeriod()],
      selectedPeriod: samplePeriod(),
      contextualGuidance: [],
      modules: sampleModules(),
      moduleLessonsByModuleId: {
        [MODULE_ID]: [
          {
            id: LESSON_BUDGET,
            module_id: MODULE_ID,
            title: "Evaluasi Batas 100%",
            sequence_number: 1,
            action_target: "BUDGETS",
            completion_status: "read",
          },
        ],
      },
      progress: [],
      selectedLesson: null,
      lessonNotFound: false,
      loadError: null,
      recordProgressAction: async () => ({
        ok: false,
        code: "API_ERROR",
        error: "error",
      }),
    }),
  );

  assert.ok(getByText("1. Evaluasi Batas 100%"));
  assert.ok(
    container.querySelector(
      `a[href="/guidance?period_id=${PERIOD_ID}&lesson=${LESSON_BUDGET}"]`,
    ),
  );
});
