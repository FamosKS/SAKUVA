import assert from "node:assert/strict";
import { afterEach, beforeEach, test } from "node:test";
import React from "react";
import { JSDOM } from "jsdom";
import { cleanup, fireEvent, render, waitFor } from "@testing-library/react";

import AdminAnalyticsLoadingModule from "../app/admin/analytics/loading.tsx";
import AdminAuditLoadingModule from "../app/admin/audit/loading.tsx";
import AdminGuidanceLoadingModule from "../app/admin/guidance/loading.tsx";
import AdminRulesLoadingModule from "../app/admin/rules/loading.tsx";
import { AdminAnalyticsWorkspace } from "../components/admin/admin-analytics-workspace.tsx";
import { AdminAuditViewer } from "../components/admin/admin-audit-viewer.tsx";
import { AdminGuidanceWorkspace } from "../components/admin/admin-guidance-workspace.tsx";
import { AdminRulesViewer } from "../components/admin/admin-rules-viewer.tsx";
import { AppShell } from "../components/app-shell.tsx";

const unwrap = (mod) => (typeof mod === "function" ? mod : mod.default);
const AdminAnalyticsLoading = unwrap(AdminAnalyticsLoadingModule);
const AdminGuidanceLoading = unwrap(AdminGuidanceLoadingModule);
const AdminAuditLoading = unwrap(AdminAuditLoadingModule);
const AdminRulesLoading = unwrap(AdminRulesLoadingModule);

const ADMIN_ID = "10000000-0000-4000-8000-000000000099";
const MODULE_ID = "90000000-0000-4000-8000-000000000001";
const LESSON_ID = "a0000000-0000-4000-8000-000000000001";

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
    url: "http://localhost:3000/admin/guidance",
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

beforeEach(() => {
  installDom();
});

afterEach(() => {
  teardownDom();
});

test("Admin loading pages render accessible status landmarks", () => {
  for (const Comp of [
    AdminAnalyticsLoading,
    AdminGuidanceLoading,
    AdminAuditLoading,
    AdminRulesLoading,
  ]) {
    const view = render(React.createElement(Comp));
    const status = view.getByRole("status");
    assert.equal(status.getAttribute("aria-busy"), "true");
    cleanup();
  }
});

test("AdminGuidanceWorkspace renders non-quiz CMS controls, allowlisted targets/mappings, and submits archive action", async () => {
  const archived = [];
  const noop = async () => ({ ok: true, message: "ok" });
  const archiveMod = async (_prev, formData) => {
    archived.push(formData.get("module_id"));
    return {
      ok: true,
      message: "Modul panduan berhasil diarsipkan (tidak lagi tampil di portal pengguna).",
    };
  };

  const view = render(
    React.createElement(AdminGuidanceWorkspace, {
      modules: [
        {
          id: MODULE_ID,
          title: "Dasar Mengatur Uang Saku",
          description: "Panduan praktis.",
          is_published: true,
          created_at: "2026-12-01T08:00:00Z",
        },
      ],
      lessons: [
        {
          id: LESSON_ID,
          module_id: MODULE_ID,
          title: "Menata Ulang Anggaran",
          content: "Tinjau kategori utama.",
          sequence_number: 1,
          action_target: "BUDGETS",
          context_mappings: [
            { context_type: "BEHAVIOR_RULE", context_key: "BUDGET_EXCEEDED" },
          ],
        },
      ],
      loadError: null,
      createModuleAction: noop,
      updateModuleAction: noop,
      archiveModuleAction: archiveMod,
      createLessonAction: noop,
      updateLessonAction: noop,
      archiveLessonAction: noop,
    }),
  );

  assert.ok(view.getByText("CMS Panduan Kontekstual"));
  assert.ok(view.getByText("Dasar Mengatur Uang Saku"));
  assert.ok(view.getByText("Menata Ulang Anggaran"));
  assert.equal(view.queryByText(/pertanyaan kuis/i), null);

  fireEvent.click(view.getByRole("button", { name: /Arsipkan Modul/i }));

  await waitFor(
    () => {
      assert.deepEqual(archived, [MODULE_ID]);
      assert.ok(view.getByText(/Modul panduan berhasil diarsipkan/i));
    },
    { timeout: 3000 },
  );
});

test("AdminAuditViewer displays paginated read-only records and detail inspection with zero mutation forms", () => {
  const logs = [
    {
      id: "b0000000-0000-4000-8000-000000000001",
      admin_id: ADMIN_ID,
      action: "INSERT",
      resource_type: "learning_modules",
      resource_id: MODULE_ID,
      created_at: "2026-12-01T10:00:00Z",
    },
    {
      id: "b0000000-0000-4000-8000-000000000002",
      admin_id: ADMIN_ID,
      action: "UPDATE",
      resource_type: "lessons",
      resource_id: LESSON_ID,
      created_at: "2026-12-01T09:00:00Z",
    },
  ];

  const view = render(
    React.createElement(AdminAuditViewer, {
      logs,
      page: 1,
      pageSize: 20,
      hasNextPage: true,
      loadError: null,
    }),
  );

  assert.ok(view.getByText("Log Audit Administratif"));
  assert.ok(view.getByText("Inspeksi Detail (Baca-Saja)"));
  // Strictly zero <form> mutation controls on audit viewer
  assert.equal(view.container.querySelectorAll("form").length, 0);
  // Inspect second audit row
  const detailButtons = view.getAllByRole("button", { name: /Detail/i });
  fireEvent.click(detailButtons[1]);
  assert.ok(view.getByText("b0000000-0000-4000-8000-000000000002"));
  assert.ok(view.container.querySelector('a[href="/admin/audit?page=2"]'));
});

test("AdminRulesViewer renders WS-5 bounded editor, locks BUDGET_EXCEEDED activation & immutable fields, handles success and 409 conflict", async () => {
  const submitted = [];
  const updateRuleAction = async (_prev, formData) => {
    const ruleKey = String(formData.get("rule_key"));
    const expectedVersion = Number(formData.get("expected_version"));
    submitted.push({
      ruleKey,
      expectedVersion,
      threshold: formData.get("threshold"),
      isActive: formData.get("is_active"),
    });

    if (ruleKey === "BUDGET_EXCEEDED") {
      return {
        ok: true,
        message: "Konfigurasi aturan BUDGET_EXCEEDED berhasil disimpan (Versi v2).",
        data: {
          rule_key: "BUDGET_EXCEEDED",
          parameters: { threshold: 1.15, severity: "CRITICAL" },
          version: 2,
          is_active: true,
        },
      };
    }

    return {
      ok: false,
      code: "CONFLICT",
      error: "Konflik versi (HTTP 409): aturan ini telah diperbarui oleh administrator lain.",
    };
  };

  const view = render(
    React.createElement(AdminRulesViewer, {
      rules: [
        {
          rule_key: "BUDGET_EXCEEDED",
          parameters: { threshold: 1.0, severity: "CRITICAL" },
          version: 1,
          is_active: true,
        },
        {
          rule_key: "HIGH_SPENDING_PACE",
          parameters: { threshold_gap: 0.2, minimum_elapsed_ratio: 0.2, severity: "WARNING" },
          version: 1,
          is_active: true,
        },
        {
          rule_key: "CATEGORY_SPENDING_SPIKE",
          parameters: {
            increase_threshold: 0.3,
            min_previous_daily_average: 10000,
            min_current_spending_days: 2,
            window_days: 7,
            min_confirmed_days: 5,
            severity: "WARNING",
          },
          version: 2,
          is_active: false,
        },
      ],
      loadError: null,
      updateRuleAction,
    }),
  );

  assert.ok(view.getByText("Aturan Perilaku Ritme Saku"));
  assert.ok(view.getByText("Anggaran Terlampaui"));
  assert.ok(view.getByText("Laju Pengeluaran Tinggi"));
  assert.ok(view.getByText("Lonjakan Pengeluaran Kategori"));
  assert.ok(view.getByText("Status Aktivasi Permanen"));
  assert.ok(view.getAllByText(/window_days = 7/).length >= 1);
  assert.ok(view.getAllByText(/min_confirmed_days = 5/).length >= 1);

  // BUDGET_EXCEEDED has NO deactivation checkbox; other two rules DO have activation checkboxes
  assert.equal(view.queryByLabelText(/Aktifkan aturan BUDGET_EXCEEDED/i), null);
  assert.ok(view.getByLabelText(/Aktifkan aturan HIGH_SPENDING_PACE/i));
  assert.ok(view.getByLabelText(/Aktifkan aturan CATEGORY_SPENDING_SPIKE/i));

  // Immutable fields have no editable inputs
  assert.equal(view.container.querySelector('input[name="severity"]'), null);
  assert.equal(view.container.querySelector('input[name="window_days"]'), null);
  assert.equal(view.container.querySelector('input[name="min_confirmed_days"]'), null);

  // Submit BUDGET_EXCEEDED update -> confirms v2 + success message
  const thresholdInput = view.getByLabelText(/Ambang Anggaran/i);
  fireEvent.change(thresholdInput, { target: { value: "1.15" } });
  fireEvent.click(view.getByRole("button", { name: /Simpan BUDGET_EXCEEDED/i }));

  await waitFor(
    () => {
      assert.equal(submitted.length, 1);
      assert.equal(submitted[0].ruleKey, "BUDGET_EXCEEDED");
      assert.equal(submitted[0].expectedVersion, 1);
      assert.ok(view.getByText(/Konfigurasi aturan BUDGET_EXCEEDED berhasil disimpan/i));
    },
    { timeout: 3000 },
  );

  // Submit HIGH_SPENDING_PACE update -> renders explicit 409 conflict alert with reload link
  fireEvent.click(view.getByRole("button", { name: /Simpan HIGH_SPENDING_PACE/i }));

  await waitFor(
    () => {
      assert.ok(view.getByText(/Konflik Versi Terdeteksi \(HTTP 409\)/i));
      assert.ok(view.getByText(/Muat Ulang Versi Terbaru/i));
    },
    { timeout: 3000 },
  );
});

test("AdminAnalyticsWorkspace renders suppressed/complementary states, window links, 429 alerts, zero forms, and zero quiz metrics", () => {
  const view = render(
    React.createElement(AdminAnalyticsWorkspace, {
      window: "LAST_30_DAYS",
      overview: [
        {
          metric: "total_accounts",
          value: 6,
          cohort_size: 6,
          suppressed: false,
          suppression_reason: null,
          window: "LAST_30_DAYS",
        },
        {
          metric: "guidance_progress_read_only",
          value: null,
          cohort_size: null,
          suppressed: true,
          suppression_reason: "COHORT_BELOW_THRESHOLD",
          window: "LAST_30_DAYS",
        },
        {
          metric: "guidance_progress_completed",
          value: null,
          cohort_size: null,
          suppressed: true,
          suppression_reason: "COMPLEMENTARY_SUPPRESSION",
          window: "LAST_30_DAYS",
        },
      ],
      overviewMeta: { has_suppressed_buckets: true, window: "LAST_30_DAYS" },
      overviewError: null,
      learning: [],
      learningMeta: { has_suppressed_buckets: false, window: "LAST_30_DAYS" },
      learningError:
        "Batas permintaan analitik (20 permintaan per 60 detik) tercapai. Silakan coba lagi dalam 35 detik.",
    }),
  );

  assert.ok(view.getByText("Analitik Agregat Admin"));
  assert.ok(view.getByText("Total Akun Terdaftar"));
  assert.ok(view.getByText("Kohort n = 6"));
  assert.ok(view.getByText("Disembunyikan (n < 5)"));
  assert.ok(view.getByText("Supresi Komplementer"));
  assert.ok(view.getByText(/sebagian bucket distribusi dinamis dihilangkan/i));
  assert.ok(view.getByText(/35 detik/));
  assert.ok(view.container.querySelector('a[href="/admin/analytics?window=LAST_7_DAYS"]'));
  assert.ok(view.container.querySelector('a[href="/admin/analytics?window=ALL_TIME"]'));
  // Read-only analytics workspace: strictly zero mutation forms and zero quiz metrics
  assert.equal(view.container.querySelectorAll("form").length, 0);
  assert.equal(view.queryByText(/nilai kuis|skor kuis/i), null);
});

function collectElementsByProp(node, predicate, out = []) {
  if (!node || typeof node !== "object") {
    return out;
  }
  if (Array.isArray(node)) {
    for (const child of node) {
      collectElementsByProp(child, predicate, out);
    }
    return out;
  }
  if (React.isValidElement(node)) {
    if (predicate(node)) {
      out.push(node);
    }
    if (node.props && "children" in node.props) {
      collectElementsByProp(node.props.children, predicate, out);
    }
  }
  return out;
}

test("AppShell disables prefetch on admin analytics navigation link while preserving all nav items", () => {
  const adminTree = AppShell({ role: "admin", children: null });
  const adminNav = collectElementsByProp(
    adminTree,
    (el) => el.type === "nav" && el.props["aria-label"] === "Navigasi utama portal administrator",
  );
  assert.equal(adminNav.length, 1);

  const adminLinks = collectElementsByProp(
    adminNav[0],
    (el) => typeof el.props?.href === "string",
  );
  assert.deepEqual(
    adminLinks.map((el) => el.props.href),
    ["/admin", "/admin/analytics", "/admin/guidance", "/admin/rules", "/admin/audit"],
  );

  const analyticsLink = adminLinks.find((el) => el.props.href === "/admin/analytics");
  assert.ok(analyticsLink);
  assert.equal(analyticsLink.props.prefetch, false);

  const userTree = AppShell({ role: "user", children: null });
  const userNav = collectElementsByProp(
    userTree,
    (el) => el.type === "nav" && el.props["aria-label"] === "Navigasi utama portal pengguna",
  );
  assert.equal(userNav.length, 1);
  const userLinks = collectElementsByProp(
    userNav[0],
    (el) => typeof el.props?.href === "string",
  );
  assert.deepEqual(
    userLinks.map((el) => el.props.href),
    [
      "/dashboard",
      "/transactions",
      "/budgets",
      "/tracking",
      "/insights",
      "/health-check",
      "/forecast",
      "/what-if",
      "/scenario-lab",
      "/guidance",
      "/settings",
    ],
  );
});

test("AdminAuditViewer empty state references both CMS Panduan and Aturan Perilaku", () => {
  const view = render(
    React.createElement(AdminAuditViewer, {
      logs: [],
      page: 1,
      pageSize: 20,
      hasNextPage: false,
      loadError: null,
    }),
  );

  assert.ok(view.getByText(/Belum ada catatan audit pada halaman ini/i));
  assert.ok(view.getByText(/CMS Panduan/i));
  assert.ok(view.getByText(/Aturan Perilaku/i));
});
