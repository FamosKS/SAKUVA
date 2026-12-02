import { formatRupiah } from "../format/rupiah";
import type { PortalActionResult } from "./actions-core";
import type { Insight, Period } from "../../schemas/financial";

export type MetricRow = {
  label: string;
  value: string;
};

export type InsightActionOutcome = {
  redirectTo: "/login" | "/onboarding" | null;
  shouldRevalidate: boolean;
};

/**
 * Maximum finite Rupiah average that can be safely scaled by 100 into
 * integer hundredths without exceeding `Number.MAX_SAFE_INTEGER`.
 */
export const MAX_SAFE_DECIMAL_RUPIAH = Math.floor(
  Number.MAX_SAFE_INTEGER / 100,
);

export function formatSafeRupiah(value: unknown): string | null {
  if (typeof value === "number" && Number.isSafeInteger(value)) {
    return formatRupiah(value);
  }
  return null;
}

/**
 * Formats a finite, non-negative decimal Rupiah average for presentation.
 *
 * Rounding behavior: scales by 100 and applies `Math.round(value * 100)`
 * (half-up for non-negative values) to integer hundredths, then formats the
 * whole Rupiah part via integer-strict `formatRupiah()` and appends `,XX`
 * when hundredths are non-zero.
 *
 * Note: Backend `behavior_engine.py` already serializes `CATEGORY_SPENDING_SPIKE`
 * averages with Python `round(avg, 2)` (IEEE-754 round-half-to-even). This
 * formatter is presentation-only and does NOT assume JavaScript rounding is
 * universally identical to Python `round(avg, 2)` for arbitrary unrounded
 * inputs; backend 2-decimal values pass through cleanly while any higher-
 * precision input rounds deterministically half-up to 2 decimals. Negative,
 * non-finite, non-numeric, or out-of-range values fail closed to `null`.
 */
export function formatDecimalRupiahAverage(value: unknown): string | null {
  if (
    typeof value !== "number" ||
    !Number.isFinite(value) ||
    value < 0 ||
    value > MAX_SAFE_DECIMAL_RUPIAH
  ) {
    return null;
  }

  const scaledHundredths = Math.round(value * 100);
  if (!Number.isSafeInteger(scaledHundredths)) {
    return null;
  }

  const whole = Math.floor(scaledHundredths / 100);
  const hundredths = scaledHundredths % 100;
  const formattedWhole = formatRupiah(whole);
  if (hundredths === 0) {
    return formattedWhole;
  }

  return `${formattedWhole},${String(hundredths).padStart(2, "0")}`;
}

export function formatPercent(value: unknown): string | null {
  if (typeof value === "number" && Number.isFinite(value)) {
    const pct = (value * 100).toFixed(1).replace(".", ",");
    return `${pct}%`;
  }
  return null;
}

export function formatInteger(value: unknown, suffix?: string): string | null {
  if (typeof value === "number" && Number.isSafeInteger(value)) {
    return suffix ? `${value} ${suffix}` : String(value);
  }
  return null;
}

export function formatTimestamp(iso: string): string {
  const parsed = new Date(iso);
  if (Number.isNaN(parsed.getTime())) {
    return iso;
  }
  try {
    return (
      new Intl.DateTimeFormat("id-ID", {
        day: "numeric",
        month: "short",
        year: "numeric",
        hour: "2-digit",
        minute: "2-digit",
        timeZone: "Asia/Jakarta",
      }).format(parsed) + " WIB"
    );
  } catch {
    return iso;
  }
}

export function getResolvedRuleKey(insight: Insight): string {
  if (
    typeof insight.rule_key === "string" &&
    insight.rule_key.trim().length > 0
  ) {
    return insight.rule_key;
  }
  const snapshotKey = insight.metric_snapshot.rule_key;
  if (typeof snapshotKey === "string" && snapshotKey.trim().length > 0) {
    return snapshotKey;
  }
  return "BEHAVIOR_INSIGHT";
}

export function getResolvedRuleVersion(insight: Insight): number | null {
  if (
    typeof insight.rule_version === "number" &&
    Number.isSafeInteger(insight.rule_version)
  ) {
    return insight.rule_version;
  }
  const snapshotVersion = insight.metric_snapshot.rule_version;
  if (
    typeof snapshotVersion === "number" &&
    Number.isSafeInteger(snapshotVersion)
  ) {
    return snapshotVersion;
  }
  return null;
}

export function getResolvedRecommendation(insight: Insight): string {
  if (
    typeof insight.recommendation === "string" &&
    insight.recommendation.trim().length > 0
  ) {
    return insight.recommendation;
  }
  const snapshotRec = insight.metric_snapshot.recommendation;
  if (typeof snapshotRec === "string" && snapshotRec.trim().length > 0) {
    return snapshotRec;
  }
  return "Tinjau pola pengeluaran pada periode ini agar tetap selaras dengan rencanamu.";
}

export function getRuleTitle(ruleKey: string): string {
  switch (ruleKey) {
    case "BUDGET_EXCEEDED":
      return "Anggaran Terlampaui";
    case "HIGH_SPENDING_PACE":
      return "Laju Pengeluaran Tinggi";
    case "CATEGORY_SPENDING_SPIKE":
      return "Lonjakan Pengeluaran Kategori";
    default:
      return ruleKey;
  }
}

export function getSeverityMeta(severity: string): {
  variant: "destructive" | "accent" | "secondary";
  label: string;
} {
  switch (severity.toUpperCase()) {
    case "CRITICAL":
      return { variant: "destructive", label: "Perlu Perhatian Segera" };
    case "WARNING":
      return { variant: "accent", label: "Perlu Perhatian" };
    default:
      return { variant: "secondary", label: severity || "Informasi" };
  }
}

export function getStatusMeta(status: Insight["status"]): {
  variant: "default" | "secondary" | "outline";
  label: string;
} {
  switch (status) {
    case "ACTIVE":
      return { variant: "default", label: "Aktif" };
    case "RESOLVED":
      return { variant: "secondary", label: "Selesai" };
    case "DISMISSED":
      return { variant: "outline", label: "Diabaikan" };
  }
}

export function getScopeLabel(snapshot: Record<string, unknown>): string | null {
  const scope = snapshot.scope;
  const categoryName = snapshot.category_name;
  if (typeof categoryName === "string" && categoryName.trim().length > 0) {
    return `Kategori: ${categoryName.trim()}`;
  }
  if (scope === "TOTAL") {
    return "Cakupan: Total Periode";
  }
  if (scope === "CATEGORY") {
    return "Cakupan: Kategori";
  }
  return null;
}

export function getPeriodRangeLabel(
  snapshot: Record<string, unknown>,
  fallbackPeriod: Period | null,
): string {
  const start = snapshot.period_start;
  const end = snapshot.period_end;
  if (typeof start === "string" && typeof end === "string") {
    return `${start} s.d. ${end}`;
  }
  if (fallbackPeriod) {
    return `${fallbackPeriod.name} (${fallbackPeriod.start_date} s.d. ${fallbackPeriod.end_date})`;
  }
  return "Periode terpilih";
}

export function extractMetricRows(insight: Insight): MetricRow[] {
  const s = insight.metric_snapshot;
  const ruleKey = getResolvedRuleKey(insight);
  const rows: MetricRow[] = [];

  if (ruleKey === "BUDGET_EXCEEDED") {
    const actual = formatSafeRupiah(s.actual_spending);
    const budget = formatSafeRupiah(s.budget_amount);
    const utilization = formatPercent(s.utilization);
    const threshold = formatPercent(s.threshold);

    if (actual) rows.push({ label: "Pengeluaran aktual", value: actual });
    if (budget) rows.push({ label: "Batas anggaran", value: budget });
    if (utilization) {
      rows.push({ label: "Pemakaian anggaran", value: utilization });
    }
    if (threshold) {
      rows.push({ label: "Ambang aturan", value: `>= ${threshold}` });
    }
  } else if (ruleKey === "HIGH_SPENDING_PACE") {
    const actual = formatSafeRupiah(s.actual_spending);
    const budget = formatSafeRupiah(s.budget_amount);
    const spendingRatio = formatPercent(s.spending_ratio);
    const timeRatio = formatPercent(s.time_ratio);
    const paceGap = formatPercent(s.pace_gap);
    const thresholdGap = formatPercent(s.threshold_gap);
    const elapsedDays = formatInteger(s.elapsed_days);
    const totalDays = formatInteger(s.total_days);

    if (actual && budget) {
      rows.push({
        label: "Pengeluaran / Anggaran",
        value: `${actual} / ${budget}`,
      });
    } else {
      if (actual) rows.push({ label: "Pengeluaran aktual", value: actual });
      if (budget) rows.push({ label: "Batas anggaran", value: budget });
    }
    if (spendingRatio) {
      rows.push({ label: "Proporsi anggaran terpakai", value: spendingRatio });
    }
    if (timeRatio) {
      const daysDetail =
        elapsedDays && totalDays ? ` (${elapsedDays}/${totalDays} hari)` : "";
      rows.push({
        label: "Proporsi waktu berjalan",
        value: `${timeRatio}${daysDetail}`,
      });
    }
    if (paceGap) rows.push({ label: "Selisih laju", value: `+${paceGap}` });
    if (thresholdGap) {
      rows.push({ label: "Ambang selisih laju", value: `>= ${thresholdGap}` });
    }
  } else if (ruleKey === "CATEGORY_SPENDING_SPIKE") {
    const currentAvg = formatDecimalRupiahAverage(s.current_daily_average);
    const prevAvg = formatDecimalRupiahAverage(s.previous_daily_average);
    const relIncrease = formatPercent(s.relative_increase);
    const threshold = formatPercent(s.increase_threshold);
    const curDays = formatInteger(s.current_confirmed_days);
    const prevDays = formatInteger(s.previous_confirmed_days);
    const spendingDays = formatInteger(s.current_spending_days, "hari");

    if (currentAvg) {
      rows.push({
        label: "Rata-rata harian (7 hari terakhir)",
        value: currentAvg,
      });
    }
    if (prevAvg) {
      rows.push({
        label: "Rata-rata harian (7 hari sebelumnya)",
        value: prevAvg,
      });
    }
    if (relIncrease) {
      rows.push({ label: "Kenaikan relatif", value: `+${relIncrease}` });
    }
    if (threshold) {
      rows.push({ label: "Ambang lonjakan", value: `>= ${threshold}` });
    }
    if (curDays && prevDays) {
      rows.push({
        label: "Hari terkonfirmasi (kini / lalu)",
        value: `${curDays}/7 & ${prevDays}/7 hari`,
      });
    }
    if (spendingDays) {
      rows.push({ label: "Hari aktif belanja kategori", value: spendingDays });
    }
  }

  return rows;
}

export function partitionInsights(insights: readonly Insight[]): {
  activeInsights: Insight[];
  historyInsights: Insight[];
} {
  const activeInsights: Insight[] = [];
  const historyInsights: Insight[] = [];

  for (const item of insights) {
    if (item.status === "ACTIVE") {
      activeInsights.push(item);
    } else {
      historyInsights.push(item);
    }
  }

  return { activeInsights, historyInsights };
}

/**
 * Pure decision helper mapping a `PortalActionResult` onto redirect and
 * cache-revalidation intents. Actual `redirect()` and `revalidatePath()`
 * invocations remain strictly inside Next.js `"use server"` actions.
 */
export function resolveInsightActionOutcome<T>(
  result: PortalActionResult<T>,
): InsightActionOutcome {
  if (!result.ok) {
    if (result.code === "UNAUTHENTICATED") {
      return { redirectTo: "/login", shouldRevalidate: false };
    }
    if (result.code === "CONSENT_REQUIRED") {
      return { redirectTo: "/onboarding", shouldRevalidate: false };
    }
    return { redirectTo: null, shouldRevalidate: false };
  }

  return { redirectTo: null, shouldRevalidate: true };
}
