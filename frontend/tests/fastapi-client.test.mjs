import assert from "node:assert/strict";
import test from "node:test";

import {
  FastApiError,
  ProfileNotFoundApiError,
  createServerFastApiClient,
  createVerifiedFastApiClient,
  getFastApiBaseUrl,
  getMeForCurrentSession,
  getMeForVerifiedSession,
  requestFastApiForVerifiedSession,
  verifyAccessTokenSnapshot,
} from "../lib/api/client.ts";
import {
  isBudgetListEnvelope,
  isDailyTrackingEnvelope,
  isDashboardSummaryEnvelope,
  isExpenseCreatedEnvelope,
} from "../schemas/financial.ts";

const responseBody = {
  success: true,
  message: "Identity retrieved successfully.",
  data: {
    id: "00000000-0000-0000-0000-000000000001",
    role: "user",
    profile: {
      id: "00000000-0000-0000-0000-000000000001",
      display_name: "Synthetic User",
      education_level: null,
      age_group: null,
      created_at: "2026-11-20T00:00:00Z",
    },
  },
};

function authClientFor(tokens, verifiedTokenLog) {
  return {
    auth: {
      getClaims: async (accessToken) => {
        verifiedTokenLog.push(accessToken);
        const claims = tokens[accessToken];
        return claims
          ? {
              data: {
                claims: {
                  sub: claims.sub,
                  app_metadata: { role: claims.role },
                },
              },
              error: null,
            }
          : { data: { claims: null }, error: new Error("invalid token") };
      },
    },
  };
}

function responseFor(requests) {
  return async (url, init) => {
    requests.push({
      url,
      authorization: init.headers.Authorization,
      cache: init.cache,
    });
    return new Response(JSON.stringify(responseBody), {
      status: 200,
      headers: { "content-type": "application/json" },
    });
  };
}

test("verifies and forwards the identical access-token snapshot with cache no-store", async () => {
  const verifiedTokens = [];
  const requests = [];
  const result = await getMeForVerifiedSession(
    authClientFor(
      { "token-one": { sub: "user-one", role: "user" } },
      verifiedTokens,
    ),
    "token-one",
    "https://api.example.test",
    responseFor(requests),
  );

  assert.equal(result.data.profile.display_name, "Synthetic User");
  assert.deepEqual(verifiedTokens, ["token-one"]);
  assert.deepEqual(requests, [
    {
      url: "https://api.example.test/api/v1/me",
      authorization: "Bearer token-one",
      cache: "no-store",
    },
  ]);
});

test("isolates Authorization headers for concurrent requests", async () => {
  const verifiedTokens = [];
  const requests = [];
  const fetcher = async (url, init) => {
    await new Promise((resolve) =>
      setTimeout(resolve, init.headers.Authorization.endsWith("one") ? 10 : 1),
    );
    return responseFor(requests)(url, init);
  };

  await Promise.all([
    getMeForVerifiedSession(
      authClientFor(
        { "token-one": { sub: "user-one", role: "user" } },
        verifiedTokens,
      ),
      "token-one",
      "https://api.example.test",
      fetcher,
    ),
    getMeForVerifiedSession(
      authClientFor(
        { "token-two": { sub: "user-two", role: "user" } },
        verifiedTokens,
      ),
      "token-two",
      "https://api.example.test",
      fetcher,
    ),
  ]);

  assert.deepEqual(
    requests.map(({ authorization }) => authorization).sort(),
    ["Bearer token-one", "Bearer token-two"],
  );
});

test("does not call FastAPI when token verification fails or token is empty", async () => {
  const requests = [];
  const invalidClient = authClientFor({}, []);

  await assert.rejects(
    () =>
      getMeForVerifiedSession(
        invalidClient,
        "invalid-token",
        "https://api.example.test",
        responseFor(requests),
      ),
    /Unable to verify access token/,
  );
  await assert.rejects(
    () =>
      getMeForVerifiedSession(
        invalidClient,
        "",
        "https://api.example.test",
        responseFor(requests),
      ),
    /Unable to verify access token/,
  );

  assert.deepEqual(requests, []);
});

test("takes the session token snapshot before verification and forwarding", async () => {
  const verifiedTokens = [];
  const requests = [];
  const events = [];
  const authClient = authClientFor(
    { "session-token": { sub: "user-one", role: "user" } },
    verifiedTokens,
  );
  authClient.auth.getUser = async () => {
    events.push("refresh");
    return { data: { user: { id: "user-one" } }, error: null };
  };
  authClient.auth.getSession = async () => {
    events.push("snapshot");
    return { data: { session: { access_token: "session-token" } }, error: null };
  };

  await getMeForCurrentSession(
    authClient,
    "https://api.example.test",
    responseFor(requests),
  );

  assert.deepEqual(verifiedTokens, ["session-token"]);
  assert.equal(requests[0].authorization, "Bearer session-token");
  assert.equal(requests[0].cache, "no-store");
  assert.deepEqual(events, ["refresh", "snapshot"]);
});

test("failed first concurrent request does not leak or corrupt second caller token", async () => {
  const verifiedTokens = [];
  const requests = [];
  const fetcher = async (url, init) => {
    requests.push({
      url,
      authorization: init.headers.Authorization,
      cache: init.cache,
    });
    if (init.headers.Authorization === "Bearer token-fail") {
      return new Response(
        JSON.stringify({
          success: false,
          message: "Unauthorized",
          error_code: "UNAUTHORIZED",
        }),
        { status: 401, headers: { "content-type": "application/json" } },
      );
    }
    return new Response(JSON.stringify(responseBody), {
      status: 200,
      headers: { "content-type": "application/json" },
    });
  };

  const [first, second] = await Promise.allSettled([
    getMeForVerifiedSession(
      authClientFor(
        { "token-fail": { sub: "user-fail", role: "user" } },
        verifiedTokens,
      ),
      "token-fail",
      "https://api.example.test",
      fetcher,
    ),
    getMeForVerifiedSession(
      authClientFor(
        { "token-ok": { sub: "user-ok", role: "user" } },
        verifiedTokens,
      ),
      "token-ok",
      "https://api.example.test",
      fetcher,
    ),
  ]);

  assert.equal(first.status, "rejected");
  assert.equal(second.status, "fulfilled");
  assert.deepEqual(
    requests.map(({ authorization, cache }) => ({ authorization, cache })),
    [
      { authorization: "Bearer token-fail", cache: "no-store" },
      { authorization: "Bearer token-ok", cache: "no-store" },
    ],
  );
});

test("maps 404 PROFILE_NOT_FOUND to ProfileNotFoundApiError without treating it as auth failure", async () => {
  const verifiedTokens = [];
  const fetcher = async () =>
    new Response(
      JSON.stringify({
        success: false,
        message: "Profile not found",
        error_code: "PROFILE_NOT_FOUND",
      }),
      { status: 404, headers: { "content-type": "application/json" } },
    );

  await assert.rejects(
    () =>
      getMeForVerifiedSession(
        authClientFor(
          { "token-new-user": { sub: "user-new", role: "user" } },
          verifiedTokens,
        ),
        "token-new-user",
        "https://api.example.test",
        fetcher,
      ),
    ProfileNotFoundApiError,
  );
  assert.deepEqual(verifiedTokens, ["token-new-user"]);
});

test("supports GET, POST, PUT, PATCH, and DELETE with query params, JSON body, 204, and cache no-store", async () => {
  const verifiedTokens = [];
  const calls = [];
  const fetcher = async (url, init) => {
    calls.push({
      url,
      method: init.method,
      authorization: init.headers.Authorization,
      contentType: init.headers["Content-Type"],
      body: init.body,
      cache: init.cache,
    });

    if (init.method === "DELETE") {
      return new Response(null, { status: 204 });
    }
    if (init.method === "POST") {
      return new Response(
        JSON.stringify({
          success: true,
          message: "Expense recorded",
          data: {
            transaction_id: "50000000-0000-0000-0000-000000000001",
            amount: 15000,
            category: {
              id: "40000000-0000-0000-0000-000000000001",
              name: "Makanan",
              transaction_type: "EXPENSE",
              is_active: true,
            },
            transaction_date: "2026-11-23",
            entry_mode: "QUICK_ADD",
            created_at: "2026-11-23T08:00:00Z",
          },
        }),
        { status: 201, headers: { "content-type": "application/json" } },
      );
    }
    return new Response(
      JSON.stringify({
        success: true,
        message: "ok",
        data: { ok: true },
      }),
      { status: 200, headers: { "content-type": "application/json" } },
    );
  };

  const authClient = authClientFor(
    { "tok-a": { sub: "user-a", role: "user" } },
    verifiedTokens,
  );

  const created = await requestFastApiForVerifiedSession(
    authClient,
    "tok-a",
    "https://api.example.test/",
    {
      method: "POST",
      path: "/api/v1/expenses",
      body: {
        period_id: "30000000-0000-0000-0000-000000000001",
        category_id: "40000000-0000-0000-0000-000000000001",
        amount: 15000,
        transaction_date: "2026-11-23",
      },
      validate: isExpenseCreatedEnvelope,
    },
    fetcher,
  );
  assert.equal(created.data.amount, 15000);

  await requestFastApiForVerifiedSession(
    authClient,
    "tok-a",
    "https://api.example.test",
    {
      method: "GET",
      path: "/api/v1/expenses",
      query: { period_id: "p-1", page: 2, ignored: undefined, empty: null },
    },
    fetcher,
  );

  await requestFastApiForVerifiedSession(
    authClient,
    "tok-a",
    "https://api.example.test",
    {
      method: "PUT",
      path: "/api/v1/profile",
      body: { display_name: "Ayu" },
    },
    fetcher,
  );

  await requestFastApiForVerifiedSession(
    authClient,
    "tok-a",
    "https://api.example.test",
    {
      method: "PATCH",
      path: "/api/v1/transaction-templates/t-1",
      body: { name: "Kopi Pagi" },
    },
    fetcher,
  );

  const deleted = await requestFastApiForVerifiedSession(
    authClient,
    "tok-a",
    "https://api.example.test",
    {
      method: "DELETE",
      path: "/api/v1/expenses/e-1",
      expectNoContent: true,
    },
    fetcher,
  );
  assert.equal(deleted, undefined);

  assert.equal(calls.length, 5);
  assert.equal(calls[0].method, "POST");
  assert.equal(calls[0].contentType, "application/json");
  assert.equal(calls[0].cache, "no-store");
  assert.equal(
    calls[1].url,
    "https://api.example.test/api/v1/expenses?period_id=p-1&page=2",
  );
  assert.equal(calls[1].contentType, undefined);
  assert.equal(calls[2].method, "PUT");
  assert.equal(calls[3].method, "PATCH");
  assert.equal(calls[4].method, "DELETE");
  assert.equal(calls[4].cache, "no-store");
});

test("maps structured FastAPI error envelopes to FastApiError and preserves ProfileNotFoundApiError", async () => {
  const authClient = authClientFor(
    { "tok-err": { sub: "user-err", role: "user" } },
    [],
  );

  await assert.rejects(
    () =>
      requestFastApiForVerifiedSession(
        authClient,
        "tok-err",
        "https://api.example.test",
        { method: "POST", path: "/api/v1/periods", body: {} },
        async () =>
          new Response(
            JSON.stringify({
              success: false,
              message: "Period overlaps an existing period.",
              error_code: "CONFLICT",
            }),
            { status: 409, headers: { "content-type": "application/json" } },
          ),
      ),
    (error) =>
      error instanceof FastApiError &&
      error.status === 409 &&
      error.errorCode === "CONFLICT" &&
      error.userMessage === "Period overlaps an existing period.",
  );

  await assert.rejects(
    () =>
      requestFastApiForVerifiedSession(
        authClient,
        "tok-err",
        "https://api.example.test",
        { method: "GET", path: "/api/v1/profile" },
        async () =>
          new Response(
            JSON.stringify({
              success: false,
              message: "Profile not found",
              error_code: "PROFILE_NOT_FOUND",
            }),
            { status: 404, headers: { "content-type": "application/json" } },
          ),
      ),
    (error) =>
      error instanceof ProfileNotFoundApiError &&
      error instanceof FastApiError &&
      error.status === 404 &&
      error.errorCode === "PROFILE_NOT_FOUND",
  );
});

test("rejects paths outside /api/v1/ or traversal before invoking fetch", async () => {
  const requests = [];
  const authClient = authClientFor(
    { "tok-path": { sub: "user-1", role: "user" } },
    [],
  );

  await assert.rejects(
    () =>
      requestFastApiForVerifiedSession(
        authClient,
        "tok-path",
        "https://api.example.test",
        { method: "GET", path: "/health" },
        responseFor(requests),
      ),
    /must start with \/api\/v1\//,
  );
  await assert.rejects(
    () =>
      requestFastApiForVerifiedSession(
        authClient,
        "tok-path",
        "https://api.example.test",
        { method: "GET", path: "/api/v1/../admin" },
        responseFor(requests),
      ),
    /path traversal/,
  );

  assert.deepEqual(requests, []);
});

test("financial schema guards validate valid envelopes and reject floating-point Rupiah amounts", () => {
  const validSummary = {
    success: true,
    message: "ok",
    data: {
      period_id: "30000000-0000-0000-0000-000000000001",
      opening_balance: 500000,
      total_income: 1000000,
      total_expense: 135000,
      available_balance: 1365000,
      budget_status: [
        {
          id: "60000000-0000-0000-0000-000000000001",
          period_id: "30000000-0000-0000-0000-000000000001",
          category_id: null,
          configured: true,
          budget_amount: 500000,
          actual_expense: 135000,
          utilization: 0.27,
        },
        {
          period_id: "30000000-0000-0000-0000-000000000001",
          category_id: "40000000-0000-0000-0000-000000000002",
          configured: false,
          budget_amount: null,
          actual_expense: 12000,
          utilization: null,
        },
      ],
      tracking_status: "COMPLETE",
    },
  };
  assert.equal(isDashboardSummaryEnvelope(validSummary), true);
  assert.equal(
    isBudgetListEnvelope({
      success: true,
      message: "ok",
      data: validSummary.data.budget_status,
    }),
    true,
  );
  assert.equal(
    isDashboardSummaryEnvelope({
      ...validSummary,
      data: { ...validSummary.data, total_expense: 135000.5 },
    }),
    false,
  );
  assert.equal(
    isDailyTrackingEnvelope({
      success: true,
      message: "ok",
      data: {
        tracking_date: "2026-11-23",
        status: "DAILY_SUMMARY",
        confirmed_at: "2026-11-23T12:00:00Z",
        summary: {
          id: "70000000-0000-0000-0000-000000000001",
          period_id: "30000000-0000-0000-0000-000000000001",
          tracking_date: "2026-11-23",
          total_amount: 30000,
          note: "Ringkasan harian",
        },
      },
    }),
    true,
  );
});

test("createServerFastApiClient takes fresh verified token snapshots per call and getFastApiBaseUrl validates URL", async () => {
  assert.equal(
    getFastApiBaseUrl({ FASTAPI_BASE_URL: "https://api.sakuva.id/" }),
    "https://api.sakuva.id",
  );
  assert.equal(getFastApiBaseUrl({}), "http://localhost:8000");
  assert.throws(
    () => getFastApiBaseUrl({ FASTAPI_BASE_URL: "ftp://invalid.test" }),
    /FASTAPI_BASE_URL/,
  );

  let tokenSeq = 0;
  const tokens = ["snap-1", "snap-2"];
  const verifiedTokens = [];
  const authHeaders = [];

  const authClient = authClientFor(
    {
      "snap-1": { sub: "user-1", role: "user" },
      "snap-2": { sub: "user-1", role: "user" },
    },
    verifiedTokens,
  );
  authClient.auth.getUser = async () => ({
    data: { user: { id: "user-1" } },
    error: null,
  });
  authClient.auth.getSession = async () => ({
    data: { session: { access_token: tokens[tokenSeq++] } },
    error: null,
  });

  const api = createServerFastApiClient(
    authClient,
    "https://api.example.test",
    async (_url, init) => {
      authHeaders.push(init.headers.Authorization);
      return new Response(
        JSON.stringify({ success: true, message: "ok", data: [] }),
        { status: 200, headers: { "content-type": "application/json" } },
      );
    },
  );

  await api.get("/api/v1/periods");
  await api.get("/api/v1/categories");

  assert.deepEqual(verifiedTokens, ["snap-1", "snap-2"]);
  assert.deepEqual(authHeaders, ["Bearer snap-1", "Bearer snap-2"]);
});

test("verifyAccessTokenSnapshot normalizes app_metadata.role and fails closed on invalid or unknown roles", async () => {
  const clientForClaims = (claims) => ({
    auth: {
      getClaims: async () => ({ data: { claims }, error: null }),
    },
  });

  const adminUpper = await verifyAccessTokenSnapshot(
    clientForClaims({
      sub: "admin-1",
      app_metadata: { role: " Admin " },
      user_metadata: { role: "user" },
    }),
    "tok-admin",
  );
  assert.equal(adminUpper.role, "admin");

  const studentUpper = await verifyAccessTokenSnapshot(
    clientForClaims({
      sub: "user-1",
      app_metadata: { role: " USER " },
      user_metadata: { role: "admin" },
    }),
    "tok-user",
  );
  assert.equal(studentUpper.role, "user");

  const roleless = await verifyAccessTokenSnapshot(
    clientForClaims({
      sub: "user-2",
      app_metadata: { provider: "email" },
      user_metadata: { role: "admin" },
    }),
    "tok-roleless",
  );
  assert.equal(roleless.role, "user");

  const fetchCalls = [];
  for (const badMetadata of [
    null,
    { role: "" },
    { role: "   " },
    { role: "superadmin" },
    { role: null },
  ]) {
    await assert.rejects(
      () =>
        requestFastApiForVerifiedSession(
          clientForClaims({
            sub: "bad-1",
            app_metadata: badMetadata,
            user_metadata: { role: "admin" },
          }),
          "tok-bad",
          "https://api.example.test",
          { method: "GET", path: "/api/v1/me" },
          responseFor(fetchCalls),
        ),
      /Unable to verify access token/,
    );
  }
  assert.deepEqual(fetchCalls, []);
});

test("createVerifiedFastApiClient reuses a request-scoped verified caller safely with isolation and fail-closed guards", async () => {
  const requests = [];
  const fetcher = async (url, init) => {
    await new Promise((resolve) =>
      setTimeout(resolve, init.headers.Authorization.endsWith("alpha") ? 10 : 1),
    );
    return responseFor(requests)(url, init);
  };

  const clientA = createVerifiedFastApiClient(
    { accessToken: "jwt-alpha", subject: "user-a", role: "user" },
    "https://api.example.test",
    fetcher,
  );
  const clientB = createVerifiedFastApiClient(
    { accessToken: "jwt-beta", subject: "user-b", role: "user" },
    "https://api.example.test",
    fetcher,
  );

  await Promise.all([
    clientA.get("/api/v1/me"),
    clientB.get("/api/v1/me"),
    clientA.get("/api/v1/me"),
  ]);

  assert.equal(requests.length, 3);
  assert.deepEqual(
    requests.map((r) => r.authorization).sort(),
    ["Bearer jwt-alpha", "Bearer jwt-alpha", "Bearer jwt-beta"],
  );
  for (const r of requests) {
    assert.equal(r.cache, "no-store");
  }

  const invalidClient = createVerifiedFastApiClient(
    { accessToken: "", subject: "user-a", role: "user" },
    "https://api.example.test",
    fetcher,
  );
  await assert.rejects(
    () => invalidClient.get("/api/v1/me"),
    /Unable to verify access token/,
  );
});
