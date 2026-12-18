import type {
  HealthCheckActionTarget,
  HealthCheckIndicatorStatus,
  HealthCheckReadinessStatus,
} from "../../schemas/financial";

export type HealthCheckReadinessMeta = {
  label: string;
  badgeVariant: "default" | "secondary" | "accent" | "outline";
  description: string;
};

export type HealthCheckActionLink = {
  href: string;
  label: string;
};

export function getHealthCheckReadinessMeta(
  status: HealthCheckReadinessStatus,
): HealthCheckReadinessMeta {
  switch (status) {
    case "SUFFICIENT":
      return {
        label: "Data Cukup Lengkap (SUFFICIENT)",
        badgeVariant: "secondary",
        description:
          "Data terkonfirmasi memenuhi syarat kesiapan penuh untuk gambaran menyeluruh.",
      };
    case "LIMITED":
      return {
        label: "Evaluasi Terbatas (LIMITED)",
        badgeVariant: "accent",
        description:
          "Skor tetap dihitung dari indikator yang tersedia, namun sebagian data belum lengkap.",
      };
    case "INSUFFICIENT":
      return {
        label: "Data Belum Cukup (INSUFFICIENT)",
        badgeVariant: "outline",
        description:
          "Skor keseluruhan belum ditampilkan sampai minimal 5 hari terkonfirmasi (≥40%).",
      };
    case "UNKNOWN":
      return {
        label: "Data Belum Tersedia (UNKNOWN)",
        badgeVariant: "outline",
        description:
          "Belum ada hari terkonfirmasi pada periode evaluasi ini; hari kosong tidak dianggap Rp0.",
      };
  }
}

export function getHealthCheckIndicatorStatusLabel(
  status: HealthCheckIndicatorStatus,
): string {
  switch (status) {
    case "EVALUATED":
      return "Dievaluasi";
    case "UNAVAILABLE":
      return "Belum Tersedia";
    case "INSUFFICIENT_DATA":
      return "Data Belum Cukup";
    case "NOT_CONFIGURED":
      return "Belum Dikonfigurasi";
    case "UNAVAILABLE_NO_INCOME_BASELINE":
      return "Belum Ada Pemasukan";
    case "NO_EXPENSE_BASELINE":
      return "Belum Ada Pembanding Pengeluaran";
  }
}

export function resolveHealthCheckActionTarget(
  target: HealthCheckActionTarget,
  periodId: string | null,
): HealthCheckActionLink | null {
  const query = periodId ? `?period_id=${encodeURIComponent(periodId)}` : "";
  switch (target) {
    case "TRACKING":
      return { href: "/tracking", label: "Buka Tracking Harian" };
    case "BUDGETS":
      return { href: "/budgets", label: "Buka Anggaran" };
    case "TRANSACTIONS":
      return { href: "/transactions", label: "Buka Transaksi" };
    case "FORECAST":
      return { href: `/forecast${query}`, label: "Buka Prediksi Saku" };
    case "INSIGHTS":
      return { href: `/insights${query}`, label: "Buka Ritme Saku" };
    case "GUIDANCE":
      return { href: `/guidance${query}`, label: "Buka Panduan Saku" };
    case "WHAT_IF":
      return { href: `/what-if${query}`, label: "Buka What If?" };
    case "SCENARIO_LAB":
      // Compatibility for older server recommendations: the primary
      // decision-simulation destination is now What If?.
      return { href: `/what-if${query}`, label: "Buka What If?" };
    case "NONE":
      return null;
  }
}
