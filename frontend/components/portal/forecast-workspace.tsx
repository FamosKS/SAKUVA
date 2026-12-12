"use client";

import { useActionState } from "react";
import Link from "next/link";
import {
  Calendar,
  ClipboardCheck,
  Clock,
  Info,
  RefreshCw,
  Sparkles,
  TrendingUp,
} from "lucide-react";

import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { ContextualGuidanceStrip } from "@/components/portal/contextual-guidance-strip";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Select } from "@/components/ui/select";
import { formatRupiah } from "@/lib/format/rupiah";
import type { PortalActionResult } from "@/lib/portal/actions-core";
import {
  formatBudgetVariance,
  formatForecastTimestamp,
  formatOptionalRupiah,
  formatRunwayDays,
  getDataQualityMeta,
  getDefaultAsOfDate,
  getSuppressionNotice,
  getTrendSummary,
  hasEligibleProjections,
} from "@/lib/portal/forecast-view";
import type {
  ContextualGuidanceItem,
  Forecast,
  Period,
} from "@/schemas/financial";

type ForecastWorkspaceProps = {
  periods: Period[];
  selectedPeriod: Period | null;
  latestForecast: Forecast | null;
  history: Forecast[];
  contextualGuidance?: ContextualGuidanceItem[];
  loadError: string | null;
  defaultAsOfDate?: string;
  runForecastAction: (
    prevState: PortalActionResult<Forecast> | null,
    formData: FormData,
  ) => Promise<PortalActionResult<Forecast>>;
};

function computeActualIncomeForPeriod(
  forecast: Forecast,
  selectedPeriod: Period | null,
): number | null {
  if (!selectedPeriod || selectedPeriod.id !== forecast.period_id) {
    return null;
  }
  const derived =
    forecast.current_available_balance +
    forecast.actual_expenses_to_date -
    selectedPeriod.opening_balance;
  return Number.isSafeInteger(derived) && derived >= 0 ? derived : null;
}

function ActualFinancialSection({
  forecast,
  selectedPeriod,
}: {
  forecast: Forecast;
  selectedPeriod: Period | null;
}) {
  const actualIncome = computeActualIncomeForPeriod(forecast, selectedPeriod);
  const formattedBudget = formatOptionalRupiah(forecast.budget_total);

  return (
    <section
      aria-labelledby="actual-financial-heading"
      className="flex flex-col gap-4 rounded-xl border border-border bg-card p-5 shadow-xs"
    >
      <div className="flex flex-wrap items-center justify-between gap-2 border-b border-border pb-3">
        <div className="flex items-center gap-2">
          <ClipboardCheck
            className="h-5 w-5 text-sakuva-forest"
            aria-hidden="true"
          />
          <h2
            id="actual-financial-heading"
            className="text-lg font-semibold text-sakuva-dark"
          >
            Data Aktual
          </h2>
        </div>
        <Badge variant="secondary">Tercatat Sebelum {forecast.as_of_date}</Badge>
      </div>

      <dl className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3">
        <div className="flex flex-col gap-1 rounded-lg bg-muted/40 p-3.5">
          <dt className="text-xs font-medium text-muted-foreground">
            Saldo Tersedia Aktual
          </dt>
          <dd className="text-xl font-bold tabular-nums text-sakuva-forest">
            {formatRupiah(forecast.current_available_balance)}
          </dd>
        </div>

        <div className="flex flex-col gap-1 rounded-lg bg-muted/40 p-3.5">
          <dt className="text-xs font-medium text-muted-foreground">
            Pengeluaran Aktual
          </dt>
          <dd className="text-xl font-bold tabular-nums text-sakuva-dark">
            {formatRupiah(forecast.actual_expenses_to_date)}
          </dd>
        </div>

        {actualIncome !== null ? (
          <div className="flex flex-col gap-1 rounded-lg bg-muted/40 p-3.5">
            <dt className="text-xs font-medium text-muted-foreground">
              Pemasukan Aktual Tercatat
            </dt>
            <dd className="text-xl font-bold tabular-nums text-sakuva-dark">
              {formatRupiah(actualIncome)}
            </dd>
          </div>
        ) : null}

        <div className="flex flex-col gap-1 rounded-lg bg-muted/40 p-3.5">
          <dt className="text-xs font-medium text-muted-foreground">
            Sisa Hari Periode
          </dt>
          <dd className="text-lg font-semibold tabular-nums text-sakuva-dark">
            {forecast.remaining_days} hari
          </dd>
        </div>

        <div className="flex flex-col gap-1 rounded-lg bg-muted/40 p-3.5">
          <dt className="text-xs font-medium text-muted-foreground">
            Anggaran Total Periode
          </dt>
          <dd className="text-lg font-semibold tabular-nums text-sakuva-dark">
            {formattedBudget ?? "Belum diatur"}
          </dd>
        </div>

        <div className="flex flex-col gap-1 rounded-lg bg-muted/40 p-3.5">
          <dt className="text-xs font-medium text-muted-foreground">
            Rata-Rata Harian Terkonfirmasi (Jendela Kini / Lalu)
          </dt>
          <dd className="text-sm font-semibold tabular-nums text-sakuva-dark">
            {formatOptionalRupiah(forecast.current_ma7) ?? "Belum tersedia"} /{" "}
            {formatOptionalRupiah(forecast.previous_ma7) ?? "Belum tersedia"}
          </dd>
        </div>
      </dl>
    </section>
  );
}

function ForecastEstimateSection({ forecast }: { forecast: Forecast }) {
  const qualityMeta = getDataQualityMeta(forecast.data_quality);
  const eligible = hasEligibleProjections(forecast);
  const suppressionNotice = getSuppressionNotice(forecast);
  const trendSummary = getTrendSummary(forecast);
  const varianceSummary = formatBudgetVariance(
    forecast.projected_budget_variance,
  );
  const runwayLabel = formatRunwayDays(forecast.cash_runway_days);
  const prevWindowDays = forecast.confirmed_days_previous_window ?? 0;

  return (
    <section
      aria-labelledby="forecast-estimate-heading"
      className="flex flex-col gap-4 rounded-xl border-2 border-dashed border-sakuva-forest/35 bg-sakuva-mint/5 p-5"
    >
      <div className="flex flex-wrap items-start justify-between gap-3 border-b border-border pb-3">
        <div className="flex flex-col gap-1.5">
          <div className="flex flex-wrap items-center gap-2">
            <TrendingUp
              className="h-5 w-5 text-sakuva-forest"
              aria-hidden="true"
            />
            <h2
              id="forecast-estimate-heading"
              className="text-lg font-semibold text-sakuva-dark"
            >
              Estimasi Prediksi
            </h2>
            <Badge variant="outline">Estimasi — Bukan Kepastian</Badge>
            <Badge variant={qualityMeta.badgeVariant}>{qualityMeta.label}</Badge>
          </div>
          <p className="text-xs text-muted-foreground">
            {qualityMeta.description}
          </p>
        </div>

        <div className="flex flex-wrap items-center gap-3 text-xs text-muted-foreground">
          <span className="inline-flex items-center gap-1">
            <Calendar className="h-3.5 w-3.5" aria-hidden="true" />
            Tanggal acuan: {forecast.as_of_date}
          </span>
          <span className="inline-flex items-center gap-1">
            <Clock className="h-3.5 w-3.5" aria-hidden="true" />
            Dihitung {formatForecastTimestamp(forecast.calculated_at)}
          </span>
        </div>
      </div>

      {suppressionNotice ? (
        <Alert variant={suppressionNotice.variant}>
          <AlertTitle>{suppressionNotice.title}</AlertTitle>
          <AlertDescription>{suppressionNotice.description}</AlertDescription>
        </Alert>
      ) : null}

      {eligible &&
      forecast.projected_period_expenses !== null &&
      forecast.projected_ending_balance !== null &&
      runwayLabel !== null ? (
        <dl className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
          <div className="flex flex-col gap-1 rounded-lg border border-dashed border-border bg-card p-3.5">
            <dt className="text-xs font-medium text-muted-foreground">
              Proyeksi Pengeluaran Periode (Estimasi)
            </dt>
            <dd className="text-xl font-bold tabular-nums text-sakuva-dark">
              {formatRupiah(forecast.projected_period_expenses)}
            </dd>
          </div>

          <div className="flex flex-col gap-1 rounded-lg border border-dashed border-border bg-card p-3.5">
            <dt className="text-xs font-medium text-muted-foreground">
              Proyeksi Saldo Akhir (Estimasi)
            </dt>
            <dd className="text-xl font-bold tabular-nums text-sakuva-forest">
              {formatRupiah(forecast.projected_ending_balance)}
            </dd>
          </div>

          <div className="flex flex-col gap-1 rounded-lg border border-dashed border-border bg-card p-3.5">
            <dt className="text-xs font-medium text-muted-foreground">
              Proyeksi Selisih Anggaran (Estimasi)
            </dt>
            <dd className="text-base font-semibold tabular-nums text-sakuva-dark">
              {varianceSummary
                ? varianceSummary.statusLabel
                : "Anggaran total belum diatur"}
            </dd>
          </div>

          <div className="flex flex-col gap-1 rounded-lg border border-dashed border-border bg-card p-3.5">
            <dt className="text-xs font-medium text-muted-foreground">
              Estimasi Daya Tahan Kas (Runway)
            </dt>
            <dd className="text-xl font-bold tabular-nums text-sakuva-dark">
              {runwayLabel}
            </dd>
          </div>
        </dl>
      ) : null}

      <div className="flex flex-col gap-2 rounded-lg border border-border bg-card p-4">
        <div className="flex flex-wrap items-center justify-between gap-2">
          <span className="text-sm font-semibold text-sakuva-dark">
            Perbandingan Tren Dua Jendela 7 Hari
          </span>
          <Badge variant={trendSummary.badgeVariant}>
            {trendSummary.badgeLabel}
          </Badge>
        </div>
        {trendSummary.directionLabel ? (
          <p className="text-sm font-medium text-sakuva-dark">
            {trendSummary.directionLabel}
          </p>
        ) : null}
        <p className="text-xs leading-relaxed text-muted-foreground">
          {trendSummary.explanation}
        </p>
      </div>

      <div className="flex flex-col gap-2 rounded-lg bg-muted/40 p-4 text-xs text-muted-foreground">
        <div className="flex flex-wrap items-center justify-between gap-2">
          <span className="inline-flex items-center gap-1.5 font-semibold text-sakuva-dark">
            <Info className="h-3.5 w-3.5" aria-hidden="true" />
            Metodologi &amp; Asumsi Prediksi
          </span>
          <span>
            Algoritma:{" "}
            <strong className="font-semibold text-sakuva-dark">
              {forecast.algorithm_version}
            </strong>{" "}
            · Jendela terkonfirmasi:{" "}
            <strong className="font-semibold text-sakuva-dark">
              {forecast.confirmed_days_current_window}/7 kini &amp;{" "}
              {prevWindowDays}/7 lalu
            </strong>
          </span>
        </div>
        {forecast.assumptions.length > 0 ? (
          <ul className="list-disc space-y-1 pl-5">
            {forecast.assumptions.map((assumption, index) => (
              <li key={`${index}-${assumption}`}>{assumption}</li>
            ))}
          </ul>
        ) : null}
      </div>
    </section>
  );
}

function ForecastHistorySection({
  history,
  loadError,
}: {
  history: Forecast[];
  loadError: string | null;
}) {
  return (
    <section
      aria-labelledby="forecast-history-heading"
      className="flex flex-col gap-3 border-t border-border pt-5"
    >
      <div className="flex items-center gap-2">
        <h2
          id="forecast-history-heading"
          className="text-base font-semibold text-sakuva-dark"
        >
          Riwayat Perhitungan Prediksi
        </h2>
        <Badge variant="outline">{history.length}</Badge>
      </div>

      {history.length === 0 && !loadError ? (
        <p className="rounded-xl border border-border bg-muted/40 p-4 text-sm text-muted-foreground">
          Belum ada riwayat perhitungan prediksi untuk periode ini.
        </p>
      ) : null}

      {history.length > 0 ? (
        <div className="flex flex-col gap-2.5">
          {history.map((item) => {
            const qualityMeta = getDataQualityMeta(item.data_quality);
            const eligible = hasEligibleProjections(item);
            const projectedEnding =
              eligible && item.projected_ending_balance !== null
                ? formatRupiah(item.projected_ending_balance)
                : "Proyeksi belum tersedia";

            return (
              <article
                key={`${item.period_id}-${item.as_of_date}-${item.calculated_at}`}
                className="flex flex-wrap items-center justify-between gap-3 rounded-xl border border-border bg-card p-4 text-sm"
              >
                <div className="flex flex-wrap items-center gap-2">
                  <Badge variant={qualityMeta.badgeVariant}>
                    {qualityMeta.label}
                  </Badge>
                  <span className="font-semibold text-sakuva-dark">
                    Acuan {item.as_of_date}
                  </span>
                  <span className="text-xs text-muted-foreground">
                    · {item.algorithm_version} ·{" "}
                    {formatForecastTimestamp(item.calculated_at)}
                  </span>
                </div>
                <div className="flex flex-wrap items-center gap-4 text-xs text-muted-foreground">
                  <span>
                    Saldo aktual:{" "}
                    <strong className="tabular-nums text-sakuva-dark">
                      {formatRupiah(item.current_available_balance)}
                    </strong>
                  </span>
                  <span>
                    Saldo akhir (estimasi):{" "}
                    <strong className="tabular-nums text-sakuva-dark">
                      {projectedEnding}
                    </strong>
                  </span>
                </div>
              </article>
            );
          })}
        </div>
      ) : null}
    </section>
  );
}

export function ForecastWorkspace({
  periods,
  selectedPeriod,
  latestForecast,
  history,
  contextualGuidance = [],
  loadError,
  defaultAsOfDate,
  runForecastAction,
}: ForecastWorkspaceProps) {
  const [runState, runFormAction, runPending] = useActionState(
    runForecastAction,
    null,
  );

  const activeForecast =
    runState && runState.ok && runState.data ? runState.data : latestForecast;
  const resolvedDefaultDate =
    defaultAsOfDate ?? getDefaultAsOfDate(selectedPeriod);
  const periodQueryHref = selectedPeriod
    ? `/forecast?period_id=${encodeURIComponent(selectedPeriod.id)}`
    : "/forecast";

  return (
    <main className="flex flex-col gap-6">
      <div className="flex flex-wrap items-start justify-between gap-4 border-b border-border pb-4">
        <div className="flex max-w-2xl flex-col gap-1">
          <div className="flex flex-wrap items-center gap-2">
            <h1 className="text-2xl font-bold tracking-tight text-sakuva-dark">
              Prediksi Saku
            </h1>
            <Badge variant="secondary">Estimasi SMA-7 Berbasis Data</Badge>
          </div>
          <p className="text-sm leading-relaxed text-muted-foreground">
            Lihat estimasi pengeluaran akhir periode dan proyeksi saldo
            berdasarkan rata-rata 7 hari terkonfirmasi. Nilai proyeksi adalah
            estimasi bersyarat kualitas data, bukan jaminan atau saldo
            rekening.
          </p>
        </div>

        {periods.length > 0 && selectedPeriod ? (
          <div className="flex flex-wrap items-end gap-3">
            <form method="get" className="flex flex-wrap items-end gap-2">
              <div className="flex min-w-0 flex-col gap-1">
                <Label htmlFor="forecast-period-select">Periode</Label>
                <Select
                  id="forecast-period-select"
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

            <form
              action={runFormAction}
              className="flex flex-wrap items-end gap-2"
            >
              <input type="hidden" name="period_id" value={selectedPeriod.id} />
              <div className="flex flex-col gap-1">
                <Label htmlFor="forecast-as-of-date">Tanggal Acuan</Label>
                <Input
                  id="forecast-as-of-date"
                  name="as_of_date"
                  type="date"
                  defaultValue={resolvedDefaultDate}
                  min={selectedPeriod.start_date}
                  required
                  className="w-44"
                />
              </div>
              <Button
                type="submit"
                disabled={runPending}
                aria-busy={runPending}
              >
                <Sparkles className="h-4 w-4" aria-hidden="true" />
                {runPending ? "Menghitung..." : "Hitung Prediksi Saku"}
              </Button>
            </form>
          </div>
        ) : null}
      </div>

      {runState ? (
        <Alert variant={runState.ok ? "info" : "destructive"}>
          <AlertTitle>
            {runState.ok ? "Prediksi Diperbarui" : "Prediksi Belum Berhasil"}
          </AlertTitle>
          <AlertDescription>
            {runState.ok ? runState.message : runState.error}
          </AlertDescription>
        </Alert>
      ) : null}

      {loadError ? (
        <Alert variant="destructive">
          <AlertTitle>Gagal Memuat Prediksi Saku</AlertTitle>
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
            sebelum menjalankan Prediksi Saku.
          </AlertDescription>
        </Alert>
      ) : null}

      {selectedPeriod ? (
        <>
          {activeForecast ? (
            <>
              <ActualFinancialSection
                forecast={activeForecast}
                selectedPeriod={selectedPeriod}
              />
              <ForecastEstimateSection forecast={activeForecast} />
            </>
          ) : !loadError ? (
            <div className="rounded-xl border border-border bg-muted/40 p-6">
              <h2 className="text-base font-semibold text-sakuva-dark">
                Belum ada hasil Prediksi Saku untuk periode ini
              </h2>
              <p className="mt-1 text-sm leading-relaxed text-muted-foreground">
                Pilih tanggal acuan lalu tekan{" "}
                <span className="font-semibold text-sakuva-dark">
                  Hitung Prediksi Saku
                </span>{" "}
                untuk mengevaluasi proyeksi pengeluaran dan saldo dari dua
                jendela 7 hari terkonfirmasi.
              </p>
            </div>
          ) : null}

          <ContextualGuidanceStrip
            items={contextualGuidance.filter(
              (item) =>
                item.matched_context.context_type === "FORECAST_QUALITY",
            )}
            periodId={selectedPeriod.id}
            heading="Panduan Kontekstual dari Prediksi Saku"
            emptyPrompt="Pelajari cara menjaga kelengkapan check-in harian dan membaca estimasi proyeksi di Panduan Saku."
          />

          <ForecastHistorySection history={history} loadError={loadError} />
        </>
      ) : null}
    </main>
  );
}
