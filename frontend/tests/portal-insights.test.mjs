import assert from "node:assert/strict";
import test from "node:test";

import { createServerFastApiClient, FastApiError } from "../lib/api/client.ts";
import {
  executeAnalyzeBehavior,
  executeUpdateInsightStatus,
} from "../lib/portal/actions-core.ts";
import { createPortalApi, formatPortalError } from "../lib/portal/api.ts";
import {
  parseBehaviorAnalyzeForm,
  parseInsightStatusUpdateForm,
} from "../lib/portal/forms.ts";
import { loadInsightsPageDataCore } from "../lib/portal/insights-loader-core.ts";
import {
  MAX_SAFE_DECIMAL_RUPIAH,
  extractMetricRows,
  formatDecimalRupiahAverage,
  formatSafeRupiah,
  getResolvedRecommendation,
  getResolvedRuleKey,
  getResolvedRuleVersion,
  partitionInsights,
  resolveInsightActionOutcome,
} from "../lib/portal/insights-view.ts";
import {
  isInsight,
  isInsightEnvelope,
  isInsightListEnvelope,
} from "../schemas/financial.ts";

const USER_ID = "11111111-1111-4111-8111-111111111111";
const SPOOFED_USER_ID = "99999999-9999-4999-8999-999999999999";
const PERIOD_ID = "22222222-2222-4222-8222-222222222222";
const INSIGHT_ID = "44444444-4444-4444-8444-444444444444";
const BASE_URL = "http://localhost:8000";

function makeForm(entries) {
  const form = new FormData();
  for (const [key, value] of Object.entries(entries)) {
    form.set(key, value);
  }
  return form;
}

function jsonResponse(body, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

function createAuthClient({ authenticated = true, token = "caller-jwt" } = {}) {
  return {
    auth: {
      async getUser() {
        if (!authenticated) {
          return { data: { user: null }, error: null };
        }
        return {
          data: { user: { id: USER_ID, app_metadata: { role: "user" } } },
          error: null,
        };
      },
      async getSession() {
        if (!authenticated) {
          return { data: { session: null }, error: null };
        }
        return {
          data: { session: { access_token: token } },
          error: null,
        };
      },
      async getClaims(accessToken) {
        if (!authenticated || !accessToken) {
          return { data: null, error: new Error("invalid token") };
        }
        return {
          data: { claims: { sub: USER_ID, app_metadata: { role: "user" } } },
          error: null,
        };
      },
    },
  };
}

function sampleInsight(overrides = {}) {
  return {
    id: INSIGHT_ID,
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

function createConsentAwareFetcher(handler) {
  return async (url, init) => {
    const parsed = new URL(url);
    if (parsed.pathname === "/api/v1/profile") {
      return jsonResponse({
        success: true,
        message: "ok",
        data: {
          id: USER_ID,
          display_name: "Dira",
          education_level: "Mahasiswa",
          age_group: "19-20",
          created_at: "2026-11-01T00:00:00Z",
        },
      });
    }
    if (parsed.pathname === "/api/v1/consents") {
      return jsonResponse({
        success: true,
        message: "ok",
        data: [
          {
            id: "55555555-5555-4555-8555-555555555555",
            consent_type: "privacy_notice",
            status: "accepted",
            policy_version: "1.0",
            recorded_at: "2026-11-01T00:00:00Z",
          },
        ],
      });
    }
    return handler(url, init, parsed);
  };
}

test("INS-01: runtime schema guards accept valid insight payloads and reject malformed ones", () => {
  const valid = sampleInsight();
  assert.equal(isInsight(valid), true);
  assert.equal(
    isInsightEnvelope({ success: true, message: "ok", data: valid }),
    true,
  );
  assert.equal(
    isInsightListEnvelope({ success: true, message: "ok", data: [valid] }),
    true,
  );

  // Reject rule_version < 1
  assert.equal(isInsight({ ...valid, rule_version: 0 }), false);
  // Reject non-integer rule_version
  assert.equal(isInsight({ ...valid, rule_version: 1.5 }), false);
  // Reject missing metric_snapshot object
  assert.equal(isInsight({ ...valid, metric_snapshot: null }), false);
  assert.equal(isInsight({ ...valid, metric_snapshot: [] }), false);
  // Reject unknown insight status
  assert.equal(isInsight({ ...valid, status: "PENDING" }), false);
  // Reject malformed envelope
  assert.equal(
    isInsightListEnvelope({ success: true, message: "ok", data: valid }),
    false,
  );
});

test("INS-02: createPortalApi sends correct methods, paths, query params, JWT, and no-store cache", async () => {
  const requests = [];
  const fetcher = async (url, init) => {
    requests.push({
      url,
      method: init.method,
      headers: Object.fromEntries(new Headers(init.headers).entries()),
      body: init.body ? JSON.parse(init.body) : null,
      cache: init.cache,
    });
    const parsed = new URL(url);
    if (
      parsed.pathname === "/api/v1/intelligence/behavior/analyze" &&
      init.method === "POST"
    ) {
      return jsonResponse({
        success: true,
        message: "ok",
        data: [sampleInsight()],
      });
    }
    if (
      parsed.pathname === "/api/v1/intelligence/behavior/insights" &&
      init.method === "GET"
    ) {
      return jsonResponse({
        success: true,
        message: "ok",
        data: [sampleInsight(), sampleInsight({ status: "RESOLVED" })],
      });
    }
    if (
      parsed.pathname ===
        `/api/v1/intelligence/behavior/insights/${INSIGHT_ID}` &&
      init.method === "PATCH"
    ) {
      return jsonResponse({
        success: true,
        message: "ok",
        data: sampleInsight({ status: "DISMISSED" }),
      });
    }
    throw new Error(`Unexpected request: ${init.method} ${url}`);
  };

  const api = createPortalApi(
    createServerFastApiClient(
      createAuthClient({ token: "insight-caller-jwt" }),
      BASE_URL,
      fetcher,
    ),
  );

  const analyzed = await api.analyzeBehavior(PERIOD_ID);
  assert.equal(analyzed.length, 1);

  const listed = await api.listInsights({
    periodId: PERIOD_ID,
    page: 2,
    pageSize: 25,
  });
  assert.equal(listed.length, 2);

  const updated = await api.updateInsightStatus(INSIGHT_ID, {
    status: "DISMISSED",
  });
  assert.equal(updated.status, "DISMISSED");

  assert.equal(requests[0].method, "POST");
  assert.equal(
    requests[0].url,
    `${BASE_URL}/api/v1/intelligence/behavior/analyze`,
  );
  assert.deepEqual(requests[0].body, { period_id: PERIOD_ID });
  assert.equal(requests[0].headers.authorization, "Bearer insight-caller-jwt");
  assert.equal(requests[0].cache, "no-store");

  assert.equal(requests[1].method, "GET");
  assert.equal(
    requests[1].url,
    `${BASE_URL}/api/v1/intelligence/behavior/insights?period_id=${PERIOD_ID}&page=2&page_size=25`,
  );
  assert.equal(requests[1].headers.authorization, "Bearer insight-caller-jwt");
  assert.equal(requests[1].cache, "no-store");

  assert.equal(requests[2].method, "PATCH");
  assert.equal(
    requests[2].url,
    `${BASE_URL}/api/v1/intelligence/behavior/insights/${INSIGHT_ID}`,
  );
  assert.deepEqual(requests[2].body, { status: "DISMISSED" });
  assert.equal(requests[2].headers.authorization, "Bearer insight-caller-jwt");
  assert.equal(requests[2].cache, "no-store");
});

test("INS-03: form parsers validate UUIDs and allowed statuses while stripping spoofed identity fields", () => {
  const validAnalyze = parseBehaviorAnalyzeForm(
    makeForm({
      period_id: PERIOD_ID,
      user_id: SPOOFED_USER_ID,
      role: "admin",
    }),
  );
  assert.equal(validAnalyze.ok, true);
  assert.deepEqual(validAnalyze.data, { periodId: PERIOD_ID });

  const invalidAnalyze = parseBehaviorAnalyzeForm(
    makeForm({ period_id: "not-a-uuid" }),
  );
  assert.equal(invalidAnalyze.ok, false);

  const validResolve = parseInsightStatusUpdateForm(
    makeForm({
      insight_id: INSIGHT_ID,
      status: "RESOLVED",
      user_id: SPOOFED_USER_ID,
      owner_id: SPOOFED_USER_ID,
    }),
  );
  assert.equal(validResolve.ok, true);
  assert.deepEqual(validResolve.data, {
    insightId: INSIGHT_ID,
    payload: { status: "RESOLVED" },
  });

  const validDismiss = parseInsightStatusUpdateForm(
    makeForm({ insight_id: INSIGHT_ID, status: "DISMISSED" }),
  );
  assert.equal(validDismiss.ok, true);
  assert.deepEqual(validDismiss.data, {
    insightId: INSIGHT_ID,
    payload: { status: "DISMISSED" },
  });

  // Reject ACTIVE and invalid statuses
  const rejectActive = parseInsightStatusUpdateForm(
    makeForm({ insight_id: INSIGHT_ID, status: "ACTIVE" }),
  );
  assert.equal(rejectActive.ok, false);

  const rejectUnknown = parseInsightStatusUpdateForm(
    makeForm({ insight_id: INSIGHT_ID, status: "DELETED" }),
  );
  assert.equal(rejectUnknown.ok, false);

  const rejectBadId = parseInsightStatusUpdateForm(
    makeForm({ insight_id: "bad-id", status: "RESOLVED" }),
  );
  assert.equal(rejectBadId.ok, false);
});

test("INS-04: unauthenticated and unconsented actions fail closed with zero behavior API calls", async () => {
  let unauthCalls = 0;
  const unauthCtx = {
    authClient: createAuthClient({ authenticated: false }),
    apiBaseUrl: BASE_URL,
    fetcher: async () => {
      unauthCalls += 1;
      throw new Error("should never fetch");
    },
  };

  const unauthAnalyze = await executeAnalyzeBehavior(
    unauthCtx,
    makeForm({ period_id: PERIOD_ID }),
  );
  const unauthUpdate = await executeUpdateInsightStatus(
    unauthCtx,
    makeForm({ insight_id: INSIGHT_ID, status: "RESOLVED" }),
  );

  assert.equal(unauthAnalyze.ok, false);
  assert.equal(unauthAnalyze.code, "UNAUTHENTICATED");
  assert.equal(unauthUpdate.ok, false);
  assert.equal(unauthUpdate.code, "UNAUTHENTICATED");
  assert.equal(unauthCalls, 0);

  let mutationCalls = 0;
  const revokedConsentCtx = {
    authClient: createAuthClient({ authenticated: true }),
    apiBaseUrl: BASE_URL,
    fetcher: async (url) => {
      const parsed = new URL(url);
      if (parsed.pathname === "/api/v1/profile") {
        return jsonResponse({
          success: true,
          message: "ok",
          data: {
            id: USER_ID,
            display_name: "Dira",
            education_level: "Mahasiswa",
            age_group: "19-20",
            created_at: "2026-11-01T00:00:00Z",
          },
        });
      }
      if (parsed.pathname === "/api/v1/consents") {
        return jsonResponse({ success: true, message: "ok", data: [] });
      }
      mutationCalls += 1;
      throw new Error("behavior mutation must not run without consent");
    },
  };

  const blockedAnalyze = await executeAnalyzeBehavior(
    revokedConsentCtx,
    makeForm({ period_id: PERIOD_ID }),
  );
  const blockedUpdate = await executeUpdateInsightStatus(
    revokedConsentCtx,
    makeForm({ insight_id: INSIGHT_ID, status: "DISMISSED" }),
  );

  assert.equal(blockedAnalyze.ok, false);
  assert.equal(blockedAnalyze.code, "CONSENT_REQUIRED");
  assert.equal(blockedUpdate.ok, false);
  assert.equal(blockedUpdate.code, "CONSENT_REQUIRED");
  assert.equal(mutationCalls, 0);
});

test("INS-05: authorized actions execute analyze and status updates cleanly without forwarding spoofed fields", async () => {
  const sentBodies = [];
  const ctx = {
    authClient: createAuthClient({ authenticated: true, token: "user-jwt-123" }),
    apiBaseUrl: BASE_URL,
    fetcher: createConsentAwareFetcher(async (url, init, parsed) => {
      sentBodies.push({
        path: parsed.pathname,
        method: init.method,
        body: init.body ? JSON.parse(init.body) : null,
      });

      if (parsed.pathname === "/api/v1/intelligence/behavior/analyze") {
        return jsonResponse({
          success: true,
          message: "ok",
          data: [sampleInsight()],
        });
      }
      if (
        parsed.pathname ===
        `/api/v1/intelligence/behavior/insights/${INSIGHT_ID}`
      ) {
        return jsonResponse({
          success: true,
          message: "ok",
          data: sampleInsight({ status: "RESOLVED" }),
        });
      }
      throw new Error(`Unexpected call: ${parsed.pathname}`);
    }),
  };

  const analyzeRes = await executeAnalyzeBehavior(
    ctx,
    makeForm({ period_id: PERIOD_ID, user_id: SPOOFED_USER_ID }),
  );
  assert.equal(analyzeRes.ok, true);
  assert.equal(analyzeRes.data.length, 1);
  assert.equal(analyzeRes.message.includes("1 insight aktif"), true);

  const updateRes = await executeUpdateInsightStatus(
    ctx,
    makeForm({
      insight_id: INSIGHT_ID,
      status: "RESOLVED",
      user_id: SPOOFED_USER_ID,
      role: "admin",
    }),
  );
  assert.equal(updateRes.ok, true);
  assert.equal(updateRes.data.status, "RESOLVED");
  assert.equal(updateRes.message.includes("selesai"), true);

  assert.deepEqual(sentBodies, [
    {
      path: "/api/v1/intelligence/behavior/analyze",
      method: "POST",
      body: { period_id: PERIOD_ID },
    },
    {
      path: `/api/v1/intelligence/behavior/insights/${INSIGHT_ID}`,
      method: "PATCH",
      body: { status: "RESOLVED" },
    },
  ]);
});

test("INS-06: FastAPI 401/404/409/422 errors normalize safely through actions and formatPortalError", async () => {
  for (const [status, expectedFragment] of [
    [401, "Sesi Anda telah berakhir"],
    [404, "tidak ditemukan"],
    [409, "konflik data"],
    [422, "Periksa kembali data yang dimasukkan"],
  ]) {
    const formatted = formatPortalError(
      new FastApiError(status, "TEST_ERROR", "detail pengujian"),
    );
    assert.equal(
      formatted.toLowerCase().includes(expectedFragment.toLowerCase()),
      true,
      `status ${status} should map cleanly: got "${formatted}"`,
    );
  }

  const conflictCtx = {
    authClient: createAuthClient({ authenticated: true }),
    apiBaseUrl: BASE_URL,
    fetcher: createConsentAwareFetcher(async () =>
      jsonResponse(
        {
          success: false,
          error_code: "CONFLICT",
          message: "Data ringkasan dan detail transaksi bertabrakan.",
        },
        409,
      ),
    ),
  };

  const result = await executeAnalyzeBehavior(
    conflictCtx,
    makeForm({ period_id: PERIOD_ID }),
  );
  assert.equal(result.ok, false);
  assert.equal(result.code, "API_ERROR");
  assert.equal(result.error.includes("bertabrakan"), true);
});

test("INS-07: formatDecimalRupiahAverage formats finite non-negative decimals deterministically while keeping integer formatSafeRupiah strict", () => {
  // Exact 2-decimal values from backend round(avg, 2) and integer averages
  assert.equal(formatDecimalRupiahAverage(14285.71), "Rp14.285,71");
  assert.equal(formatDecimalRupiahAverage(21428.57), "Rp21.428,57");
  assert.equal(formatDecimalRupiahAverage(14285.5), "Rp14.285,50");
  assert.equal(formatDecimalRupiahAverage(14285.05), "Rp14.285,05");
  assert.equal(formatDecimalRupiahAverage(15000), "Rp15.000");
  assert.equal(formatDecimalRupiahAverage(0), "Rp0");
  // Deterministic half-up hundredths rounding & carry-over to whole Rupiah
  assert.equal(formatDecimalRupiahAverage(14999.996), "Rp15.000");
  assert.equal(formatDecimalRupiahAverage(14285.005), "Rp14.285,01");

  // Fail closed on negative, non-finite, non-numeric, and unsafe magnitudes
  for (const invalid of [
    -0.01,
    -100,
    Number.NaN,
    Number.POSITIVE_INFINITY,
    Number.NEGATIVE_INFINITY,
    "14285.71",
    null,
    undefined,
    MAX_SAFE_DECIMAL_RUPIAH + 1,
  ]) {
    assert.equal(
      formatDecimalRupiahAverage(invalid),
      null,
      `expected null for ${String(invalid)}`,
    );
  }

  // Integer-only ledger formatter remains strict
  assert.equal(formatSafeRupiah(550000), "Rp550.000");
  assert.equal(formatSafeRupiah(14285.71), null);
});

test("INS-08: extractMetricRows verifies exact values and inclusive boundary semantics across all three behavior rules", () => {
  const rowMap = (insight) =>
    Object.fromEntries(
      extractMetricRows(insight).map((row) => [row.label, row.value]),
    );

  // BUDGET_EXCEEDED: clearly below threshold (<) — numeric 0.99 < 1.0 and rounded display 99,0%
  const underBudgetSnapshot = {
    rule_key: "BUDGET_EXCEEDED",
    rule_version: 1,
    scope: "TOTAL",
    actual_spending: 495000,
    budget_amount: 500000,
    utilization: 0.99,
    threshold: 1.0,
  };
  assert.equal(underBudgetSnapshot.utilization < underBudgetSnapshot.threshold, true);
  assert.deepEqual(
    rowMap(sampleInsight({ metric_snapshot: underBudgetSnapshot })),
    {
      "Pengeluaran aktual": "Rp495.000",
      "Batas anggaran": "Rp500.000",
      "Pemakaian anggaran": "99,0%",
      "Ambang aturan": ">= 100,0%",
    },
  );

  // BUDGET_EXCEEDED: numeric below threshold (0.9996 < 1.0) vs 1-decimal rounded presentation ("100,0%")
  const nearBoundarySnapshot = {
    rule_key: "BUDGET_EXCEEDED",
    rule_version: 1,
    scope: "TOTAL",
    actual_spending: 499800,
    budget_amount: 500000,
    utilization: 0.9996,
    threshold: 1.0,
  };
  assert.equal(nearBoundarySnapshot.utilization < nearBoundarySnapshot.threshold, true);
  assert.deepEqual(
    rowMap(sampleInsight({ metric_snapshot: nearBoundarySnapshot })),
    {
      "Pengeluaran aktual": "Rp499.800",
      "Batas anggaran": "Rp500.000",
      "Pemakaian anggaran": "100,0%",
      "Ambang aturan": ">= 100,0%",
    },
  );

  // BUDGET_EXCEEDED: exact equality boundary (==) — numeric 1.0 === 1.0 and inclusive >= 100,0%
  const exactBudgetRows = rowMap(
    sampleInsight({
      metric_snapshot: {
        rule_key: "BUDGET_EXCEEDED",
        rule_version: 1,
        scope: "TOTAL",
        actual_spending: 500000,
        budget_amount: 500000,
        utilization: 1.0,
        threshold: 1.0,
      },
    }),
  );
  assert.deepEqual(exactBudgetRows, {
    "Pengeluaran aktual": "Rp500.000",
    "Batas anggaran": "Rp500.000",
    "Pemakaian anggaran": "100,0%",
    "Ambang aturan": ">= 100,0%",
  });
  assert.notEqual(exactBudgetRows["Ambang aturan"], "> 100,0%");

  // BUDGET_EXCEEDED: above threshold (>) & custom threshold + snapshot fallback metadata
  const overBudgetInsight = sampleInsight({
    rule_key: undefined,
    rule_version: null,
    recommendation: null,
    metric_snapshot: {
      rule_key: "BUDGET_EXCEEDED",
      rule_version: 2,
      scope: "CATEGORY",
      category_name: "Makanan",
      actual_spending: 550000,
      budget_amount: 500000,
      utilization: 1.1,
      threshold: 0.85,
      recommendation: "Rekomendasi dari snapshot.",
    },
  });
  assert.equal(getResolvedRuleKey(overBudgetInsight), "BUDGET_EXCEEDED");
  assert.equal(getResolvedRuleVersion(overBudgetInsight), 2);
  assert.equal(
    getResolvedRecommendation(overBudgetInsight),
    "Rekomendasi dari snapshot.",
  );
  assert.deepEqual(rowMap(overBudgetInsight), {
    "Pengeluaran aktual": "Rp550.000",
    "Batas anggaran": "Rp500.000",
    "Pemakaian anggaran": "110,0%",
    "Ambang aturan": ">= 85,0%",
  });

  // HIGH_SPENDING_PACE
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
    },
  });
  assert.deepEqual(rowMap(paceInsight), {
    "Pengeluaran / Anggaran": "Rp350.000 / Rp500.000",
    "Proporsi anggaran terpakai": "70,0%",
    "Proporsi waktu berjalan": "30,0% (9/30 hari)",
    "Selisih laju": "+40,0%",
    "Ambang selisih laju": ">= 20,0%",
  });

  // CATEGORY_SPENDING_SPIKE with fractional daily averages
  const spikeInsight = sampleInsight({
    rule_key: "CATEGORY_SPENDING_SPIKE",
    severity: "WARNING",
    metric_snapshot: {
      rule_key: "CATEGORY_SPENDING_SPIKE",
      rule_version: 1,
      scope: "CATEGORY",
      category_name: "Makanan & Minuman",
      current_daily_average: 21428.57,
      previous_daily_average: 14285.71,
      relative_increase: 0.5,
      increase_threshold: 0.3,
      current_confirmed_days: 7,
      previous_confirmed_days: 7,
      current_spending_days: 4,
    },
  });
  assert.deepEqual(rowMap(spikeInsight), {
    "Rata-rata harian (7 hari terakhir)": "Rp21.428,57",
    "Rata-rata harian (7 hari sebelumnya)": "Rp14.285,71",
    "Kenaikan relatif": "+50,0%",
    "Ambang lonjakan": ">= 30,0%",
    "Hari terkonfirmasi (kini / lalu)": "7/7 & 7/7 hari",
    "Hari aktif belanja kategori": "4 hari",
  });

  // CATEGORY_SPENDING_SPIKE with invalid/negative averages omits only malformed rows safely
  const malformedSpikeRows = rowMap(
    sampleInsight({
      rule_key: "CATEGORY_SPENDING_SPIKE",
      metric_snapshot: {
        rule_key: "CATEGORY_SPENDING_SPIKE",
        current_daily_average: -500,
        previous_daily_average: Number.NaN,
        relative_increase: 0.35,
        increase_threshold: 0.3,
      },
    }),
  );
  assert.deepEqual(malformedSpikeRows, {
    "Kenaikan relatif": "+35,0%",
    "Ambang lonjakan": ">= 30,0%",
  });
});

test("INS-09: action-core handles zero-insight analysis and DISMISSED status updates cleanly", async () => {
  const sentRequests = [];
  const ctx = {
    authClient: createAuthClient({ authenticated: true, token: "user-jwt-456" }),
    apiBaseUrl: BASE_URL,
    fetcher: createConsentAwareFetcher(async (url, init, parsed) => {
      sentRequests.push({
        path: parsed.pathname,
        method: init.method,
        body: init.body ? JSON.parse(init.body) : null,
      });

      if (parsed.pathname === "/api/v1/intelligence/behavior/analyze") {
        return jsonResponse({ success: true, message: "ok", data: [] });
      }
      if (
        parsed.pathname ===
        `/api/v1/intelligence/behavior/insights/${INSIGHT_ID}`
      ) {
        return jsonResponse({
          success: true,
          message: "ok",
          data: sampleInsight({ status: "DISMISSED" }),
        });
      }
      throw new Error(`Unexpected call: ${parsed.pathname}`);
    }),
  };

  const zeroAnalyze = await executeAnalyzeBehavior(
    ctx,
    makeForm({ period_id: PERIOD_ID }),
  );
  assert.equal(zeroAnalyze.ok, true);
  assert.deepEqual(zeroAnalyze.data, []);
  assert.equal(
    zeroAnalyze.message.includes("Tidak ada pola pengeluaran"),
    true,
  );

  const dismissRes = await executeUpdateInsightStatus(
    ctx,
    makeForm({ insight_id: INSIGHT_ID, status: "DISMISSED" }),
  );
  assert.equal(dismissRes.ok, true);
  assert.equal(dismissRes.data.status, "DISMISSED");
  assert.equal(dismissRes.message, "Insight berhasil diabaikan.");

  assert.deepEqual(sentRequests, [
    {
      path: "/api/v1/intelligence/behavior/analyze",
      method: "POST",
      body: { period_id: PERIOD_ID },
    },
    {
      path: `/api/v1/intelligence/behavior/insights/${INSIGHT_ID}`,
      method: "PATCH",
      body: { status: "DISMISSED" },
    },
  ]);
});

test("INS-10: pure DI page loader, insight partitioning, and Server Action outcome dispatch behave deterministically", async () => {
  const CLOSED_PERIOD_ID = "33333333-3333-4333-8333-333333333333";
  const UNOWNED_PERIOD_ID = "77777777-7777-4777-8777-777777777777";
  const periods = [
    {
      id: CLOSED_PERIOD_ID,
      name: "Oktober 2026",
      start_date: "2026-10-01",
      end_date: "2026-10-31",
      opening_balance: 400000,
      status: "CLOSED",
    },
    {
      id: PERIOD_ID,
      name: "November 2026",
      start_date: "2026-11-01",
      end_date: "2026-11-30",
      opening_balance: 500000,
      status: "ACTIVE",
    },
  ];

  // 1) Owned period_id selects requested period and fetches page 1 / size 50
  const queries = [];
  const ownedResult = await loadInsightsPageDataCore(
    {
      listPeriods: async () => periods,
      listInsights: async (filters) => {
        queries.push(filters);
        return [sampleInsight({ period_id: CLOSED_PERIOD_ID })];
      },
      formatError: formatPortalError,
    },
    CLOSED_PERIOD_ID,
  );
  assert.equal(ownedResult.selectedPeriod?.id, CLOSED_PERIOD_ID);
  assert.equal(ownedResult.insights.length, 1);
  assert.equal(ownedResult.loadError, null);
  assert.deepEqual(queries, [
    { periodId: CLOSED_PERIOD_ID, page: 1, pageSize: 50 },
  ]);

  // 2) Unowned or invalid period_id falls back to ACTIVE period, never querying unowned ID
  const fallbackQueries = [];
  const fallbackResult = await loadInsightsPageDataCore(
    {
      listPeriods: async () => periods,
      listInsights: async (filters) => {
        fallbackQueries.push(filters);
        return [sampleInsight()];
      },
      formatError: formatPortalError,
    },
    UNOWNED_PERIOD_ID,
  );
  assert.equal(fallbackResult.selectedPeriod?.id, PERIOD_ID);
  assert.deepEqual(fallbackQueries, [
    { periodId: PERIOD_ID, page: 1, pageSize: 50 },
  ]);

  // 3) Empty periods skips listInsights completely
  let emptyListCalls = 0;
  const emptyResult = await loadInsightsPageDataCore(
    {
      listPeriods: async () => [],
      listInsights: async () => {
        emptyListCalls += 1;
        return [];
      },
      formatError: formatPortalError,
    },
    PERIOD_ID,
  );
  assert.equal(emptyResult.selectedPeriod, null);
  assert.deepEqual(emptyResult.insights, []);
  assert.equal(emptyResult.loadError, null);
  assert.equal(emptyListCalls, 0);

  // 4) Backend error is normalized through injected formatPortalError without throwing
  const errResult = await loadInsightsPageDataCore(
    {
      listPeriods: async () => {
        throw new FastApiError(
          409,
          "CONFLICT",
          "Konflik ringkasan dan detail transaksi.",
        );
      },
      listInsights: async () => [],
      formatError: formatPortalError,
    },
    PERIOD_ID,
  );
  assert.equal(errResult.selectedPeriod, null);
  assert.equal(
    errResult.loadError?.includes("Konflik ringkasan dan detail transaksi."),
    true,
  );

  // 5) partitionInsights separates ACTIVE from RESOLVED/DISMISSED while preserving order
  const active1 = sampleInsight({ id: "a1", status: "ACTIVE" });
  const resolved1 = sampleInsight({ id: "r1", status: "RESOLVED" });
  const active2 = sampleInsight({ id: "a2", status: "ACTIVE" });
  const dismissed1 = sampleInsight({ id: "d1", status: "DISMISSED" });
  const { activeInsights, historyInsights } = partitionInsights([
    active1,
    resolved1,
    active2,
    dismissed1,
  ]);
  assert.deepEqual(
    activeInsights.map((i) => i.id),
    ["a1", "a2"],
  );
  assert.deepEqual(
    historyInsights.map((i) => i.id),
    ["r1", "d1"],
  );

  // 6) resolveInsightActionOutcome maps redirect & revalidation intents cleanly
  assert.deepEqual(
    resolveInsightActionOutcome({
      ok: false,
      code: "UNAUTHENTICATED",
      error: "unauth",
    }),
    { redirectTo: "/login", shouldRevalidate: false },
  );
  assert.deepEqual(
    resolveInsightActionOutcome({
      ok: false,
      code: "CONSENT_REQUIRED",
      error: "consent",
    }),
    { redirectTo: "/onboarding", shouldRevalidate: false },
  );
  assert.deepEqual(
    resolveInsightActionOutcome({
      ok: true,
      message: "ok",
      data: [],
    }),
    { redirectTo: null, shouldRevalidate: true },
  );
  assert.deepEqual(
    resolveInsightActionOutcome({
      ok: false,
      code: "VALIDATION_ERROR",
      error: "invalid",
    }),
    { redirectTo: null, shouldRevalidate: false },
  );
  assert.deepEqual(
    resolveInsightActionOutcome({
      ok: false,
      code: "API_ERROR",
      error: "conflict",
    }),
    { redirectTo: null, shouldRevalidate: false },
  );
});
