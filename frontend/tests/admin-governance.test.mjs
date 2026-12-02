import assert from "node:assert/strict";
import test from "node:test";

import {
  executeAdminArchiveLesson,
  executeAdminArchiveModule,
  executeAdminCreateLesson,
  executeAdminCreateModule,
  executeAdminUpdateBehaviorRule,
  executeAdminUpdateLesson,
  executeAdminUpdateModule,
} from "../lib/admin/actions-core.ts";
import {
  ACTION_TARGET_OPTIONS,
  ADMIN_TIME_WINDOW_OPTIONS,
  CONTEXT_MAPPING_OPTIONS,
  formatAdminTimeWindowLabel,
  formatAuditActionMeta,
  formatAuditResourceLabel,
  formatSuppressionMeta,
  getAnalyticsMetricMeta,
  getBehaviorRuleMeta,
  getRuleParameterRows,
} from "../lib/admin/admin-view.ts";
import { createAdminApi, formatAdminError } from "../lib/admin/api.ts";
import {
  parseAdminBehaviorRuleUpdateForm,
  parseAdminLessonCreateForm,
  parseAdminModuleCreateForm,
} from "../lib/admin/forms.ts";
import {
  loadAdminAnalyticsDataCore,
  loadAdminAuditDataCore,
  loadAdminGuidanceDataCore,
  loadAdminRulesDataCore,
  parseAdminTimeWindow,
  parsePositivePage,
} from "../lib/admin/loaders-core.ts";
import { createServerFastApiClient, FastApiError } from "../lib/api/client.ts";
import {
  isAdminAggregateListEnvelope,
  isAdminAuditLogListEnvelope,
  isBehaviorRuleListEnvelope,
  isLearningModuleEnvelope,
  isLessonEnvelope,
} from "../schemas/admin.ts";

const ADMIN_ID = "10000000-0000-4000-8000-000000000099";
const USER_ID = "10000000-0000-4000-8000-000000000001";
const MODULE_ID = "90000000-0000-4000-8000-000000000001";
const LESSON_ID = "a0000000-0000-4000-8000-000000000001";

function jsonResponse(body, status = 200) {
  return new Response(status === 204 ? null : JSON.stringify(body), {
    status,
    headers: status === 204 ? {} : { "Content-Type": "application/json" },
  });
}

function makeAuthClient({ role = "admin", authenticated = true, spoofUserMetaAdmin = false } = {}) {
  return {
    auth: {
      async getUser() {
        if (!authenticated) {
          return { data: { user: null }, error: null };
        }
        return {
          data: {
            user: {
              id: role === "admin" ? ADMIN_ID : USER_ID,
              app_metadata: { role },
              user_metadata: spoofUserMetaAdmin ? { role: "admin" } : {},
            },
          },
          error: null,
        };
      },
      async getSession() {
        return {
          data: {
            session: authenticated ? { access_token: "synthetic-admin-jwt" } : null,
          },
          error: null,
        };
      },
      async getClaims(accessToken) {
        if (!authenticated || !accessToken) {
          return { data: null, error: new Error("invalid") };
        }
        return {
          data: {
            claims: {
              sub: role === "admin" ? ADMIN_ID : USER_ID,
              app_metadata: { role },
            },
          },
          error: null,
        };
      },
    },
  };
}

test("Stage 2 admin runtime schema guards validate contracts and reject quiz fields or malformed rules", () => {
  assert.equal(
    isLearningModuleEnvelope({
      success: true,
      message: "ok",
      data: {
        id: MODULE_ID,
        title: "Modul Inti",
        description: null,
        is_published: false,
        created_at: "2026-12-01T00:00:00Z",
      },
    }),
    true,
  );

  assert.equal(
    isLessonEnvelope({
      success: true,
      message: "ok",
      data: {
        id: LESSON_ID,
        module_id: MODULE_ID,
        title: "Materi",
        content: "Isi",
        sequence_number: 1,
        action_target: "BUDGETS",
        context_mappings: [],
      },
    }),
    true,
  );

  assert.equal(
    isLessonEnvelope({
      success: true,
      message: "ok",
      data: {
        id: LESSON_ID,
        module_id: MODULE_ID,
        title: "Materi",
        content: "Isi",
        sequence_number: 1,
        action_target: "BUDGETS",
        context_mappings: [],
        quiz_questions: [],
      },
    }),
    false,
  );

  assert.equal(
    isBehaviorRuleListEnvelope({
      success: true,
      message: "ok",
      data: [
        {
          rule_key: "BUDGET_EXCEEDED",
          parameters: { threshold: 1.0, severity: "CRITICAL" },
          version: 1,
          is_active: true,
        },
        {
          rule_key: "CATEGORY_SPENDING_SPIKE",
          parameters: { window_days: 7, min_confirmed_days: 5 },
          version: 2,
          is_active: false,
        },
      ],
    }),
    true,
  );

  assert.equal(
    isAdminAuditLogListEnvelope({
      success: true,
      message: "ok",
      data: [
        {
          id: "b0000000-0000-4000-8000-000000000001",
          admin_id: ADMIN_ID,
          action: "INSERT",
          resource_type: "learning_modules",
          resource_id: MODULE_ID,
          created_at: "2026-12-01T10:00:00Z",
        },
      ],
    }),
    true,
  );
});

test("admin form parsers enforce allowlisted action targets and context mappings", () => {
  const modForm = new FormData();
  modForm.set("title", "Dasar Uang Saku");
  modForm.set("description", "Ringkas");
  modForm.set("is_published", "true");
  const modParsed = parseAdminModuleCreateForm(modForm);
  assert.equal(modParsed.ok, true);
  if (modParsed.ok) {
    assert.equal(modParsed.data.is_published, true);
  }

  const badTargetForm = new FormData();
  badTargetForm.set("module_id", MODULE_ID);
  badTargetForm.set("title", "Bad URL");
  badTargetForm.set("content", "Isi");
  badTargetForm.set("sequence_number", "1");
  badTargetForm.set("action_target", "https://evil.invalid");
  assert.equal(parseAdminLessonCreateForm(badTargetForm).ok, false);

  const badMappingForm = new FormData();
  badMappingForm.set("module_id", MODULE_ID);
  badMappingForm.set("title", "Bad Map");
  badMappingForm.set("content", "Isi");
  badMappingForm.set("sequence_number", "1");
  badMappingForm.set("action_target", "BUDGETS");
  badMappingForm.append("context_mapping", "BEHAVIOR_RULE:INVENTED_RULE");
  assert.equal(parseAdminLessonCreateForm(badMappingForm).ok, false);

  const okLessonForm = new FormData();
  okLessonForm.set("module_id", MODULE_ID);
  okLessonForm.set("title", "Panduan Anggaran");
  okLessonForm.set("content", "Langkah menata anggaran.");
  okLessonForm.set("sequence_number", "2");
  okLessonForm.set("action_target", "BUDGETS");
  okLessonForm.append("context_mapping", "BEHAVIOR_RULE:BUDGET_EXCEEDED");
  okLessonForm.append("context_mapping", "BEHAVIOR_RULE:BUDGET_EXCEEDED");
  okLessonForm.append("context_mapping", "FORECAST_QUALITY:INSUFFICIENT");
  const okParsed = parseAdminLessonCreateForm(okLessonForm);
  assert.equal(okParsed.ok, true);
  if (okParsed.ok) {
    assert.equal(okParsed.data.context_mappings?.length, 2);
  }
});

test("admin actions fail closed on unauthenticated callers and user_metadata role spoofing with zero API calls", async () => {
  let called = 0;
  const fetcher = async () => {
    called += 1;
    throw new Error("should not reach FastAPI");
  };
  const form = new FormData();
  form.set("title", "Test");

  const anonRes = await executeAdminCreateModule(
    { authClient: makeAuthClient({ authenticated: false }), apiBaseUrl: "http://localhost:8000", fetcher },
    form,
  );
  assert.equal(anonRes.ok, false);
  if (!anonRes.ok) {
    assert.equal(anonRes.code, "UNAUTHENTICATED");
    assert.equal(anonRes.redirectTo, "/login");
  }

  const spoofRes = await executeAdminCreateModule(
    {
      authClient: makeAuthClient({ role: "user", spoofUserMetaAdmin: true }),
      apiBaseUrl: "http://localhost:8000",
      fetcher,
    },
    form,
  );
  assert.equal(spoofRes.ok, false);
  if (!spoofRes.ok) {
    assert.equal(spoofRes.code, "FORBIDDEN");
  }
  assert.equal(called, 0);
});

test("authorized admin actions execute module and lesson CRUD + archive against exact FastAPI paths", async () => {
  const calls = [];
  const fetcher = async (url, init = {}) => {
    const pathname = new URL(url).pathname;
    const method = init.method ?? "GET";
    calls.push({ method, pathname });

    if (pathname === "/api/v1/admin/learning/modules" && method === "POST") {
      return jsonResponse(
        {
          success: true,
          message: "created",
          data: {
            id: MODULE_ID,
            title: "Modul A",
            description: null,
            is_published: false,
            created_at: "2026-12-01T00:00:00Z",
          },
        },
        201,
      );
    }
    if (pathname === `/api/v1/admin/learning/modules/${MODULE_ID}` && method === "PUT") {
      return jsonResponse({
        success: true,
        message: "updated",
        data: {
          id: MODULE_ID,
          title: "Modul A",
          description: "Pub",
          is_published: true,
          created_at: "2026-12-01T00:00:00Z",
        },
      });
    }
    if (pathname === `/api/v1/admin/learning/modules/${MODULE_ID}` && method === "DELETE") {
      return jsonResponse(null, 204);
    }
    if (pathname === "/api/v1/admin/learning/lessons" && method === "POST") {
      return jsonResponse(
        {
          success: true,
          message: "created",
          data: {
            id: LESSON_ID,
            module_id: MODULE_ID,
            title: "Materi A",
            content: "Isi A",
            sequence_number: 1,
            action_target: "BUDGETS",
            context_mappings: [],
          },
        },
        201,
      );
    }
    if (pathname === `/api/v1/admin/learning/lessons/${LESSON_ID}` && method === "PUT") {
      return jsonResponse({
        success: true,
        message: "updated",
        data: {
          id: LESSON_ID,
          module_id: MODULE_ID,
          title: "Materi A Rev",
          content: "Isi A Rev",
          sequence_number: 2,
          action_target: "TRACKING",
          context_mappings: [
            { context_type: "FORECAST_QUALITY", context_key: "INSUFFICIENT" },
          ],
        },
      });
    }
    if (pathname === `/api/v1/admin/learning/lessons/${LESSON_ID}` && method === "DELETE") {
      return jsonResponse(null, 204);
    }
    throw new Error(`Unexpected: ${method} ${pathname}`);
  };

  const ctx = {
    authClient: makeAuthClient({ role: "admin" }),
    apiBaseUrl: "http://localhost:8000",
    fetcher,
  };

  const f1 = new FormData();
  f1.set("title", "Modul A");
  assert.equal((await executeAdminCreateModule(ctx, f1)).ok, true);

  const f2 = new FormData();
  f2.set("module_id", MODULE_ID);
  f2.set("title", "Modul A");
  f2.set("description", "Pub");
  f2.set("is_published", "true");
  assert.equal((await executeAdminUpdateModule(ctx, f2)).ok, true);

  const f3 = new FormData();
  f3.set("module_id", MODULE_ID);
  assert.equal((await executeAdminArchiveModule(ctx, f3)).ok, true);

  const f4 = new FormData();
  f4.set("module_id", MODULE_ID);
  f4.set("title", "Materi A");
  f4.set("content", "Isi A");
  f4.set("sequence_number", "1");
  f4.set("action_target", "BUDGETS");
  assert.equal((await executeAdminCreateLesson(ctx, f4)).ok, true);

  const f5 = new FormData();
  f5.set("lesson_id", LESSON_ID);
  f5.set("module_id", MODULE_ID);
  f5.set("title", "Materi A Rev");
  f5.set("content", "Isi A Rev");
  f5.set("sequence_number", "2");
  f5.set("action_target", "TRACKING");
  f5.append("context_mapping", "FORECAST_QUALITY:INSUFFICIENT");
  assert.equal((await executeAdminUpdateLesson(ctx, f5)).ok, true);

  const f6 = new FormData();
  f6.set("lesson_id", LESSON_ID);
  assert.equal((await executeAdminArchiveLesson(ctx, f6)).ok, true);

  assert.deepEqual(calls, [
    { method: "POST", pathname: "/api/v1/admin/learning/modules" },
    { method: "PUT", pathname: `/api/v1/admin/learning/modules/${MODULE_ID}` },
    { method: "DELETE", pathname: `/api/v1/admin/learning/modules/${MODULE_ID}` },
    { method: "POST", pathname: "/api/v1/admin/learning/lessons" },
    { method: "PUT", pathname: `/api/v1/admin/learning/lessons/${LESSON_ID}` },
    { method: "DELETE", pathname: `/api/v1/admin/learning/lessons/${LESSON_ID}` },
  ]);
});

test("admin loaders and view helpers handle pagination, rule explanations, and error states", async () => {
  assert.equal(parsePositivePage("3"), 3);
  assert.equal(parsePositivePage("0"), 1);
  assert.equal(parsePositivePage("abc"), 1);
  assert.equal(ACTION_TARGET_OPTIONS.length, 6);
  assert.equal(CONTEXT_MAPPING_OPTIONS.length, 6);
  assert.equal(formatAuditActionMeta("INSERT").label, "Buat (INSERT)");
  assert.equal(formatAuditResourceLabel("learning_modules"), "Modul Panduan");
  assert.ok(getBehaviorRuleMeta("BUDGET_EXCEEDED").purpose.length > 20);
  assert.equal(
    getRuleParameterRows({
      rule_key: "BUDGET_EXCEEDED",
      parameters: { threshold: 1.0, severity: "CRITICAL" },
      version: 1,
      is_active: true,
    }).length,
    2,
  );

  const guidanceErr = await loadAdminGuidanceDataCore({
    async listModules() {
      throw new Error("boom");
    },
    async listLessons() {
      return [];
    },
    formatError() {
      return "Gagal memuat CMS";
    },
  });
  assert.equal(guidanceErr.loadError, "Gagal memuat CMS");

  const auditData = await loadAdminAuditDataCore(
    {
      async listAuditLogs() {
        return [
          {
            id: "b1",
            admin_id: ADMIN_ID,
            action: "UPDATE",
            resource_type: "lessons",
            resource_id: LESSON_ID,
            created_at: "2026-12-01T10:00:00Z",
          },
        ];
      },
      formatError() {
        return "err";
      },
    },
    "2",
    1,
  );
  assert.equal(auditData.page, 2);
  assert.equal(auditData.hasNextPage, true);

  const rulesData = await loadAdminRulesDataCore({
    async listBehaviorRules() {
      return [
        {
          rule_key: "CATEGORY_SPENDING_SPIKE",
          parameters: { window_days: 7 },
          version: 1,
          is_active: false,
        },
      ];
    },
    formatError() {
      return "err";
    },
  });
  assert.equal(rulesData.rules.length, 1);
  assert.equal(rulesData.rules[0].is_active, false);
});

test("parseAdminBehaviorRuleUpdateForm enforces P5-D06 bounds, cross-parameter sum, integer Rupiah, immutable fields, and BUDGET_EXCEEDED activation", () => {
  const makeForm = (entries) => {
    const fd = new FormData();
    for (const [k, v] of Object.entries(entries)) {
      fd.set(k, v);
    }
    return fd;
  };

  // Valid boundary updates
  const okBudgetMin = parseAdminBehaviorRuleUpdateForm(
    makeForm({ rule_key: "BUDGET_EXCEEDED", expected_version: "1", threshold: "1.00" }),
  );
  assert.equal(okBudgetMin.ok, true);
  if (okBudgetMin.ok) {
    assert.equal(okBudgetMin.data.payload.is_active, true);
    assert.equal(okBudgetMin.data.payload.parameters?.threshold, 1);
  }

  const okBudgetMax = parseAdminBehaviorRuleUpdateForm(
    makeForm({ rule_key: "BUDGET_EXCEEDED", expected_version: "2", threshold: "1.25" }),
  );
  assert.equal(okBudgetMax.ok, true);

  const okPaceCorner = parseAdminBehaviorRuleUpdateForm(
    makeForm({
      rule_key: "HIGH_SPENDING_PACE",
      expected_version: "1",
      threshold_gap: "0.45",
      minimum_elapsed_ratio: "0.45",
    }),
  );
  assert.equal(okPaceCorner.ok, true);
  if (okPaceCorner.ok) {
    assert.equal(okPaceCorner.data.payload.is_active, false);
  }

  const okSpikeBounds = parseAdminBehaviorRuleUpdateForm(
    makeForm({
      rule_key: "CATEGORY_SPENDING_SPIKE",
      expected_version: "3",
      increase_threshold: "1.50",
      min_previous_daily_average: "100000",
      min_current_spending_days: "5",
      is_active: "on",
    }),
  );
  assert.equal(okSpikeBounds.ok, true);
  if (okSpikeBounds.ok) {
    assert.equal(okSpikeBounds.data.payload.is_active, true);
    assert.equal(okSpikeBounds.data.payload.parameters?.min_previous_daily_average, 100000);
    assert.equal(okSpikeBounds.data.payload.parameters?.min_current_spending_days, 5);
  }

  // Invalid cases
  const invalidForms = [
    { rule_key: "BUDGET_EXCEEDED", expected_version: "1", threshold: "0.99" },
    { rule_key: "BUDGET_EXCEEDED", expected_version: "1", threshold: "1.26" },
    { rule_key: "BUDGET_EXCEEDED", expected_version: "1", threshold: "1.10", is_active: "false" },
    { rule_key: "BUDGET_EXCEEDED", expected_version: "1", threshold: "1.10", severity: "WARNING" },
    { rule_key: "HIGH_SPENDING_PACE", expected_version: "1", threshold_gap: "0.09", minimum_elapsed_ratio: "0.20" },
    { rule_key: "HIGH_SPENDING_PACE", expected_version: "1", threshold_gap: "0.46", minimum_elapsed_ratio: "0.20" },
    { rule_key: "HIGH_SPENDING_PACE", expected_version: "1", threshold_gap: "0.20", minimum_elapsed_ratio: "0.14" },
    { rule_key: "HIGH_SPENDING_PACE", expected_version: "1", threshold_gap: "0.46", minimum_elapsed_ratio: "0.45" },
    { rule_key: "CATEGORY_SPENDING_SPIKE", expected_version: "1", increase_threshold: "0.14", min_previous_daily_average: "10000", min_current_spending_days: "2" },
    { rule_key: "CATEGORY_SPENDING_SPIKE", expected_version: "1", increase_threshold: "1.51", min_previous_daily_average: "10000", min_current_spending_days: "2" },
    { rule_key: "CATEGORY_SPENDING_SPIKE", expected_version: "1", increase_threshold: "0.30", min_previous_daily_average: "4999", min_current_spending_days: "2" },
    { rule_key: "CATEGORY_SPENDING_SPIKE", expected_version: "1", increase_threshold: "0.30", min_previous_daily_average: "10000.5", min_current_spending_days: "2" },
    { rule_key: "CATEGORY_SPENDING_SPIKE", expected_version: "1", increase_threshold: "0.30", min_previous_daily_average: "10000", min_current_spending_days: "1" },
    { rule_key: "CATEGORY_SPENDING_SPIKE", expected_version: "1", increase_threshold: "0.30", min_previous_daily_average: "10000", min_current_spending_days: "6" },
    { rule_key: "CATEGORY_SPENDING_SPIKE", expected_version: "1", increase_threshold: "0.30", min_previous_daily_average: "10000", min_current_spending_days: "2", window_days: "14" },
    { rule_key: "CATEGORY_SPENDING_SPIKE", expected_version: "1", increase_threshold: "0.30", min_previous_daily_average: "10000", min_current_spending_days: "2", min_confirmed_days: "4" },
  ];

  for (const raw of invalidForms) {
    const res = parseAdminBehaviorRuleUpdateForm(makeForm(raw));
    assert.equal(res.ok, false, `Expected failure for ${JSON.stringify(raw)}`);
  }
});

test("executeAdminUpdateBehaviorRule patches FastAPI with expected_version and handles 409 conflicts explicitly", async () => {
  let receivedBody = null;
  const okFetcher = async (url, init = {}) => {
    assert.equal(new URL(url).pathname, "/api/v1/admin/behavior-rules/HIGH_SPENDING_PACE");
    assert.equal(init.method, "PATCH");
    receivedBody = JSON.parse(init.body);
    return jsonResponse({
      success: true,
      message: "Behavior rule updated",
      data: {
        rule_key: "HIGH_SPENDING_PACE",
        parameters: { threshold_gap: 0.25, minimum_elapsed_ratio: 0.2, severity: "WARNING" },
        version: 2,
        is_active: false,
      },
    });
  };

  const form = new FormData();
  form.set("rule_key", "HIGH_SPENDING_PACE");
  form.set("expected_version", "1");
  form.set("threshold_gap", "0.25");
  form.set("minimum_elapsed_ratio", "0.20");

  const okRes = await executeAdminUpdateBehaviorRule(
    { authClient: makeAuthClient({ role: "admin" }), apiBaseUrl: "http://localhost:8000", fetcher: okFetcher },
    form,
  );
  assert.equal(okRes.ok, true);
  assert.deepEqual(receivedBody, {
    expected_version: 1,
    parameters: { threshold_gap: 0.25, minimum_elapsed_ratio: 0.2 },
    is_active: false,
  });
  if (okRes.ok) {
    assert.equal(okRes.data?.version, 2);
  }

  // HTTP 409 Conflict -> code === "CONFLICT" without silent overwrite
  const conflictFetcher = async () =>
    jsonResponse(
      {
        success: false,
        message: "Behavior rule was modified by another administrator",
        error_code: "CONFLICT",
      },
      409,
    );

  const conflictRes = await executeAdminUpdateBehaviorRule(
    { authClient: makeAuthClient({ role: "admin" }), apiBaseUrl: "http://localhost:8000", fetcher: conflictFetcher },
    form,
  );
  assert.equal(conflictRes.ok, false);
  if (!conflictRes.ok) {
    assert.equal(conflictRes.code, "CONFLICT");
    assert.match(conflictRes.error, /409|Konflik versi/i);
  }

  // Non-admin rejected before reaching FastAPI
  let called = 0;
  const userRes = await executeAdminUpdateBehaviorRule(
    {
      authClient: makeAuthClient({ role: "user", spoofUserMetaAdmin: true }),
      apiBaseUrl: "http://localhost:8000",
      fetcher: async () => {
        called += 1;
        throw new Error("should not call");
      },
    },
    form,
  );
  assert.equal(userRes.ok, false);
  if (!userRes.ok) {
    assert.equal(userRes.code, "FORBIDDEN");
  }
  assert.equal(called, 0);
});

test("WS-6 analytics schema guards reject cohort < 5 leaks and validate suppressed / unsuppressed envelopes", () => {
  assert.equal(
    isAdminAggregateListEnvelope({
      success: true,
      message: "ok",
      data: [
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
      meta: { has_suppressed_buckets: true, window: "LAST_30_DAYS" },
    }),
    true,
  );

  // Reject unsuppressed cohort_size < 5
  assert.equal(
    isAdminAggregateListEnvelope({
      success: true,
      message: "bad",
      data: [
        {
          metric: "total_accounts",
          value: 4,
          cohort_size: 4,
          suppressed: false,
          suppression_reason: null,
          window: "LAST_30_DAYS",
        },
      ],
      meta: { has_suppressed_buckets: false, window: "LAST_30_DAYS" },
    }),
    false,
  );

  // Reject suppressed item leaking non-null value
  assert.equal(
    isAdminAggregateListEnvelope({
      success: true,
      message: "bad",
      data: [
        {
          metric: "total_accounts",
          value: 2,
          cohort_size: null,
          suppressed: true,
          suppression_reason: "COHORT_BELOW_THRESHOLD",
        },
      ],
      meta: { has_suppressed_buckets: false, window: "LAST_30_DAYS" },
    }),
    false,
  );
});

test("WS-6 analytics API client, loader core, window parser, and HTTP 429 Retry-After formatting work end-to-end", async () => {
  assert.equal(parseAdminTimeWindow(undefined), "LAST_30_DAYS");
  assert.equal(parseAdminTimeWindow("LAST_7_DAYS"), "LAST_7_DAYS");
  assert.equal(parseAdminTimeWindow("all_time"), "ALL_TIME");
  assert.equal(parseAdminTimeWindow("LAST_90_DAYS"), "LAST_30_DAYS");
  assert.equal(ADMIN_TIME_WINDOW_OPTIONS.length, 3);
  assert.equal(formatAdminTimeWindowLabel("LAST_7_DAYS"), "7 Hari Terakhir");
  assert.match(getAnalyticsMetricMeta("total_accounts").label, /Total Akun/i);
  assert.match(
    formatSuppressionMeta("COMPLEMENTARY_SUPPRESSION").badgeLabel,
    /Supresi Komplementer/i,
  );

  const client = createServerFastApiClient(
    makeAuthClient({ role: "admin" }),
    "http://localhost:8000",
    async (url) => {
      const parsed = new URL(url);
      if (parsed.pathname === "/api/v1/admin/dashboard/overview") {
        return jsonResponse({
          success: true,
          message: "Aggregate overview retrieved",
          data: [
            {
              metric: "total_accounts",
              value: 6,
              cohort_size: 6,
              suppressed: false,
              suppression_reason: null,
              window: "LAST_7_DAYS",
            },
          ],
          meta: { has_suppressed_buckets: false, window: "LAST_7_DAYS" },
        });
      }
      if (parsed.pathname === "/api/v1/admin/dashboard/learning") {
        return new Response(
          JSON.stringify({
            success: false,
            message: "Rate limit exceeded. Please wait before retrying.",
            error_code: "RATE_LIMITED",
          }),
          {
            status: 429,
            headers: {
              "Content-Type": "application/json",
              "Retry-After": "42",
              "X-RateLimit-Limit": "20",
              "X-RateLimit-Remaining": "0",
            },
          },
        );
      }
      throw new Error(`Unexpected URL ${url}`);
    },
  );
  const api = createAdminApi(client);

  const loaded = await loadAdminAnalyticsDataCore(
    {
      getOverviewAnalytics: (w) => api.getOverviewAnalytics(w),
      getLearningAnalytics: (w) => api.getLearningAnalytics(w),
      formatError: formatAdminError,
    },
    "LAST_7_DAYS",
  );

  assert.equal(loaded.window, "LAST_7_DAYS");
  assert.equal(loaded.overviewError, null);
  assert.equal(loaded.overview.length, 1);
  assert.equal(loaded.overview[0].value, 6);
  assert.equal(loaded.learning.length, 0);
  assert.match(loaded.learningError ?? "", /42 detik/);
  assert.match(
    formatAdminError(new FastApiError(429, "RATE_LIMITED", "Rate limit", 15)),
    /15 detik/,
  );
});
