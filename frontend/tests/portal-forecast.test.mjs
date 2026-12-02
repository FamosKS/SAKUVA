import assert from "node:assert/strict";
import test from "node:test";

import { createServerFastApiClient, FastApiError } from "../lib/api/client.ts";
import { executeRunForecast } from "../lib/portal/actions-core.ts";
import { createPortalApi, formatPortalError } from "../lib/portal/api.ts";
import { loadForecastPageDataCore } from "../lib/portal/forecast-loader-core.ts";
import {
  formatBudgetVariance,
  formatForecastTimestamp,
  formatOptionalRupiah,
  formatRunwayDays,
  formatSignedPercent,
  getDataQualityMeta,
  getDefaultAsOfDate,
  getJakartaTodayIso,
  getSuppressionNotice,
  getTrendSummary,
  hasEligibleProjections,
  resolveForecastActionOutcome,
} from "../lib/portal/forecast-view.ts";
import { parseForecastRunForm } from "../lib/portal/forms.ts";
import {
  isForecast,
  isForecastDataQuality,
  isForecastEnvelope,
  isForecastListEnvelope,
  isForecastTrendStatus,
} from "../schemas/financial.ts";

const USER_ID = "11111111-1111-4111-8111-111111111111";
const SPOOFED_USER_ID = "99999999-9999-4999-8999-999999999999";
const PERIOD_ID = "22222222-2222-4222-8222-222222222222";
const CLOSED_PERIOD_ID = "33333333-3333-4333-8333-333333333333";
const UNOWNED_PERIOD_ID = "77777777-7777-4777-8777-777777777777";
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

test("FC-01: runtime schema guards accept eligible, suppressed, REM-02, and REM-03 forecast payloads and reject malformed ones", () => {
  for (const quality of ["HIGH", "MEDIUM", "LOW", "INSUFFICIENT"]) {
    assert.equal(isForecastDataQuality(quality), true);
  }
  assert.equal(isForecastDataQuality("PERFECT"), false);

  for (const status of [
    "INSUFFICIENT_HISTORY",
    "NEW_BASELINE",
    "INSUFFICIENT",
  ]) {
    assert.equal(isForecastTrendStatus(status), true);
  }
  assert.equal(isForecastTrendStatus("UP"), false);

  const eligible = sampleForecast();
  const insufficient = sampleForecast({
    data_quality: "INSUFFICIENT",
    confirmed_days_current_window: 3,
    confirmed_days_previous_window: 2,
    trend_status: "INSUFFICIENT",
    current_ma7: null,
    previous_ma7: null,
    trend_change_percent: null,
    projected_period_expenses: null,
    projected_budget_variance: null,
    projected_ending_balance: null,
    cash_runway_days: null,
  });
  const rem03Forecast3 = sampleForecast({
    as_of_date: "2026-04-06",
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
  });
  const rem02ZeroCurrent = sampleForecast({
    data_quality: "HIGH",
    confirmed_days_current_window: 7,
    confirmed_days_previous_window: 7,
    trend_status: "NEW_BASELINE",
    current_ma7: 0,
    previous_ma7: 0,
    trend_change_percent: null,
    projected_period_expenses: null,
    projected_budget_variance: null,
    projected_ending_balance: null,
    cash_runway_days: null,
  });

  for (const payload of [
    eligible,
    insufficient,
    rem03Forecast3,
    rem02ZeroCurrent,
  ]) {
    assert.equal(isForecast(payload), true);
    assert.equal(
      isForecastEnvelope({ success: true, message: "ok", data: payload }),
      true,
    );
  }
  assert.equal(
    isForecastListEnvelope({
      success: true,
      message: "ok",
      data: [eligible, rem03Forecast3],
    }),
    true,
  );

  // Reject floating-point integer Rupiah fields
  assert.equal(isForecast({ ...eligible, current_ma7: 25000.5 }), false);
  assert.equal(
    isForecast({ ...eligible, actual_expenses_to_date: 315000.25 }),
    false,
  );
  assert.equal(
    isForecast({ ...eligible, projected_period_expenses: 690000.1 }),
    false,
  );
  assert.equal(
    isForecast({ ...eligible, current_available_balance: 685000.5 }),
    false,
  );
  assert.equal(
    isForecast({ ...eligible, projected_ending_balance: 310000.9 }),
    false,
  );
  assert.equal(
    isForecast({ ...eligible, projected_budget_variance: 40000.2 }),
    false,
  );

  // Reject out-of-range window day counts & negative runway
  assert.equal(
    isForecast({ ...eligible, confirmed_days_current_window: 8 }),
    false,
  );
  assert.equal(
    isForecast({ ...eligible, confirmed_days_current_window: -1 }),
    false,
  );
  assert.equal(
    isForecast({ ...eligible, confirmed_days_previous_window: 9 }),
    false,
  );
  assert.equal(isForecast({ ...eligible, cash_runway_days: -0.5 }), false);
  assert.equal(
    isForecast({ ...eligible, cash_runway_days: Number.POSITIVE_INFINITY }),
    false,
  );

  // Reject invalid enum values & malformed assumptions / envelopes
  assert.equal(isForecast({ ...eligible, data_quality: "OK" }), false);
  assert.equal(isForecast({ ...eligible, trend_status: "RISING" }), false);
  assert.equal(isForecast({ ...eligible, assumptions: [123] }), false);
  assert.equal(isForecast({ ...eligible, assumptions: "text" }), false);
  assert.equal(
    isForecastListEnvelope({ success: true, message: "ok", data: eligible }),
    false,
  );
});

test("FC-02: createPortalApi sends exact verbs, paths, query params, caller JWT, and cache: no-store across all 4 forecast endpoints", async () => {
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
    if (parsed.pathname === "/api/v1/forecast/run" && init.method === "POST") {
      return jsonResponse({
        success: true,
        message: "ok",
        data: sampleForecast(),
      });
    }
    if (
      parsed.pathname === "/api/v1/forecast/latest" &&
      init.method === "GET"
    ) {
      return jsonResponse({
        success: true,
        message: "ok",
        data: sampleForecast(),
      });
    }
    if (
      (parsed.pathname === "/api/v1/forecast/history" ||
        parsed.pathname === "/api/v1/forecast/trends") &&
      init.method === "GET"
    ) {
      return jsonResponse({
        success: true,
        message: "ok",
        data: [sampleForecast()],
      });
    }
    throw new Error(`Unexpected request: ${init.method} ${url}`);
  };

  const api = createPortalApi(
    createServerFastApiClient(
      createAuthClient({ token: "forecast-caller-jwt" }),
      BASE_URL,
      fetcher,
    ),
  );

  const ran = await api.runForecast({
    period_id: PERIOD_ID,
    as_of_date: "2026-11-16",
  });
  assert.equal(ran.period_id, PERIOD_ID);

  await api.getLatestForecast(PERIOD_ID);
  await api.getLatestForecast();
  await api.listForecastHistory({
    periodId: PERIOD_ID,
    page: 2,
    pageSize: 15,
    startDate: "2026-11-01",
    endDate: "2026-11-30",
  });
  await api.getForecastTrends({ periodId: PERIOD_ID, page: 1, pageSize: 10 });

  assert.equal(requests.length, 5);

  assert.equal(requests[0].method, "POST");
  assert.equal(requests[0].url, `${BASE_URL}/api/v1/forecast/run`);
  assert.deepEqual(requests[0].body, {
    period_id: PERIOD_ID,
    as_of_date: "2026-11-16",
  });

  assert.equal(requests[1].method, "GET");
  assert.equal(
    requests[1].url,
    `${BASE_URL}/api/v1/forecast/latest?period_id=${PERIOD_ID}`,
  );

  assert.equal(requests[2].method, "GET");
  assert.equal(requests[2].url, `${BASE_URL}/api/v1/forecast/latest`);

  assert.equal(requests[3].method, "GET");
  assert.equal(
    requests[3].url,
    `${BASE_URL}/api/v1/forecast/history?page=2&page_size=15&period_id=${PERIOD_ID}&start_date=2026-11-01&end_date=2026-11-30`,
  );

  assert.equal(requests[4].method, "GET");
  assert.equal(
    requests[4].url,
    `${BASE_URL}/api/v1/forecast/trends?page=1&page_size=10&period_id=${PERIOD_ID}`,
  );

  for (const req of requests) {
    assert.equal(req.headers.authorization, "Bearer forecast-caller-jwt");
    assert.equal(req.cache, "no-store");
  }
});

test("FC-03: parseForecastRunForm validates period_id UUID and ISO as_of_date while stripping spoofed identity fields", () => {
  const valid = parseForecastRunForm(
    makeForm({
      period_id: PERIOD_ID,
      as_of_date: "2026-11-16",
      user_id: SPOOFED_USER_ID,
      owner_id: SPOOFED_USER_ID,
      role: "admin",
    }),
  );
  assert.equal(valid.ok, true);
  assert.deepEqual(valid.data, {
    period_id: PERIOD_ID,
    as_of_date: "2026-11-16",
  });

  const badUuid = parseForecastRunForm(
    makeForm({ period_id: "invalid-uuid", as_of_date: "2026-11-16" }),
  );
  assert.equal(badUuid.ok, false);

  const badDateFormat = parseForecastRunForm(
    makeForm({ period_id: PERIOD_ID, as_of_date: "16-11-2026" }),
  );
  assert.equal(badDateFormat.ok, false);

  const impossibleCalendarDate = parseForecastRunForm(
    makeForm({ period_id: PERIOD_ID, as_of_date: "2026-02-30" }),
  );
  assert.equal(impossibleCalendarDate.ok, false);
});

test("FC-04: executeRunForecast fails closed on unauthenticated and missing-consent callers with zero forecast API calls", async () => {
  let unauthCalls = 0;
  const unauthCtx = {
    authClient: createAuthClient({ authenticated: false }),
    apiBaseUrl: BASE_URL,
    fetcher: async () => {
      unauthCalls += 1;
      throw new Error("should not call fetch");
    },
  };

  const unauthRes = await executeRunForecast(
    unauthCtx,
    makeForm({ period_id: PERIOD_ID, as_of_date: "2026-11-16" }),
  );
  assert.equal(unauthRes.ok, false);
  assert.equal(unauthRes.code, "UNAUTHENTICATED");
  assert.equal(unauthCalls, 0);

  let forecastCalls = 0;
  const noConsentCtx = {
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
      forecastCalls += 1;
      throw new Error("forecast endpoint must not run without consent");
    },
  };

  const noConsentRes = await executeRunForecast(
    noConsentCtx,
    makeForm({ period_id: PERIOD_ID, as_of_date: "2026-11-16" }),
  );
  assert.equal(noConsentRes.ok, false);
  assert.equal(noConsentRes.code, "CONSENT_REQUIRED");
  assert.equal(forecastCalls, 0);
});

test("FC-05: executeRunForecast forwards sanitized payload for authorized callers and normalizes suppressed results and 401/404/409/422 errors", async () => {
  const sentRequests = [];
  let nextResponse = () =>
    jsonResponse({ success: true, message: "ok", data: sampleForecast() });

  const ctx = {
    authClient: createAuthClient({ authenticated: true, token: "user-jwt-77" }),
    apiBaseUrl: BASE_URL,
    fetcher: createConsentAwareFetcher(async (_url, init, parsed) => {
      sentRequests.push({
        path: parsed.pathname,
        method: init.method,
        body: init.body ? JSON.parse(init.body) : null,
      });
      return nextResponse();
    }),
  };

  const eligibleRes = await executeRunForecast(
    ctx,
    makeForm({
      period_id: PERIOD_ID,
      as_of_date: "2026-11-16",
      user_id: SPOOFED_USER_ID,
      role: "admin",
    }),
  );
  assert.equal(eligibleRes.ok, true);
  assert.equal(eligibleRes.data.projected_period_expenses, 690000);
  assert.equal(eligibleRes.message.includes("berhasil dihitung"), true);
  assert.deepEqual(sentRequests[0], {
    path: "/api/v1/forecast/run",
    method: "POST",
    body: { period_id: PERIOD_ID, as_of_date: "2026-11-16" },
  });

  // Suppressed forecast returns accurate message explaining unfulfilled baseline/window
  nextResponse = () =>
    jsonResponse({
      success: true,
      message: "ok",
      data: sampleForecast({
        data_quality: "LOW",
        confirmed_days_current_window: 5,
        confirmed_days_previous_window: 1,
        trend_status: "INSUFFICIENT_HISTORY",
        previous_ma7: null,
        trend_change_percent: null,
        projected_period_expenses: null,
        projected_budget_variance: null,
        projected_ending_balance: null,
        cash_runway_days: null,
      }),
    });
  const suppressedRes = await executeRunForecast(
    ctx,
    makeForm({ period_id: PERIOD_ID, as_of_date: "2026-11-06" }),
  );
  assert.equal(suppressedRes.ok, true);
  assert.equal(
    suppressedRes.message.includes("Proyeksi angka belum dapat ditampilkan"),
    true,
  );

  // Validation error fails before API call
  const invalidRes = await executeRunForecast(
    ctx,
    makeForm({ period_id: "bad-id", as_of_date: "2026-11-16" }),
  );
  assert.equal(invalidRes.ok, false);
  assert.equal(invalidRes.code, "VALIDATION_ERROR");

  // 409 conflicting sources error normalizes cleanly
  nextResponse = () =>
    jsonResponse(
      {
        success: false,
        error_code: "CONFLICTING_DAILY_DATA",
        message: "Terdapat konflik antara ringkasan harian dan transaksi detail.",
      },
      409,
    );
  const conflictRes = await executeRunForecast(
    ctx,
    makeForm({ period_id: PERIOD_ID, as_of_date: "2026-11-16" }),
  );
  assert.equal(conflictRes.ok, false);
  assert.equal(conflictRes.code, "API_ERROR");
  assert.equal(conflictRes.error.includes("konflik data"), true);

  for (const [status, fragment] of [
    [401, "Sesi Anda telah berakhir"],
    [404, "tidak ditemukan"],
    [409, "konflik data"],
    [422, "Periksa kembali data yang dimasukkan"],
  ]) {
    const formatted = formatPortalError(
      new FastApiError(status, "TEST_CODE", "detail"),
    );
    assert.equal(
      formatted.toLowerCase().includes(fragment.toLowerCase()),
      true,
    );
  }
});

test("FC-06: pure forecast-view helpers enforce REM-01, REM-02, REM-03, formatting, and action outcome rules", () => {
  // 1) Eligible forecast
  const eligible = sampleForecast();
  assert.equal(hasEligibleProjections(eligible), true);
  assert.equal(getSuppressionNotice(eligible), null);
  assert.equal(getDataQualityMeta("HIGH").label, "Kualitas Tinggi (HIGH)");
  assert.equal(getDataQualityMeta("MEDIUM").label, "Kualitas Sedang (MEDIUM)");
  assert.equal(getDataQualityMeta("LOW").label, "Kualitas Rendah (LOW)");
  assert.equal(
    getDataQualityMeta("INSUFFICIENT").label,
    "Data Belum Cukup (INSUFFICIENT)",
  );

  // 2) REM-03 Forecast 3: LOW current quality (5/7) + previous 1/7 -> NOT eligible!
  const rem03 = sampleForecast({
    data_quality: "LOW",
    confirmed_days_current_window: 5,
    confirmed_days_previous_window: 1,
    trend_status: "INSUFFICIENT_HISTORY",
    current_ma7: 10800,
    previous_ma7: null,
    trend_change_percent: null,
    projected_period_expenses: null,
    projected_budget_variance: null,
    projected_ending_balance: null,
    cash_runway_days: null,
  });
  assert.equal(hasEligibleProjections(rem03), false);
  const rem03Notice = getSuppressionNotice(rem03);
  assert.ok(rem03Notice);
  assert.equal(rem03Notice.variant, "warning");
  assert.equal(
    rem03Notice.title.includes("Riwayat Jendela Pembanding Belum Cukup"),
    true,
  );
  const rem03Trend = getTrendSummary(rem03);
  assert.equal(rem03Trend.formattedPercent, null);
  assert.equal(rem03Trend.directionLabel, null);
  assert.equal(rem03Trend.badgeLabel.includes("INSUFFICIENT_HISTORY"), true);

  // 3) REM-01 current window < 5 -> INSUFFICIENT
  const insufficient = sampleForecast({
    data_quality: "INSUFFICIENT",
    confirmed_days_current_window: 4,
    confirmed_days_previous_window: 6,
    trend_status: "INSUFFICIENT",
    current_ma7: null,
    previous_ma7: 18000,
    trend_change_percent: null,
    projected_period_expenses: null,
    projected_budget_variance: null,
    projected_ending_balance: null,
    cash_runway_days: null,
  });
  assert.equal(hasEligibleProjections(insufficient), false);
  const insufNotice = getSuppressionNotice(insufficient);
  assert.ok(insufNotice);
  assert.equal(
    insufNotice.title.includes("Data Jendela Terkini Belum Cukup"),
    true,
  );
  assert.equal(getTrendSummary(insufficient).directionLabel, null);

  // 4) REM-02 Case A: previous_ma7 == 0, current_ma7 > 0, eligible -> NEW_BASELINE + projections shown
  const rem02CaseA = sampleForecast({
    current_ma7: 20000,
    previous_ma7: 0,
    trend_status: "NEW_BASELINE",
    trend_change_percent: null,
  });
  assert.equal(hasEligibleProjections(rem02CaseA), true);
  assert.equal(getSuppressionNotice(rem02CaseA), null);
  const caseATrend = getTrendSummary(rem02CaseA);
  assert.equal(caseATrend.badgeLabel, "Baseline Baru (NEW_BASELINE)");
  assert.equal(caseATrend.formattedPercent, null);
  assert.equal(caseATrend.directionLabel, null);

  // 5) REM-02 Case B S3: both current_ma7 == 0 and previous_ma7 == 0 -> suppressed + NEW_BASELINE
  const rem02CaseBS3 = sampleForecast({
    current_ma7: 0,
    previous_ma7: 0,
    trend_status: "NEW_BASELINE",
    trend_change_percent: null,
    projected_period_expenses: null,
    projected_budget_variance: null,
    projected_ending_balance: null,
    cash_runway_days: null,
  });
  assert.equal(hasEligibleProjections(rem02CaseBS3), false);
  const s3Notice = getSuppressionNotice(rem02CaseBS3);
  assert.ok(s3Notice);
  assert.equal(s3Notice.variant, "info");
  assert.equal(s3Notice.description.includes("NEW_BASELINE"), true);
  const s3Trend = getTrendSummary(rem02CaseBS3);
  assert.equal(s3Trend.badgeLabel, "Baseline Baru (NEW_BASELINE)");
  assert.equal(s3Trend.directionLabel, null);

  // 6) REM-02 Case B S4: current_ma7 == 0, previous_ma7 > 0 -> suppressed + -100,0%
  const rem02CaseBS4 = sampleForecast({
    current_ma7: 0,
    previous_ma7: 20000,
    trend_status: null,
    trend_change_percent: -100.0,
    projected_period_expenses: null,
    projected_budget_variance: null,
    projected_ending_balance: null,
    cash_runway_days: null,
  });
  assert.equal(hasEligibleProjections(rem02CaseBS4), false);
  const s4Notice = getSuppressionNotice(rem02CaseBS4);
  assert.ok(s4Notice);
  assert.equal(s4Notice.variant, "info");
  const s4Trend = getTrendSummary(rem02CaseBS4);
  assert.equal(s4Trend.formattedPercent, "-100,0%");
  assert.equal(s4Trend.badgeLabel, "Turun -100,0%");

  // 7) Signed percents, trend directions, runway, variance, Rupiah, dates, action outcomes
  assert.equal(formatSignedPercent(33), "+33,0%");
  assert.equal(formatSignedPercent(-100), "-100,0%");
  assert.equal(formatSignedPercent(0), "0,0%");

  const stableTrend = getTrendSummary(
    sampleForecast({ trend_change_percent: 0 }),
  );
  assert.equal(stableTrend.badgeLabel, "Stabil 0,0%");

  const nullTrendFallback = getTrendSummary(
    sampleForecast({ trend_status: null, trend_change_percent: null }),
  );
  assert.equal(nullTrendFallback.directionLabel, null);

  assert.equal(formatRunwayDays(27.4), "27,4 hari");
  assert.equal(formatRunwayDays(10.0), "10 hari");
  assert.equal(formatRunwayDays(0), "0 hari");
  assert.equal(formatRunwayDays(-1), null);
  assert.equal(formatRunwayDays(null), null);

  assert.deepEqual(formatBudgetVariance(40000), {
    formattedAmount: "+Rp40.000",
    statusLabel: "Estimasi Rp40.000 di atas anggaran",
    isOverBudget: true,
  });
  assert.deepEqual(formatBudgetVariance(-25000), {
    formattedAmount: "-Rp25.000",
    statusLabel: "Estimasi Rp25.000 di bawah anggaran",
    isOverBudget: false,
  });
  assert.deepEqual(formatBudgetVariance(0), {
    formattedAmount: "Rp0",
    statusLabel: "Estimasi tepat sesuai batas anggaran",
    isOverBudget: false,
  });
  assert.equal(formatBudgetVariance(null), null);

  assert.equal(formatOptionalRupiah(10800), "Rp10.800");
  assert.equal(formatOptionalRupiah(null), null);
  assert.equal(formatOptionalRupiah(10.5), null);

  assert.equal(
    getJakartaTodayIso(new Date("2026-11-16T18:30:00Z")),
    "2026-11-17",
  );
  assert.equal(
    getDefaultAsOfDate(samplePeriod({ start_date: "2026-12-01" }), "2026-11-16"),
    "2026-12-01",
  );
  assert.equal(
    getDefaultAsOfDate(samplePeriod({ start_date: "2026-11-01" }), "2026-11-16"),
    "2026-11-16",
  );
  assert.equal(getDefaultAsOfDate(null, "2026-11-16"), "2026-11-16");

  assert.equal(
    formatForecastTimestamp("2026-11-16T03:00:00Z").endsWith("WIB"),
    true,
  );
  assert.equal(formatForecastTimestamp("not-a-date"), "not-a-date");

  assert.deepEqual(
    resolveForecastActionOutcome({
      ok: false,
      code: "UNAUTHENTICATED",
      error: "err",
    }),
    { redirectTo: "/login", shouldRevalidate: false },
  );
  assert.deepEqual(
    resolveForecastActionOutcome({
      ok: false,
      code: "CONSENT_REQUIRED",
      error: "err",
    }),
    { redirectTo: "/onboarding", shouldRevalidate: false },
  );
  assert.deepEqual(
    resolveForecastActionOutcome({
      ok: false,
      code: "API_ERROR",
      error: "err",
    }),
    { redirectTo: null, shouldRevalidate: false },
  );
  assert.deepEqual(
    resolveForecastActionOutcome({ ok: true, message: "ok" }),
    { redirectTo: null, shouldRevalidate: true },
  );
});

test("FC-07: pure DI loadForecastPageDataCore maps 404 on latest to empty state, preserves non-404 errors, and respects owned period selection", async () => {
  const closedPeriod = samplePeriod({
    id: CLOSED_PERIOD_ID,
    name: "Oktober 2026",
    start_date: "2026-10-01",
    end_date: "2026-10-31",
    status: "CLOSED",
  });
  const activePeriod = samplePeriod();
  const historyItem = sampleForecast();

  // 1) Owned requested period_id selects closedPeriod and loads latest + history
  const calls = [];
  const res1 = await loadForecastPageDataCore(
    {
      async listPeriods() {
        return [closedPeriod, activePeriod];
      },
      async getLatestForecast(periodId) {
        calls.push(["latest", periodId]);
        return sampleForecast({ period_id: periodId });
      },
      async listForecastHistory(filters) {
        calls.push(["history", filters]);
        return [historyItem];
      },
      isNotFoundError: (err) => err instanceof FastApiError && err.status === 404,
      formatError: formatPortalError,
    },
    CLOSED_PERIOD_ID,
  );
  assert.equal(res1.selectedPeriod?.id, CLOSED_PERIOD_ID);
  assert.equal(res1.latestForecast?.period_id, CLOSED_PERIOD_ID);
  assert.equal(res1.history.length, 1);
  assert.equal(res1.loadError, null);
  assert.deepEqual(calls, [
    ["latest", CLOSED_PERIOD_ID],
    ["history", { periodId: CLOSED_PERIOD_ID, page: 1, pageSize: 20 }],
  ]);

  // 2) Unowned period_id falls back to ACTIVE period, and 404 on latest maps to latestForecast = null (NOT loadError)
  const res2 = await loadForecastPageDataCore(
    {
      async listPeriods() {
        return [closedPeriod, activePeriod];
      },
      async getLatestForecast() {
        throw new FastApiError(404, "NOT_FOUND", "Belum ada prediksi.");
      },
      async listForecastHistory() {
        return [];
      },
      isNotFoundError: (err) => err instanceof FastApiError && err.status === 404,
      formatError: formatPortalError,
    },
    UNOWNED_PERIOD_ID,
  );
  assert.equal(res2.selectedPeriod?.id, PERIOD_ID);
  assert.equal(res2.latestForecast, null);
  assert.deepEqual(res2.history, []);
  assert.equal(res2.loadError, null);

  // 3) Non-404 error (e.g. 500) is preserved in loadError
  const res3 = await loadForecastPageDataCore(
    {
      async listPeriods() {
        return [activePeriod];
      },
      async getLatestForecast() {
        throw new FastApiError(500, "INTERNAL", "Server error");
      },
      async listForecastHistory() {
        return [];
      },
      isNotFoundError: (err) => err instanceof FastApiError && err.status === 404,
      formatError: formatPortalError,
    },
    undefined,
  );
  assert.equal(res3.selectedPeriod?.id, PERIOD_ID);
  assert.equal(res3.latestForecast, null);
  assert.ok(res3.loadError);
  assert.equal(res3.loadError.includes("server"), true);

  // 4) Empty periods skips forecast API calls cleanly
  let calledForecast = false;
  const res4 = await loadForecastPageDataCore(
    {
      async listPeriods() {
        return [];
      },
      async getLatestForecast() {
        calledForecast = true;
        return sampleForecast();
      },
      async listForecastHistory() {
        calledForecast = true;
        return [];
      },
      isNotFoundError: () => false,
      formatError: formatPortalError,
    },
    undefined,
  );
  assert.deepEqual(res4, {
    periods: [],
    selectedPeriod: null,
    latestForecast: null,
    history: [],
    loadError: null,
  });
  assert.equal(calledForecast, false);
});
