import { Badge } from "@/components/ui/badge";
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from "@/components/ui/card";
import { formatRupiah } from "@/lib/format/rupiah";
import type { CategoryExpenseTotal, TrendPoint } from "@/schemas/financial";

type DashboardChartsProps = {
  categories: CategoryExpenseTotal[];
  trends: TrendPoint[];
};

export function DashboardCharts({ categories, trends }: DashboardChartsProps) {
  const maxCategoryAmount = categories.reduce(
    (max, item) => (item.total_amount > max ? item.total_amount : max),
    0,
  );
  const maxTrendAmount = trends.reduce(
    (max, point) => (point.total_expense > max ? point.total_expense : max),
    0,
  );

  return (
    <div className="grid gap-6 lg:grid-cols-2">
      <Card>
        <CardHeader>
          <div className="flex flex-wrap items-center justify-between gap-2">
            <CardTitle>Pengeluaran per Kategori</CardTitle>
            <Badge variant="secondary">Data aktual</Badge>
          </div>
          <CardDescription>
            Ringkasan pengeluaran aktual yang sudah tercatat pada periode ini.
          </CardDescription>
        </CardHeader>
        <CardContent>
          {categories.length === 0 ? (
            <p className="text-sm text-muted-foreground">
              Belum ada pengeluaran tercatat per kategori pada periode ini.
            </p>
          ) : (
            <ul className="flex flex-col gap-3" aria-label="Pengeluaran per kategori">
              {categories.map((item) => {
                const widthPct =
                  maxCategoryAmount > 0
                    ? Math.max(
                        4,
                        Math.round(
                          (item.total_amount / maxCategoryAmount) * 100,
                        ),
                      )
                    : 0;
                return (
                  <li key={item.category_id} className="flex flex-col gap-1">
                    <div className="flex items-center justify-between gap-2 text-sm">
                      <span className="font-medium text-foreground">
                        {item.category_name}
                      </span>
                      <span className="font-semibold tabular-nums text-foreground">
                        {formatRupiah(item.total_amount)}
                      </span>
                    </div>
                    <div
                      className="h-2.5 w-full overflow-hidden rounded-full bg-muted"
                      aria-hidden="true"
                    >
                      <div
                        className="h-full rounded-full bg-sakuva-forest"
                        style={{ width: `${widthPct}%` }}
                      />
                    </div>
                  </li>
                );
              })}
            </ul>
          )}
        </CardContent>
      </Card>

      <Card>
        <CardHeader>
          <div className="flex flex-wrap items-center justify-between gap-2">
            <CardTitle>Tren Pengeluaran Harian</CardTitle>
            <Badge variant="secondary">Data aktual</Badge>
          </div>
          <CardDescription>
            Menampilkan hari yang sudah terkonfirmasi saja. Hari tanpa
            konfirmasi tidak ditampilkan sebagai Rp0.
          </CardDescription>
        </CardHeader>
        <CardContent>
          {trends.length === 0 ? (
            <p className="text-sm text-muted-foreground">
              Belum ada titik tren harian yang terkonfirmasi untuk periode ini.
            </p>
          ) : (
            <div className="flex flex-col gap-3">
              <svg
                role="img"
                aria-label="Grafik batang tren pengeluaran harian aktual"
                viewBox={`0 0 ${Math.max(trends.length * 40, 200)} 120`}
                className="h-32 w-full rounded-lg bg-muted/40 p-2"
              >
                {trends.map((point, index) => {
                  const barHeight =
                    maxTrendAmount > 0
                      ? Math.max(
                          point.total_expense > 0 ? 8 : 2,
                          Math.round(
                            (point.total_expense / maxTrendAmount) * 90,
                          ),
                        )
                      : 2;
                  const x = index * 40 + 8;
                  const y = 104 - barHeight;
                  return (
                    <g key={point.date}>
                      <rect
                        x={x}
                        y={y}
                        width={24}
                        height={barHeight}
                        rx={4}
                        fill="#143D35"
                      >
                        <title>
                          {point.date}: {formatRupiah(point.total_expense)}
                        </title>
                      </rect>
                    </g>
                  );
                })}
              </svg>
              <ul className="grid gap-1.5 text-xs text-muted-foreground sm:grid-cols-2">
                {trends.slice(-8).map((point) => (
                  <li
                    key={point.date}
                    className="flex items-center justify-between rounded-md border border-border px-2.5 py-1.5"
                  >
                    <span>{point.date}</span>
                    <span className="font-semibold tabular-nums text-foreground">
                      {formatRupiah(point.total_expense)}
                    </span>
                  </li>
                ))}
              </ul>
            </div>
          )}
        </CardContent>
      </Card>
    </div>
  );
}
