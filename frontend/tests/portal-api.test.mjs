import assert from "node:assert/strict";
import test from "node:test";

import { createServerFastApiClient, FastApiError } from "../lib/api/client.ts";
import {
  createPortalApi,
  formatPortalError,
  loadConsentGateForApi,
} from "../lib/portal/api.ts";

const USER_ID = "11111111-1111-4111-8111-111111111111";
const PERIOD_ID = "22222222-2222-4222-8222-222222222222";
const BASE_URL = "http://localhost:8000";

function createVerifiedAuthClient() {
  return {
    auth: {
      async getUser() {
        return {
          data: { user: { id: USER_ID, app_metadata: { role: "user" } } },
          error: null,
        };
      },
      async getSession() {
        return {
          data: { session: { access_token: "verified-user-jwt" } },
          error: null,
        };
      },
      async getClaims() {
        return {
          data: {
            claims: { sub: USER_ID, app_metadata: { role: "user" } },
          },
          error: null,
        };
      },
    },
  };
}

function jsonResponse(body, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

test("API-01: sends pagination params ONLY to endpoints supporting pagination", async () => {
  const requests = [];
  const fetcher = async (url, init) => {
    requests.push({ url, method: init.method });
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
    if (parsed.pathname === "/api/v1/dashboard/summary") {
      return jsonResponse({
        success: true,
        message: "ok",
        data: {
          period_id: null,
          opening_balance: null,
          total_income: 0,
          total_expense: 0,
          available_balance: 0,
          budget_status: [],
          tracking_status: "UNKNOWN",
        },
      });
    }
    if (parsed.pathname.startsWith("/api/v1/tracking/days/")) {
      return jsonResponse({
        success: true,
        message: "ok",
        data: {
          tracking_date: "2026-11-24",
          status: "UNKNOWN",
          confirmed_at: null,
        },
      });
    }
    if (init.method === "DELETE") {
      return new Response(null, { status: 204 });
    }
    return jsonResponse({ success: true, message: "ok", data: [] });
  };

  const api = createPortalApi(
    createServerFastApiClient(createVerifiedAuthClient(), BASE_URL, fetcher),
  );

  await api.getProfile();
  await api.getDashboardSummary(PERIOD_ID);
  await api.getDailyTracking("2026-11-24");
  await api.listPeriods();
  await api.listCategories();
  await api.listDashboardTrends({ periodId: PERIOD_ID });
  await api.listExpenses({ page: 2, pageSize: 20 });
  await api.deletePeriod(PERIOD_ID);

  // Non-paginated endpoints MUST NOT receive page or page_size
  assert.equal(requests[0].url, `${BASE_URL}/api/v1/profile`);
  assert.equal(
    requests[1].url,
    `${BASE_URL}/api/v1/dashboard/summary?period_id=${PERIOD_ID}`,
  );
  assert.equal(requests[2].url, `${BASE_URL}/api/v1/tracking/days/2026-11-24`);

  // Paginated endpoints receive explicit verified page/page_size
  assert.equal(
    requests[3].url,
    `${BASE_URL}/api/v1/periods?page=1&page_size=100`,
  );
  assert.equal(
    requests[4].url,
    `${BASE_URL}/api/v1/categories?page=1&page_size=100`,
  );
  assert.equal(
    requests[5].url,
    `${BASE_URL}/api/v1/dashboard/trends?page=1&page_size=100&period_id=${PERIOD_ID}`,
  );
  assert.equal(
    requests[6].url,
    `${BASE_URL}/api/v1/expenses?page=2&page_size=20`,
  );
  assert.equal(requests[7].url, `${BASE_URL}/api/v1/periods/${PERIOD_ID}`);
  assert.equal(requests[7].method, "DELETE");
});

test("loadConsentGateForApi stops at max 5 pages and fails closed if required consent unresolved", async () => {
  let consentPagesFetched = 0;
  const fetcher = async (url) => {
    const parsed = new URL(url);
    if (parsed.pathname === "/api/v1/profile") {
      return jsonResponse({
        success: true,
        message: "ok",
        data: {
          id: USER_ID,
          display_name: "Dira",
          education_level: "SMA/SMK",
          age_group: "17-18",
          created_at: "2026-11-01T00:00:00Z",
        },
      });
    }
    if (parsed.pathname === "/api/v1/consents") {
      consentPagesFetched += 1;
      // 100 privacy_notice records per page, never reaching guardian_acknowledgement
      const pageItems = Array.from({ length: 100 }, (_, i) => ({
        id: `00000000-0000-4000-8000-${String(consentPagesFetched * 1000 + i).padStart(12, "0")}`,
        consent_type: "privacy_notice",
        status: "accepted",
        policy_version: "1.0",
        recorded_at: "2026-11-24T00:00:00Z",
      }));
      return jsonResponse({ success: true, message: "ok", data: pageItems });
    }
    throw new Error(`Unexpected URL ${url}`);
  };

  const api = createPortalApi(
    createServerFastApiClient(createVerifiedAuthClient(), BASE_URL, fetcher),
  );
  const loaded = await loadConsentGateForApi(api);

  assert.equal(consentPagesFetched, 5);
  assert.equal(loaded.gate.isSatisfied, false);
  assert.equal(loaded.gate.failureReason, "truncated_history");
});

test("formatPortalError maps 404 and 409 conflicts to non-judgmental Indonesian copy", () => {
  const conflictMsg = formatPortalError(
    new FastApiError(409, "CONFLICT", "Daily summary conflicts with expenses"),
  );
  assert.equal(conflictMsg.includes("konflik data"), true);

  const notFoundMsg = formatPortalError(
    new FastApiError(404, "NOT_FOUND", "Daily tracking record not found"),
  );
  assert.equal(notFoundMsg.includes("periode keuangan"), true);
});

test("loadConsentGateForApi parallelizes profile and page-1 consents while preserving fail-closed error distinctions", async () => {
  let active = 0;
  let maxConcurrent = 0;
  const concurrentFetcher = async (url) => {
    active += 1;
    maxConcurrent = Math.max(maxConcurrent, active);
    await new Promise((r) => setTimeout(r, 15));
    active -= 1;
    const parsed = new URL(url);
    if (parsed.pathname === "/api/v1/profile") {
      return jsonResponse({
        success: true,
        message: "ok",
        data: {
          id: USER_ID,
          display_name: "Dira",
          education_level: "Mahasiswa",
          age_group: "18-20",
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
            id: "00000000-0000-4000-8000-000000000101",
            consent_type: "privacy_notice",
            status: "accepted",
            policy_version: "1.0",
            recorded_at: "2026-11-24T00:00:00Z",
          },
        ],
      });
    }
    throw new Error(`Unexpected URL ${url}`);
  };

  const okApi = createPortalApi(
    createServerFastApiClient(createVerifiedAuthClient(), BASE_URL, concurrentFetcher),
  );
  const okLoaded = await loadConsentGateForApi(okApi);
  assert.equal(maxConcurrent, 2);
  assert.equal(okLoaded.gate.isSatisfied, true);

  // ProfileNotFoundApiError still fails closed to missing_profile (not api_error)
  const notFoundApi = createPortalApi(
    createServerFastApiClient(createVerifiedAuthClient(), BASE_URL, async (url) => {
      const parsed = new URL(url);
      if (parsed.pathname === "/api/v1/profile") {
        return jsonResponse(
          { success: false, message: "Profile not found", error_code: "PROFILE_NOT_FOUND" },
          404,
        );
      }
      return jsonResponse({ success: true, message: "ok", data: [] });
    }),
  );
  const notFoundLoaded = await loadConsentGateForApi(notFoundApi);
  assert.equal(notFoundLoaded.profile, null);
  assert.equal(notFoundLoaded.gate.isSatisfied, false);
  assert.equal(notFoundLoaded.gate.failureReason, "profile_missing");

  // Profile 500 still fails closed to api_error
  const errorApi = createPortalApi(
    createServerFastApiClient(createVerifiedAuthClient(), BASE_URL, async () =>
      jsonResponse({ success: false, message: "boom", error_code: "API_ERROR" }, 500),
    ),
  );
  const errorLoaded = await loadConsentGateForApi(errorApi);
  assert.equal(errorLoaded.gate.isSatisfied, false);
  assert.equal(errorLoaded.gate.failureReason, "api_error");
});
