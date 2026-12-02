"use client";

import { useActionState } from "react";
import Link from "next/link";
import { Lock, RefreshCw, Save, ShieldCheck } from "lucide-react";

import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import type { AdminActionResult } from "@/lib/admin/actions-core";
import {
  getBehaviorRuleMeta,
  getRuleParameterRows,
} from "@/lib/admin/admin-view";
import { P5_D06_BOUNDS } from "@/lib/admin/forms";
import type { AdminBehaviorRule } from "@/schemas/admin";

export type UpdateBehaviorRuleAction = (
  prevState: AdminActionResult<AdminBehaviorRule> | null,
  formData: FormData,
) => Promise<AdminActionResult<AdminBehaviorRule>>;

type AdminRulesViewerProps = {
  rules: AdminBehaviorRule[];
  loadError: string | null;
  updateRuleAction?: UpdateBehaviorRuleAction;
};

function numericParam(
  params: Record<string, unknown>,
  key: string,
  fallback: number,
): string {
  const raw = params[key];
  if (typeof raw === "number" && Number.isFinite(raw)) {
    return String(raw);
  }
  return String(fallback);
}

function stringParam(
  params: Record<string, unknown>,
  key: string,
  fallback: string,
): string {
  const raw = params[key];
  if (typeof raw === "string" && raw.trim()) {
    return raw.trim();
  }
  return fallback;
}

function RuleGovernanceCard({
  rule,
  updateRuleAction,
}: {
  rule: AdminBehaviorRule;
  updateRuleAction?: UpdateBehaviorRuleAction;
}) {
  const [state, formAction, isPending] = useActionState<
    AdminActionResult<AdminBehaviorRule> | null,
    FormData
  >(
    updateRuleAction ??
      (async () => ({
        ok: false,
        code: "API_ERROR",
        error: "Aksi pembaruan aturan tidak tersedia.",
      })),
    null,
  );

  const effectiveRule = state?.ok && state.data ? state.data : rule;
  const meta = getBehaviorRuleMeta(effectiveRule.rule_key);
  const paramRows = getRuleParameterRows(effectiveRule);
  const isBudgetExceeded = effectiveRule.rule_key === "BUDGET_EXCEEDED";
  const isHighPace = effectiveRule.rule_key === "HIGH_SPENDING_PACE";
  const isCategorySpike = effectiveRule.rule_key === "CATEGORY_SPENDING_SPIKE";
  const isEditableRule = isBudgetExceeded || isHighPace || isCategorySpike;

  const severityValue = stringParam(
    effectiveRule.parameters,
    "severity",
    isBudgetExceeded ? "CRITICAL" : "WARNING",
  );

  return (
    <article className="flex flex-col gap-4 rounded-xl border border-border bg-card p-5 shadow-xs">
      <div className="flex flex-wrap items-start justify-between gap-2 border-b border-border pb-3">
        <div className="flex flex-col gap-1">
          <div className="flex flex-wrap items-center gap-2">
            <ShieldCheck
              className="h-4 w-4 text-sakuva-forest"
              aria-hidden="true"
            />
            <h2 className="text-lg font-semibold text-sakuva-dark">
              {meta.title}
            </h2>
            <Badge variant={effectiveRule.is_active ? "default" : "outline"}>
              {effectiveRule.is_active ? "Aktif" : "Nonaktif"}
            </Badge>
            <Badge variant="secondary">Versi v{effectiveRule.version}</Badge>
            <Badge variant="outline">
              <Lock className="mr-1 h-3 w-3" aria-hidden="true" />
              Severity: {severityValue}
            </Badge>
          </div>
          <p className="font-mono text-xs text-muted-foreground">
            Kunci aturan: {effectiveRule.rule_key}
          </p>
        </div>
      </div>

      <p className="text-sm leading-relaxed text-foreground">{meta.purpose}</p>

      <div className="flex flex-col gap-2 rounded-lg bg-muted/40 p-4">
        <h3 className="text-xs font-semibold uppercase tracking-wide text-muted-foreground">
          Nilai Parameter Saat Ini
        </h3>
        {paramRows.length === 0 ? (
          <p className="text-xs text-muted-foreground">
            Tidak ada parameter tambahan.
          </p>
        ) : (
          <dl className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-3">
            {paramRows.map((row) => (
              <div
                key={row.key}
                className="flex flex-col gap-0.5 rounded-md border border-border bg-card p-3"
              >
                <dt className="font-mono text-xs font-medium text-muted-foreground">
                  {row.key}
                </dt>
                <dd className="text-sm font-bold text-sakuva-dark">
                  {row.value}
                </dd>
                {row.note ? (
                  <p className="text-xs leading-relaxed text-muted-foreground">
                    {row.note}
                  </p>
                ) : null}
              </div>
            ))}
          </dl>
        )}
      </div>

      {updateRuleAction && isEditableRule ? (
        <form
          key={`${effectiveRule.rule_key}-v${effectiveRule.version}-${effectiveRule.is_active}`}
          action={formAction}
          noValidate
          className="flex flex-col gap-4 rounded-lg border border-border bg-card p-4"
        >
          <input type="hidden" name="rule_key" value={effectiveRule.rule_key} />
          <input
            type="hidden"
            name="expected_version"
            value={String(effectiveRule.version)}
          />

          <div className="flex flex-wrap items-center justify-between gap-2">
            <h3 className="text-sm font-semibold text-sakuva-dark">
              Pengaturan Parameter Resmi (P5-D06)
            </h3>
            <span className="font-mono text-xs text-muted-foreground">
              expected_version = {effectiveRule.version}
            </span>
          </div>

          {state?.ok ? (
            <Alert variant="info" role="status">
              <AlertTitle>Perubahan Tersimpan</AlertTitle>
              <AlertDescription>{state.message}</AlertDescription>
            </Alert>
          ) : null}

          {state && !state.ok && state.code === "CONFLICT" ? (
            <Alert variant="warning" role="alert">
              <AlertTitle>Konflik Versi Terdeteksi (HTTP 409)</AlertTitle>
              <AlertDescription className="flex flex-wrap items-center justify-between gap-3">
                <span>{state.error}</span>
                <Link
                  href="/admin/rules"
                  prefetch={false}
                  className="inline-flex min-h-11 items-center gap-1.5 rounded-lg border border-amber-500/50 bg-card px-3 py-2 text-xs font-semibold text-sakuva-dark no-underline hover:bg-muted"
                >
                  <RefreshCw className="h-3.5 w-3.5" aria-hidden="true" />
                  Muat Ulang Versi Terbaru
                </Link>
              </AlertDescription>
            </Alert>
          ) : null}

          {state && !state.ok && state.code !== "CONFLICT" ? (
            <Alert variant="destructive" role="alert">
              <AlertTitle>Validasi atau Penyimpanan Gagal</AlertTitle>
              <AlertDescription>{state.error}</AlertDescription>
            </Alert>
          ) : null}

          {isBudgetExceeded ? (
            <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
              <div className="flex flex-col gap-1.5">
                <Label htmlFor="budget-exceeded-threshold">
                  Ambang Anggaran (threshold)
                </Label>
                <Input
                  id="budget-exceeded-threshold"
                  name="threshold"
                  type="number"
                  step={P5_D06_BOUNDS.BUDGET_EXCEEDED.threshold.step}
                  min={P5_D06_BOUNDS.BUDGET_EXCEEDED.threshold.min}
                  max={P5_D06_BOUNDS.BUDGET_EXCEEDED.threshold.max}
                  defaultValue={numericParam(
                    effectiveRule.parameters,
                    "threshold",
                    P5_D06_BOUNDS.BUDGET_EXCEEDED.threshold.defaultValue,
                  )}
                  required
                  className="min-h-11"
                />
                <p className="text-xs text-muted-foreground">
                  Rentang disetujui: 1.00–1.25 (default 1.00 = 100% anggaran).
                </p>
              </div>

              <div className="flex flex-col justify-center gap-1.5 rounded-lg border border-border bg-muted/40 p-3">
                <div className="flex items-center gap-1.5 text-xs font-semibold text-sakuva-dark">
                  <Lock className="h-3.5 w-3.5 text-sakuva-forest" aria-hidden="true" />
                  Status Aktivasi Permanen
                </div>
                <p className="text-xs leading-relaxed text-muted-foreground">
                  Aturan BUDGET_EXCEEDED wajib selalu aktif (`is_active = true`)
                  dan severity terkunci pada `CRITICAL`.
                </p>
              </div>
            </div>
          ) : null}

          {isHighPace ? (
            <div className="flex flex-col gap-4">
              <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
                <div className="flex flex-col gap-1.5">
                  <Label htmlFor="high-pace-threshold-gap">
                    Selisih Laju Minimum (threshold_gap)
                  </Label>
                  <Input
                    id="high-pace-threshold-gap"
                    name="threshold_gap"
                    type="number"
                    step={P5_D06_BOUNDS.HIGH_SPENDING_PACE.threshold_gap.step}
                    min={P5_D06_BOUNDS.HIGH_SPENDING_PACE.threshold_gap.min}
                    max={P5_D06_BOUNDS.HIGH_SPENDING_PACE.threshold_gap.max}
                    defaultValue={numericParam(
                      effectiveRule.parameters,
                      "threshold_gap",
                      P5_D06_BOUNDS.HIGH_SPENDING_PACE.threshold_gap.defaultValue,
                    )}
                    required
                    className="min-h-11"
                  />
                  <p className="text-xs text-muted-foreground">
                    Rentang disetujui: 0.10–0.45 (default 0.20).
                  </p>
                </div>

                <div className="flex flex-col gap-1.5">
                  <Label htmlFor="high-pace-min-elapsed">
                    Rasio Waktu Minimum (minimum_elapsed_ratio)
                  </Label>
                  <Input
                    id="high-pace-min-elapsed"
                    name="minimum_elapsed_ratio"
                    type="number"
                    step={
                      P5_D06_BOUNDS.HIGH_SPENDING_PACE.minimum_elapsed_ratio.step
                    }
                    min={
                      P5_D06_BOUNDS.HIGH_SPENDING_PACE.minimum_elapsed_ratio.min
                    }
                    max={
                      P5_D06_BOUNDS.HIGH_SPENDING_PACE.minimum_elapsed_ratio.max
                    }
                    defaultValue={numericParam(
                      effectiveRule.parameters,
                      "minimum_elapsed_ratio",
                      P5_D06_BOUNDS.HIGH_SPENDING_PACE.minimum_elapsed_ratio
                        .defaultValue,
                    )}
                    required
                    className="min-h-11"
                  />
                  <p className="text-xs text-muted-foreground">
                    Rentang disetujui: 0.15–0.45 (default 0.20; mencegah noise
                    hari pertama). Jumlah keduanya wajib &le; 0.90.
                  </p>
                </div>
              </div>

              <label className="inline-flex min-h-11 cursor-pointer items-center gap-2.5 text-sm font-medium text-sakuva-dark">
                <input
                  type="checkbox"
                  name="is_active"
                  defaultChecked={effectiveRule.is_active}
                  className="h-4 w-4 rounded border-border accent-sakuva-forest"
                />
                <span>Aktifkan aturan HIGH_SPENDING_PACE</span>
              </label>
            </div>
          ) : null}

          {isCategorySpike ? (
            <div className="flex flex-col gap-4">
              <div className="grid grid-cols-1 gap-4 sm:grid-cols-3">
                <div className="flex flex-col gap-1.5">
                  <Label htmlFor="spike-increase-threshold">
                    Ambang Lonjakan (increase_threshold)
                  </Label>
                  <Input
                    id="spike-increase-threshold"
                    name="increase_threshold"
                    type="number"
                    step={
                      P5_D06_BOUNDS.CATEGORY_SPENDING_SPIKE.increase_threshold
                        .step
                    }
                    min={
                      P5_D06_BOUNDS.CATEGORY_SPENDING_SPIKE.increase_threshold
                        .min
                    }
                    max={
                      P5_D06_BOUNDS.CATEGORY_SPENDING_SPIKE.increase_threshold
                        .max
                    }
                    defaultValue={numericParam(
                      effectiveRule.parameters,
                      "increase_threshold",
                      P5_D06_BOUNDS.CATEGORY_SPENDING_SPIKE.increase_threshold
                        .defaultValue,
                    )}
                    required
                    className="min-h-11"
                  />
                  <p className="text-xs text-muted-foreground">
                    Rentang disetujui: 0.15–1.50 (default 0.30 = +30%).
                  </p>
                </div>

                <div className="flex flex-col gap-1.5">
                  <Label htmlFor="spike-min-prev-avg">
                    Baseline Harian Min. (Rp)
                  </Label>
                  <Input
                    id="spike-min-prev-avg"
                    name="min_previous_daily_average"
                    type="number"
                    step={
                      P5_D06_BOUNDS.CATEGORY_SPENDING_SPIKE
                        .min_previous_daily_average.step
                    }
                    min={
                      P5_D06_BOUNDS.CATEGORY_SPENDING_SPIKE
                        .min_previous_daily_average.min
                    }
                    max={
                      P5_D06_BOUNDS.CATEGORY_SPENDING_SPIKE
                        .min_previous_daily_average.max
                    }
                    defaultValue={numericParam(
                      effectiveRule.parameters,
                      "min_previous_daily_average",
                      P5_D06_BOUNDS.CATEGORY_SPENDING_SPIKE
                        .min_previous_daily_average.defaultValue,
                    )}
                    required
                    className="min-h-11"
                  />
                  <p className="text-xs text-muted-foreground">
                    Bilangan bulat Rupiah: 5000–100000 (default 10000).
                  </p>
                </div>

                <div className="flex flex-col gap-1.5">
                  <Label htmlFor="spike-min-days">
                    Hari Transaksi Min. (min_current_spending_days)
                  </Label>
                  <Input
                    id="spike-min-days"
                    name="min_current_spending_days"
                    type="number"
                    step={
                      P5_D06_BOUNDS.CATEGORY_SPENDING_SPIKE
                        .min_current_spending_days.step
                    }
                    min={
                      P5_D06_BOUNDS.CATEGORY_SPENDING_SPIKE
                        .min_current_spending_days.min
                    }
                    max={
                      P5_D06_BOUNDS.CATEGORY_SPENDING_SPIKE
                        .min_current_spending_days.max
                    }
                    defaultValue={numericParam(
                      effectiveRule.parameters,
                      "min_current_spending_days",
                      P5_D06_BOUNDS.CATEGORY_SPENDING_SPIKE
                        .min_current_spending_days.defaultValue,
                    )}
                    required
                    className="min-h-11"
                  />
                  <p className="text-xs text-muted-foreground">
                    Bilangan bulat: 2–5 hari (default 2).
                  </p>
                </div>
              </div>

              <div className="flex flex-wrap items-center gap-2 rounded-lg bg-muted/40 p-3 text-xs text-muted-foreground">
                <Lock className="h-3.5 w-3.5 text-sakuva-forest" aria-hidden="true" />
                <span>
                  Field struktural terkunci (baca-saja):{" "}
                  <strong className="font-mono text-sakuva-dark">
                    window_days = 7
                  </strong>
                  ,{" "}
                  <strong className="font-mono text-sakuva-dark">
                    min_confirmed_days = 5
                  </strong>
                  ,{" "}
                  <strong className="font-mono text-sakuva-dark">
                    severity = WARNING
                  </strong>
                  .
                </span>
              </div>

              <label className="inline-flex min-h-11 cursor-pointer items-center gap-2.5 text-sm font-medium text-sakuva-dark">
                <input
                  type="checkbox"
                  name="is_active"
                  defaultChecked={effectiveRule.is_active}
                  className="h-4 w-4 rounded border-border accent-sakuva-forest"
                />
                <span>Aktifkan aturan CATEGORY_SPENDING_SPIKE</span>
              </label>
            </div>
          ) : null}

          <div className="flex flex-wrap items-center justify-between gap-3 border-t border-border pt-3">
            <p className="text-xs text-muted-foreground">
              Setiap penyimpanan diverifikasi oleh PostgreSQL, menaikkan versi
              aturan secara atomik, dan dicatat di log audit immutable.
            </p>
            <Button
              type="submit"
              disabled={isPending}
              className="min-h-11 gap-1.5"
            >
              <Save className="h-4 w-4" aria-hidden="true" />
              {isPending
                ? "Menyimpan..."
                : `Simpan ${effectiveRule.rule_key}`}
            </Button>
          </div>
        </form>
      ) : null}
    </article>
  );
}

/**
 * WS-4 & WS-5 Behavior Rules Governance Workspace.
 * Displays all deterministic Ritme Saku rules (active and inactive) and
 * provides concurrency-safe editing bounded by approved P5-D06 limits.
 */
export function AdminRulesViewer({
  rules,
  loadError,
  updateRuleAction,
}: AdminRulesViewerProps) {
  const activeCount = rules.filter((r) => r.is_active).length;
  const inactiveCount = rules.length - activeCount;

  return (
    <main className="flex flex-col gap-6">
      <div className="flex flex-wrap items-start justify-between gap-4 border-b border-border pb-4">
        <div className="flex max-w-2xl flex-col gap-1">
          <div className="flex flex-wrap items-center gap-2">
            <h1 className="text-2xl font-bold tracking-tight text-sakuva-dark">
              Aturan Perilaku Ritme Saku
            </h1>
            <Badge variant="secondary">
              Tata Kelola Terbatas (P5-D06)
            </Badge>
          </div>
          <p className="text-sm leading-relaxed text-muted-foreground">
            Kelola parameter aturan deterministik mesin Ritme Saku dalam batas
            operasional resmi P5-D06 dengan penguncian versi optimistik dan
            pencatatan audit immutable. Tampilan ini tidak mengakses data
            transaksi atau insight pribadi pengguna.
          </p>
        </div>
      </div>

      <Alert variant="info">
        <AlertTitle>Tata Kelola Aman-Konkurensi (C-03 / P5-D06)</AlertTitle>
        <AlertDescription>
          Seluruh pembaruan menyertakan <code>expected_version</code> untuk
          mencegah timpaan perubahan admin lain (HTTP 409). Field struktural (
          <code>severity</code>, <code>window_days = 7</code>,{" "}
          <code>min_confirmed_days = 5</code>) dan status aktif{" "}
          <code>BUDGET_EXCEEDED</code> tetap terkunci permanen.
        </AlertDescription>
      </Alert>

      <dl className="grid grid-cols-1 gap-3 rounded-xl border border-border bg-card p-4 sm:grid-cols-3">
        <div className="flex flex-col gap-0.5 rounded-lg bg-muted/40 p-3">
          <dt className="text-xs font-medium text-muted-foreground">
            Total Aturan Terdaftar
          </dt>
          <dd className="text-xl font-bold tabular-nums text-sakuva-dark">
            {rules.length} aturan
          </dd>
        </div>
        <div className="flex flex-col gap-0.5 rounded-lg bg-muted/40 p-3">
          <dt className="text-xs font-medium text-muted-foreground">
            Status Aktif
          </dt>
          <dd className="text-xl font-bold tabular-nums text-sakuva-forest">
            {activeCount} aktif
          </dd>
        </div>
        <div className="flex flex-col gap-0.5 rounded-lg bg-muted/40 p-3">
          <dt className="text-xs font-medium text-muted-foreground">
            Status Nonaktif
          </dt>
          <dd className="text-xl font-bold tabular-nums text-sakuva-dark">
            {inactiveCount} nonaktif
          </dd>
        </div>
      </dl>

      {loadError ? (
        <Alert variant="destructive">
          <AlertTitle>Gagal Memuat Aturan Perilaku</AlertTitle>
          <AlertDescription className="flex flex-wrap items-center justify-between gap-3">
            <span>{loadError}</span>
            <Link
              href="/admin/rules"
              prefetch={false}
              className="inline-flex min-h-11 items-center gap-1.5 rounded-lg border border-destructive/40 bg-card px-3 py-2 text-xs font-semibold text-destructive no-underline hover:bg-destructive/10"
            >
              <RefreshCw className="h-3.5 w-3.5" aria-hidden="true" />
              Muat Ulang
            </Link>
          </AlertDescription>
        </Alert>
      ) : null}

      {rules.length === 0 && !loadError ? (
        <p className="rounded-xl border border-border bg-muted/40 p-5 text-sm text-muted-foreground">
          Belum ada konfigurasi aturan perilaku yang tersimpan di basis data.
        </p>
      ) : null}

      {rules.length > 0 ? (
        <div className="flex flex-col gap-4">
          {rules.map((rule) => (
            <RuleGovernanceCard
              key={rule.rule_key}
              rule={rule}
              updateRuleAction={updateRuleAction}
            />
          ))}
        </div>
      ) : null}
    </main>
  );
}
