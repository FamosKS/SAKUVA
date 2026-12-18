import assert from "node:assert/strict";
import { existsSync, readdirSync, readFileSync } from "node:fs";
import { join, resolve } from "node:path";
import test from "node:test";

import { createPortalApi } from "../lib/portal/api.ts";
import { loadHealthCheckPageDataCore } from "../lib/portal/health-check-loader-core.ts";
import {
  getHealthCheckIndicatorStatusLabel,
  getHealthCheckReadinessMeta,
  resolveHealthCheckActionTarget,
} from "../lib/portal/health-check-view.ts";
import { isHealthCheckEnvelope } from "../schemas/financial.ts";

const frontendRoot = resolve(import.meta.dirname, "..");

const VALID_RESULT = {
  algorithm_version: "HEALTH_CHECK_V1",
  as_of_date: "2026-11-10",
  period_id: "11111111-1111-4111-8111-111111111111",
  period_name: "November 2026",
  evaluation_start_date: "2026-11-01",
  evaluation_end_date: "2026-11-10",
  readiness_status: "SUFFICIENT",
  confirmed_days: 8,
  elapsed_days: 10,
  detail_confirmed_days: 7,
  summary_confirmed_days: 1,
  unconfirmed_days: 2,
  overall_score: 82,
  score_band: "Kebiasaan Terjaga Baik",
  score_suppressed: false,
  has_limitation_banner: false,
  suppression_reason: null,
  summary_explanation: "Data lengkap.",
  indicators: [
    {
      key: "FINANCIAL_CONSISTENCY",
      title: "Konsistensi Pencatatan",
      status: "EVALUATED",
      score: 80,
      effective_weight: 0.2,
      metric_value: 80,
      metric_unit: "%",
      metric_label: "8 dari 10 hari",
      explanation: "Konsisten mencatat.",
      formula_basis: "confirmed_days / elapsed_days * 100",
      limitations: [],
    },
  ],
  limitations: ["Evaluasi berbasis periode SAKUVA."],
  recommendations: [
    {
      key: "FILL_DAYS",
      title: "Konfirmasi hari kosong",
      description: "Tandai hari tanpa pengeluaran.",
      action_target: "TRACKING",
      priority: "MEDIUM",
    },
  ],
};

test("isHealthCheckEnvelope validates authoritative schema strictly", () => {
  assert.equal(
    isHealthCheckEnvelope({
      success: true,
      message: "ok",
      data: VALID_RESULT,
    }),
    true,
  );
  assert.equal(
    isHealthCheckEnvelope({
      success: true,
      message: "ok",
      data: { ...VALID_RESULT, algorithm_version: "OLD_V0" },
    }),
    false,
  );
  assert.equal(
    isHealthCheckEnvelope({
      success: true,
      message: "ok",
      data: { ...VALID_RESULT, overall_score: 82.5 },
    }),
    false,
  );
  // Fail closed when score_suppressed contradicts overall_score or score_band
  assert.equal(
    isHealthCheckEnvelope({
      success: true,
      message: "ok",
      data: {
        ...VALID_RESULT,
        readiness_status: "INSUFFICIENT",
        score_suppressed: true,
        overall_score: 70,
        score_band: "Cukup Terarah",
      },
    }),
    false,
  );
  assert.equal(
    isHealthCheckEnvelope({
      success: true,
      message: "ok",
      data: {
        ...VALID_RESULT,
        readiness_status: "UNKNOWN",
        score_suppressed: false,
        overall_score: null,
        score_band: null,
      },
    }),
    false,
  );
  assert.equal(
    isHealthCheckEnvelope({
      success: true,
      message: "ok",
      data: { ...VALID_RESULT, score_band: "Skor Kredit Tinggi" },
    }),
    false,
  );
});

test("PortalApi.getHealthCheck forwards query params cleanly and validates response", async () => {
  const calls = [];
  const fakeClient = {
    async get(path, options) {
      calls.push({ path, options });
      return { success: true, message: "ok", data: VALID_RESULT };
    },
  };
  const api = createPortalApi(fakeClient);
  const res = await api.getHealthCheck({
    periodId: "11111111-1111-4111-8111-111111111111",
    asOfDate: "2026-11-10",
  });
  assert.equal(res.overall_score, 82);
  assert.equal(calls.length, 1);
  assert.equal(calls[0].path, "/api/v1/intelligence/health-check");
  assert.deepEqual(calls[0].options.query, {
    period_id: "11111111-1111-4111-8111-111111111111",
    as_of_date: "2026-11-10",
  });
  assert.equal(calls[0].options.validate, isHealthCheckEnvelope);
});

test("loadHealthCheckPageDataCore selects requested or active period and calls backend cleanly", async () => {
  const requested = [];
  const data = await loadHealthCheckPageDataCore(
    {
      async listPeriods() {
        return [
          {
            id: "11111111-1111-4111-8111-111111111111",
            name: "Nov",
            start_date: "2026-11-01",
            end_date: "2026-11-30",
            opening_balance: 500000,
            status: "ACTIVE",
          },
          {
            id: "22222222-2222-4222-8222-222222222222",
            name: "Okt",
            start_date: "2026-10-01",
            end_date: "2026-10-31",
            opening_balance: 400000,
            status: "CLOSED",
          },
        ];
      },
      async getHealthCheck(filters) {
        requested.push(filters);
        return VALID_RESULT;
      },
      formatError(err) {
        return String(err);
      },
    },
    "22222222-2222-4222-8222-222222222222",
  );
  assert.equal(data.selectedPeriod?.id, "22222222-2222-4222-8222-222222222222");
  assert.equal(requested[0]?.periodId, "22222222-2222-4222-8222-222222222222");
  assert.equal(data.loadError, null);
});

test("health-check-view helpers map readiness, indicators, and allowlisted targets only", () => {
  assert.equal(
    getHealthCheckReadinessMeta("LIMITED").badgeVariant,
    "accent",
  );
  assert.equal(
    getHealthCheckIndicatorStatusLabel("NOT_CONFIGURED"),
    "Belum Dikonfigurasi",
  );
  assert.deepEqual(resolveHealthCheckActionTarget("TRACKING", "p-1"), {
    href: "/tracking",
    label: "Buka Tracking Harian",
  });
  assert.deepEqual(resolveHealthCheckActionTarget("FORECAST", "p-1"), {
    href: "/forecast?period_id=p-1",
    label: "Buka Prediksi Saku",
  });
  assert.deepEqual(resolveHealthCheckActionTarget("WHAT_IF", "p-1"), {
    href: "/what-if?period_id=p-1",
    label: "Buka What If?",
  });
  assert.deepEqual(resolveHealthCheckActionTarget("SCENARIO_LAB", "p-1"), {
    href: "/what-if?period_id=p-1",
    label: "Buka What If?",
  });
  assert.equal(resolveHealthCheckActionTarget("NONE", "p-1"), null);
});

test("Health Check page, loader, and AppShell navigation preserve server-only and user-only boundaries", () => {
  const loaderSource = readFileSync(
    resolve(frontendRoot, "lib/portal/health-check-loader.ts"),
    "utf8",
  );
  const pageSource = readFileSync(
    resolve(frontendRoot, "app/(user)/health-check/page.tsx"),
    "utf8",
  );
  const appShellSource = readFileSync(
    resolve(frontendRoot, "components/app-shell.tsx"),
    "utf8",
  );

  assert.equal(loaderSource.includes('import "server-only"'), true);
  assert.equal(pageSource.includes('dynamic = "force-dynamic"'), true);
  assert.equal(pageSource.includes("requireOnboardingComplete"), true);
  assert.equal(
    appShellSource.includes('href: "/health-check"'),
    false,
    "Health Check remains a route but is no longer a primary sidebar destination",
  );

  function walkTs(dir) {
    const out = [];
    if (!existsSync(dir)) return out;
    for (const entry of readdirSync(dir, { withFileTypes: true })) {
      const p = join(dir, entry.name);
      if (entry.isDirectory()) out.push(...walkTs(p));
      else if (entry.name.endsWith(".ts") || entry.name.endsWith(".tsx")) out.push(p);
    }
    return out;
  }

  for (const filePath of [
    ...walkTs(resolve(frontendRoot, "app")),
    ...walkTs(resolve(frontendRoot, "components")),
  ]) {
    const src = readFileSync(filePath, "utf8");
    const first = src.split(/\r?\n/).map((l) => l.trim()).find((l) => l.length > 0);
    if (first === '"use client";' || first === "'use client';") {
      assert.equal(src.includes("health-check-loader"), false);
    }
  }
});
