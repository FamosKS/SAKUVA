import Link from "next/link";
import { ArrowRight } from "lucide-react";

import { DashboardCharts } from "@/components/portal/dashboard-charts";
import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from "@/components/ui/card";
import { Label } from "@/components/ui/label";
import { Select } from "@/components/ui/select";
import { formatRupiah } from "@/lib/format/rupiah";
import { formatPortalError } from "@/lib/portal/api";
import { isValidUuid } from "@/lib/portal/forms";
import { requireOnboardingComplete } from "@/lib/portal/server";
import type {
  Category,
  CategoryExpenseTotal,
  DashboardSummary,
  Period,
  TrackingStatus,
  TrendPoint,
} from "@/schemas/financial";

export const dynamic = "force-dynamic";

const TRACKING_STATUS_LABELS: Record<
  TrackingStatus,
  { label: string; badgeVariant: "default" | "secondary" | "accent" | "outline" }
> = {
  COMPLETE: { label: "Tercatat Lengkap", badgeVariant: "secondary" },
  NO_SPENDING: { label: "Tidak Ada Pengeluaran", badgeVariant: "secondary" },
  DAILY_SUMMARY: { label: "Ringkasan Harian", badgeVariant: "default" },
  INCOMPLETE: { label: "Belum Lengkap", badgeVariant: "accent" },
  UNKNOWN: { label: "Belum Dikonfirmasi", badgeVariant: "outline" },
};

type SearchParams = Promise<Record<string, string | string[] | undefined>>;

function getSingleParam(
  params: Record<string, string | string[] | undefined>,
  key: string,
): string | undefined {
  const value = params[key];
  return typeof value === "string" ? value : undefined;
}

export default async function UserDashboardPage({
  searchParams,
}: {
  searchParams: SearchParams;
}) {
  const access = await requireOnboardingComplete();
  if (!access.ready) {
    return (
      <main className="flex flex-col gap-4">
        <h1 className="text-[1.875rem] font-bold tracking-tight text-foreground sm:text-[2.25rem]">
          Beranda SAKUVA
        </h1>
        <Alert variant="destructive">
          <AlertTitle>Data Belum Dapat Diverifikasi</AlertTitle>
          <AlertDescription>{access.errorMessage}</AlertDescription>
        </Alert>
      </main>
    );
  }

  const resolvedParams = await searchParams;
  const requestedPeriodId = getSingleParam(resolvedParams, "period_id");
  const validPeriodId =
    requestedPeriodId && isValidUuid(requestedPeriodId)
      ? requestedPeriodId
      : undefined;

  let periods: Period[] = [];
  let categoriesCatalog: Category[] = [];
  let summary: DashboardSummary | null = null;
  let categoryTotals: CategoryExpenseTotal[] = [];
  let trendPoints: TrendPoint[] = [];
  let loadError: string | null = null;

  try {
    const [periodsRes, categoriesRes, summaryRes, breakdownRes, trendsRes] =
      await Promise.all([
        access.api.listPeriods(),
        access.api.listCategories(),
        access.api.getDashboardSummary(validPeriodId),
        access.api.listDashboardCategories({ periodId: validPeriodId }),
        access.api.listDashboardTrends({ periodId: validPeriodId }),
      ]);
    periods = periodsRes;
    categoriesCatalog = categoriesRes;
    summary = summaryRes;
    categoryTotals = breakdownRes;
    trendPoints = trendsRes;
  } catch (error) {
    loadError = formatPortalError(error);
  }

  const activePeriod =
    periods.find((period) => period.id === summary?.period_id) ?? null;
  const periodQuery = activePeriod
    ? `?period_id=${encodeURIComponent(activePeriod.id)}`
    : "";
  const categoryNameById = new Map(
    categoriesCatalog.map((category) => [category.id, category.name]),
  );
  const trackingMeta = summary
    ? TRACKING_STATUS_LABELS[summary.tracking_status]
    : TRACKING_STATUS_LABELS.UNKNOWN;

  const analysisTools = [
    {
      index: "01",
      title: "Cek Kondisi Keuangan",
      tag: "Evaluasi Hanya-Baca",
      description:
        "Evaluasi kebiasaan uang saku secara transparan berdasarkan data terkonfirmasi.",
      href: `/health-check${periodQuery}`,
      cta: "Buka Cek Kondisi",
      primary: true,
    },
    {
      index: "02",
      title: "Simulasi What If?",
      tag: "Simulasi Hipotetis",
      description:
        "Uji dampak rencana pembelian atau penghematan terhadap saldo sebelum memutuskan.",
      href: `/what-if${periodQuery}`,
      cta: "Buka What If?",
      primary: false,
    },
    {
      index: "03",
      title: "Scenario Lab",
      tag: "6 Langkah Terpandu",
      description:
        "Latih keputusan alokasi uang saku dan bandingkan variasi skenario secara aman.",
      href: "/scenario-lab",
      cta: "Buka Scenario Lab",
      primary: false,
    },
    {
      index: "04",
      title: "Ritme Saku",
      tag: "Aturan Terbuka",
      description:
        "Tinjau pola pengeluaran berbasis aturan lengkap dengan metrik pemicu dan ambang batas.",
      href: `/insights${periodQuery}`,
      cta: "Buka Ritme Saku",
      primary: false,
    },
    {
      index: "05",
      title: "Prediksi Saku (Estimasi)",
      tag: "Estimasi 7 Hari",
      description:
        "Pantau estimasi pengeluaran akhir periode dan proyeksi saldo dari jendela 7 hari terkonfirmasi.",
      href: `/forecast${periodQuery}`,
      cta: "Buka Prediksi Saku",
      primary: false,
    },
    {
      index: "06",
      title: "Belajar dari Pola (Panduan Saku)",
      tag: "Kontekstual · Tanpa Kuis",
      description:
        "Pelajari langkah praktis yang disesuaikan dengan hasil Ritme Saku dan Prediksi Saku milikmu.",
      href: `/guidance${periodQuery}`,
      cta: "Buka Panduan Saku",
      primary: false,
    },
  ] as const;

  return (
    <main className="flex flex-col gap-6">
      {/* Page Header & Period Selector */}
      <div className="flex flex-wrap items-end justify-between gap-4 border-b border-border-strong/70 pb-5">
        <div className="flex flex-col gap-1.5">
          <div className="flex flex-wrap items-center gap-2.5">
            <h1 className="text-[1.875rem] font-bold leading-[1.2] tracking-tight text-foreground sm:text-[2.25rem]">
              Halo, {access.profile.display_name ?? "Pengguna"}
            </h1>
            <Badge variant="default">Data aktual</Badge>
          </div>
          <p className="text-[15px] leading-relaxed text-muted-foreground sm:text-base">
            Ringkasan uang saku dan pengeluaran aktual Anda. Uangmu, Lebih
            Terarah.
          </p>
        </div>

        {periods.length > 0 ? (
          <form method="get" className="flex flex-wrap items-end gap-2.5">
            <div className="flex min-w-0 flex-col gap-1.5">
              <Label htmlFor="dashboard-period-select">Periode</Label>
              <Select
                id="dashboard-period-select"
                name="period_id"
                defaultValue={summary?.period_id ?? periods[0]?.id ?? ""}
                className="min-w-56 max-w-full"
              >
                {periods.map((period) => (
                  <option key={period.id} value={period.id}>
                    {period.name} ({period.start_date} s.d. {period.end_date})
                  </option>
                ))}
              </Select>
            </div>
            <Button type="submit" variant="outline">
              Tampilkan
            </Button>
          </form>
        ) : null}
      </div>

      {loadError ? (
        <Alert variant="destructive">
          <AlertTitle>Gagal Memuat Dashboard</AlertTitle>
          <AlertDescription>{loadError}</AlertDescription>
        </Alert>
      ) : null}

      {summary && summary.period_id === null ? (
        <Card>
          <CardHeader>
            <CardTitle>Belum Ada Periode Keuangan</CardTitle>
            <CardDescription>
              Buat periode uang saku pertama Anda agar pemasukan, pengeluaran,
              anggaran, dan ringkasan harian dapat tercatat rapi.
            </CardDescription>
          </CardHeader>
          <CardContent className="flex flex-wrap gap-3">
            <Link
              href="/settings"
              prefetch={false}
              className="inline-flex min-h-11 items-center rounded-xl bg-primary px-5 py-2.5 text-[15px] font-semibold text-primary-foreground no-underline transition-colors duration-150 ease-out hover:bg-primary-hover"
            >
              Buat Periode di Profil &amp; Pengaturan
            </Link>
            <Link
              href="/onboarding"
              prefetch={false}
              className="inline-flex min-h-11 items-center rounded-xl border border-input bg-card px-5 py-2.5 text-[15px] font-semibold text-foreground no-underline transition-colors duration-150 ease-out hover:border-primary hover:bg-muted"
            >
              Buka Onboarding
            </Link>
          </CardContent>
        </Card>
      ) : null}

      {summary && summary.period_id !== null ? (
        <>
          {/* Primary Deep Forest Financial Ledger Banner — Inspired by M-02 Beranda */}
          <section
            aria-label="Ringkasan saldo dan arus kas aktual"
            className="overflow-hidden rounded-2xl bg-surface-inverse text-surface-inverse-foreground shadow-[var(--shadow-sakuva-md)]"
          >
            <div className="grid gap-6 p-6 sm:p-7 lg:grid-cols-[1.15fr_1fr] lg:items-center">
              <div className="flex flex-col gap-1.5">
                <div className="flex flex-wrap items-center gap-2">
                  <span className="text-xs font-bold uppercase tracking-wider text-sakuva-mint">
                    Saldo Tersedia (Data aktual)
                  </span>
                  {activePeriod ? (
                    <span className="sakuva-number rounded-full bg-white/10 px-2.5 py-0.5 text-xs font-medium text-white/90">
                      {activePeriod.start_date} s.d. {activePeriod.end_date}
                    </span>
                  ) : null}
                </div>
                <p className="sakuva-number text-[2rem] font-bold leading-tight tracking-tight text-white sm:text-[2.5rem]">
                  {formatRupiah(summary.available_balance)}
                </p>
                <p className="text-sm text-white/75">
                  Dihitung dari saldo awal, pemasukan, dan pengeluaran
                  terkonfirmasi pada periode aktif.
                </p>
              </div>

              <dl className="grid grid-cols-1 gap-4 border-t border-white/15 pt-5 sm:grid-cols-3 lg:border-l lg:border-t-0 lg:pl-7 lg:pt-0">
                <div className="flex flex-col gap-1">
                  <dt className="text-xs font-semibold uppercase tracking-wider text-white/70">
                    Total Pemasukan
                  </dt>
                  <dd className="sakuva-number text-xl font-bold text-sakuva-mint">
                    {formatRupiah(summary.total_income)}
                  </dd>
                </div>
                <div className="flex flex-col gap-1">
                  <dt className="text-xs font-semibold uppercase tracking-wider text-white/70">
                    Total Pengeluaran
                  </dt>
                  <dd className="sakuva-number text-xl font-bold text-white">
                    {formatRupiah(summary.total_expense)}
                  </dd>
                </div>
                <div className="flex flex-col gap-1">
                  <dt className="text-xs font-semibold uppercase tracking-wider text-white/70">
                    Saldo Awal
                  </dt>
                  <dd className="sakuva-number text-xl font-bold text-white/90">
                    {summary.opening_balance !== null
                      ? formatRupiah(summary.opening_balance)
                      : "Rp0"}
                  </dd>
                </div>
              </dl>
            </div>

            {/* Safe-to-Spend Explicit Disclosure Band */}
            <div className="flex flex-col justify-between gap-2 border-t border-white/15 bg-black/15 px-6 py-3.5 text-sm sm:flex-row sm:items-center sm:px-7">
              <div className="flex flex-wrap items-center gap-x-2.5 gap-y-1">
                <span className="font-semibold text-sakuva-amber">
                  Batas Aman (Safe-to-Spend):
                </span>
                <span className="font-medium text-white">
                  Belum tersedia — anggaran fleksibel belum dikonfigurasi
                </span>
              </div>
              <span className="text-xs text-white/70">
                Bukan saldo rekening; hanya muncul jika anggaran fleksibel
                dikonfigurasi.
              </span>
            </div>
          </section>

          {/* Compact Operational Daily Tracking Bar */}
          <section
            aria-label="Status pencatatan harian"
            className="flex flex-wrap items-center justify-between gap-4 rounded-2xl border border-border-strong/70 bg-card px-5 py-4 sm:px-6"
          >
            <div className="flex flex-col gap-1">
              <div className="flex flex-wrap items-center gap-2.5">
                <h2 className="text-base font-bold text-foreground sm:text-lg">
                  Status Pencatatan Hari Ini
                </h2>
                <Badge variant={trackingMeta.badgeVariant}>
                  {trackingMeta.label}
                </Badge>
              </div>
              <p className="text-sm text-muted-foreground">
                Konfirmasi harian membedakan hari tanpa pengeluaran (Rp0) dari
                hari yang belum sempat dicatat.
              </p>
            </div>
            <div className="flex flex-wrap items-center gap-2.5">
              <Link
                href="/transactions"
                prefetch={false}
                className="inline-flex min-h-11 items-center rounded-xl bg-primary px-4 py-2 text-[15px] font-semibold text-primary-foreground no-underline transition-colors duration-150 ease-out hover:bg-primary-hover"
              >
                Catat Transaksi
              </Link>
              <Link
                href="/tracking"
                prefetch={false}
                className="inline-flex min-h-11 items-center rounded-xl border border-input bg-card px-4 py-2 text-[15px] font-semibold text-foreground no-underline transition-colors duration-150 ease-out hover:border-primary hover:bg-muted"
              >
                Perbarui Tracking Harian
              </Link>
            </div>
          </section>

          {/* Professional Financial Visualizations: Interactive Linear Trend + Ranked Category Breakdown */}
          <DashboardCharts
            categories={categoryTotals}
            trends={trendPoints}
          />

          {/* Budget Status — Clean Ruled Ledger Rows (No Nested Sub-Cards) */}
          <section
            aria-labelledby="budget-status-heading"
            className="rounded-2xl border border-border-strong/70 bg-card p-5 sm:p-6"
          >
            <div className="flex flex-wrap items-center justify-between gap-3 border-b border-border pb-4">
              <div className="flex flex-col gap-1">
                <div className="flex flex-wrap items-center gap-2">
                  <h2
                    id="budget-status-heading"
                    className="text-lg font-bold tracking-tight text-foreground sm:text-xl"
                  >
                    Status Anggaran (Data aktual)
                  </h2>
                </div>
                <p className="text-sm text-muted-foreground">
                  Perbandingan pengeluaran aktual terhadap batas anggaran yang
                  telah Anda tetapkan.
                </p>
              </div>
              <Link
                href="/budgets"
                prefetch={false}
                className="inline-flex min-h-11 items-center rounded-xl border border-input bg-card px-4 py-2 text-[15px] font-semibold text-foreground no-underline transition-colors duration-150 ease-out hover:border-primary hover:bg-muted"
              >
                Kelola Anggaran
              </Link>
            </div>

            {summary.budget_status.length === 0 ? (
              <p className="pt-4 text-[15px] text-muted-foreground">
                Belum ada anggaran yang diatur untuk periode ini.
              </p>
            ) : (
              <div className="divide-y divide-border/80">
                {summary.budget_status.map((item, idx) => {
                  const label = item.category_id
                    ? (categoryNameById.get(item.category_id) ??
                      "Kategori Anggaran")
                    : "Anggaran Total Periode";

                  if (!item.configured) {
                    return (
                      <div
                        key={`${item.period_id}-${item.category_id ?? "overall"}-${idx}`}
                        className="flex flex-wrap items-center justify-between gap-3 py-4 last:pb-0"
                      >
                        <div className="flex flex-col gap-0.5">
                          <span className="text-base font-semibold text-foreground">
                            {label}
                          </span>
                          <span className="text-sm text-muted-foreground">
                            Pengeluaran aktual:{" "}
                            <strong className="sakuva-number text-foreground">
                              {formatRupiah(item.actual_expense)}
                            </strong>
                          </span>
                        </div>
                        <Badge variant="outline" className="shrink-0">
                          Belum Diatur
                        </Badge>
                      </div>
                    );
                  }

                  const pct = Math.round(item.utilization * 100);
                  const barWidth = Math.min(100, Math.max(0, pct));
                  const isOver =
                    item.budget_amount > 0 &&
                    item.actual_expense >= item.budget_amount;
                  const isNear = !isOver && pct >= 80;

                  return (
                    <div
                      key={item.id}
                      className="flex flex-col gap-2.5 py-4 last:pb-0"
                    >
                      <div className="flex flex-wrap items-baseline justify-between gap-2">
                        <span className="text-base font-semibold text-foreground">
                          {label}
                        </span>
                        <div className="flex flex-wrap items-center gap-2.5">
                          <span className="sakuva-number text-sm text-muted-foreground">
                            <strong className="text-foreground">
                              {formatRupiah(item.actual_expense)}
                            </strong>{" "}
                            / {formatRupiah(item.budget_amount)}
                          </span>
                          <Badge
                            variant={
                              isOver
                                ? "destructive"
                                : isNear
                                  ? "accent"
                                  : "secondary"
                            }
                            className="shrink-0"
                          >
                            {pct}% terpakai
                          </Badge>
                        </div>
                      </div>
                      <div
                        className="h-2 w-full overflow-hidden rounded-full bg-muted"
                        aria-hidden="true"
                      >
                        <div
                          className={
                            isOver
                              ? "h-full rounded-full bg-danger"
                              : isNear
                                ? "h-full rounded-full bg-sakuva-amber"
                                : "h-full rounded-full bg-primary"
                          }
                          style={{ width: `${barWidth}%` }}
                        />
                      </div>
                    </div>
                  );
                })}
              </div>
            )}
          </section>

          {/* Analysis, Simulation & Guidance — Ruled 2-Column Action Directory (Zero Card Grid Clutter) */}
          <section
            aria-label="Langkah analisis, simulasi, dan panduan belajar"
            className="rounded-2xl border border-border-strong/70 bg-card"
          >
            <div className="border-b border-border px-5 py-5 sm:px-6">
              <h2 className="text-lg font-bold tracking-tight text-foreground sm:text-xl">
                Analisis, Simulasi &amp; Panduan
              </h2>
              <p className="mt-1 text-sm leading-relaxed text-muted-foreground sm:text-[15px]">
                Eksplorasi kondisi uang saku, uji simulasi keputusan, dan
                pelajari langkah praktis tanpa mengubah transaksi aktual Anda.
              </p>
            </div>

            <div className="grid divide-y divide-border md:grid-cols-2 md:divide-x">
              {analysisTools.map((tool) => (
                <div
                  key={tool.title}
                  className="flex flex-col justify-between gap-4 p-5 sm:p-6"
                >
                  <div className="flex flex-col gap-1.5">
                    <div className="flex items-center gap-2 text-xs font-bold uppercase tracking-wider text-primary">
                      <span className="sakuva-number">{tool.index}</span>
                      <span aria-hidden="true">·</span>
                      <span>{tool.tag}</span>
                    </div>
                    <h3 className="text-[1.0625rem] font-bold text-foreground">
                      {tool.title}
                    </h3>
                    <p className="text-sm leading-relaxed text-muted-foreground sm:text-[15px]">
                      {tool.description}
                    </p>
                  </div>
                  <Link
                    href={tool.href}
                    prefetch={false}
                    className={
                      tool.primary
                        ? "inline-flex min-h-11 w-fit items-center gap-2 rounded-xl bg-primary px-4 py-2 text-[15px] font-semibold text-primary-foreground no-underline transition-colors duration-150 ease-out hover:bg-primary-hover focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
                        : "inline-flex min-h-11 w-fit items-center gap-2 rounded-xl border border-input bg-background px-4 py-2 text-[15px] font-semibold text-primary no-underline transition-colors duration-150 ease-out hover:border-primary hover:bg-secondary focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
                    }
                  >
                    <span>{tool.cta}</span>
                    <ArrowRight className="h-4 w-4" aria-hidden="true" />
                  </Link>
                </div>
              ))}
            </div>
          </section>
        </>
      ) : null}
    </main>
  );
}
