import Link from "next/link";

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
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Select } from "@/components/ui/select";
import { formatRupiah } from "@/lib/format/rupiah";
import { formatPortalError } from "@/lib/portal/api";
import { isValidUuid } from "@/lib/portal/forms";
import { requireOnboardingComplete } from "@/lib/portal/server";
import type { BudgetStatus, Category, Period } from "@/schemas/financial";

import {
  createBudgetAction,
  deleteBudgetAction,
  updateBudgetAction,
} from "./actions";

export const dynamic = "force-dynamic";

type SearchParams = Promise<Record<string, string | string[] | undefined>>;

function getParam(
  params: Record<string, string | string[] | undefined>,
  key: string,
): string | undefined {
  const value = params[key];
  return typeof value === "string" ? value : undefined;
}

export default async function BudgetsPage({
  searchParams,
}: {
  searchParams: SearchParams;
}) {
  const access = await requireOnboardingComplete();
  if (!access.ready) {
    return (
      <main className="flex flex-col gap-4">
        <h1 className="text-2xl font-bold text-sakuva-dark">Anggaran</h1>
        <Alert variant="destructive">
          <AlertTitle>Data Belum Dapat Diverifikasi</AlertTitle>
          <AlertDescription>{access.errorMessage}</AlertDescription>
        </Alert>
      </main>
    );
  }

  const resolvedParams = await searchParams;
  const feedbackStatus = getParam(resolvedParams, "status");
  const feedbackMessage = getParam(resolvedParams, "message");
  const rawPeriodId = getParam(resolvedParams, "period_id");
  const filterPeriodId =
    rawPeriodId && isValidUuid(rawPeriodId) ? rawPeriodId : undefined;

  let periods: Period[] = [];
  let categories: Category[] = [];
  let budgets: BudgetStatus[] = [];
  let loadError: string | null = null;

  try {
    [periods, categories, budgets] = await Promise.all([
      access.api.listPeriods(),
      access.api.listCategories(),
      access.api.listBudgets(filterPeriodId),
    ]);
  } catch (error) {
    loadError = formatPortalError(error);
  }

  const defaultPeriodId =
    filterPeriodId ??
    periods.find((period) => period.status === "ACTIVE")?.id ??
    periods[0]?.id ??
    "";
  const expenseCategories = categories.filter(
    (category) => category.is_active && category.transaction_type === "EXPENSE",
  );
  const categoryNameById = new Map(categories.map((c) => [c.id, c.name]));
  const periodNameById = new Map(periods.map((p) => [p.id, p.name]));

  return (
    <main className="flex flex-col gap-6">
      <div className="flex flex-wrap items-start justify-between gap-4">
        <div className="flex flex-col gap-1">
          <h1 className="text-[1.875rem] font-bold leading-[1.2] tracking-tight text-foreground sm:text-[2.25rem]">
            Anggaran Periode &amp; Kategori
          </h1>
          <p className="text-sm text-muted-foreground">
            Tetapkan batas pengeluaran sebagai panduan ramah untuk menjaga ritme
            uang saku Anda.
          </p>
        </div>

        {periods.length > 0 ? (
          <form method="get" className="flex flex-wrap items-end gap-2">
            <div className="flex flex-col gap-1">
              <Label htmlFor="budget-filter-period">Filter periode</Label>
              <Select
                id="budget-filter-period"
                name="period_id"
                defaultValue={filterPeriodId ?? ""}
                className="min-w-52"
              >
                <option value="">Semua periode</option>
                {periods.map((period) => (
                  <option key={period.id} value={period.id}>
                    {period.name}
                  </option>
                ))}
              </Select>
            </div>
            <Button type="submit" variant="outline">
              Filter
            </Button>
          </form>
        ) : null}
      </div>

      {feedbackMessage ? (
        <Alert variant={feedbackStatus === "error" ? "destructive" : "info"}>
          <AlertTitle>
            {feedbackStatus === "error" ? "Belum Berhasil" : "Berhasil"}
          </AlertTitle>
          <AlertDescription>{feedbackMessage}</AlertDescription>
        </Alert>
      ) : null}

      {loadError ? (
        <Alert variant="destructive">
          <AlertTitle>Gagal Memuat Anggaran</AlertTitle>
          <AlertDescription>{loadError}</AlertDescription>
        </Alert>
      ) : null}

      {periods.length === 0 ? (
        <Alert variant="warning">
          <AlertTitle>Periode Belum Tersedia</AlertTitle>
          <AlertDescription>
            Buat periode keuangan di{" "}
            <Link href="/settings" className="underline">
              Pengaturan
            </Link>{" "}
            sebelum mengatur anggaran.
          </AlertDescription>
        </Alert>
      ) : (
        <Card>
          <CardHeader>
            <CardTitle>Tambah Anggaran Baru</CardTitle>
            <CardDescription>
              Kosongkan pilihan kategori untuk menetapkan anggaran total satu
              periode.
            </CardDescription>
          </CardHeader>
          <CardContent>
            <form
              action={createBudgetAction}
              className="grid gap-3 sm:grid-cols-4"
            >
              <div className="flex flex-col gap-1">
                <Label htmlFor="new-budget-period">Periode</Label>
                <Select
                  id="new-budget-period"
                  name="period_id"
                  defaultValue={defaultPeriodId}
                  required
                >
                  {periods.map((period) => (
                    <option key={period.id} value={period.id}>
                      {period.name}
                    </option>
                  ))}
                </Select>
              </div>
              <div className="flex flex-col gap-1">
                <Label htmlFor="new-budget-category">Kategori (opsional)</Label>
                <Select id="new-budget-category" name="category_id" defaultValue="">
                  <option value="">Anggaran Total Periode</option>
                  {expenseCategories.map((category) => (
                    <option key={category.id} value={category.id}>
                      {category.name}
                    </option>
                  ))}
                </Select>
              </div>
              <div className="flex flex-col gap-1">
                <Label htmlFor="new-budget-amount">Nominal Anggaran (Rp)</Label>
                <Input
                  id="new-budget-amount"
                  name="budget_amount"
                  inputMode="numeric"
                  placeholder="Contoh: 400000"
                  required
                />
              </div>
              <div className="flex items-end">
                <Button type="submit">Simpan Anggaran</Button>
              </div>
            </form>
          </CardContent>
        </Card>
      )}

      <Card>
        <CardHeader>
          <CardTitle>Status Anggaran Aktif</CardTitle>
          <CardDescription>
            Kategori tanpa anggaran tetap ditampilkan secara terpisah tanpa
            persentase yang menyesatkan.
          </CardDescription>
        </CardHeader>
        <CardContent className="flex flex-col gap-4">
          {budgets.length === 0 ? (
            <p className="text-sm text-muted-foreground">
              Belum ada data anggaran untuk ditampilkan.
            </p>
          ) : (
            budgets.map((status, index) => {
              const title = status.category_id
                ? (categoryNameById.get(status.category_id) ?? "Kategori")
                : "Anggaran Total Periode";
              const periodLabel =
                periodNameById.get(status.period_id) ?? "Periode";

              if (!status.configured) {
                return (
                  <div
                    key={`${status.period_id}-${status.category_id ?? "overall"}-${index}`}
                    className="flex flex-wrap items-center justify-between gap-2 rounded-lg border border-border p-4"
                  >
                    <div>
                      <p className="font-semibold text-foreground">{title}</p>
                      <p className="text-xs text-muted-foreground">
                        {periodLabel} • Pengeluaran aktual:{" "}
                        {formatRupiah(status.actual_expense)}
                      </p>
                    </div>
                    <Badge variant="outline">Anggaran belum diatur</Badge>
                  </div>
                );
              }

              const utilizationPct = Math.round(status.utilization * 100);
              const barPct = Math.min(100, utilizationPct);
              const exceeded =
                status.budget_amount > 0 &&
                status.actual_expense >= status.budget_amount;

              return (
                <div
                  key={status.id}
                  className="flex flex-col gap-3 rounded-lg border border-border p-4"
                >
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <div>
                      <p className="font-semibold text-foreground">{title}</p>
                      <p className="text-xs text-muted-foreground">
                        {periodLabel} • Aktual{" "}
                        <strong className="tabular-nums text-foreground">
                          {formatRupiah(status.actual_expense)}
                        </strong>{" "}
                        dari{" "}
                        <span className="tabular-nums">
                          {formatRupiah(status.budget_amount)}
                        </span>
                      </p>
                    </div>
                    <Badge variant={exceeded ? "accent" : "secondary"}>
                      {utilizationPct}% terpakai
                    </Badge>
                  </div>

                  <div
                    className="h-2.5 w-full overflow-hidden rounded-full bg-muted"
                    aria-hidden="true"
                  >
                    <div
                      className={
                        exceeded
                          ? "h-full rounded-full bg-sakuva-amber"
                          : "h-full rounded-full bg-sakuva-forest"
                      }
                      style={{ width: `${barPct}%` }}
                    />
                  </div>

                  <div className="flex flex-wrap items-end justify-between gap-3">
                    <form
                      action={updateBudgetAction}
                      className="flex flex-wrap items-end gap-2"
                    >
                      <input type="hidden" name="budget_id" value={status.id} />
                      <input
                        type="hidden"
                        name="period_id"
                        value={status.period_id}
                      />
                      <input
                        type="hidden"
                        name="category_id"
                        value={status.category_id ?? ""}
                      />
                      <div className="flex flex-col gap-1">
                        <Label htmlFor={`budget-amount-${status.id}`}>
                          Ubah nominal (Rp)
                        </Label>
                        <Input
                          id={`budget-amount-${status.id}`}
                          name="budget_amount"
                          inputMode="numeric"
                          defaultValue={String(status.budget_amount)}
                          className="w-40"
                        />
                      </div>
                      <Button type="submit" variant="outline" size="sm">
                        Perbarui
                      </Button>
                    </form>

                    <form action={deleteBudgetAction}>
                      <input type="hidden" name="budget_id" value={status.id} />
                      <Button type="submit" variant="destructive" size="sm">
                        Hapus
                      </Button>
                    </form>
                  </div>
                </div>
              );
            })
          )}
        </CardContent>
      </Card>

      <Card>
        <CardHeader className="pb-3">
          <CardTitle className="text-base">
            Simulasi Rencana &amp; Latihan Keputusan (Estimasi)
          </CardTitle>
          <CardDescription>
            Uji dampak pembelian, pengurangan pengeluaran, atau kejadian tak
            terduga tanpa mengubah transaksi atau anggaran aktualmu.
          </CardDescription>
        </CardHeader>
        <CardContent className="flex flex-wrap gap-3">
          <Link
            href={
              defaultPeriodId
                ? `/what-if?period_id=${encodeURIComponent(defaultPeriodId)}`
                : "/what-if"
            }
            prefetch={false}
            className="inline-flex min-h-11 items-center rounded-lg border border-sakuva-forest/30 bg-card px-4 py-2 text-sm font-semibold text-sakuva-forest no-underline transition-colors hover:bg-sakuva-mint/15"
          >
            Buka Simulasi What If?
          </Link>
          <Link
            href="/scenario-lab"
            prefetch={false}
            className="inline-flex min-h-11 items-center rounded-lg border border-border bg-card px-4 py-2 text-sm font-semibold text-sakuva-dark no-underline transition-colors hover:bg-muted"
          >
            Buka Scenario Lab
          </Link>
        </CardContent>
      </Card>
    </main>
  );
}
