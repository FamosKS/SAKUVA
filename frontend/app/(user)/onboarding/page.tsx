import Link from "next/link";

import { OnboardingForm } from "@/components/portal/onboarding-form";
import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { Badge } from "@/components/ui/badge";
import {
  jakartaTodayIso,
  loadAuthenticatedOnboardingState,
} from "@/lib/portal/server";
import type { Period } from "@/schemas/financial";

import {
  createInitialPeriodAction,
  saveProfileAndConsentAction,
} from "./actions";

export const dynamic = "force-dynamic";

function computeDefaultPeriodRange(todayIso: string): {
  startDate: string;
  endDate: string;
} {
  const [yearStr, monthStr] = todayIso.split("-");
  const year = Number(yearStr);
  const month = Number(monthStr);
  const lastDay = new Date(Date.UTC(year, month, 0)).getUTCDate();
  const paddedMonth = String(month).padStart(2, "0");
  const paddedLastDay = String(lastDay).padStart(2, "0");
  return {
    startDate: `${year}-${paddedMonth}-01`,
    endDate: `${year}-${paddedMonth}-${paddedLastDay}`,
  };
}

export default async function OnboardingPage() {
  const { api, loaded } = await loadAuthenticatedOnboardingState();

  let periods: Period[] = [];
  if (loaded.gate.isSatisfied) {
    try {
      periods = await api.listPeriods();
    } catch {
      periods = [];
    }
  }

  const todayIso = jakartaTodayIso();
  const { startDate, endDate } = computeDefaultPeriodRange(todayIso);

  return (
    <main className="flex flex-col gap-6">
      <div className="flex flex-wrap items-start justify-between gap-4">
        <div className="flex flex-col gap-1">
          <div className="flex flex-wrap items-center gap-2">
            <h1 className="text-[1.875rem] font-bold leading-[1.2] tracking-tight text-foreground sm:text-[2.25rem]">
              Pengaturan Awal &amp; Persetujuan
            </h1>
            <Badge variant={loaded.gate.isSatisfied ? "secondary" : "accent"}>
              {loaded.gate.isSatisfied
                ? "Persetujuan Aktif"
                : "Perlu Dilengkapi"}
            </Badge>
          </div>
          <p className="text-sm text-muted-foreground">
            SAKUVA membantu Anda memahami uang saku dengan transparan. Anda
            memegang kendali penuh atas profil dan persetujuan data Anda.
          </p>
        </div>

        {loaded.gate.isSatisfied ? (
          <Link
            href="/dashboard"
            className="inline-flex min-h-11 items-center rounded-xl border border-input bg-card px-4 py-2 text-[15px] font-semibold text-foreground no-underline transition-colors hover:border-primary hover:bg-muted"
          >
            Kembali ke Beranda
          </Link>
        ) : null}
      </div>

      {loaded.gate.failureReason === "api_error" ? (
        <Alert variant="destructive">
          <AlertTitle>Layanan Sedang Tidak Dapat Dijangkau</AlertTitle>
          <AlertDescription>
            Status profil dan persetujuan Anda belum dapat diperiksa saat ini.
            Silakan muat ulang beberapa saat lagi sebelum menyimpan perubahan.
          </AlertDescription>
        </Alert>
      ) : null}

      {loaded.gate.failureReason === "truncated_history" ? (
        <Alert variant="warning">
          <AlertTitle>Konfirmasi Persetujuan Ulang Diperlukan</AlertTitle>
          <AlertDescription>
            Riwayat persetujuan Anda sangat panjang sehingga status terbaru
            perlu dikonfirmasi kembali secara eksplisit di bawah ini.
          </AlertDescription>
        </Alert>
      ) : null}

      <OnboardingForm
        initialProfile={loaded.profile}
        hasPeriods={periods.length > 0}
        consentSatisfied={loaded.gate.isSatisfied}
        defaultStartDate={startDate}
        defaultEndDate={endDate}
        saveProfileAndConsent={saveProfileAndConsentAction}
        createInitialPeriod={createInitialPeriodAction}
      />
    </main>
  );
}
