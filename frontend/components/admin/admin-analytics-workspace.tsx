import Link from "next/link";
import { BarChart3, Lock, ShieldCheck } from "lucide-react";

import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { Badge } from "@/components/ui/badge";
import {
  ADMIN_TIME_WINDOW_OPTIONS,
  formatAdminTimeWindowLabel,
  formatSuppressionMeta,
  getAnalyticsMetricMeta,
} from "@/lib/admin/admin-view";
import type {
  AdminAggregate,
  AdminAggregateMeta,
  AdminTimeWindow,
} from "@/schemas/admin";

type AdminAnalyticsWorkspaceProps = {
  window: AdminTimeWindow;
  overview: AdminAggregate[];
  overviewMeta: AdminAggregateMeta;
  overviewError: string | null;
  learning: AdminAggregate[];
  learningMeta: AdminAggregateMeta;
  learningError: string | null;
};

function AggregateMetricCard({ item }: { item: AdminAggregate }) {
  const meta = getAnalyticsMetricMeta(item.metric);
  if (item.suppressed) {
    const suppression = formatSuppressionMeta(item.suppression_reason);
    return (
      <article
        className="flex flex-col justify-between gap-3 rounded-xl border border-dashed border-sakuva-amber/70 bg-sakuva-amber/5 p-4"
        data-metric={item.metric}
        data-suppressed="true"
      >
        <div className="flex flex-wrap items-start justify-between gap-2">
          <h3 className="min-w-0 text-sm font-semibold text-sakuva-dark">
            {meta.label}
          </h3>
          <Badge variant="accent" className="shrink-0 gap-1">
            <Lock className="h-3 w-3" aria-hidden="true" />
            {suppression.badgeLabel}
          </Badge>
        </div>
        <p className="text-2xl font-bold tracking-tight text-muted-foreground">
          —
        </p>
        <p className="text-xs leading-relaxed text-muted-foreground">
          {suppression.explanation}
        </p>
      </article>
    );
  }

  const formattedValue =
    item.value === null
      ? "—"
      : new Intl.NumberFormat("id-ID").format(item.value);

  return (
    <article
      className="flex flex-col justify-between gap-3 rounded-xl border border-border bg-card p-4 shadow-xs"
      data-metric={item.metric}
      data-suppressed="false"
    >
      <div className="flex flex-wrap items-start justify-between gap-2">
        <h3 className="min-w-0 text-sm font-semibold text-sakuva-dark">
          {meta.label}
        </h3>
        <Badge variant="secondary" className="shrink-0">
          Kohort n = {item.cohort_size ?? "—"}
        </Badge>
      </div>
      <div className="flex items-baseline gap-1.5">
        <span className="text-2xl font-bold tracking-tight tabular-nums text-sakuva-forest">
          {formattedValue}
        </span>
        <span className="text-xs font-medium text-muted-foreground">
          {meta.unit}
        </span>
      </div>
      <p className="text-xs leading-relaxed text-muted-foreground">
        {meta.description}
      </p>
    </article>
  );
}

export function AdminAnalyticsWorkspace({
  window,
  overview,
  overviewMeta,
  overviewError,
  learning,
  learningMeta,
  learningError,
}: AdminAnalyticsWorkspaceProps) {
  const windowLabel = formatAdminTimeWindowLabel(window);
  const overviewDynamic = overview.filter((item) =>
    item.metric.startsWith("account_age_group:"),
  );
  const overviewFixed = overview.filter(
    (item) => !item.metric.startsWith("account_age_group:"),
  );

  const learningDynamic = learning.filter((item) =>
    item.metric.startsWith("guidance_module_learners:"),
  );
  const learningFixed = learning.filter(
    (item) => !item.metric.startsWith("guidance_module_learners:"),
  );

  return (
    <main className="flex flex-col gap-6">
      <div className="flex flex-col gap-3 border-b border-border pb-4 md:flex-row md:items-end md:justify-between">
        <div className="flex flex-col gap-1">
          <div className="flex flex-wrap items-center gap-2">
            <BarChart3
              className="h-5 w-5 text-sakuva-forest"
              aria-hidden="true"
            />
            <h1 className="text-2xl font-bold tracking-tight text-sakuva-dark">
              Analitik Agregat Admin
            </h1>
            <Badge variant="secondary">C-02 / P5-D05 Hybrid</Badge>
          </div>
          <p className="max-w-2xl text-sm leading-relaxed text-muted-foreground">
            Statistik agregat penggunaan fitur, kapabilitas finansial, dan
            keterlibatan panduan kontekstual (read/completed, tanpa metrik
            kuis). Jendela aktif:{" "}
            <strong className="text-sakuva-dark">{windowLabel}</strong>{" "}
            (Asia/Jakarta).
          </p>
        </div>

        <nav
          aria-label="Pilih jendela pelaporan analitik"
          className="flex flex-wrap items-center gap-2"
        >
          {ADMIN_TIME_WINDOW_OPTIONS.map((option) => {
            const isActive = option.value === window;
            return (
              <Link
                key={option.value}
                href={`/admin/analytics?window=${option.value}`}
                prefetch={false}
                aria-current={isActive ? "page" : undefined}
                className={
                  isActive
                    ? "inline-flex min-h-11 items-center rounded-lg bg-sakuva-forest px-4 py-2 text-sm font-semibold text-white no-underline"
                    : "inline-flex min-h-11 items-center rounded-lg border border-border bg-card px-4 py-2 text-sm font-medium text-sakuva-dark no-underline transition-colors hover:bg-muted"
                }
              >
                {option.label}
              </Link>
            );
          })}
        </nav>
      </div>

      <Alert variant="info">
        <ShieldCheck className="h-4 w-4" aria-hidden="true" />
        <AlertTitle>Perlindungan Privasi &amp; Batas Akses Analitik</AlertTitle>
        <AlertDescription>
          Seluruh angka bersifat agregat dengan supresi seragam untuk kohort n
          &lt; 5 (termasuk n = 0) serta supresi komplementer untuk mencegah
          rekonstruksi sel tersembunyi. Akses dibatasi 20 permintaan per 60
          detik per admin per endpoint dan dicatat otomatis secara immutable.
          Transaksi, saldo, maupun data pribadi pengguna tidak pernah
          ditampilkan.
        </AlertDescription>
      </Alert>

      {/* Section 1: Overview Analytics */}
      <section aria-labelledby="admin-overview-heading" className="flex flex-col gap-4">
        <div className="flex flex-wrap items-center justify-between gap-2">
          <h2
            id="admin-overview-heading"
            className="text-lg font-semibold text-sakuva-dark"
          >
            Ringkasan Platform &amp; Adopsi Fitur
          </h2>
          <Badge variant="outline">Window: {overviewMeta.window}</Badge>
        </div>

        {overviewError ? (
          <Alert variant="destructive" role="alert">
            <AlertTitle>Ringkasan Analitik Belum Dapat Dimuat</AlertTitle>
            <AlertDescription>{overviewError}</AlertDescription>
          </Alert>
        ) : (
          <>
            <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3">
              {overviewFixed.map((item) => (
                <AggregateMetricCard key={item.metric} item={item} />
              ))}
            </div>

            {overviewDynamic.length > 0 && (
              <div className="flex flex-col gap-2">
                <h3 className="text-sm font-semibold text-sakuva-dark">
                  Distribusi Kelompok Usia (Kohort &ge; 5)
                </h3>
                <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3">
                  {overviewDynamic.map((item) => (
                    <AggregateMetricCard key={item.metric} item={item} />
                  ))}
                </div>
              </div>
            )}

            {overviewMeta.has_suppressed_buckets && (
              <p className="text-xs text-muted-foreground">
                Catatan privasi: sebagian bucket distribusi dinamis dihilangkan
                karena berada di bawah ambang kohort n &ge; 5 atau untuk
                mencegah inferensi pengurangan (P5-D05 Hybrid).
              </p>
            )}
          </>
        )}
      </section>

      {/* Section 2: Learning & Financial Capability Analytics */}
      <section aria-labelledby="admin-learning-heading" className="flex flex-col gap-4">
        <div className="flex flex-wrap items-center justify-between gap-2">
          <h2
            id="admin-learning-heading"
            className="text-lg font-semibold text-sakuva-dark"
          >
            Kapabilitas Finansial &amp; Keterlibatan Panduan
          </h2>
          <Badge variant="outline">Tanpa Metrik Kuis</Badge>
        </div>

        {learningError ? (
          <Alert variant="destructive" role="alert">
            <AlertTitle>Analitik Kapabilitas Belum Dapat Dimuat</AlertTitle>
            <AlertDescription>{learningError}</AlertDescription>
          </Alert>
        ) : (
          <>
            <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3">
              {learningFixed.map((item) => (
                <AggregateMetricCard key={item.metric} item={item} />
              ))}
            </div>

            {learningDynamic.length > 0 && (
              <div className="flex flex-col gap-2">
                <h3 className="text-sm font-semibold text-sakuva-dark">
                  Keterlibatan Modul Panduan Terpublikasi (Kohort &ge; 5)
                </h3>
                <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3">
                  {learningDynamic.map((item) => (
                    <AggregateMetricCard key={item.metric} item={item} />
                  ))}
                </div>
              </div>
            )}

            {learningMeta.has_suppressed_buckets && (
              <p className="text-xs text-muted-foreground">
                Catatan privasi: sebagian bucket modul panduan dengan kohort
                pembaca &lt; 5 dihilangkan secara otomatis (P5-D05 Hybrid).
              </p>
            )}
          </>
        )}
      </section>
    </main>
  );
}

