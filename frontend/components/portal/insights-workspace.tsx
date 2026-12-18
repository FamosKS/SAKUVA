"use client";

import { useActionState } from "react";
import Link from "next/link";
import {
  Activity,
  AlertTriangle,
  ArrowRight,
  CheckCircle2,
  Clock,
  EyeOff,
  HeartPulse,
  RefreshCw,
  Sparkles,
} from "lucide-react";

import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { ContextualGuidanceStrip } from "@/components/portal/contextual-guidance-strip";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Label } from "@/components/ui/label";
import { Select } from "@/components/ui/select";
import type { PortalActionResult } from "@/lib/portal/actions-core";
import {
  extractMetricRows,
  formatTimestamp,
  getPeriodRangeLabel,
  getResolvedRecommendation,
  getResolvedRuleKey,
  getResolvedRuleVersion,
  getRuleTitle,
  getScopeLabel,
  getSeverityMeta,
  getStatusMeta,
  partitionInsights,
} from "@/lib/portal/insights-view";
import type {
  ContextualGuidanceItem,
  Insight,
  Period,
} from "@/schemas/financial";

type InsightsWorkspaceProps = {
  periods: Period[];
  selectedPeriod: Period | null;
  insights: Insight[];
  contextualGuidance?: ContextualGuidanceItem[];
  loadError: string | null;
  analyzeBehaviorAction: (
    prevState: PortalActionResult<Insight[]> | null,
    formData: FormData,
  ) => Promise<PortalActionResult<Insight[]>>;
  updateInsightStatusAction: (
    prevState: PortalActionResult<Insight> | null,
    formData: FormData,
  ) => Promise<PortalActionResult<Insight>>;
};

export function InsightsWorkspace({
  periods,
  selectedPeriod,
  insights,
  contextualGuidance = [],
  loadError,
  analyzeBehaviorAction,
  updateInsightStatusAction,
}: InsightsWorkspaceProps) {
  const [analyzeState, analyzeFormAction, analyzePending] = useActionState(
    analyzeBehaviorAction,
    null,
  );
  const [statusState, statusFormAction, statusPending] = useActionState(
    updateInsightStatusAction,
    null,
  );

  const { activeInsights, historyInsights } = partitionInsights(insights);
  const periodQueryHref = selectedPeriod
    ? `/insights?period_id=${encodeURIComponent(selectedPeriod.id)}`
    : "/insights";

  return (
    <main className="flex flex-col gap-6">
      <div className="flex flex-wrap items-start justify-between gap-4 border-b border-border pb-4">
        <div className="flex max-w-2xl flex-col gap-1">
          <div className="flex flex-wrap items-center gap-2">
            <h1 className="text-2xl font-bold tracking-tight text-sakuva-dark">
              Ritme Saku
            </h1>
            <Badge variant="secondary">Analisis Berbasis Aturan</Badge>
          </div>
          <p className="text-sm leading-relaxed text-muted-foreground">
            Pahami pola pengeluaranmu secara objektif dan transparan. Setiap
            insight menampilkan angka metrik, ambang aturan, serta periode
            berlaku sebagai bahan refleksi, bukan nasihat keuangan profesional.
          </p>
        </div>

        {periods.length > 0 && selectedPeriod ? (
          <div className="flex flex-wrap items-end gap-3">
            <form method="get" className="flex flex-wrap items-end gap-2">
              <div className="flex min-w-0 flex-col gap-1">
                <Label htmlFor="insights-period-select">Periode</Label>
                <Select
                  id="insights-period-select"
                  name="period_id"
                  defaultValue={selectedPeriod.id}
                  className="min-w-52 max-w-full"
                >
                  {periods.map((period) => (
                    <option key={period.id} value={period.id}>
                      {period.name} ({period.status})
                    </option>
                  ))}
                </Select>
              </div>
              <Button type="submit" variant="outline">
                Tampilkan
              </Button>
            </form>

            <form action={analyzeFormAction}>
              <input type="hidden" name="period_id" value={selectedPeriod.id} />
              <Button
                type="submit"
                disabled={analyzePending}
                aria-busy={analyzePending}
              >
                <Sparkles className="h-4 w-4" aria-hidden="true" />
                {analyzePending ? "Menganalisis..." : "Analisis Ritme Saku"}
              </Button>
            </form>
            <Link
              href={`/forecast?period_id=${encodeURIComponent(selectedPeriod.id)}`}
              className="inline-flex min-h-11 items-center gap-2 rounded-lg border border-border bg-card px-3.5 py-2 text-sm font-semibold text-sakuva-forest no-underline transition-colors hover:bg-muted"
            >
              Prediksi Saku
              <ArrowRight className="h-4 w-4" aria-hidden="true" />
            </Link>
          </div>
        ) : null}
      </div>

      {analyzeState ? (
        <Alert variant={analyzeState.ok ? "info" : "destructive"}>
          <AlertTitle>
            {analyzeState.ok ? "Analisis Selesai" : "Analisis Belum Berhasil"}
          </AlertTitle>
          <AlertDescription>
            {analyzeState.ok ? analyzeState.message : analyzeState.error}
          </AlertDescription>
        </Alert>
      ) : null}

      {statusState ? (
        <Alert variant={statusState.ok ? "info" : "destructive"}>
          <AlertTitle>
            {statusState.ok
              ? "Status Insight Diperbarui"
              : "Pembaruan Status Belum Berhasil"}
          </AlertTitle>
          <AlertDescription>
            {statusState.ok ? statusState.message : statusState.error}
          </AlertDescription>
        </Alert>
      ) : null}

      {loadError ? (
        <Alert variant="destructive">
          <AlertTitle>Gagal Memuat Insight Ritme Saku</AlertTitle>
          <AlertDescription className="flex flex-wrap items-center justify-between gap-3">
            <span>{loadError}</span>
            <Link
              href={periodQueryHref}
              className="inline-flex min-h-11 items-center gap-1.5 rounded-lg border border-destructive/40 bg-card px-3 py-2 text-xs font-semibold text-destructive no-underline hover:bg-destructive/10"
            >
              <RefreshCw className="h-3.5 w-3.5" aria-hidden="true" />
              Muat Ulang
            </Link>
          </AlertDescription>
        </Alert>
      ) : null}

      {periods.length === 0 ? (
        <Alert variant="warning">
          <AlertTitle>Periode Keuangan Belum Tersedia</AlertTitle>
          <AlertDescription>
            Buat periode uang saku terlebih dahulu di{" "}
            <Link href="/settings" className="font-semibold underline">
              Pengaturan
            </Link>{" "}
            sebelum menjalankan analisis Ritme Saku.
          </AlertDescription>
        </Alert>
      ) : null}

      {selectedPeriod ? (
        <>
          <section aria-labelledby="active-insights-heading" className="flex flex-col gap-4">
            <div className="flex flex-wrap items-center justify-between gap-2">
              <div className="flex items-center gap-2">
                <Activity
                  className="h-5 w-5 text-sakuva-forest"
                  aria-hidden="true"
                />
                <h2
                  id="active-insights-heading"
                  className="text-lg font-semibold text-sakuva-dark"
                >
                  Insight Aktif
                </h2>
                <Badge variant={activeInsights.length > 0 ? "accent" : "secondary"}>
                  {activeInsights.length} aktif
                </Badge>
              </div>
              <p className="text-xs text-muted-foreground">
                Periode terpilih: {selectedPeriod.name} ({selectedPeriod.start_date}{" "}
                s.d. {selectedPeriod.end_date})
              </p>
            </div>

            {activeInsights.length === 0 && !loadError ? (
              <div className="rounded-xl border border-border bg-muted/40 p-6">
                <h3 className="text-base font-semibold text-sakuva-dark">
                  Belum ada insight aktif untuk periode ini
                </h3>
                <p className="mt-1 text-sm leading-relaxed text-muted-foreground">
                  Jika kamu baru mencatat transaksi, memperbarui anggaran, atau
                  menyelesaikan check-in harian, tekan{" "}
                  <span className="font-semibold text-sakuva-dark">
                    Analisis Ritme Saku
                  </span>{" "}
                  untuk mengevaluasi ritme pengeluaranmu sekarang. Apabila tidak
                  ada ambang yang terlampaui, daftar ini akan tetap tenang.
                </p>
              </div>
            ) : null}

            {activeInsights.length > 0 ? (
              <div className="flex flex-col gap-4">
                {activeInsights.map((insight) => {
                  const ruleKey = getResolvedRuleKey(insight);
                  const ruleVersion = getResolvedRuleVersion(insight);
                  const recommendation = getResolvedRecommendation(insight);
                  const severityMeta = getSeverityMeta(insight.severity);
                  const statusMeta = getStatusMeta(insight.status);
                  const scopeLabel = getScopeLabel(insight.metric_snapshot);
                  const metricRows = extractMetricRows(insight);
                  const periodRange = getPeriodRangeLabel(
                    insight.metric_snapshot,
                    selectedPeriod,
                  );

                  return (
                    <article
                      key={insight.id}
                      className="flex flex-col gap-4 rounded-xl border border-border bg-card p-5 shadow-xs"
                    >
                      <div className="flex flex-wrap items-start justify-between gap-3">
                        <div className="flex flex-col gap-2">
                          <div className="flex flex-wrap items-center gap-2">
                            <Badge variant={severityMeta.variant}>
                              <AlertTriangle
                                className="mr-1 h-3.5 w-3.5"
                                aria-hidden="true"
                              />
                              {severityMeta.label}
                            </Badge>
                            <Badge variant={statusMeta.variant}>
                              {statusMeta.label}
                            </Badge>
                            {scopeLabel ? (
                              <Badge variant="outline">{scopeLabel}</Badge>
                            ) : null}
                          </div>
                          <h3 className="text-lg font-semibold text-sakuva-dark">
                            {getRuleTitle(ruleKey)}
                          </h3>
                        </div>

                        <div className="flex items-center gap-1.5 text-xs text-muted-foreground">
                          <Clock className="h-3.5 w-3.5" aria-hidden="true" />
                          <span>
                            Dianalisis {formatTimestamp(insight.generated_at)}
                          </span>
                        </div>
                      </div>

                      <p className="text-sm leading-relaxed text-foreground">
                        {recommendation}
                      </p>

                      <dl className="grid grid-cols-1 gap-3 rounded-lg bg-muted/50 p-3.5 text-sm sm:grid-cols-2 lg:grid-cols-3">
                        {metricRows.map((row) => (
                          <div key={row.label} className="flex flex-col gap-0.5">
                            <dt className="text-xs font-medium text-muted-foreground">
                              {row.label}
                            </dt>
                            <dd className="font-semibold text-sakuva-dark">
                              {row.value}
                            </dd>
                          </div>
                        ))}
                        <div className="flex flex-col gap-0.5">
                          <dt className="text-xs font-medium text-muted-foreground">
                            Periode berlaku
                          </dt>
                          <dd className="font-semibold text-sakuva-dark">
                            {periodRange}
                          </dd>
                        </div>
                        <div className="flex flex-col gap-0.5">
                          <dt className="text-xs font-medium text-muted-foreground">
                            Kode &amp; versi aturan
                          </dt>
                          <dd className="font-semibold text-sakuva-dark">
                            {ruleKey}
                            {ruleVersion !== null ? ` (v${ruleVersion})` : ""}
                          </dd>
                        </div>
                      </dl>

                      <div className="flex flex-wrap items-center gap-2 border-t border-border pt-3">
                        <form action={statusFormAction}>
                          <input
                            type="hidden"
                            name="insight_id"
                            value={insight.id}
                          />
                          <input type="hidden" name="status" value="RESOLVED" />
                          <Button
                            type="submit"
                            variant="secondary"
                            disabled={statusPending}
                            aria-busy={statusPending}
                          >
                            <CheckCircle2
                              className="h-4 w-4"
                              aria-hidden="true"
                            />
                            {statusPending ? "Memperbarui..." : "Tandai Selesai"}
                          </Button>
                        </form>

                        <form action={statusFormAction}>
                          <input
                            type="hidden"
                            name="insight_id"
                            value={insight.id}
                          />
                          <input
                            type="hidden"
                            name="status"
                            value="DISMISSED"
                          />
                          <Button
                            type="submit"
                            variant="outline"
                            disabled={statusPending}
                            aria-busy={statusPending}
                          >
                            <EyeOff className="h-4 w-4" aria-hidden="true" />
                            {statusPending ? "Memperbarui..." : "Abaikan"}
                          </Button>
                        </form>
                      </div>
                    </article>
                  );
                })}
              </div>
            ) : null}
          </section>

          <ContextualGuidanceStrip
            items={contextualGuidance.filter(
              (item) => item.matched_context.context_type === "BEHAVIOR_RULE",
            )}
            periodId={selectedPeriod.id}
            heading="Panduan Kontekstual dari Ritme Saku"
            emptyPrompt="Jelajahi panduan praktis di Panduan Saku untuk menjaga ritme pengeluaran dan menyusun prioritas anggaran."
          />

          <section
            aria-label="Cek Kesehatan Keuangan dari Ritme Saku"
            className="flex flex-wrap items-center justify-between gap-3 rounded-xl border border-sakuva-forest/25 bg-card p-4"
          >
            <div className="flex min-w-0 flex-1 items-start gap-2.5">
              <HeartPulse
                className="mt-0.5 h-5 w-5 shrink-0 text-sakuva-forest"
                aria-hidden="true"
              />
              <div className="min-w-0">
                <h2 className="text-sm font-semibold text-sakuva-dark">
                  Cek Kesehatan Keuangan (HEALTH_CHECK_V1)
                </h2>
                <p className="mt-0.5 text-xs leading-relaxed text-muted-foreground">
                  Lihat ringkasan kesiapan data dan lima indikator kebiasaan
                  keuanganmu untuk periode {selectedPeriod.name}.
                </p>
              </div>
            </div>
            <Link
              href={`/health-check?period_id=${encodeURIComponent(selectedPeriod.id)}`}
              prefetch={false}
              className="inline-flex min-h-11 shrink-0 items-center gap-1.5 rounded-lg border border-sakuva-forest/30 bg-card px-3.5 py-2 text-xs font-semibold text-sakuva-forest no-underline transition-colors hover:bg-sakuva-mint/15"
            >
              Buka Kesehatan Keuangan
              <ArrowRight className="h-3.5 w-3.5" aria-hidden="true" />
            </Link>
          </section>

          {historyInsights.length > 0 ? (
            <section
              aria-labelledby="history-insights-heading"
              className="flex flex-col gap-3 border-t border-border pt-5"
            >
              <div className="flex items-center gap-2">
                <h2
                  id="history-insights-heading"
                  className="text-base font-semibold text-sakuva-dark"
                >
                  Riwayat Insight
                </h2>
                <Badge variant="outline">{historyInsights.length}</Badge>
              </div>
              <p className="text-xs text-muted-foreground">
                Insight yang telah selesai atau kamu abaikan tetap disimpan
                sebagai catatan refleksi untuk periode ini.
              </p>

              <div className="flex flex-col gap-3">
                {historyInsights.map((insight) => {
                  const ruleKey = getResolvedRuleKey(insight);
                  const ruleVersion = getResolvedRuleVersion(insight);
                  const recommendation = getResolvedRecommendation(insight);
                  const statusMeta = getStatusMeta(insight.status);
                  const severityMeta = getSeverityMeta(insight.severity);
                  const scopeLabel = getScopeLabel(insight.metric_snapshot);
                  const metricRows = extractMetricRows(insight);

                  return (
                    <article
                      key={insight.id}
                      className="flex flex-col gap-2.5 rounded-xl border border-border bg-muted/30 p-4"
                    >
                      <div className="flex flex-wrap items-center justify-between gap-2">
                        <div className="flex flex-wrap items-center gap-2">
                          <Badge variant={statusMeta.variant}>
                            {statusMeta.label}
                          </Badge>
                          <Badge variant={severityMeta.variant}>
                            {severityMeta.label}
                          </Badge>
                          {scopeLabel ? (
                            <Badge variant="outline">{scopeLabel}</Badge>
                          ) : null}
                          <h3 className="text-sm font-semibold text-sakuva-dark">
                            {getRuleTitle(ruleKey)}
                          </h3>
                        </div>
                        <span className="text-xs text-muted-foreground">
                          {formatTimestamp(insight.generated_at)}
                          {ruleVersion !== null ? ` · v${ruleVersion}` : ""}
                        </span>
                      </div>

                      <p className="text-sm text-muted-foreground">
                        {recommendation}
                      </p>

                      {metricRows.length > 0 ? (
                        <div className="flex flex-wrap gap-x-4 gap-y-1 text-xs text-muted-foreground">
                          {metricRows.map((row) => (
                            <span key={row.label}>
                              {row.label}:{" "}
                              <strong className="font-medium text-sakuva-dark">
                                {row.value}
                              </strong>
                            </span>
                          ))}
                        </div>
                      ) : null}
                    </article>
                  );
                })}
              </div>
            </section>
          ) : null}
        </>
      ) : null}
    </main>
  );
}
