import { ExpenseTrendChart } from "@/components/portal/expense-trend-chart";
import { Badge } from "@/components/ui/badge";
import { formatRupiah } from "@/lib/format/rupiah";
import type { CategoryExpenseTotal, TrendPoint } from "@/schemas/financial";

type DashboardChartsProps = {
  categories: CategoryExpenseTotal[];
  trends: TrendPoint[];
};

export function DashboardCharts({ categories, trends }: DashboardChartsProps) {
  const totalCategoryExpense = categories.reduce(
    (sum, item) => sum + item.total_amount,
    0,
  );
  const maxCategory = categories.reduce(
    (max, item) => Math.max(max, item.total_amount),
    0,
  );

  return (
    <div className="grid gap-5 lg:grid-cols-[1.35fr_0.95fr]">
      <ExpenseTrendChart trends={trends} />

      <section
        aria-labelledby="category-breakdown-heading"
        className="flex flex-col gap-5 rounded-2xl border border-border-strong/70 bg-card p-5 sm:p-6"
      >
        <div className="flex flex-wrap items-start justify-between gap-2">
          <div className="flex flex-col gap-1">
            <div className="flex flex-wrap items-center gap-2">
              <h2
                id="category-breakdown-heading"
                className="text-lg font-bold tracking-tight text-foreground sm:text-xl"
              >
                Pengeluaran per Kategori
              </h2>
              <Badge variant="secondary">Data aktual</Badge>
            </div>
            <p className="text-sm leading-relaxed text-muted-foreground">
              Distribusi pengeluaran dari transaksi aktual yang tercatat.
            </p>
          </div>
        </div>

        {categories.length === 0 ? (
          <div className="rounded-xl border border-dashed border-border-strong bg-background px-5 py-8 text-center">
            <p className="text-[15px] font-semibold text-foreground">
              Belum ada rincian kategori pengeluaran.
            </p>
            <p className="mt-1 text-sm text-muted-foreground">
              Tambahkan transaksi pengeluaran agar porsi tiap kategori terlihat
              di sini.
            </p>
          </div>
        ) : (
          <ol className="m-0 flex list-none flex-col divide-y divide-border/80 p-0">
            {categories.map((item, idx) => {
              const barPct =
                maxCategory > 0
                  ? Math.max(4, Math.round((item.total_amount / maxCategory) * 100))
                  : 0;
              const sharePct =
                totalCategoryExpense > 0
                  ? Math.round((item.total_amount / totalCategoryExpense) * 100)
                  : 0;
              return (
                <li
                  key={item.category_id}
                  className="flex flex-col gap-2 py-3.5 first:pt-0 last:pb-0"
                >
                  <div className="flex items-baseline justify-between gap-3">
                    <span className="flex min-w-0 items-baseline gap-2">
                      <span className="sakuva-number text-xs font-bold text-muted-foreground">
                        {String(idx + 1).padStart(2, "0")}
                      </span>
                      <span className="truncate text-[15px] font-semibold text-foreground">
                        {item.category_name}
                      </span>
                    </span>
                    <span className="sakuva-number shrink-0 text-right text-[15px] font-bold text-foreground">
                      {formatRupiah(item.total_amount)}
                      <span className="ml-1.5 text-xs font-medium text-muted-foreground">
                        ({sharePct}%)
                      </span>
                    </span>
                  </div>
                  <div
                    className="h-2 w-full overflow-hidden rounded-full bg-muted"
                    aria-hidden="true"
                  >
                    <div
                      className={
                        idx === 0
                          ? "h-full rounded-full bg-primary"
                          : "h-full rounded-full bg-primary/70"
                      }
                      style={{ width: `${barPct}%` }}
                    />
                  </div>
                </li>
              );
            })}
          </ol>
        )}
      </section>
    </div>
  );
}
