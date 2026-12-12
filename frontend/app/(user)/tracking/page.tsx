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
import { Textarea } from "@/components/ui/textarea";
import { FastApiError } from "@/lib/api/server";
import { formatRupiah } from "@/lib/format/rupiah";
import { formatPortalError } from "@/lib/portal/api";
import { isValidIsoDate } from "@/lib/portal/forms";
import { jakartaTodayIso, requireOnboardingComplete } from "@/lib/portal/server";
import type { DailyTracking, Period, TrackingStatus } from "@/schemas/financial";

import {
  createDailySummaryAction,
  updateDailyTrackingAction,
} from "./actions";

export const dynamic = "force-dynamic";

type SearchParams = Promise<Record<string, string | string[] | undefined>>;

const STATUS_DESCRIPTIONS: Record<
  TrackingStatus,
  { title: string; detail: string; variant: "default" | "secondary" | "accent" | "outline" }
> = {
  COMPLETE: {
    title: "Tercatat Lengkap",
    detail:
      "Seluruh pengeluaran detail untuk tanggal ini sudah Anda konfirmasi lengkap.",
    variant: "secondary",
  },
  NO_SPENDING: {
    title: "Tidak Ada Pengeluaran (Rp0 Terkonfirmasi)",
    detail:
      "Anda mengonfirmasi tidak ada pengeluaran pada tanggal ini. Berbeda dengan hari yang belum dicatat.",
    variant: "secondary",
  },
  DAILY_SUMMARY: {
    title: "Ringkasan Harian",
    detail:
      "Total pengeluaran hari ini dicatat sebagai ringkasan harian tanpa transaksi detail terpisah.",
    variant: "default",
  },
  INCOMPLETE: {
    title: "Belum Lengkap",
    detail:
      "Tidak apa-apa jika pencatatan hari ini masih sebagian. Hari ini belum dihitung sebagai hari terkonfirmasi.",
    variant: "accent",
  },
  UNKNOWN: {
    title: "Belum Dikonfirmasi",
    detail:
      "Belum ada konfirmasi untuk tanggal ini. Anda dapat memilih status check-in atau mencatat ringkasan harian.",
    variant: "outline",
  },
};

function getParam(
  params: Record<string, string | string[] | undefined>,
  key: string,
): string | undefined {
  const value = params[key];
  return typeof value === "string" ? value : undefined;
}

export default async function TrackingPage({
  searchParams,
}: {
  searchParams: SearchParams;
}) {
  const access = await requireOnboardingComplete();
  if (!access.ready) {
    return (
      <main className="flex flex-col gap-4">
        <h1 className="text-2xl font-bold text-sakuva-dark">Tracking Harian</h1>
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
  const rawDate = getParam(resolvedParams, "date");
  const selectedDate =
    rawDate && isValidIsoDate(rawDate) ? rawDate : jakartaTodayIso();

  let periods: Period[] = [];
  let tracking: DailyTracking | null = null;
  let noCoveringPeriod = false;
  let loadError: string | null = null;

  const [periodsOutcome, trackingOutcome] = await Promise.allSettled([
    access.api.listPeriods(),
    access.api.getDailyTracking(selectedDate),
  ]);

  if (periodsOutcome.status === "fulfilled") {
    periods = periodsOutcome.value;
  } else {
    loadError = formatPortalError(periodsOutcome.reason);
  }

  const coveringPeriod =
    periods.find(
      (period) =>
        period.start_date <= selectedDate && selectedDate <= period.end_date,
    ) ?? null;

  if (trackingOutcome.status === "fulfilled") {
    tracking = trackingOutcome.value;
  } else {
    const error = trackingOutcome.reason;
    if (error instanceof FastApiError && error.status === 404) {
      noCoveringPeriod = true;
    } else {
      loadError = formatPortalError(error);
    }
  }

  const statusMeta = tracking
    ? STATUS_DESCRIPTIONS[tracking.status]
    : STATUS_DESCRIPTIONS.UNKNOWN;

  return (
    <main className="flex flex-col gap-6">
      <div className="flex flex-wrap items-start justify-between gap-4">
        <div className="flex flex-col gap-1">
          <h1 className="text-2xl font-bold tracking-tight text-sakuva-dark">
            Tracking &amp; Ringkasan Harian
          </h1>
          <p className="text-sm text-muted-foreground">
            Konfirmasi status pencatatan harian Anda atau catat total ringkasan
            harian saat sedang sibuk.
          </p>
        </div>

        <form method="get" className="flex flex-wrap items-end gap-2">
          <div className="flex flex-col gap-1">
            <Label htmlFor="tracking-date-picker">Pilih tanggal</Label>
            <Input
              id="tracking-date-picker"
              name="date"
              type="date"
              defaultValue={selectedDate}
            />
          </div>
          <Button type="submit" variant="outline">
            Lihat Tanggal
          </Button>
        </form>
      </div>

      {feedbackMessage ? (
        <Alert variant={feedbackStatus === "error" ? "destructive" : "info"}>
          <AlertTitle>
            {feedbackStatus === "error" ? "Perlu Penyesuaian" : "Tersimpan"}
          </AlertTitle>
          <AlertDescription>{feedbackMessage}</AlertDescription>
        </Alert>
      ) : null}

      {loadError ? (
        <Alert variant="destructive">
          <AlertTitle>Gagal Memuat Status Harian</AlertTitle>
          <AlertDescription>{loadError}</AlertDescription>
        </Alert>
      ) : null}

      {noCoveringPeriod ? (
        <Alert variant="warning">
          <AlertTitle>Tanggal Belum Tercakup Periode</AlertTitle>
          <AlertDescription>
            Tanggal <strong>{selectedDate}</strong> belum masuk ke dalam periode
            keuangan mana pun. Buat atau sesuaikan periode di{" "}
            <Link href="/settings" className="underline">
              Pengaturan
            </Link>{" "}
            untuk mengaktifkan tracking harian pada tanggal ini.
          </AlertDescription>
        </Alert>
      ) : null}

      {tracking ? (
        <>
          <Card>
            <CardHeader>
              <div className="flex flex-wrap items-center justify-between gap-2">
                <div>
                  <CardTitle>Status Tanggal {tracking.tracking_date}</CardTitle>
                  <CardDescription>{statusMeta.detail}</CardDescription>
                </div>
                <Badge variant={statusMeta.variant}>{statusMeta.title}</Badge>
              </div>
            </CardHeader>
            <CardContent className="text-sm text-muted-foreground">
              {tracking.status === "DAILY_SUMMARY" ? (
                <div className="rounded-lg border border-border bg-muted/40 p-4">
                  <p className="font-semibold text-foreground">
                    Total Ringkasan Harian:{" "}
                    <span className="tabular-nums">
                      {formatRupiah(tracking.summary.total_amount)}
                    </span>
                  </p>
                  {tracking.summary.note ? (
                    <p className="mt-1 text-xs">
                      Catatan: {tracking.summary.note}
                    </p>
                  ) : null}
                </div>
              ) : tracking.status === "COMPLETE" ||
                tracking.status === "NO_SPENDING" ? (
                <p>
                  Jumlah transaksi pengeluaran detail pada tanggal ini:{" "}
                  <strong className="text-foreground">
                    {tracking.detail_transaction_ids.length}
                  </strong>
                  .
                </p>
              ) : (
                <p>
                  Hari ini belum terkonfirmasi dan tidak dihitung sebagai Rp0
                  dalam tren pengeluaran.
                </p>
              )}
            </CardContent>
          </Card>

          <div className="grid gap-6 lg:grid-cols-2">
            <Card>
              <CardHeader>
                <CardTitle>Check-in Status Harian</CardTitle>
                <CardDescription>
                  Pilih status yang paling sesuai dengan pencatatan Anda hari
                  ini. Status &ldquo;Tidak Ada Pengeluaran&rdquo; hanya dapat
                  dipilih jika tidak ada pengeluaran detail atau ringkasan pada
                  tanggal ini.
                </CardDescription>
              </CardHeader>
              <CardContent className="grid gap-3 sm:grid-cols-2">
                {(
                  [
                    {
                      status: "COMPLETE",
                      label: "Tandai Lengkap",
                      variant: "default",
                    },
                    {
                      status: "NO_SPENDING",
                      label: "Tidak Ada Pengeluaran",
                      variant: "secondary",
                    },
                    {
                      status: "INCOMPLETE",
                      label: "Tandai Belum Lengkap",
                      variant: "outline",
                    },
                    {
                      status: "UNKNOWN",
                      label: "Reset Belum Dikonfirmasi",
                      variant: "ghost",
                    },
                  ] as const
                ).map((option) => (
                  <form key={option.status} action={updateDailyTrackingAction}>
                    <input
                      type="hidden"
                      name="tracking_date"
                      value={selectedDate}
                    />
                    <input type="hidden" name="status" value={option.status} />
                    <Button
                      type="submit"
                      variant={option.variant}
                      className="w-full"
                    >
                      {option.label}
                    </Button>
                  </form>
                ))}
              </CardContent>
            </Card>

            <Card>
              <CardHeader>
                <CardTitle>Catat Ringkasan Harian</CardTitle>
                <CardDescription>
                  Gunakan jika Anda hanya ingin mencatat total pengeluaran satu
                  hari. Ringkasan harian tidak dapat digabung dengan transaksi
                  pengeluaran detail pada tanggal yang sama.
                </CardDescription>
              </CardHeader>
              <CardContent>
                {coveringPeriod ? (
                  <form
                    action={createDailySummaryAction}
                    className="flex flex-col gap-3"
                  >
                    <input
                      type="hidden"
                      name="tracking_date"
                      value={selectedDate}
                    />
                    <input
                      type="hidden"
                      name="period_id"
                      value={coveringPeriod.id}
                    />
                    <div className="flex flex-col gap-1">
                      <Label htmlFor="summary-total-amount">
                        Total pengeluaran hari ini (Rp)
                      </Label>
                      <Input
                        id="summary-total-amount"
                        name="total_amount"
                        inputMode="numeric"
                        placeholder="Contoh: 45000"
                        required
                      />
                    </div>
                    <div className="flex flex-col gap-1">
                      <Label htmlFor="summary-note">Catatan (opsional)</Label>
                      <Textarea
                        id="summary-note"
                        name="note"
                        placeholder="Contoh: Total jajan & transport hari ini"
                        maxLength={500}
                      />
                    </div>
                    <Button type="submit">Simpan Ringkasan Harian</Button>
                  </form>
                ) : (
                  <p className="text-sm text-muted-foreground">
                    Periode yang mencakup tanggal ini belum ditemukan.
                  </p>
                )}
              </CardContent>
            </Card>
          </div>
        </>
      ) : null}
    </main>
  );
}
