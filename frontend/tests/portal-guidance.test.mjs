import assert from "node:assert/strict";
import test from "node:test";

import { FastApiError } from "../lib/api/client.ts";
import { executeRecordLearningProgress } from "../lib/portal/actions-core.ts";
import { parseLearningProgressForm } from "../lib/portal/forms.ts";
import { loadGuidancePageDataCore } from "../lib/portal/guidance-loader-core.ts";
import {
  buildGuidanceHref,
  getCompletionStatusMeta,
  getContextMeta,
  resolveActionTarget,
  resolveGuidanceActionOutcome,
  summarizeLearningProgress,
} from "../lib/portal/guidance-view.ts";
import {
  isContextualGuidanceListEnvelope,
  isLearningModuleListEnvelope,
  isLearningProgressEnvelope,
  isLessonDetailEnvelope,
} from "../schemas/financial.ts";

const USER_ID = "10000000-0000-4000-8000-000000000001";
const PERIOD_ID = "22222222-2222-4222-8222-222222222222";
const MODULE_ID = "90000000-0000-4000-8000-000000000001";
const LESSON_ID = "a0000000-0000-4000-8000-000000000001";

function makeJsonResponse(body, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

function makeAuthClient(userId = USER_ID) {
  return {
    auth: {
      async getUser() {
        return {
          data: {
            user: userId
              ? { id: userId, app_metadata: { role: "user" } }
              : null,
          },
          error: null,
        };
      },
      async getSession() {
        return {
          data: {
            session: userId ? { access_token: "synthetic-jwt-token" } : null,
          },
          error: null,
        };
      },
      async getClaims(accessToken) {
        if (!userId || !accessToken) {
          return { data: null, error: new Error("invalid token") };
        }
        return {
          data: { claims: { sub: userId, app_metadata: { role: "user" } } },
          error: null,
        };
      },
    },
  };
}

test("F5-01 runtime guards accept valid contracts and reject quizzes, applied status, and unlisted action targets", () => {
  assert.equal(
    isLearningModuleListEnvelope({
      success: true,
      message: "ok",
      data: [
        {
          id: MODULE_ID,
          title: "Dasar Mengatur Uang Saku",
          description: "Panduan praktis.",
          is_published: true,
          created_at: "2026-11-20T08:00:00+00:00",
        },
      ],
    }),
    true,
  );

  const validLesson = {
    id: LESSON_ID,
    module_id: MODULE_ID,
    title: "Menata Anggaran",
    content: "Langkah praktis.",
    sequence_number: 1,
    action_target: "BUDGETS",
    context_mappings: [
      { context_type: "BEHAVIOR_RULE", context_key: "BUDGET_EXCEEDED" },
    ],
  };
  assert.equal(
    isLessonDetailEnvelope({ success: true, message: "ok", data: validLesson }),
    true,
  );
  // Reject quiz_questions field
  assert.equal(
    isLessonDetailEnvelope({
      success: true,
      message: "ok",
      data: { ...validLesson, quiz_questions: [] },
    }),
    false,
  );
  // Reject external URL action_target
  assert.equal(
    isLessonDetailEnvelope({
      success: true,
      message: "ok",
      data: { ...validLesson, action_target: "https://example.invalid" },
    }),
    false,
  );

  // Progress strictly allows 'read' | 'completed' (C-05)
  assert.equal(
    isLearningProgressEnvelope({
      success: true,
      message: "ok",
      data: {
        lesson_id: LESSON_ID,
        completion_status: "read",
        completed_at: null,
      },
    }),
    true,
  );
  assert.equal(
    isLearningProgressEnvelope({
      success: true,
      message: "ok",
      data: {
        lesson_id: LESSON_ID,
        completion_status: "applied",
        completed_at: null,
      },
    }),
    false,
  );

  assert.equal(
    isContextualGuidanceListEnvelope({
      success: true,
      message: "ok",
      data: [
        {
          lesson_id: LESSON_ID,
          module_id: MODULE_ID,
          title: "Menata Anggaran",
          summary: "Ringkasan panduan.",
          matched_context: {
            context_type: "BEHAVIOR_RULE",
            context_key: "BUDGET_EXCEEDED",
            reason: "Pengeluaran telah melewati batas anggaran.",
          },
          action_target: "BUDGETS",
          completion_status: null,
        },
      ],
    }),
    true,
  );
});

test("resolveActionTarget only resolves allowlisted internal routes and returns null for NONE or unknown values", () => {
  assert.equal(resolveActionTarget("BUDGETS")?.href, "/budgets");
  assert.equal(resolveActionTarget("TRACKING")?.href, "/tracking");
  assert.equal(resolveActionTarget("TRANSACTIONS")?.href, "/transactions");
  assert.equal(resolveActionTarget("FORECAST")?.href, "/forecast");
  assert.equal(resolveActionTarget("INSIGHTS")?.href, "/insights");
  assert.equal(resolveActionTarget("NONE"), null);
  assert.equal(resolveActionTarget("https://evil.invalid"), null);
  assert.equal(resolveActionTarget("../admin"), null);
});

test("guidance-view helpers summarize progress, badges, hrefs, and action outcomes", () => {
  assert.equal(
    buildGuidanceHref({ periodId: PERIOD_ID, lessonId: LESSON_ID }),
    `/guidance?period_id=${PERIOD_ID}&lesson=${LESSON_ID}`,
  );
  assert.equal(getContextMeta("BEHAVIOR_RULE", "BUDGET_EXCEEDED").sourceLabel, "Ritme Saku");
  assert.equal(getContextMeta("FORECAST_QUALITY", "INSUFFICIENT").sourceLabel, "Prediksi Saku");
  assert.equal(getCompletionStatusMeta("completed").label, "Selesai dipelajari");
  assert.equal(getCompletionStatusMeta("read").label, "Sudah dibaca");
  assert.equal(getCompletionStatusMeta(null).label, "Belum dibaca");

  const summary = summarizeLearningProgress([
    { lesson_id: LESSON_ID, completion_status: "completed", completed_at: "2026-11-24T12:00:00Z" },
    { lesson_id: "a0000000-0000-4000-8000-000000000002", completion_status: "read", completed_at: null },
  ]);
  assert.equal(summary.completedCount, 1);
  assert.equal(summary.readCount, 1);
  assert.equal(summary.statusByLessonId.get(LESSON_ID), "completed");

  assert.deepEqual(
    resolveGuidanceActionOutcome({ ok: true, message: "ok" }),
    { redirectTo: null, shouldRevalidate: true },
  );
  assert.deepEqual(
    resolveGuidanceActionOutcome({
      ok: false,
      code: "CONSENT_REQUIRED",
      error: "err",
      redirectTo: "/onboarding",
    }),
    { redirectTo: "/onboarding", shouldRevalidate: false },
  );
});

test("parseLearningProgressForm enforces UUID and strict read/completed allowlist", () => {
  const okForm = new FormData();
  okForm.set("lesson_id", LESSON_ID);
  okForm.set("completion_status", "read");
  const okParsed = parseLearningProgressForm(okForm);
  assert.equal(okParsed.ok, true);
  if (okParsed.ok) {
    assert.equal(okParsed.data.lessonId, LESSON_ID);
    assert.equal(okParsed.data.payload.completion_status, "read");
  }

  const appliedForm = new FormData();
  appliedForm.set("lesson_id", LESSON_ID);
  appliedForm.set("completion_status", "applied");
  const appliedParsed = parseLearningProgressForm(appliedForm);
  assert.equal(appliedParsed.ok, false);

  const badIdForm = new FormData();
  badIdForm.set("lesson_id", "not-a-uuid");
  badIdForm.set("completion_status", "completed");
  assert.equal(parseLearningProgressForm(badIdForm).ok, false);
});

test("executeRecordLearningProgress enforces consent gate and posts read/completed to FastAPI", async () => {
  const calls = [];
  const fetcher = async (url, init = {}) => {
    const pathname = new URL(url).pathname;
    calls.push({ method: init.method ?? "GET", pathname, body: init.body });

    if (pathname === "/api/v1/profile") {
      return makeJsonResponse({
        success: true,
        message: "ok",
        data: {
          id: USER_ID,
          display_name: "Ari",
          education_level: "SMA/SMK",
          age_group: "19-20",
          created_at: "2026-11-01T00:00:00Z",
        },
      });
    }
    if (pathname === "/api/v1/consents") {
      return makeJsonResponse({
        success: true,
        message: "ok",
        data: [
          {
            id: "c0000000-0000-4000-8000-000000000001",
            consent_type: "privacy_notice",
            status: "accepted",
            policy_version: "1.0",
            recorded_at: "2026-11-01T00:00:00Z",
          },
        ],
      });
    }
    if (pathname === `/api/v1/learning/lessons/${LESSON_ID}/complete`) {
      return makeJsonResponse({
        success: true,
        message: "Learning progress recorded",
        data: {
          lesson_id: LESSON_ID,
          completion_status: "completed",
          completed_at: "2026-11-24T12:00:00+00:00",
        },
      });
    }
    throw new Error(`Unexpected call: ${pathname}`);
  };

  const formData = new FormData();
  formData.set("lesson_id", LESSON_ID);
  formData.set("completion_status", "completed");

  const result = await executeRecordLearningProgress(
    {
      authClient: makeAuthClient(),
      apiBaseUrl: "http://localhost:8000",
      fetcher,
    },
    formData,
  );

  assert.equal(result.ok, true);
  if (result.ok) {
    assert.equal(result.data?.completion_status, "completed");
  }
  const postCall = calls.find((c) => c.method === "POST");
  assert.equal(postCall?.pathname, `/api/v1/learning/lessons/${LESSON_ID}/complete`);
  assert.equal(postCall?.body, JSON.stringify({ completion_status: "completed" }));
});

test("loadGuidancePageDataCore handles 404 lesson cleanly and propagates genuine API errors", async () => {
  const notFoundResult = await loadGuidancePageDataCore(
    {
      async listPeriods() {
        return [
          {
            id: PERIOD_ID,
            name: "Nov 2026",
            start_date: "2026-11-01",
            end_date: "2026-11-30",
            opening_balance: 500000,
            status: "ACTIVE",
          },
        ];
      },
      async listLearningModules() {
        return [];
      },
      async getContextualGuidance() {
        return [];
      },
      async listLearningProgress() {
        return [];
      },
      async getLearningLesson() {
        throw new FastApiError(404, "NOT_FOUND", "Lesson not found");
      },
      isNotFoundError(error) {
        return error instanceof FastApiError && error.status === 404;
      },
      formatError() {
        return "Gagal memuat";
      },
    },
    PERIOD_ID,
    LESSON_ID,
  );

  assert.equal(notFoundResult.loadError, null);
  assert.equal(notFoundResult.lessonNotFound, true);
  assert.equal(notFoundResult.selectedLesson, null);

  const errorResult = await loadGuidancePageDataCore(
    {
      async listPeriods() {
        throw new Error("boom");
      },
      async listLearningModules() {
        return [];
      },
      async getContextualGuidance() {
        return [];
      },
      async listLearningProgress() {
        return [];
      },
      async getLearningLesson() {
        throw new Error("should not be called");
      },
      isNotFoundError() {
        return false;
      },
      formatError() {
        return "Terjadi kendala saat memuat panduan.";
      },
    },
    undefined,
    undefined,
  );
  assert.equal(errorResult.loadError, "Terjadi kendala saat memuat panduan.");
});
