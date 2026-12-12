import assert from "node:assert/strict";
import test from "node:test";

import {
  executeCreateBudget,
  executeCreateExpense,
  executeCreateIncome,
  executeCreatePeriod,
  executeSaveProfileAndConsent,
  executeUpdateDailyTracking,
  executeUpdateProfileSettings,
} from "../lib/portal/actions-core.ts";

const USER_ID = "11111111-1111-4111-8111-111111111111";
const SPOOFED_USER_ID = "99999999-9999-4999-8999-999999999999";
const PERIOD_ID = "22222222-2222-4222-8222-222222222222";
const CATEGORY_ID = "33333333-3333-4333-8333-333333333333";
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

function buildExpenseForm(extra = {}) {
  return makeForm({
    period_id: PERIOD_ID,
    category_id: CATEGORY_ID,
    amount: "20000",
    transaction_date: "2026-11-24",
    description: "Makan siang",
    ...extra,
  });
}

test("SEC-01: unauthenticated Server Actions fail closed with 0 fetcher calls", async () => {
  let calls = 0;
  const ctx = {
    authClient: createAuthClient({ authenticated: false }),
    apiBaseUrl: BASE_URL,
    fetcher: async () => {
      calls += 1;
      throw new Error("should never fetch");
    },
  };

  const results = await Promise.all([
    executeSaveProfileAndConsent(
      ctx,
      makeForm({
        display_name: "Dira",
        education_level: "Mahasiswa",
        age_group: "19-20",
        privacy_notice: "true",
      }),
    ),
    executeCreateExpense(ctx, buildExpenseForm()),
    executeCreateIncome(
      ctx,
      makeForm({
        period_id: PERIOD_ID,
        category_id: CATEGORY_ID,
        amount: "500000",
        transaction_date: "2026-11-24",
      }),
    ),
    executeCreateBudget(
      ctx,
      makeForm({ period_id: PERIOD_ID, budget_amount: "300000" }),
    ),
    executeUpdateDailyTracking(
      ctx,
      makeForm({ tracking_date: "2026-11-24", status: "COMPLETE" }),
    ),
    executeCreatePeriod(
      ctx,
      makeForm({
        name: "Nov",
        start_date: "2026-11-01",
        end_date: "2026-11-30",
        opening_balance: "0",
      }),
    ),
  ]);

  for (const res of results) {
    assert.equal(res.ok, false);
    if (!res.ok) {
      assert.equal(res.code, "UNAUTHENTICATED");
    }
  }
  assert.equal(calls, 0);
});

test("SEC-02: missing profile blocks all financial mutations while onboarding profile action remains allowed", async () => {
  const calls = [];
  const fetcher = async (url, init) => {
    const path = new URL(url).pathname;
    calls.push(`${init.method} ${path}`);

    if (init.method === "GET" && path === "/api/v1/profile") {
      return jsonResponse(
        {
          success: false,
          message: "Profile not found",
          error_code: "PROFILE_NOT_FOUND",
        },
        404,
      );
    }
    if (init.method === "GET" && path === "/api/v1/consents") {
      return jsonResponse({ success: true, message: "ok", data: [] });
    }
    if (init.method === "PUT" && path === "/api/v1/profile") {
      return jsonResponse({
        success: true,
        message: "Profile saved",
        data: {
          id: USER_ID,
          display_name: "Dira",
          education_level: "Mahasiswa",
          age_group: "19-20",
          created_at: "2026-11-24T00:00:00Z",
        },
      });
    }
    if (init.method === "POST" && path === "/api/v1/consents") {
      return jsonResponse(
        {
          success: true,
          message: "Consent recorded",
          data: {
            id: "44444444-4444-4444-8444-444444444444",
            consent_type: "privacy_notice",
            status: "accepted",
            policy_version: "1.0",
            recorded_at: "2026-11-24T00:00:00Z",
          },
        },
        201,
      );
    }
    throw new Error(`Unexpected financial call: ${init.method} ${path}`);
  };

  const ctx = {
    authClient: createAuthClient(),
    apiBaseUrl: BASE_URL,
    fetcher,
  };

  const blocked = await executeCreateExpense(ctx, buildExpenseForm());
  assert.equal(blocked.ok, false);
  if (!blocked.ok) {
    assert.equal(blocked.code, "CONSENT_REQUIRED");
  }
  assert.equal(
    calls.some((c) => c.startsWith("POST /api/v1/expenses")),
    false,
  );

  // Onboarding Tier A succeeds for authenticated user with missing profile
  const onboarded = await executeSaveProfileAndConsent(
    ctx,
    makeForm({
      display_name: "Dira",
      education_level: "Mahasiswa",
      age_group: "19-20",
      privacy_notice: "true",
    }),
  );
  assert.equal(onboarded.ok, true);
});

test("SEC-03 & SEC-04: missing/declined/revoked consent or API failure blocks all financial actions", async () => {
  const scenarios = [
    {
      name: "empty consents",
      consentsHandler: () =>
        jsonResponse({ success: true, message: "ok", data: [] }),
      expectedCode: "CONSENT_REQUIRED",
    },
    {
      name: "latest revoked",
      consentsHandler: () =>
        jsonResponse({
          success: true,
          message: "ok",
          data: [
            {
              id: "55555555-5555-4555-8555-555555555552",
              consent_type: "privacy_notice",
              status: "revoked",
              policy_version: "1.0",
              recorded_at: "2026-11-24T02:00:00Z",
            },
            {
              id: "55555555-5555-4555-8555-555555555551",
              consent_type: "privacy_notice",
              status: "accepted",
              policy_version: "1.0",
              recorded_at: "2026-11-20T02:00:00Z",
            },
          ],
        }),
      expectedCode: "CONSENT_REQUIRED",
    },
    {
      name: "API 500 during consent evaluation",
      consentsHandler: () =>
        jsonResponse(
          { success: false, message: "Upstream error", error_code: "UPSTREAM" },
          500,
        ),
      expectedCode: "API_ERROR",
    },
  ];

  for (const scenario of scenarios) {
    let financialMutationCalls = 0;
    const ctx = {
      authClient: createAuthClient(),
      apiBaseUrl: BASE_URL,
      fetcher: async (url, init) => {
        const path = new URL(url).pathname;
        if (init.method === "GET" && path === "/api/v1/profile") {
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
        if (init.method === "GET" && path === "/api/v1/consents") {
          return scenario.consentsHandler();
        }
        financialMutationCalls += 1;
        throw new Error(`Financial mutation should be blocked (${scenario.name})`);
      },
    };

    const res = await executeCreateExpense(ctx, buildExpenseForm());
    assert.equal(res.ok, false, scenario.name);
    if (!res.ok) {
      assert.equal(res.code, scenario.expectedCode, scenario.name);
    }
    assert.equal(financialMutationCalls, 0, scenario.name);
  }
});

test("ONB-01, ONB-02, ONB-03: onboarding validation failure results in 0 PUT /profile and 0 POST /consents", async () => {
  const mutationCalls = [];
  const ctx = {
    authClient: createAuthClient(),
    apiBaseUrl: BASE_URL,
    fetcher: async (url, init) => {
      mutationCalls.push(`${init.method} ${new URL(url).pathname}`);
      throw new Error("Should not call API when validation fails");
    },
  };

  // ONB-01: under-18 guardian_acknowledgement unchecked
  const r1 = await executeSaveProfileAndConsent(
    ctx,
    makeForm({
      display_name: "Dira",
      education_level: "SMA/SMK",
      age_group: "17-18",
      privacy_notice: "true",
    }),
  );
  assert.equal(r1.ok, false);

  // ONB-02: privacy_notice unchecked
  const r2 = await executeSaveProfileAndConsent(
    ctx,
    makeForm({
      display_name: "Dira",
      education_level: "Mahasiswa",
      age_group: "19-20",
    }),
  );
  assert.equal(r2.ok, false);

  // ONB-03: invalid profile input (blank display_name)
  const r3 = await executeSaveProfileAndConsent(
    ctx,
    makeForm({
      display_name: "   ",
      education_level: "Mahasiswa",
      age_group: "19-20",
      privacy_notice: "true",
    }),
  );
  assert.equal(r3.ok, false);

  assert.deepEqual(mutationCalls, []);
});

test("ONB-04: valid onboarding sends only explicitly consented records and does not claim success on partial API failure", async () => {
  const sentConsents = [];
  const ctxSuccess = {
    authClient: createAuthClient(),
    apiBaseUrl: BASE_URL,
    fetcher: async (url, init) => {
      const path = new URL(url).pathname;
      if (init.method === "PUT" && path === "/api/v1/profile") {
        return jsonResponse({
          success: true,
          message: "saved",
          data: {
            id: USER_ID,
            display_name: "Dira",
            education_level: "SMA/SMK",
            age_group: "17-18",
            created_at: "2026-11-24T00:00:00Z",
          },
        });
      }
      if (init.method === "POST" && path === "/api/v1/consents") {
        const body = JSON.parse(init.body);
        sentConsents.push(body);
        return jsonResponse(
          {
            success: true,
            message: "recorded",
            data: {
              id: "66666666-6666-4666-8666-666666666666",
              consent_type: body.consent_type,
              status: body.status,
              policy_version: body.policy_version,
              recorded_at: "2026-11-24T00:00:00Z",
            },
          },
          201,
        );
      }
      throw new Error(`Unexpected ${init.method} ${path}`);
    },
  };

  const okRes = await executeSaveProfileAndConsent(
    ctxSuccess,
    makeForm({
      display_name: "Dira",
      education_level: "SMA/SMK",
      age_group: "17-18",
      privacy_notice: "true",
      guardian_acknowledgement: "true",
    }),
  );
  assert.equal(okRes.ok, true);
  assert.deepEqual(
    sentConsents.map((c) => `${c.consent_type}:${c.status}`),
    ["privacy_notice:accepted", "guardian_acknowledgement:accepted"],
  );

  // Mid-sequence failure when recording consent must NOT claim success
  const ctxPartialFail = {
    authClient: createAuthClient(),
    apiBaseUrl: BASE_URL,
    fetcher: async (url, init) => {
      const path = new URL(url).pathname;
      if (init.method === "PUT" && path === "/api/v1/profile") {
        return jsonResponse({
          success: true,
          message: "saved",
          data: {
            id: USER_ID,
            display_name: "Dira",
            education_level: "Mahasiswa",
            age_group: "19-20",
            created_at: "2026-11-24T00:00:00Z",
          },
        });
      }
      return jsonResponse(
        { success: false, message: "DB error", error_code: "UPSTREAM" },
        500,
      );
    },
  };
  const failRes = await executeSaveProfileAndConsent(
    ctxPartialFail,
    makeForm({
      display_name: "Dira",
      education_level: "Mahasiswa",
      age_group: "19-20",
      privacy_notice: "true",
    }),
  );
  assert.equal(failRes.ok, false);
  if (!failRes.ok) {
    assert.equal(failRes.code, "API_ERROR");
  }
});

test("SEC-05: spoofed user_id and role in FormData are ignored and caller JWT is forwarded", async () => {
  let capturedBody = null;
  let capturedAuth = null;

  const ctx = {
    authClient: createAuthClient({ token: "real-session-jwt" }),
    apiBaseUrl: BASE_URL,
    fetcher: async (url, init) => {
      const path = new URL(url).pathname;
      if (init.method === "GET" && path === "/api/v1/profile") {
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
      if (init.method === "GET" && path === "/api/v1/consents") {
        return jsonResponse({
          success: true,
          message: "ok",
          data: [
            {
              id: "77777777-7777-4777-8777-777777777777",
              consent_type: "privacy_notice",
              status: "accepted",
              policy_version: "1.0",
              recorded_at: "2026-11-24T00:00:00Z",
            },
          ],
        });
      }
      if (init.method === "POST" && path === "/api/v1/expenses") {
        capturedBody = JSON.parse(init.body);
        capturedAuth = init.headers.Authorization;
        return jsonResponse(
          {
            success: true,
            message: "created",
            data: {
              transaction_id: "88888888-8888-4888-8888-888888888888",
              amount: 20000,
              category: {
                id: CATEGORY_ID,
                name: "Makan",
                transaction_type: "EXPENSE",
                is_active: true,
              },
              transaction_date: "2026-11-24",
              entry_mode: "QUICK_ADD",
              created_at: "2026-11-24T00:00:00Z",
            },
          },
          201,
        );
      }
      throw new Error(`Unexpected ${init.method} ${path}`);
    },
  };

  const res = await executeCreateExpense(
    ctx,
    buildExpenseForm({
      user_id: SPOOFED_USER_ID,
      owner_id: SPOOFED_USER_ID,
      role: "admin",
    }),
  );

  assert.equal(res.ok, true);
  assert.equal(capturedAuth, "Bearer real-session-jwt");
  assert.equal("user_id" in capturedBody, false);
  assert.equal("owner_id" in capturedBody, false);
  assert.equal("role" in capturedBody, false);
});

test("SEC-06 & SEC-07: Settings age_group transition to under-18 is rejected before PUT /profile unless guardian_acknowledgement is already accepted", async () => {
  // SEC-06: guardian_acknowledgement absent -> 0 PUT /profile calls
  let putCallsWhenMissing = 0;
  const ctxMissingGuardian = {
    authClient: createAuthClient(),
    apiBaseUrl: BASE_URL,
    fetcher: async (url, init) => {
      const path = new URL(url).pathname;
      if (init.method === "GET" && path === "/api/v1/profile") {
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
      if (init.method === "GET" && path === "/api/v1/consents") {
        return jsonResponse({
          success: true,
          message: "ok",
          data: [
            {
              id: "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1",
              consent_type: "privacy_notice",
              status: "accepted",
              policy_version: "1.0",
              recorded_at: "2026-11-24T00:00:00Z",
            },
          ],
        });
      }
      if (init.method === "PUT" && path === "/api/v1/profile") {
        putCallsWhenMissing += 1;
      }
      throw new Error(`Unexpected ${init.method} ${path}`);
    },
  };

  const rejected = await executeUpdateProfileSettings(
    ctxMissingGuardian,
    makeForm({
      display_name: "Dira",
      education_level: "SMA/SMK",
      age_group: "17-18",
    }),
  );
  assert.equal(rejected.ok, false);
  if (!rejected.ok) {
    assert.equal(rejected.code, "GUARDIAN_CONSENT_REQUIRED");
    assert.equal(rejected.redirectTo, "/onboarding");
  }
  assert.equal(putCallsWhenMissing, 0);

  // SEC-07: guardian_acknowledgement already accepted -> PUT /profile allowed
  let putCallsWhenAccepted = 0;
  const ctxWithGuardian = {
    authClient: createAuthClient(),
    apiBaseUrl: BASE_URL,
    fetcher: async (url, init) => {
      const path = new URL(url).pathname;
      if (init.method === "GET" && path === "/api/v1/profile") {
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
      if (init.method === "GET" && path === "/api/v1/consents") {
        return jsonResponse({
          success: true,
          message: "ok",
          data: [
            {
              id: "bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbb2",
              consent_type: "guardian_acknowledgement",
              status: "accepted",
              policy_version: "1.0",
              recorded_at: "2026-11-24T00:00:00Z",
            },
            {
              id: "bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbb1",
              consent_type: "privacy_notice",
              status: "accepted",
              policy_version: "1.0",
              recorded_at: "2026-11-24T00:00:00Z",
            },
          ],
        });
      }
      if (init.method === "PUT" && path === "/api/v1/profile") {
        putCallsWhenAccepted += 1;
        return jsonResponse({
          success: true,
          message: "saved",
          data: {
            id: USER_ID,
            display_name: "Dira Baru",
            education_level: "SMA/SMK",
            age_group: "17-18",
            created_at: "2026-11-01T00:00:00Z",
          },
        });
      }
      throw new Error(`Unexpected ${init.method} ${path}`);
    },
  };

  const allowed = await executeUpdateProfileSettings(
    ctxWithGuardian,
    makeForm({
      display_name: "Dira Baru",
      education_level: "SMA/SMK",
      age_group: "17-18",
    }),
  );
  assert.equal(allowed.ok, true);
  assert.equal(putCallsWhenAccepted, 1);
});

test("SEC-08: admin and unknown-role sessions are rejected by student Server Actions with 0 fetcher calls", async () => {
  for (const role of ["admin", " ADMIN ", "superadmin", ""]) {
    let calls = 0;
    const ctx = {
      authClient: {
        auth: {
          async getUser() {
            return {
              data: { user: { id: USER_ID, app_metadata: { role } } },
              error: null,
            };
          },
          async getSession() {
            return { data: { session: { access_token: "role-jwt" } }, error: null };
          },
          async getClaims() {
            return {
              data: { claims: { sub: USER_ID, app_metadata: { role } } },
              error: null,
            };
          },
        },
      },
      apiBaseUrl: BASE_URL,
      fetcher: async () => {
        calls += 1;
        throw new Error(`should never fetch for role=${role}`);
      },
    };

    const res = await executeCreateExpense(ctx, buildExpenseForm());
    assert.equal(res.ok, false, `role=${role}`);
    assert.equal(calls, 0, `role=${role}`);
  }
});
