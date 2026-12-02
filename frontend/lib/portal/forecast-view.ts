import { formatRupiah } from "../format/rupiah";
import type { PortalActionResult } from "./actions-core";
import type {
  Forecast,
  ForecastDataQuality,
  Period,
} from "../../schemas/financial";

export type ForecastActionOutcome = {
  redirectTo: "/login" | "/onboarding" | null;
  shouldRevalidate: boolean;
};

export type DataQualityMeta = {
  label: string;
  badgeVariant: "default" | "secondary" | "accent" | "outline";
  description: string;
};

export type ForecastSuppressionNotice = {
  title: string;
  description: string;
  variant: "warning" | "info";
};

export type ForecastTrendSummary = {
  badgeLabel: string;
  badgeVariant: "default" | "secondary" | "accent" | "outline";
  formattedPercent: string | null;
  directionLabel: string | null;
  explanation: string;
};

export type BudgetVarianceSummary = {
  formattedAmount: string;
  statusLabel: string;
  isOverBudget: boolean;
};

const MIN_CONFIRMED_DAYS_PER_WINDOW = 5;

/**
 * Returns YYYY-MM-DD for the current Asia/Jakarta calendar date.
 */
export function getJakartaTodayIso(now: Date = new Date()): string {
  try {
    const formatted = new Intl.DateTimeFormat("en-CA", {
      timeZone: "Asia/Jakarta",
      year: "numeric",
      month: "2-digit",
      day: "2-digit",
    }).format(now);
    if (/^\d{4}-\d{2}-\d{2}$/.test(formatted)) {
      return formatted;
    }
  } catch {
    // Fall back to fixed UTC+07:00 offset if Intl timezone data is unavailable.
  }
  const jakartaMs = now.getTime() + 7 * 60 * 60 * 1000;
  const shifted = new Date(jakartaMs);
  const year = shifted.getUTCFullYear();
  const month = String(shifted.getUTCMonth() + 1).padStart(2, "0");
  const day = String(shifted.getUTCDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
}

/**
 * Computes default `as_of_date` clamped cleanly to the selected period start
 * when today in Asia/Jakarta precedes the period's start_date.
 */
export function getDefaultAsOfDate(
  period: Period | null,
  todayIso: string = getJakartaTodayIso(),
): string {
  if (!period) {
    return todayIso;
  }
  if (todayIso < period.start_date) {
    return period.start_date;
  }
  return todayIso;
}

/**
 * Returns true ONLY when all REM-01 / REM-02 eligibility conditions and
 * backend projection outputs are genuinely present. Never infers eligibility
 * from `data_quality` alone.
 */
export function hasEligibleProjections(forecast: Forecast): boolean {
  const prevDays = forecast.confirmed_days_previous_window ?? 0;
  return (
    forecast.confirmed_days_current_window >= MIN_CONFIRMED_DAYS_PER_WINDOW &&
    prevDays >= MIN_CONFIRMED_DAYS_PER_WINDOW &&
    forecast.current_ma7 !== null &&
    forecast.current_ma7 > 0 &&
    forecast.projected_period_expenses !== null &&
    forecast.projected_ending_balance !== null &&
    forecast.cash_runway_days !== null
  );
}

export function getDataQualityMeta(
  quality: ForecastDataQuality,
): DataQualityMeta {
  switch (quality) {
    case "HIGH":
      return {
        label: "Kualitas Tinggi (HIGH)",
        badgeVariant: "secondary",
        description:
          "Seluruh 7 hari pada jendela terkini telah dikonfirmasi.",
      };
    case "MEDIUM":
      return {
        label: "Kualitas Sedang (MEDIUM)",
        badgeVariant: "default",
        description:
          "6 dari 7 hari pada jendela terkini telah dikonfirmasi.",
      };
    case "LOW":
      return {
        label: "Kualitas Rendah (LOW)",
        badgeVariant: "accent",
        description:
          "5 dari 7 hari pada jendela terkini telah dikonfirmasi. Gunakan estimasi secara hati-hati.",
      };
    case "INSUFFICIENT":
      return {
        label: "Data Belum Cukup (INSUFFICIENT)",
        badgeVariant: "outline",
        description:
          "Kurang dari 5 hari terkonfirmasi pada jendela 7 hari terkini. Hari yang belum dicatat tidak dianggap Rp0.",
      };
  }
}

/**
 * Explains why forecast projections are suppressed (REM-01 / REM-02 Case B),
 * or returns null when projections are eligible and available.
 */
export function getSuppressionNotice(
  forecast: Forecast,
): ForecastSuppressionNotice | null {
  if (hasEligibleProjections(forecast)) {
    return null;
  }

  if (forecast.confirmed_days_current_window < MIN_CONFIRMED_DAYS_PER_WINDOW) {
    return {
      title: "Proyeksi Belum Tersedia — Data Jendela Terkini Belum Cukup",
      description: `Baru ${forecast.confirmed_days_current_window} dari 7 hari terkonfirmasi pada jendela terkini (minimal 5 hari terkonfirmasi di kedua jendela 7 hari). Hari berstatus Belum Lengkap atau Belum Dikonfirmasi tidak dihitung sebagai Rp0.`,
      variant: "warning",
    };
  }

  const prevDays = forecast.confirmed_days_previous_window ?? 0;
  if (
    prevDays < MIN_CONFIRMED_DAYS_PER_WINDOW ||
    forecast.trend_status === "INSUFFICIENT_HISTORY"
  ) {
    return {
      title: "Proyeksi Belum Tersedia — Riwayat Jendela Pembanding Belum Cukup",
      description: `Jendela terkini memiliki ${forecast.confirmed_days_current_window}/7 hari terkonfirmasi, tetapi jendela 7 hari sebelumnya baru memiliki ${prevDays}/7 hari terkonfirmasi (minimal 5 hari di masing-masing jendela). Angka aktualmu tetap ditampilkan pada bagian Data Aktual.`,
      variant: "warning",
    };
  }

  if (forecast.current_ma7 === 0) {
    const isBothZero = forecast.previous_ma7 === 0;
    return {
      title: "Proyeksi Ditahan — Rata-Rata Jendela Terkini Rp0",
      description: isBothZero
        ? "Rata-rata pengeluaran terkonfirmasi pada kedua jendela 7 hari adalah Rp0 (NEW_BASELINE). Proyeksi akhir periode dan daya tahan kas tidak ditampilkan agar tidak memberi gambaran keliru, sementara saldo aktual tetap tersedia."
        : "Rata-rata pengeluaran terkonfirmasi pada jendela 7 hari terkini adalah Rp0 sehingga proyeksi akhir periode dan daya tahan kas tidak dihitung. Angka aktualmu tetap ditampilkan dengan lengkap.",
      variant: "info",
    };
  }

  return {
    title: "Proyeksi Belum Tersedia",
    description:
      "Angka proyeksi belum dapat ditampilkan untuk tanggal acuan ini. Data aktual tetap tersedia sebagai bahan refleksi.",
    variant: "warning",
  };
}

/**
 * Formats signed percentage values with Indonesian comma decimal separator.
 */
export function formatSignedPercent(value: number): string {
  const fixed = Math.abs(value).toFixed(1).replace(".", ",");
  if (value > 0) {
    return `+${fixed}%`;
  }
  if (value < 0) {
    return `-${fixed}%`;
  }
  return `${fixed}%`;
}

/**
 * Maps trend fields onto non-judgmental Indonesian presentation without ever
 * inventing a trend direction when `trend_change_percent` is null.
 */
export function getTrendSummary(forecast: Forecast): ForecastTrendSummary {
  if (forecast.trend_status === "NEW_BASELINE") {
    return {
      badgeLabel: "Baseline Baru (NEW_BASELINE)",
      badgeVariant: "secondary",
      formattedPercent: null,
      directionLabel: null,
      explanation:
        forecast.current_ma7 === 0
          ? "Rata-rata pengeluaran kedua jendela terkonfirmasi Rp0. Perubahan persentase tidak dihitung dari baseline nol."
          : "Rata-rata pengeluaran jendela sebelumnya adalah Rp0, sehingga periode ini menjadi baseline baru tanpa persentase perubahan.",
    };
  }

  if (forecast.trend_status === "INSUFFICIENT") {
    return {
      badgeLabel: "Tren Belum Tersedia (INSUFFICIENT)",
      badgeVariant: "outline",
      formattedPercent: null,
      directionLabel: null,
      explanation:
        "Perbandingan tren membutuhkan minimal 5 hari terkonfirmasi pada jendela terkini dan jendela sebelumnya.",
    };
  }

  if (forecast.trend_status === "INSUFFICIENT_HISTORY") {
    return {
      badgeLabel: "Riwayat Pembanding Belum Cukup (INSUFFICIENT_HISTORY)",
      badgeVariant: "outline",
      formattedPercent: null,
      directionLabel: null,
      explanation:
        "Jendela 7 hari sebelumnya memiliki kurang dari 5 hari terkonfirmasi, sehingga perbandingan tren tidak dihitung.",
    };
  }

  if (forecast.trend_change_percent === null) {
    return {
      badgeLabel: "Tren Tidak Tersedia",
      badgeVariant: "outline",
      formattedPercent: null,
      directionLabel: null,
      explanation: "Persentase perubahan tren belum tersedia untuk perhitungan ini.",
    };
  }

  const pct = forecast.trend_change_percent;
  const formattedPercent = formatSignedPercent(pct);

  if (pct > 0) {
    return {
      badgeLabel: `Naik ${formattedPercent}`,
      badgeVariant: "accent",
      formattedPercent,
      directionLabel: "Rata-rata pengeluaran meningkat dibanding jendela sebelumnya",
      explanation:
        "Rata-rata harian jendela terkini lebih tinggi dibanding 7 hari sebelumnya. Ini adalah gambaran ritme belanja, bukan penilaian boros.",
    };
  }

  if (pct < 0) {
    return {
      badgeLabel: `Turun ${formattedPercent}`,
      badgeVariant: "secondary",
      formattedPercent,
      directionLabel: "Rata-rata pengeluaran menurun dibanding jendela sebelumnya",
      explanation:
        "Rata-rata harian jendela terkini lebih rendah dibanding 7 hari sebelumnya.",
    };
  }

  return {
    badgeLabel: `Stabil ${formattedPercent}`,
    badgeVariant: "default",
    formattedPercent,
    directionLabel: "Rata-rata pengeluaran stabil dibanding jendela sebelumnya",
    explanation:
      "Rata-rata harian jendela terkini sama dengan jendela 7 hari sebelumnya.",
  };
}

export function formatRunwayDays(days: number | null): string | null {
  if (days === null || !Number.isFinite(days) || days < 0) {
    return null;
  }
  const rounded = Math.round(days * 10) / 10;
  if (Number.isInteger(rounded)) {
    return `${rounded} hari`;
  }
  return `${rounded.toFixed(1).replace(".", ",")} hari`;
}

export function formatBudgetVariance(
  variance: number | null,
): BudgetVarianceSummary | null {
  if (variance === null || !Number.isSafeInteger(variance)) {
    return null;
  }
  const absFormatted = formatRupiah(Math.abs(variance));
  if (variance > 0) {
    return {
      formattedAmount: `+${absFormatted}`,
      statusLabel: `Estimasi ${absFormatted} di atas anggaran`,
      isOverBudget: true,
    };
  }
  if (variance < 0) {
    return {
      formattedAmount: `-${absFormatted}`,
      statusLabel: `Estimasi ${absFormatted} di bawah anggaran`,
      isOverBudget: false,
    };
  }
  return {
    formattedAmount: formatRupiah(0),
    statusLabel: "Estimasi tepat sesuai batas anggaran",
    isOverBudget: false,
  };
}

export function formatForecastTimestamp(iso: string): string {
  const parsed = new Date(iso);
  if (Number.isNaN(parsed.getTime())) {
    return iso;
  }
  try {
    return (
      new Intl.DateTimeFormat("id-ID", {
        day: "numeric",
        month: "short",
        year: "numeric",
        hour: "2-digit",
        minute: "2-digit",
        timeZone: "Asia/Jakarta",
      }).format(parsed) + " WIB"
    );
  } catch {
    return iso;
  }
}

export function formatOptionalRupiah(amount: number | null): string | null {
  if (amount === null || !Number.isSafeInteger(amount)) {
    return null;
  }
  return formatRupiah(amount);
}

/**
 * Pure decision helper mapping a `PortalActionResult` onto redirect and
 * cache-revalidation intents. Actual `redirect()` and `revalidatePath()`
 * remain strictly inside Next.js `"use server"` actions.
 */
export function resolveForecastActionOutcome<T>(
  result: PortalActionResult<T>,
): ForecastActionOutcome {
  if (!result.ok) {
    if (result.code === "UNAUTHENTICATED") {
      return { redirectTo: "/login", shouldRevalidate: false };
    }
    if (result.code === "CONSENT_REQUIRED") {
      return { redirectTo: "/onboarding", shouldRevalidate: false };
    }
    return { redirectTo: null, shouldRevalidate: false };
  }

  return { redirectTo: null, shouldRevalidate: true };
}
