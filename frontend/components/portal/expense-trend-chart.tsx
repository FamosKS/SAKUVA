"use client";

import { useCallback, useId, useMemo, useState } from "react";
import type { KeyboardEvent, PointerEvent } from "react";

import { Badge } from "@/components/ui/badge";
import { formatRupiah } from "@/lib/format/rupiah";
import type { TrendPoint } from "@/schemas/financial";

type ExpenseTrendChartProps = {
  trends: TrendPoint[];
};

const SHORT_MONTHS_ID = [
  "Jan",
  "Feb",
  "Mar",
  "Apr",
  "Mei",
  "Jun",
  "Jul",
  "Agu",
  "Sep",
  "Okt",
  "Nov",
  "Des",
] as const;

export function formatShortDateId(isoDate: string): string {
  const parts = isoDate.split("-");
  if (parts.length !== 3) {
    return isoDate;
  }
  const monthIdx = Number.parseInt(parts[1], 10) - 1;
  const day = Number.parseInt(parts[2], 10);
  if (
    !Number.isInteger(day) ||
    !Number.isInteger(monthIdx) ||
    monthIdx < 0 ||
    monthIdx > 11
  ) {
    return isoDate;
  }
  return `${day} ${SHORT_MONTHS_ID[monthIdx]}`;
}

export function formatCompactRupiahAxis(amount: number): string {
  if (amount <= 0) {
    return "Rp0";
  }
  if (amount >= 1_000_000) {
    const millions = amount / 1_000_000;
    const formatted = Number.isInteger(millions)
      ? String(millions)
      : millions.toFixed(1).replace(".", ",");
    return `Rp${formatted}jt`;
  }
  if (amount >= 1_000) {
    const thousands = amount / 1_000;
    const formatted = Number.isInteger(thousands)
      ? String(thousands)
      : thousands.toFixed(1).replace(".", ",");
    return `Rp${formatted}rb`;
  }
  return `Rp${amount}`;
}

export function computeNiceAxisTicks(maxValue: number, tickCount = 4): number[] {
  const safeMax = Math.max(maxValue, 0);
  if (safeMax === 0) {
    return [0, 25_000, 50_000, 75_000];
  }
  const intervals = Math.max(tickCount - 1, 1);
  const rawStep = safeMax / intervals;
  const magnitude = 10 ** Math.floor(Math.log10(rawStep));
  const normalized = rawStep / magnitude;
  let niceMultiplier = 10;
  if (normalized <= 1) {
    niceMultiplier = 1;
  } else if (normalized <= 2) {
    niceMultiplier = 2;
  } else if (normalized <= 2.5) {
    niceMultiplier = 2.5;
  } else if (normalized <= 5) {
    niceMultiplier = 5;
  }
  const step = Math.max(1, Math.round(niceMultiplier * magnitude));
  return Array.from({ length: intervals + 1 }, (_, i) => i * step);
}

type ChartCoord = {
  x: number;
  y: number;
  point: TrendPoint;
};

/**
 * Fritsch-Carlson monotone cubic spline so the financial trend line stays
 * smooth without ever overshooting below zero or creating artificial spikes.
 */
export function buildMonotoneLinePath(coords: readonly ChartCoord[]): string {
  if (coords.length === 0) {
    return "";
  }
  if (coords.length === 1) {
    return `M ${coords[0].x.toFixed(1)} ${coords[0].y.toFixed(1)}`;
  }

  const n = coords.length;
  const dx: number[] = [];
  const dy: number[] = [];
  const slopes: number[] = [];

  for (let i = 0; i < n - 1; i += 1) {
    const deltaX = coords[i + 1].x - coords[i].x;
    const deltaY = coords[i + 1].y - coords[i].y;
    dx.push(deltaX);
    dy.push(deltaY);
    slopes.push(deltaX === 0 ? 0 : deltaY / deltaX);
  }

  const tangents: number[] = new Array(n).fill(0);
  tangents[0] = slopes[0];
  tangents[n - 1] = slopes[n - 2];

  for (let i = 1; i < n - 1; i += 1) {
    if (slopes[i - 1] * slopes[i] <= 0) {
      tangents[i] = 0;
    } else {
      tangents[i] = (slopes[i - 1] + slopes[i]) / 2;
    }
  }

  for (let i = 0; i < n - 1; i += 1) {
    if (slopes[i] === 0) {
      tangents[i] = 0;
      tangents[i + 1] = 0;
    } else {
      const alpha = tangents[i] / slopes[i];
      const beta = tangents[i + 1] / slopes[i];
      const hyp = Math.hypot(alpha, beta);
      if (hyp > 3) {
        const factor = 3 / hyp;
        tangents[i] = factor * alpha * slopes[i];
        tangents[i + 1] = factor * beta * slopes[i];
      }
    }
  }

  let path = `M ${coords[0].x.toFixed(1)} ${coords[0].y.toFixed(1)}`;
  for (let i = 0; i < n - 1; i += 1) {
    const seg = dx[i] / 3;
    const cp1x = coords[i].x + seg;
    const cp1y = coords[i].y + tangents[i] * seg;
    const cp2x = coords[i + 1].x - seg;
    const cp2y = coords[i + 1].y - tangents[i + 1] * seg;
    path += ` C ${cp1x.toFixed(1)} ${cp1y.toFixed(1)}, ${cp2x.toFixed(1)} ${cp2y.toFixed(1)}, ${coords[i + 1].x.toFixed(1)} ${coords[i + 1].y.toFixed(1)}`;
  }
  return path;
}

const CHART_WIDTH = 640;
const CHART_HEIGHT = 250;
const PAD_LEFT = 68;
const PAD_RIGHT = 20;
const PAD_TOP = 18;
const PAD_BOTTOM = 36;
const PLOT_WIDTH = CHART_WIDTH - PAD_LEFT - PAD_RIGHT;
const PLOT_HEIGHT = CHART_HEIGHT - PAD_TOP - PAD_BOTTOM;

export function ExpenseTrendChart({ trends }: ExpenseTrendChartProps) {
  const gradientId = useId();
  const [activeIndex, setActiveIndex] = useState<number | null>(null);

  const sortedTrends = useMemo(
    () =>
      [...trends].sort((a, b) => a.date.localeCompare(b.date)),
    [trends],
  );

  const summary = useMemo(() => {
    if (sortedTrends.length === 0) {
      return { total: 0, average: 0, peak: null as TrendPoint | null };
    }
    let total = 0;
    let peak = sortedTrends[0];
    for (const point of sortedTrends) {
      total += point.total_expense;
      if (point.total_expense > peak.total_expense) {
        peak = point;
      }
    }
    return {
      total,
      average: Math.round(total / sortedTrends.length),
      peak,
    };
  }, [sortedTrends]);

  const maxExpense = summary.peak?.total_expense ?? 0;
  const ticks = useMemo(() => computeNiceAxisTicks(maxExpense, 4), [maxExpense]);
  const axisTop = ticks[ticks.length - 1] ?? 1;

  const coords: ChartCoord[] = useMemo(() => {
    const count = sortedTrends.length;
    return sortedTrends.map((point, idx) => {
      const x =
        count === 1
          ? PAD_LEFT + PLOT_WIDTH / 2
          : PAD_LEFT + (idx / (count - 1)) * PLOT_WIDTH;
      const clampedValue = Math.max(0, point.total_expense);
      const y = PAD_TOP + PLOT_HEIGHT - (clampedValue / axisTop) * PLOT_HEIGHT;
      return { x, y, point };
    });
  }, [sortedTrends, axisTop]);

  const linePath = useMemo(() => buildMonotoneLinePath(coords), [coords]);
  const areaPath = useMemo(() => {
    if (coords.length < 2) {
      return "";
    }
    const baseY = (PAD_TOP + PLOT_HEIGHT).toFixed(1);
    const first = coords[0];
    const last = coords[coords.length - 1];
    return `${linePath} L ${last.x.toFixed(1)} ${baseY} L ${first.x.toFixed(1)} ${baseY} Z`;
  }, [coords, linePath]);

  const xLabelIndices = useMemo(() => {
    const n = coords.length;
    if (n <= 5) {
      return coords.map((_, i) => i);
    }
    const step = Math.ceil((n - 1) / 4);
    const set = new Set<number>([0, n - 1]);
    for (let i = step; i < n - 1; i += step) {
      if (n - 1 - i >= Math.floor(step / 2)) {
        set.add(i);
      }
    }
    return Array.from(set).sort((a, b) => a - b);
  }, [coords]);

  const resolvedIndex =
    activeIndex !== null && activeIndex >= 0 && activeIndex < coords.length
      ? activeIndex
      : null;
  const activeCoord = resolvedIndex !== null ? coords[resolvedIndex] : null;

  const handlePointer = useCallback(
    (event: PointerEvent<SVGSVGElement>) => {
      if (coords.length === 0) {
        return;
      }
      const rect = event.currentTarget.getBoundingClientRect();
      if (rect.width <= 0) {
        return;
      }
      const relativeX = ((event.clientX - rect.left) / rect.width) * CHART_WIDTH;
      let nearestIdx = 0;
      let bestDist = Infinity;
      for (let i = 0; i < coords.length; i += 1) {
        const dist = Math.abs(coords[i].x - relativeX);
        if (dist < bestDist) {
          bestDist = dist;
          nearestIdx = i;
        }
      }
      setActiveIndex(nearestIdx);
    },
    [coords],
  );

  const handleKeyDown = useCallback(
    (event: KeyboardEvent<HTMLDivElement>) => {
      if (coords.length === 0) {
        return;
      }
      if (event.key === "ArrowRight") {
        event.preventDefault();
        setActiveIndex((prev) =>
          prev === null ? 0 : Math.min(coords.length - 1, prev + 1),
        );
      } else if (event.key === "ArrowLeft") {
        event.preventDefault();
        setActiveIndex((prev) =>
          prev === null ? coords.length - 1 : Math.max(0, prev - 1),
        );
      } else if (event.key === "Home") {
        event.preventDefault();
        setActiveIndex(0);
      } else if (event.key === "End") {
        event.preventDefault();
        setActiveIndex(coords.length - 1);
      } else if (event.key === "Escape") {
        setActiveIndex(null);
      }
    },
    [coords.length],
  );

  return (
    <section
      aria-labelledby="trend-chart-heading"
      className="flex flex-col gap-5 rounded-2xl border border-border-strong/70 bg-card p-5 sm:p-6"
    >
      <div className="flex flex-wrap items-start justify-between gap-3">
        <div className="flex flex-col gap-1">
          <div className="flex flex-wrap items-center gap-2">
            <h2
              id="trend-chart-heading"
              className="text-lg font-bold tracking-tight text-foreground sm:text-xl"
            >
              Tren Pengeluaran Harian
            </h2>
            <Badge variant="secondary">Data aktual</Badge>
          </div>
          <p className="text-sm leading-relaxed text-muted-foreground">
            Menampilkan hari dengan catatan terkonfirmasi. Hari yang belum
            dikonfirmasi tidak dihitung sebagai Rp0.
          </p>
        </div>
      </div>

      {sortedTrends.length === 0 ? (
        <div className="rounded-xl border border-dashed border-border-strong bg-background px-5 py-8 text-center">
          <p className="text-[15px] font-semibold text-foreground">
            Belum ada titik tren pengeluaran untuk periode ini.
          </p>
          <p className="mt-1 text-sm text-muted-foreground">
            Catat transaksi atau konfirmasi tracking harian agar grafik tren
            mulai terbentuk.
          </p>
        </div>
      ) : (
        <>
          {/* Concise KPI strip for immediate financial scan */}
          <dl className="grid grid-cols-1 gap-3 border-y border-border py-3.5 sm:grid-cols-3 sm:divide-x sm:divide-border sm:gap-0">
            <div className="flex flex-col gap-0.5 sm:pr-4">
              <dt className="text-xs font-semibold uppercase tracking-wider text-muted-foreground">
                Total Terkonfirmasi ({sortedTrends.length} hari)
              </dt>
              <dd className="sakuva-number text-lg font-bold text-foreground">
                {formatRupiah(summary.total)}
              </dd>
            </div>
            <div className="flex flex-col gap-0.5 sm:px-4">
              <dt className="text-xs font-semibold uppercase tracking-wider text-muted-foreground">
                Rata-Rata / Hari Tercatat
              </dt>
              <dd className="sakuva-number text-lg font-bold text-primary">
                {formatRupiah(summary.average)}
              </dd>
            </div>
            <div className="flex flex-col gap-0.5 sm:pl-4">
              <dt className="text-xs font-semibold uppercase tracking-wider text-muted-foreground">
                Puncak Harian
              </dt>
              <dd className="sakuva-number text-lg font-bold text-foreground">
                {summary.peak ? formatRupiah(summary.peak.total_expense) : "Rp0"}
                {summary.peak ? (
                  <span className="ml-1.5 text-xs font-medium text-muted-foreground">
                    ({formatShortDateId(summary.peak.date)})
                  </span>
                ) : null}
              </dd>
            </div>
          </dl>

          {/* Interactive SVG Linear Chart Container */}
          <div
            role="figure"
            aria-label={`Grafik garis tren pengeluaran harian aktual untuk ${sortedTrends.length} hari terkonfirmasi. Gunakan tombol panah kiri dan kanan untuk meninjau tiap tanggal.`}
            tabIndex={0}
            onKeyDown={handleKeyDown}
            onFocus={() => {
              if (activeIndex === null && coords.length > 0) {
                setActiveIndex(coords.length - 1);
              }
            }}
            onBlur={() => setActiveIndex(null)}
            className="relative rounded-xl border border-border bg-background/60 p-2 pt-3 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2 sm:p-3"
          >
            {/* Live readout bar for hovered/focused data point */}
            <div
              aria-live="polite"
              className="mb-2 flex min-h-7 flex-wrap items-center justify-between gap-2 px-2 text-xs"
            >
              <div className="inline-flex items-center gap-2 text-muted-foreground">
                <span
                  className="inline-block h-0.5 w-4 rounded-full bg-primary"
                  aria-hidden="true"
                />
                <span className="font-semibold text-foreground">
                  Pengeluaran aktual harian (garis solid)
                </span>
              </div>
              {activeCoord ? (
                <div
                  data-testid="trend-active-readout"
                  className="inline-flex items-center gap-2 rounded-lg bg-surface-inverse px-2.5 py-1 text-xs font-semibold text-white"
                >
                  <span className="text-sakuva-mint">
                    {formatShortDateId(activeCoord.point.date)}
                  </span>
                  <span aria-hidden="true">·</span>
                  <span className="sakuva-number">
                    {formatRupiah(activeCoord.point.total_expense)}
                  </span>
                </div>
              ) : (
                <span className="text-muted-foreground">
                  Arahkan kursor atau gunakan panah ← / → untuk detail
                </span>
              )}
            </div>

            <svg
              viewBox={`0 0 ${CHART_WIDTH} ${CHART_HEIGHT}`}
              className="h-auto w-full select-none overflow-visible"
              onPointerMove={handlePointer}
              onPointerDown={handlePointer}
              onPointerLeave={() => setActiveIndex(null)}
            >
              <defs>
                <linearGradient id={gradientId} x1="0" y1="0" x2="0" y2="1">
                  <stop offset="0%" stopColor="#143D35" stopOpacity="0.16" />
                  <stop offset="100%" stopColor="#143D35" stopOpacity="0.01" />
                </linearGradient>
              </defs>

              {/* Horizontal gridlines + Rupiah Y-axis ticks */}
              {ticks.map((tick) => {
                const y =
                  PAD_TOP + PLOT_HEIGHT - (tick / axisTop) * PLOT_HEIGHT;
                const isBaseline = tick === 0;
                return (
                  <g key={tick}>
                    <line
                      x1={PAD_LEFT}
                      y1={y}
                      x2={CHART_WIDTH - PAD_RIGHT}
                      y2={y}
                      stroke={isBaseline ? "#B7C7BD" : "#DFE8E2"}
                      strokeWidth={isBaseline ? 1.25 : 1}
                      strokeDasharray={isBaseline ? undefined : "3 4"}
                    />
                    <text
                      x={PAD_LEFT - 10}
                      y={y + 4}
                      textAnchor="end"
                      fill="#52665F"
                      fontSize="11.5"
                      fontWeight="500"
                      className="sakuva-number"
                    >
                      {formatCompactRupiahAxis(tick)}
                    </text>
                  </g>
                );
              })}

              {/* Area fill under actual trend line */}
              {areaPath ? (
                <path d={areaPath} fill={`url(#${gradientId})`} />
              ) : null}

              {/* Smooth Deep Forest trend line */}
              {coords.length >= 2 ? (
                <path
                  d={linePath}
                  fill="none"
                  stroke="#143D35"
                  strokeWidth="2.5"
                  strokeLinecap="round"
                  strokeLinejoin="round"
                />
              ) : null}

              {/* Interactive vertical crosshair */}
              {activeCoord ? (
                <line
                  x1={activeCoord.x}
                  y1={PAD_TOP}
                  x2={activeCoord.x}
                  y2={PAD_TOP + PLOT_HEIGHT}
                  stroke="#71877B"
                  strokeWidth="1.25"
                  strokeDasharray="3 3"
                />
              ) : null}

              {/* Subtle data points — stronger highlight on active or single point */}
              {coords.map((coord, idx) => {
                const isSelected = resolvedIndex === idx;
                const showMarker =
                  isSelected || coords.length <= 10 || coords.length === 1;
                if (!showMarker) {
                  return null;
                }
                return (
                  <g key={coord.point.date}>
                    {isSelected ? (
                      <circle
                        cx={coord.x}
                        cy={coord.y}
                        r="8"
                        fill="#64D8A3"
                        fillOpacity="0.35"
                      />
                    ) : null}
                    <circle
                      cx={coord.x}
                      cy={coord.y}
                      r={isSelected ? "4.5" : "3"}
                      fill={isSelected ? "#143D35" : "#FFFFFF"}
                      stroke="#143D35"
                      strokeWidth={isSelected ? "2.5" : "2"}
                    >
                      <title>
                        {coord.point.date}:{" "}
                        {formatRupiah(coord.point.total_expense)}
                      </title>
                    </circle>
                  </g>
                );
              })}

              {/* Non-overlapping X-axis date labels */}
              {xLabelIndices.map((idx) => {
                const coord = coords[idx];
                const isFirst = idx === 0 && coords.length > 1;
                const isLast = idx === coords.length - 1 && coords.length > 1;
                return (
                  <text
                    key={coord.point.date}
                    x={coord.x}
                    y={CHART_HEIGHT - 10}
                    textAnchor={isFirst ? "start" : isLast ? "end" : "middle"}
                    fill="#52665F"
                    fontSize="11.5"
                    fontWeight="500"
                    className="sakuva-number"
                  >
                    {formatShortDateId(coord.point.date)}
                  </text>
                );
              })}
            </svg>
          </div>

          {/* Accessible tabular fallback per UI UX Pro Max Chart A11y rules */}
          <details className="rounded-xl border border-border bg-background/50 px-4 py-2.5 text-sm">
            <summary className="flex min-h-9 cursor-pointer items-center justify-between font-semibold text-primary">
              <span>Lihat rincian tabel pengeluaran harian ({sortedTrends.length} hari)</span>
            </summary>
            <div className="mt-3 overflow-x-auto">
              <table className="w-full border-collapse text-left text-sm">
                <thead>
                  <tr className="border-b border-border text-xs uppercase tracking-wider text-muted-foreground">
                    <th scope="col" className="py-2 pr-4 font-semibold">
                      Tanggal
                    </th>
                    <th scope="col" className="py-2 text-right font-semibold">
                      Pengeluaran Aktual
                    </th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-border/70">
                  {sortedTrends.map((point) => (
                    <tr key={point.date}>
                      <td className="sakuva-number py-2 pr-4 font-medium text-foreground">
                        {point.date}
                      </td>
                      <td className="sakuva-number py-2 text-right font-semibold text-foreground">
                        {formatRupiah(point.total_expense)}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </details>
        </>
      )}
    </section>
  );
}
