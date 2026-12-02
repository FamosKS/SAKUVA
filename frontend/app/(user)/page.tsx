import Link from "next/link";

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
        <h1 className="text-2xl font-bold text-sakuva-dark">Dashboard SAKUVA</h1>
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
  const categoryNameById = new Map(
    categoriesCatalog.map((category) => [category.id, category.name]),
  );
  const trackingMeta = summary
    ? TRACKING_STATUS_LABELS[summary.tracking_status]
    : TRACKING_STATUS_LABELS.UNKNOWN;

  return (
    <main className="flex flex-col gap-6">
      <div className="flex flex-wrap items-start justify-between gap-4">
        <div className="flex flex-col gap-1">
          <div className="flex flex-wrap items-center gap-2">
            <h1 className="text-2xl font-bold tracking-tight text-sakuva-dark">
              Halo, {access.profile.display_name ?? "Pengguna"}
            </h1>
            <Badge variant="secondary">Data aktual</Badge>
          </div>
          <p className="text-sm text-muted-foreground">
            Ringkasan uang saku dan pengeluaran aktual Anda—Uangmu, Lebih
            Terarah.
          </p>
        </div>

        {periods.length > 0 ? (
          <form method="get" className="flex flex-wrap items-end gap-2">
            <div className="flex flex-col gap-1">
              <Label htmlFor="dashboard-period-select">Periode</Label>
              <Select
                id="dashboard-period-select"
                name="period_id"
                defaultValue={summary?.period_id ?? periods[0]?.id ?? ""}
                className="min-w-56"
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
              className="inline-flex min-h-11 items-center rounded-lg bg-primary px-4 py-2 text-sm font-medium text-primary-foreground no-underline hover:bg-sakuva-dark"
            >
              Buat Periode di Pengaturan
            </Link>
            <Link
              href="/onboarding"
              className="inline-flex min-h-11 items-center rounded-lg border border-border bg-card px-4 py-2 text-sm font-medium text-foreground no-underline hover:bg-muted"
            >
              Buka Onboarding
            </Link>
          </CardContent>
        </Card>
      ) : null}

      {summary && summary.period_id !== null ? (
        <>
          <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
            <Card>
              <CardHeader className="pb-2">
                <CardDescription>Saldo Tersedia (Data aktual)</CardDescription>
                <CardTitle className="text-2xl tabular-nums text-sakuva-forest">
                  {formatRupiah(summary.available_balance)}
                </CardTitle>
              </CardHeader>
              <CardContent className="text-xs text-muted-foreground">
                Saldo awal:{" "}
                {summary.opening_balance !== null
                  ? formatRupiah(summary.opening_balance)
                  : "Rp0"}
              </CardContent>
            </Card>

            <Card>
              <CardHeader className="pb-2">
                <CardDescription>Total Pemasukan (Data aktual)</CardDescription>
                <CardTitle className="text-2xl tabular-nums text-sakuva-dark">
                  {formatRupiah(summary.total_income)}
                </CardTitle>
              </CardHeader>
              <CardContent className="text-xs text-muted-foreground">
                {activePeriod
                  ? `${activePeriod.start_date} s.d. ${activePeriod.end_date}`
                  : "Periode terpilih"}
              </CardContent>
            </Card>

            <Card>
              <CardHeader className="pb-2">
                <CardDescription>
                  Total Pengeluaran (Data aktual)
                </CardDescription>
                <CardTitle className="text-2xl tabular-nums text-sakuva-dark">
                  {formatRupiah(summary.total_expense)}
                </CardTitle>
              </CardHeader>
              <CardContent className="text-xs text-muted-foreground">
                Berdasarkan transaksi &amp; ringkasan harian terkonfirmasi.
              </CardContent>
            </Card>

            <Card>
              <CardHeader className="pb-2">
                <CardDescription>Batas Aman (Safe-to-Spend)</CardDescription>
                <CardTitle className="text-base font-semibold text-sakuva-dark">
                  Belum tersedia — anggaran fleksibel belum dikonfigurasi
                </CardTitle>
              </CardHeader>
              <CardContent className="text-xs text-muted-foreground">
                Batas Aman bukan saldo rekening dan hanya muncul jika anggaran
                fleksibel dikonfigurasi.
              </CardContent>
            </Card>
          </div>

          <Card>
            <CardHeader>
              <div className="flex flex-wrap items-center justify-between gap-3">
                <div>
                  <CardTitle>Status Pencatatan Hari Ini</CardTitle>
                  <CardDescription>
                    Konfirmasi harian membantu membedakan hari tanpa pengeluaran
                    dari hari yang belum sempat dicatat.
                  </CardDescription>
                </div>
                <div className="flex flex-wrap items-center gap-2">
                  <Badge variant={trackingMeta.badgeVariant}>
                    {trackingMeta.label}
                  </Badge>
                  <Link
                    href="/tracking"
                    className="inline-flex min-h-11 items-center rounded-lg border border-border bg-card px-4 py-2 text-sm font-medium text-foreground no-underline hover:bg-muted"
                  >
                    Perbarui Tracking Harian
                  </Link>
                </div>
              </div>
            </CardHeader>
          </Card>

          <Card>
            <CardHeader>
              <div className="flex flex-wrap items-center justify-between gap-2">
                <div>
                  <CardTitle>Status Anggaran (Data aktual)</CardTitle>
                  <CardDescription>
                    Perbandingan pengeluaran aktual terhadap anggaran yang telah
                    Anda tetapkan.
                  </CardDescription>
                </div>
                <Link
                  href="/budgets"
                  className="inline-flex min-h-11 items-center rounded-lg border border-border bg-card px-4 py-2 text-sm font-medium text-foreground no-underline hover:bg-muted"
                >
                  Kelola Anggaran
                </Link>
              </div>
            </CardHeader>
            <CardContent>
              {summary.budget_status.length === 0 ? (
                <p className="text-sm text-muted-foreground">
                  Belum ada anggaran yang diatur untuk periode ini.
                </p>
              ) : (
                <div className="grid gap-3 md:grid-cols-2">
                  {summary.budget_status.map((item, idx) => {
                    const label = item.category_id
                      ? (categoryNameById.get(item.category_id) ??
                        "Kategori Anggaran")
                      : "Anggaran Total Periode";

                    if (!item.configured) {
                      return (
                        <div
                          key={`${item.period_id}-${item.category_id ?? "overall"}-${idx}`}
                          className="rounded-lg border border-border p-4"
                        >
                          <div className="flex items-center justify-between gap-2">
                            <span className="font-medium text-foreground">
                              {label}
                            </span>
                            <Badge variant="outline">Belum Diatur</Badge>
                          </div>
                          <p className="mt-2 text-sm text-muted-foreground">
                            Pengeluaran aktual:{" "}
                            <strong className="text-foreground">
                              {formatRupiah(item.actual_expense)}
                            </strong>
                          </p>
                        </div>
                      );
                    }

                    const pct = Math.round(item.utilization * 100);
                    const isOver = item.actual_expense > item.budget_amount;
                    return (
                      <div
                        key={item.id}
                        className="rounded-lg border border-border p-4"
                      >
                        <div className="flex items-center justify-between gap-2">
                          <span className="font-medium text-foreground">
                            {label}
                          </span>
                          <Badge variant={isOver ? "accent" : "secondary"}>
                            {pct}% terpakai
                          </Badge>
                        </div>
                        <p className="mt-2 text-sm text-muted-foreground">
                          <strong className="tabular-nums text-foreground">
                            {formatRupiah(item.actual_expense)}
                          </strong>{" "}
                          dari{" "}
                          <span className="tabular-nums">
                            {formatRupiah(item.budget_amount)}
                          </span>
                        </p>
                      </div>
                    );
                  })}
                </div>
              )}
            </CardContent>
          </Card>

          <DashboardCharts
            categories={categoryTotals}
            trends={trendPoints}
          />

          <Card>
            <CardHeader>
              <div className="flex flex-wrap items-center justify-between gap-3">
                <div>
                  <CardTitle>Prediksi Saku (Estimasi)</CardTitle>
                  <CardDescription>
                    Pantau estimasi pengeluaran akhir periode, proyeksi saldo,
                    dan daya tahan kas berdasarkan dua jendela 7 hari
                    terkonfirmasi.
                  </CardDescription>
                </div>
                <Link
                  href={
                    activePeriod
                      ? `/forecast?period_id=${encodeURIComponent(activePeriod.id)}`
                      : "/forecast"
                  }
                  className="inline-flex min-h-11 items-center rounded-lg bg-primary px-4 py-2 text-sm font-medium text-primary-foreground no-underline hover:bg-sakuva-dark"
                >
                  Buka Prediksi Saku
                </Link>
              </div>
            </CardHeader>
          </Card>
        </>
      ) : null}
    </main>
  );
}
