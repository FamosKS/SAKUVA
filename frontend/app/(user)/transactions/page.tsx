import Link from "next/link";

import { TransactionWorkspace } from "@/components/portal/transaction-workspace";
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
import { isValidIsoDate, isValidUuid } from "@/lib/portal/forms";
import { jakartaTodayIso, requireOnboardingComplete } from "@/lib/portal/server";
import type {
  Category,
  ExpenseTransaction,
  IncomeTransaction,
  Period,
  Template,
} from "@/schemas/financial";

import {
  createExpenseFormAction,
  createIncomeFormAction,
  createTemplateAction,
  deleteExpenseAction,
  deleteIncomeAction,
  deleteTemplateAction,
  updateExpenseAction,
  updateIncomeAction,
  updateTemplateAction,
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

function parsePositivePage(raw: string | undefined): number {
  if (!raw) {
    return 1;
  }
  const parsed = Number(raw);
  return Number.isSafeInteger(parsed) && parsed >= 1 ? parsed : 1;
}

export default async function TransactionsPage({
  searchParams,
}: {
  searchParams: SearchParams;
}) {
  const access = await requireOnboardingComplete();
  if (!access.ready) {
    return (
      <main className="flex flex-col gap-4">
        <h1 className="text-2xl font-bold text-sakuva-dark">Transaksi</h1>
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
  const rawStartDate = getParam(resolvedParams, "start_date");
  const filterStartDate =
    rawStartDate && isValidIsoDate(rawStartDate) ? rawStartDate : undefined;
  const rawEndDate = getParam(resolvedParams, "end_date");
  const filterEndDate =
    rawEndDate && isValidIsoDate(rawEndDate) ? rawEndDate : undefined;
  const page = parsePositivePage(getParam(resolvedParams, "page"));
  const pageSize = 20;

  let periods: Period[] = [];
  let categories: Category[] = [];
  let templates: Template[] = [];
  let suggestions: Template[] = [];
  let expenses: ExpenseTransaction[] = [];
  let incomes: IncomeTransaction[] = [];
  let loadError: string | null = null;

  try {
    [periods, categories, templates, suggestions, expenses, incomes] =
      await Promise.all([
        access.api.listPeriods(),
        access.api.listCategories(),
        access.api.listTemplates(),
        access.api.listTemplateSuggestions(),
        access.api.listExpenses({
          periodId: filterPeriodId,
          startDate: filterStartDate,
          endDate: filterEndDate,
          page,
          pageSize,
        }),
        access.api.listIncomes({
          periodId: filterPeriodId,
          startDate: filterStartDate,
          endDate: filterEndDate,
          page,
          pageSize,
        }),
      ]);
  } catch (error) {
    loadError = formatPortalError(error);
  }

  const todayIso = jakartaTodayIso();
  const defaultPeriodId =
    filterPeriodId ??
    periods.find((period) => period.status === "ACTIVE")?.id ??
    periods[0]?.id ??
    "";

  const expenseCategories = categories.filter(
    (item) => item.is_active && item.transaction_type === "EXPENSE",
  );
  const incomeCategories = categories.filter(
    (item) => item.is_active && item.transaction_type === "INCOME",
  );
  const categoryNameById = new Map(categories.map((c) => [c.id, c.name]));
  const categoryById = new Map(categories.map((c) => [c.id, c]));

  const optionsWithPreservedCategory = (
    activeCategories: Category[],
    currentCategoryId: string,
  ): Array<{ id: string; label: string }> => {
    const options = activeCategories.map((category) => ({
      id: category.id,
      label: category.name,
    }));
    if (options.some((option) => option.id === currentCategoryId)) {
      return options;
    }
    const existing = categoryById.get(currentCategoryId);
    if (!existing) {
      return options;
    }
    return [
      { id: existing.id, label: `${existing.name} (Nonaktif)` },
      ...options,
    ];
  };

  const buildPageHref = (nextPage: number) => {
    const params = new URLSearchParams();
    if (filterPeriodId) params.set("period_id", filterPeriodId);
    if (filterStartDate) params.set("start_date", filterStartDate);
    if (filterEndDate) params.set("end_date", filterEndDate);
    params.set("page", String(nextPage));
    return `/transactions?${params.toString()}`;
  };

  return (
    <main className="flex flex-col gap-6">
      <div className="flex flex-col gap-1">
        <h1 className="text-2xl font-bold tracking-tight text-sakuva-dark">
          Transaksi &amp; Template
        </h1>
        <p className="text-sm text-muted-foreground">
          Catat pemasukan dan pengeluaran harian Anda secara manual atau dengan
          bantuan template yang dikonfirmasi.
        </p>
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
          <AlertTitle>Gagal Memuat Data Transaksi</AlertTitle>
          <AlertDescription>{loadError}</AlertDescription>
        </Alert>
      ) : null}

      {periods.length === 0 ? (
        <Alert variant="warning">
          <AlertTitle>Periode Belum Tersedia</AlertTitle>
          <AlertDescription>
            Buat periode keuangan terlebih dahulu di{" "}
            <Link href="/settings" className="underline">
              Pengaturan
            </Link>{" "}
            sebelum mencatat transaksi.
          </AlertDescription>
        </Alert>
      ) : null}

      <TransactionWorkspace
        periods={periods}
        categories={categories}
        templates={templates}
        suggestions={suggestions}
        defaultPeriodId={defaultPeriodId}
        todayIso={todayIso}
        createExpenseAction={createExpenseFormAction}
        createIncomeAction={createIncomeFormAction}
      />

      <Card>
        <CardHeader>
          <CardTitle>Filter Riwayat Transaksi</CardTitle>
          <CardDescription>
            Saring daftar pengeluaran dan pemasukan berdasarkan periode atau
            rentang tanggal.
          </CardDescription>
        </CardHeader>
        <CardContent>
          <form method="get" className="grid gap-3 sm:grid-cols-4">
            <div className="flex flex-col gap-1">
              <Label htmlFor="filter-period">Periode</Label>
              <Select
                id="filter-period"
                name="period_id"
                defaultValue={filterPeriodId ?? ""}
              >
                <option value="">Semua periode</option>
                {periods.map((period) => (
                  <option key={period.id} value={period.id}>
                    {period.name}
                  </option>
                ))}
              </Select>
            </div>
            <div className="flex flex-col gap-1">
              <Label htmlFor="filter-start">Mulai tanggal</Label>
              <Input
                id="filter-start"
                name="start_date"
                type="date"
                defaultValue={filterStartDate ?? ""}
              />
            </div>
            <div className="flex flex-col gap-1">
              <Label htmlFor="filter-end">Sampai tanggal</Label>
              <Input
                id="filter-end"
                name="end_date"
                type="date"
                defaultValue={filterEndDate ?? ""}
              />
            </div>
            <div className="flex items-end gap-2">
              <Button type="submit" variant="outline">
                Terapkan Filter
              </Button>
              <Link
                href="/transactions"
                className="inline-flex min-h-11 items-center rounded-lg px-3 text-sm text-muted-foreground no-underline hover:bg-muted"
              >
                Reset
              </Link>
            </div>
          </form>
        </CardContent>
      </Card>

      <div className="grid gap-6 lg:grid-cols-2">
        <Card>
          <CardHeader>
            <CardTitle>Daftar Pengeluaran (Halaman {page})</CardTitle>
            <CardDescription>
              Ubah atau hapus pengeluaran yang sudah tercatat.
            </CardDescription>
          </CardHeader>
          <CardContent className="flex flex-col gap-4">
            {expenses.length === 0 ? (
              <p className="text-sm text-muted-foreground">
                Belum ada transaksi pengeluaran pada filter ini.
              </p>
            ) : (
              expenses.map((expense) => (
                <div
                  key={expense.id}
                  className="flex flex-col gap-3 rounded-lg border border-border p-3"
                >
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <div>
                      <p className="font-semibold tabular-nums text-foreground">
                        {formatRupiah(expense.amount)}
                      </p>
                      <p className="text-xs text-muted-foreground">
                        {expense.transaction_date} •{" "}
                        {categoryNameById.get(expense.category_id) ?? "Kategori"}
                      </p>
                    </div>
                    <Badge variant="outline">{expense.entry_mode}</Badge>
                  </div>

                  <form
                    action={updateExpenseAction}
                    className="grid gap-2 sm:grid-cols-2"
                  >
                    <input type="hidden" name="expense_id" value={expense.id} />
                    <input
                      type="hidden"
                      name="period_id"
                      value={expense.period_id}
                    />
                    <Select
                      name="category_id"
                      aria-label="Kategori pengeluaran"
                      defaultValue={expense.category_id}
                    >
                      {optionsWithPreservedCategory(
                        expenseCategories,
                        expense.category_id,
                      ).map((category) => (
                        <option key={category.id} value={category.id}>
                          {category.label}
                        </option>
                      ))}
                    </Select>
                    <Input
                      name="amount"
                      aria-label="Nominal pengeluaran"
                      inputMode="numeric"
                      defaultValue={String(expense.amount)}
                    />
                    <Input
                      name="transaction_date"
                      aria-label="Tanggal pengeluaran"
                      type="date"
                      defaultValue={expense.transaction_date}
                    />
                    <Input
                      name="note"
                      aria-label="Catatan pengeluaran"
                      defaultValue={expense.note ?? ""}
                      placeholder="Catatan"
                    />
                    <div className="flex flex-wrap gap-2 sm:col-span-2">
                      <Button type="submit" variant="outline" size="sm">
                        Simpan Perubahan
                      </Button>
                    </div>
                  </form>

                  <form action={deleteExpenseAction}>
                    <input type="hidden" name="expense_id" value={expense.id} />
                    <Button type="submit" variant="destructive" size="sm">
                      Hapus
                    </Button>
                  </form>
                </div>
              ))
            )}
          </CardContent>
        </Card>

        <Card>
          <CardHeader>
            <CardTitle>Daftar Pemasukan (Halaman {page})</CardTitle>
            <CardDescription>
              Ubah atau hapus pemasukan yang sudah tercatat.
            </CardDescription>
          </CardHeader>
          <CardContent className="flex flex-col gap-4">
            {incomes.length === 0 ? (
              <p className="text-sm text-muted-foreground">
                Belum ada transaksi pemasukan pada filter ini.
              </p>
            ) : (
              incomes.map((income) => (
                <div
                  key={income.id}
                  className="flex flex-col gap-3 rounded-lg border border-border p-3"
                >
                  <div>
                    <p className="font-semibold tabular-nums text-sakuva-forest">
                      {formatRupiah(income.amount, { showPlus: true })}
                    </p>
                    <p className="text-xs text-muted-foreground">
                      {income.transaction_date} •{" "}
                      {categoryNameById.get(income.category_id) ?? "Kategori"}
                    </p>
                  </div>

                  <form
                    action={updateIncomeAction}
                    className="grid gap-2 sm:grid-cols-2"
                  >
                    <input type="hidden" name="income_id" value={income.id} />
                    <input
                      type="hidden"
                      name="period_id"
                      value={income.period_id}
                    />
                    <Select
                      name="category_id"
                      aria-label="Kategori pemasukan"
                      defaultValue={income.category_id}
                    >
                      {optionsWithPreservedCategory(
                        incomeCategories,
                        income.category_id,
                      ).map((category) => (
                        <option key={category.id} value={category.id}>
                          {category.label}
                        </option>
                      ))}
                    </Select>
                    <Input
                      name="amount"
                      aria-label="Nominal pemasukan"
                      inputMode="numeric"
                      defaultValue={String(income.amount)}
                    />
                    <Input
                      name="transaction_date"
                      aria-label="Tanggal pemasukan"
                      type="date"
                      defaultValue={income.transaction_date}
                    />
                    <Input
                      name="note"
                      aria-label="Catatan pemasukan"
                      defaultValue={income.note ?? ""}
                      placeholder="Catatan"
                    />
                    <div className="flex flex-wrap gap-2 sm:col-span-2">
                      <Button type="submit" variant="outline" size="sm">
                        Simpan Perubahan
                      </Button>
                    </div>
                  </form>

                  <form action={deleteIncomeAction}>
                    <input type="hidden" name="income_id" value={income.id} />
                    <Button type="submit" variant="destructive" size="sm">
                      Hapus
                    </Button>
                  </form>
                </div>
              ))
            )}
          </CardContent>
        </Card>
      </div>

      <div className="flex items-center justify-between gap-3">
        {page > 1 ? (
          <Link
            href={buildPageHref(page - 1)}
            className="inline-flex min-h-11 items-center rounded-lg border border-border bg-card px-4 py-2 text-sm font-medium text-foreground no-underline hover:bg-muted"
          >
            Halaman Sebelumnya
          </Link>
        ) : (
          <span />
        )}
        {expenses.length === pageSize || incomes.length === pageSize ? (
          <Link
            href={buildPageHref(page + 1)}
            className="inline-flex min-h-11 items-center rounded-lg border border-border bg-card px-4 py-2 text-sm font-medium text-foreground no-underline hover:bg-muted"
          >
            Halaman Berikutnya
          </Link>
        ) : null}
      </div>

      <Card>
        <CardHeader>
          <CardTitle>Kelola Template Transaksi</CardTitle>
          <CardDescription>
            Simpan pengeluaran rutin sebagai template untuk mempercepat
            pengisian formulir (selalu memerlukan konfirmasi saat dipakai).
          </CardDescription>
        </CardHeader>
        <CardContent className="flex flex-col gap-5">
          <form
            action={createTemplateAction}
            className="grid gap-3 sm:grid-cols-4"
          >
            <div className="flex flex-col gap-1">
              <Label htmlFor="template-name">Nama template</Label>
              <Input
                id="template-name"
                name="name"
                placeholder="Contoh: Kopi Kampus"
                maxLength={120}
                required
              />
            </div>
            <div className="flex flex-col gap-1">
              <Label htmlFor="template-category">Kategori</Label>
              <Select
                id="template-category"
                name="category_id"
                defaultValue={expenseCategories[0]?.id ?? ""}
                required
              >
                {expenseCategories.map((category) => (
                  <option key={category.id} value={category.id}>
                    {category.name}
                  </option>
                ))}
              </Select>
            </div>
            <div className="flex flex-col gap-1">
              <Label htmlFor="template-amount">Saran nominal (Rp)</Label>
              <Input
                id="template-amount"
                name="suggested_amount"
                inputMode="numeric"
                placeholder="Opsional, mis. 15000"
              />
            </div>
            <div className="flex items-end">
              <Button type="submit" disabled={expenseCategories.length === 0}>
                Tambah Template
              </Button>
            </div>
          </form>

          {templates.length === 0 ? (
            <p className="text-sm text-muted-foreground">
              Belum ada template transaksi yang disimpan.
            </p>
          ) : (
            <div className="flex flex-col gap-3">
              {templates.map((template) => (
                <div
                  key={template.id}
                  className="flex flex-col gap-2 rounded-lg border border-border p-3"
                >
                  <form
                    action={updateTemplateAction}
                    className="grid gap-2 sm:grid-cols-4"
                  >
                    <input
                      type="hidden"
                      name="template_id"
                      value={template.id}
                    />
                    <Input
                      name="name"
                      aria-label="Nama template"
                      defaultValue={template.name}
                      required
                    />
                    <Select
                      name="category_id"
                      aria-label="Kategori template"
                      defaultValue={template.category_id}
                    >
                      {optionsWithPreservedCategory(
                        expenseCategories,
                        template.category_id,
                      ).map((category) => (
                        <option key={category.id} value={category.id}>
                          {category.label}
                        </option>
                      ))}
                    </Select>
                    <Input
                      name="suggested_amount"
                      aria-label="Nominal saran template"
                      inputMode="numeric"
                      defaultValue={
                        template.suggested_amount !== null
                          ? String(template.suggested_amount)
                          : ""
                      }
                      placeholder="Saran nominal"
                    />
                    <div className="flex gap-2">
                      <Button type="submit" variant="outline" size="sm">
                        Perbarui
                      </Button>
                    </div>
                  </form>
                  <div className="flex items-center justify-between gap-2 text-xs text-muted-foreground">
                    <span>Dipakai {template.use_count} kali</span>
                    <form action={deleteTemplateAction}>
                      <input
                        type="hidden"
                        name="template_id"
                        value={template.id}
                      />
                      <Button type="submit" variant="destructive" size="sm">
                        Hapus Template
                      </Button>
                    </form>
                  </div>
                </div>
              ))}
            </div>
          )}
        </CardContent>
      </Card>
    </main>
  );
}
