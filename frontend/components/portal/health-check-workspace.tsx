"use client";

import Link from "next/link";
import {
  AlertTriangle,
  ArrowRight,
  Calendar,
  CheckCircle2,
  ClipboardList,
  Info,
  RefreshCw,
} from "lucide-react";

import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Label } from "@/components/ui/label";
import { Select } from "@/components/ui/select";
import {
  getHealthCheckIndicatorStatusLabel,
  getHealthCheckReadinessMeta,
  resolveHealthCheckActionTarget,
} from "@/lib/portal/health-check-view";
import type {
  HealthCheckIndicator,
  HealthCheckResult,
  Period,
} from "@/schemas/financial";

type HealthCheckWorkspaceProps = {
  periods: Period[];
  selectedPeriod: Period | null;
  healthCheck: HealthCheckResult | null;
  loadError: string | null;
};

function IndicatorCard({ indicator }: { indicator: HealthCheckIndicator }) {
  const isEvaluated = indicator.status === "EVALUATED";
  const statusLabel = getHealthCheckIndicatorStatusLabel(indicator.status);
  const weightPercent =
    indicator.effective_weight !== null
      ? Math.round(indicator.effective_weight * 100)
      : null;

  return (
    <article
      data-testid={`health-check-indicator-${indicator.key}`}
      className="flex flex-col gap-3 rounded-xl border border-border bg-card p-5 shadow-xs"
    >
      <div className="flex flex-wrap items-start justify-between gap-2 border-b border-border pb-3">
        <div className="flex flex-col gap-0.5">
          <h3 className="text-base font-semibold text-sakuva-dark">
            {indicator.title}
          </h3>
          <p className="text-xs text-muted-foreground">
            {indicator.metric_label}
          </p>
        </div>
        <div className="flex flex-col items-end gap-1">
          <Badge variant={isEvaluated ? "secondary" : "outline"}>
            {isEvaluated && indicator.score !== null
              ? `${indicator.score}/100`
              : statusLabel}
          </Badge>
          {weightPercent !== null ? (
            <span className="text-xs text-muted-foreground">
              Bobot {weightPercent}%
            </span>
          ) : null}
        </div>
      </div>

      <p className="text-sm leading-relaxed text-sakuva-dark">
        {indicator.explanation}
      </p>

      <p className="text-xs leading-relaxed text-muted-foreground">
        <span className="font-semibold text-sakuva-dark">Dasar hitung:</span>{" "}
        {indicator.formula_basis}
      </p>

      {indicator.limitations.length > 0 ? (
        <ul className="list-disc space-y-1 pl-4 text-xs text-muted-foreground">
          {indicator.limitations.map((item) => (
            <li key={item}>{item}</li>
          ))}
        </ul>
      ) : null}
    </article>
  );
}

export function HealthCheckWorkspace({
  periods,
  selectedPeriod,
  healthCheck,
  loadError,
}: HealthCheckWorkspaceProps) {
  const activePeriodId = healthCheck?.period_id ?? selectedPeriod?.id ?? null;
  const periodQueryHref = activePeriodId
    ? `/health-check?period_id=${encodeURIComponent(activePeriodId)}`
    : "/health-check";

  const readinessMeta = healthCheck
    ? getHealthCheckReadinessMeta(healthCheck.readiness_status)
    : null;

  return (
    <main className="flex flex-col gap-6">
      <div className="flex flex-wrap items-start justify-between gap-4 border-b border-border pb-4">
        <div className="flex flex-col gap-1">
          <h1 className="text-2xl font-bold tracking-tight text-sakuva-dark">
            Cek Kesehatan Keuangan
          </h1>
          <p className="text-sm leading-relaxed text-muted-foreground">
            Evaluasi read-only kebiasaan pencatatan, anggaran, dan daya tahan
            uang saku berbasis hari terkonfirmasi (bukan skor kredit).
          </p>
        </div>

        {periods.length > 0 ? (
          <form
            method="get"
            action="/health-check"
            className="flex flex-wrap items-end gap-2"
          >
            <div className="flex flex-col gap-1">
              <Label htmlFor="health-check-period-select">
                Periode Keuangan
              </Label>
              <Select
                key={selectedPeriod?.id ?? "none"}
                id="health-check-period-select"
                name="period_id"
                defaultValue={selectedPeriod?.id ?? periods[0]?.id ?? ""}
              >
                {periods.map((period) => (
                  <option key={period.id} value={period.id}>
                    {period.name} ({period.start_date} – {period.end_date})
                  </option>
                ))}
              </Select>
            </div>
            <Button type="submit" variant="outline">
              <Calendar className="h-4 w-4" aria-hidden="true" />
              Pilih Periode
            </Button>
          </form>
        ) : null}
      </div>

      {loadError ? (
        <Alert variant="destructive">
          <AlertTitle>Gagal Memuat Cek Kesehatan Keuangan</AlertTitle>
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

      {healthCheck && readinessMeta ? (
        <>
          <section
            aria-labelledby="health-check-readiness-heading"
            className="flex flex-col gap-4 rounded-xl border border-border bg-card p-5 shadow-xs"
          >
            <div className="flex flex-wrap items-center justify-between gap-2 border-b border-border pb-3">
              <div className="flex items-center gap-2">
                <ClipboardList
                  className="h-5 w-5 text-sakuva-forest"
                  aria-hidden="true"
                />
                <h2
                  id="health-check-readiness-heading"
                  className="text-lg font-semibold text-sakuva-dark"
                >
                  Kesiapan Data & Ringkasan
                </h2>
              </div>
              <Badge variant={readinessMeta.badgeVariant}>
                {readinessMeta.label}
              </Badge>
            </div>

            <p className="text-sm leading-relaxed text-sakuva-dark">
              {healthCheck.summary_explanation}
            </p>

            <dl className="grid grid-cols-2 gap-3 text-sm sm:grid-cols-4">
              <div className="rounded-lg bg-muted/40 p-3">
                <dt className="text-xs text-muted-foreground">
                  Hari Terkonfirmasi
                </dt>
                <dd className="font-semibold text-sakuva-dark">
                  {healthCheck.confirmed_days} / {healthCheck.elapsed_days} hari
                </dd>
              </div>
              <div className="rounded-lg bg-muted/40 p-3">
                <dt className="text-xs text-muted-foreground">
                  Rinci / Tanpa Pengeluaran
                </dt>
                <dd className="font-semibold text-sakuva-dark">
                  {healthCheck.detail_confirmed_days} hari
                </dd>
              </div>
              <div className="rounded-lg bg-muted/40 p-3">
                <dt className="text-xs text-muted-foreground">
                  Ringkasan Harian
                </dt>
                <dd className="font-semibold text-sakuva-dark">
                  {healthCheck.summary_confirmed_days} hari
                </dd>
              </div>
              <div className="rounded-lg bg-muted/40 p-3">
                <dt className="text-xs text-muted-foreground">
                  Versi Algoritma
                </dt>
                <dd className="font-semibold text-sakuva-dark">
                  {healthCheck.algorithm_version}
                </dd>
              </div>
            </dl>
          </section>

          {healthCheck.has_limitation_banner ? (
            <Alert variant="warning">
              <AlertTriangle className="h-4 w-4" aria-hidden="true" />
              <AlertTitle>Skor Ditampilkan dengan Keterbatasan Data</AlertTitle>
              <AlertDescription>
                Evaluasi ini disusun dari {healthCheck.confirmed_days} dari{" "}
                {healthCheck.elapsed_days} hari berjalan. Jadikan hasil ini
                panduan awal, bukan penilaian mutlak.
              </AlertDescription>
            </Alert>
          ) : null}

          {healthCheck.score_suppressed || healthCheck.overall_score === null ? (
            <section
              data-testid="health-check-suppressed-panel"
              aria-labelledby="health-check-suppressed-heading"
              className="flex flex-col gap-2 rounded-xl border-2 border-dashed border-border bg-muted/30 p-5"
            >
              <div className="flex items-center gap-2">
                <Info
                  className="h-5 w-5 text-sakuva-forest"
                  aria-hidden="true"
                />
                <h2
                  id="health-check-suppressed-heading"
                  className="text-base font-semibold text-sakuva-dark"
                >
                  Skor Keseluruhan Belum Ditampilkan
                </h2>
              </div>
              <p className="text-sm leading-relaxed text-muted-foreground">
                {healthCheck.suppression_reason ?? readinessMeta.description}
              </p>
            </section>
          ) : (
            <section
              data-testid="health-check-score-panel"
              aria-labelledby="health-check-score-heading"
              className="flex flex-wrap items-center justify-between gap-4 rounded-xl border border-border bg-card p-6 shadow-xs"
            >
              <div className="flex items-center gap-4">
                <div className="flex h-20 w-20 shrink-0 items-center justify-center rounded-2xl bg-sakuva-forest text-3xl font-bold text-white">
                  {healthCheck.overall_score}
                </div>
                <div className="flex flex-col gap-1">
                  <h2
                    id="health-check-score-heading"
                    className="text-xl font-bold text-sakuva-dark"
                  >
                    {healthCheck.score_band ?? "Evaluasi Kebiasaan"}
                  </h2>
                  <p className="text-xs text-muted-foreground">
                    Evaluasi per {healthCheck.as_of_date}
                    {healthCheck.period_name
                      ? ` • ${healthCheck.period_name}`
                      : ""}
                  </p>
                </div>
              </div>
              <div className="flex items-center gap-2 text-xs text-sakuva-forest">
                <CheckCircle2 className="h-4 w-4" aria-hidden="true" />
                <span>Bobot merata antar indikator aktif</span>
              </div>
            </section>
          )}

          <section aria-labelledby="health-check-indicators-heading">
            <h2
              id="health-check-indicators-heading"
              className="mb-3 text-lg font-semibold text-sakuva-dark"
            >
              Rincian 5 Indikator
            </h2>
            <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
              {healthCheck.indicators.map((indicator) => (
                <IndicatorCard key={indicator.key} indicator={indicator} />
              ))}
            </div>
          </section>

          {healthCheck.limitations.length > 0 ? (
            <section
              aria-labelledby="health-check-limitations-heading"
              className="flex flex-col gap-2 rounded-xl border border-border bg-muted/30 p-5"
            >
              <h2
                id="health-check-limitations-heading"
                className="text-base font-semibold text-sakuva-dark"
              >
                Keterbatasan & Catatan Transparansi
              </h2>
              <ul className="list-disc space-y-1 pl-5 text-sm text-muted-foreground">
                {healthCheck.limitations.map((note) => (
                  <li key={note}>{note}</li>
                ))}
              </ul>
            </section>
          ) : null}

          {healthCheck.recommendations.length > 0 ? (
            <section aria-labelledby="health-check-recommendations-heading">
              <h2
                id="health-check-recommendations-heading"
                className="mb-3 text-lg font-semibold text-sakuva-dark"
              >
                Langkah Berikutnya
              </h2>
              <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
                {healthCheck.recommendations.map((rec) => {
                  const actionLink = resolveHealthCheckActionTarget(
                    rec.action_target,
                    activePeriodId,
                  );
                  return (
                    <article
                      key={rec.key}
                      data-testid={`health-check-recommendation-${rec.key}`}
                      className="flex flex-col justify-between gap-3 rounded-xl border border-border bg-card p-5 shadow-xs"
                    >
                      <div className="flex flex-col gap-1.5">
                        <h3 className="text-base font-semibold text-sakuva-dark">
                          {rec.title}
                        </h3>
                        <p className="text-sm leading-relaxed text-muted-foreground">
                          {rec.description}
                        </p>
                      </div>
                      {actionLink ? (
                        <Link
                          href={actionLink.href}
                          prefetch={false}
                          className="inline-flex min-h-11 w-fit items-center gap-1.5 rounded-lg border border-border px-3.5 py-2 text-sm font-semibold text-sakuva-dark no-underline transition-colors hover:bg-muted"
                        >
                          <span>{actionLink.label}</span>
                          <ArrowRight
                            className="h-4 w-4"
                            aria-hidden="true"
                          />
                        </Link>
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
