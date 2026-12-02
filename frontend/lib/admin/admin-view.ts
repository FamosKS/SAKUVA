import type {
  ActionTarget,
  AdminBehaviorRule,
  AdminSuppressionReason,
  AdminTimeWindow,
  GuidanceContextType,
} from "../../schemas/admin";
import type { AdminActionResult } from "./actions-core";

export type ActionTargetOption = {
  value: ActionTarget;
  label: string;
  routeHint: string;
};

export type ContextMappingOption = {
  value: string;
  contextType: GuidanceContextType;
  contextKey: string;
  label: string;
  sourceLabel: string;
};

export const ACTION_TARGET_OPTIONS: readonly ActionTargetOption[] = [
  { value: "NONE", label: "Tanpa tautan tindakan", routeHint: "Tidak ada" },
  { value: "BUDGETS", label: "Anggaran", routeHint: "/budgets" },
  { value: "TRACKING", label: "Tracking Harian", routeHint: "/tracking" },
  { value: "TRANSACTIONS", label: "Transaksi", routeHint: "/transactions" },
  { value: "FORECAST", label: "Prediksi Saku", routeHint: "/forecast" },
  { value: "INSIGHTS", label: "Ritme Saku", routeHint: "/insights" },
] as const;

export const CONTEXT_MAPPING_OPTIONS: readonly ContextMappingOption[] = [
  {
    value: "BEHAVIOR_RULE:BUDGET_EXCEEDED",
    contextType: "BEHAVIOR_RULE",
    contextKey: "BUDGET_EXCEEDED",
    label: "Anggaran Terlampaui (BUDGET_EXCEEDED)",
    sourceLabel: "Ritme Saku",
  },
  {
    value: "BEHAVIOR_RULE:HIGH_SPENDING_PACE",
    contextType: "BEHAVIOR_RULE",
    contextKey: "HIGH_SPENDING_PACE",
    label: "Laju Pengeluaran Tinggi (HIGH_SPENDING_PACE)",
    sourceLabel: "Ritme Saku",
  },
  {
    value: "BEHAVIOR_RULE:CATEGORY_SPENDING_SPIKE",
    contextType: "BEHAVIOR_RULE",
    contextKey: "CATEGORY_SPENDING_SPIKE",
    label: "Lonjakan Kategori (CATEGORY_SPENDING_SPIKE)",
    sourceLabel: "Ritme Saku",
  },
  {
    value: "FORECAST_QUALITY:OVER_BUDGET_PROJECTION",
    contextType: "FORECAST_QUALITY",
    contextKey: "OVER_BUDGET_PROJECTION",
    label: "Proyeksi Melebihi Anggaran (OVER_BUDGET_PROJECTION)",
    sourceLabel: "Prediksi Saku",
  },
  {
    value: "FORECAST_QUALITY:INSUFFICIENT",
    contextType: "FORECAST_QUALITY",
    contextKey: "INSUFFICIENT",
    label: "Data Harian Belum Cukup (INSUFFICIENT)",
    sourceLabel: "Prediksi Saku",
  },
  {
    value: "FORECAST_QUALITY:LOW",
    contextType: "FORECAST_QUALITY",
    contextKey: "LOW",
    label: "Kualitas Data Rendah (LOW)",
    sourceLabel: "Prediksi Saku",
  },
] as const;

export type BehaviorRuleMeta = {
  title: string;
  purpose: string;
  parameterNotes: Record<string, string>;
};

const BEHAVIOR_RULE_CATALOG: Record<string, BehaviorRuleMeta> = {
  BUDGET_EXCEEDED: {
    title: "Anggaran Terlampaui",
    purpose:
      "Mendeteksi saat total pengeluaran pada periode aktif mencapai atau melampaui ambang batas anggaran yang dikonfigurasi pengguna, sehingga pengguna dapat meninjau prioritas pengeluaran lebih dini.",
    parameterNotes: {
      threshold:
        "Rasio minimum pengeluaran terhadap anggaran (batas resmi P5-D06: 1.00–1.25).",
      severity:
        "Tingkat perhatian insight (immutable: terkunci pada CRITICAL).",
    },
  },
  HIGH_SPENDING_PACE: {
    title: "Laju Pengeluaran Tinggi",
    purpose:
      "Membandingkan proporsi anggaran yang sudah terpakai dengan proporsi waktu periode yang telah berjalan. Jika pengeluaran jauh lebih cepat daripada waktu berjalan, pengguna mendapat pengingat reflektif.",
    parameterNotes: {
      threshold_gap:
        "Selisih minimum antara rasio pemakaian anggaran dan rasio waktu berjalan (batas resmi P5-D06: 0.10–0.45).",
      minimum_elapsed_ratio:
        "Proporsi waktu periode minimum sebelum aturan mulai dievaluasi (batas resmi P5-D06: 0.15–0.45; jumlah dengan threshold_gap <= 0.90).",
      severity:
        "Tingkat perhatian insight (immutable: terkunci pada WARNING).",
    },
  },
  CATEGORY_SPENDING_SPIKE: {
    title: "Lonjakan Pengeluaran Kategori",
    purpose:
      "Membandingkan rata-rata pengeluaran harian kategori pada jendela 7 hari terakhir dengan 7 hari sebelumnya. Membutuhkan cukup hari terkonfirmasi dan beberapa hari transaksi agar satu transaksi wajar tidak dianggap perubahan kebiasaan.",
    parameterNotes: {
      increase_threshold:
        "Persentase kenaikan minimum dibanding jendela sebelumnya (batas resmi P5-D06: 0.15–1.50).",
      min_previous_daily_average:
        "Batas minimum rata-rata harian sebelumnya dalam Rupiah bulat (batas resmi P5-D06: Rp5.000–Rp100.000).",
      min_current_spending_days:
        "Jumlah hari transaksi minimum pada jendela terkini (batas resmi P5-D06: 2–5 hari).",
      window_days: "Panjang jendela pembanding dalam hari kalender (terkunci = 7).",
      min_confirmed_days:
        "Hari terkonfirmasi minimum per jendela (terkunci = 5).",
      severity:
        "Tingkat perhatian insight (immutable: terkunci pada WARNING).",
    },
  },
};

export function getBehaviorRuleMeta(ruleKey: string): BehaviorRuleMeta {
  if (Object.prototype.hasOwnProperty.call(BEHAVIOR_RULE_CATALOG, ruleKey)) {
    return BEHAVIOR_RULE_CATALOG[ruleKey];
  }
  return {
    title: ruleKey,
    purpose:
      "Aturan analisis perilaku pengeluaran berbasis parameter deterministik di mesin Ritme Saku.",
    parameterNotes: {},
  };
}

export function formatRuleParameterValue(value: unknown): string {
  if (typeof value === "number" || typeof value === "boolean") {
    return String(value);
  }
  if (typeof value === "string") {
    return value;
  }
  if (value === null || value === undefined) {
    return "—";
  }
  return JSON.stringify(value);
}

export function getRuleParameterRows(
  rule: AdminBehaviorRule,
): Array<{ key: string; value: string; note: string | null }> {
  const meta = getBehaviorRuleMeta(rule.rule_key);
  return Object.entries(rule.parameters)
    .sort(([a], [b]) => a.localeCompare(b))
    .map(([key, val]) => ({
      key,
      value: formatRuleParameterValue(val),
      note: meta.parameterNotes[key] ?? null,
    }));
}

export function formatAuditActionMeta(action: string): {
  label: string;
  variant: "default" | "secondary" | "accent" | "outline";
} {
  const normalized = action.trim().toUpperCase();
  switch (normalized) {
    case "INSERT":
      return { label: "Buat (INSERT)", variant: "default" };
    case "UPDATE":
      return { label: "Ubah (UPDATE)", variant: "secondary" };
    case "DELETE":
      return { label: "Arsip/Hapus (DELETE)", variant: "accent" };
    default:
      return { label: action, variant: "outline" };
  }
}

export function formatAuditResourceLabel(resourceType: string): string {
  switch (resourceType) {
    case "learning_modules":
      return "Modul Panduan";
    case "lessons":
      return "Materi Panduan";
    case "guidance_context_mappings":
      return "Pemetaan Konteks";
    case "behavior_rules":
      return "Aturan Perilaku";
    case "quiz_questions":
      return "Riwayat Kuis (Nonaktif)";
    default:
      return resourceType;
  }
}

export function formatAdminTimestamp(iso: string): string {
  const date = new Date(iso);
  if (Number.isNaN(date.getTime())) {
    return iso;
  }
  return new Intl.DateTimeFormat("id-ID", {
    day: "2-digit",
    month: "short",
    year: "numeric",
    hour: "2-digit",
    minute: "2-digit",
    second: "2-digit",
    timeZone: "Asia/Jakarta",
  }).format(date);
}

export function resolveAdminActionOutcome<T>(result: AdminActionResult<T>): {
  redirectTo: string | null;
  shouldRevalidate: boolean;
} {
  if (!result.ok && result.redirectTo) {
    return { redirectTo: result.redirectTo, shouldRevalidate: false };
  }
  return { redirectTo: null, shouldRevalidate: result.ok };
}

export type AdminTimeWindowOption = {
  value: AdminTimeWindow;
  label: string;
  description: string;
};

export const ADMIN_TIME_WINDOW_OPTIONS: readonly AdminTimeWindowOption[] = [
  {
    value: "LAST_7_DAYS",
    label: "7 Hari Terakhir",
    description: "7 hari kalender terakhir (Asia/Jakarta)",
  },
  {
    value: "LAST_30_DAYS",
    label: "30 Hari Terakhir",
    description: "30 hari kalender terakhir (Asia/Jakarta)",
  },
  {
    value: "ALL_TIME",
    label: "Sepanjang Waktu",
    description: "Seluruh data agregat terdaftar",
  },
] as const;

export type AnalyticsMetricMeta = {
  label: string;
  description: string;
  unit: string;
};

const ANALYTICS_METRIC_CATALOG: Record<string, AnalyticsMetricMeta> = {
  total_accounts: {
    label: "Total Akun Terdaftar",
    description: "Jumlah profil pengguna unik pada jendela pelaporan.",
    unit: "pengguna",
  },
  active_users: {
    label: "Pengguna Aktif",
    description:
      "Pengguna unik dengan minimal satu aktivitas pencatatan, evaluasi, atau panduan.",
    unit: "pengguna",
  },
  feature_adoption_tracking: {
    label: "Adopsi Tracking Harian",
    description:
      "Pengguna unik dengan status harian terkonfirmasi (COMPLETE, NO_SPENDING, atau DAILY_SUMMARY).",
    unit: "pengguna",
  },
  feature_adoption_budgets: {
    label: "Adopsi Anggaran",
    description: "Pengguna unik yang mengonfigurasi anggaran pada periode aktif.",
    unit: "pengguna",
  },
  feature_adoption_insights: {
    label: "Adopsi Ritme Saku",
    description: "Pengguna unik yang menerima insight perilaku keuangan.",
    unit: "pengguna",
  },
  feature_adoption_forecasts: {
    label: "Adopsi Prediksi Saku",
    description: "Pengguna unik yang menjalankan proyeksi arus kas SMA-7.",
    unit: "pengguna",
  },
  feature_adoption_guidance: {
    label: "Adopsi Panduan Saku",
    description:
      "Pengguna unik yang mencatat status baca atau selesai pada panduan kontekstual.",
    unit: "pengguna",
  },
  guidance_progress_completed: {
    label: "Panduan Selesai (Overview)",
    description:
      "Pengguna unik dengan minimal satu panduan berstatus completed.",
    unit: "pengguna",
  },
  guidance_progress_read_only: {
    label: "Panduan Dibaca Saja (Overview)",
    description:
      "Pengguna unik dengan status tertinggi read (belum completed).",
    unit: "pengguna",
  },
  guidance_learners_total: {
    label: "Total Pembaca Panduan",
    description:
      "Pengguna unik dengan progres baca atau selesai panduan (tanpa metrik kuis).",
    unit: "pengguna",
  },
  guidance_learners_completed: {
    label: "Pembaca Selesai (completed)",
    description:
      "Pengguna unik yang menyelesaikan minimal satu panduan finansial.",
    unit: "pengguna",
  },
  guidance_learners_read_only: {
    label: "Pembaca Baru Membaca (read)",
    description: "Pengguna unik dengan status tertinggi read pada jendela ini.",
    unit: "pengguna",
  },
  insight_rule_budget_exceeded: {
    label: "Aturan BUDGET_EXCEEDED",
    description: "Pengguna unik yang terdeteksi melebihi ambang anggaran.",
    unit: "pengguna",
  },
  insight_rule_high_spending_pace: {
    label: "Aturan HIGH_SPENDING_PACE",
    description: "Pengguna unik dengan laju pengeluaran lebih cepat dari waktu periode.",
    unit: "pengguna",
  },
  insight_rule_category_spending_spike: {
    label: "Aturan CATEGORY_SPENDING_SPIKE",
    description: "Pengguna unik dengan lonjakan pengeluaran kategori 7 harian.",
    unit: "pengguna",
  },
  insight_users_total: {
    label: "Total Pengguna dengan Insight",
    description: "Pengguna unik yang memiliki insight perilaku pada jendela ini.",
    unit: "pengguna",
  },
  insight_status_active: {
    label: "Status Insight Terakhir: ACTIVE",
    description: "Pengguna unik dengan status insight terbaru ACTIVE.",
    unit: "pengguna",
  },
  insight_status_resolved: {
    label: "Status Insight Terakhir: RESOLVED",
    description: "Pengguna unik dengan status insight terbaru RESOLVED.",
    unit: "pengguna",
  },
  insight_status_dismissed: {
    label: "Status Insight Terakhir: DISMISSED",
    description: "Pengguna unik dengan status insight terbaru DISMISSED.",
    unit: "pengguna",
  },
  tracking_users_total: {
    label: "Total Pengguna Tracking",
    description: "Pengguna unik yang memiliki catatan status tracking harian.",
    unit: "pengguna",
  },
  tracking_quality_confirmed: {
    label: "Tracking Terkonfirmasi",
    description:
      "Pengguna unik dengan minimal satu hari terkonfirmasi (COMPLETE / NO_SPENDING / DAILY_SUMMARY).",
    unit: "pengguna",
  },
  tracking_quality_unconfirmed_only: {
    label: "Tracking Belum Terkonfirmasi Saja",
    description:
      "Pengguna unik yang hanya memiliki status INCOMPLETE atau UNKNOWN.",
    unit: "pengguna",
  },
  forecast_users_total: {
    label: "Total Pengguna Prediksi",
    description: "Pengguna unik yang memiliki hasil proyeksi pada jendela ini.",
    unit: "pengguna",
  },
  forecast_quality_high: {
    label: "Kualitas Data Prediksi: HIGH",
    description: "Pengguna unik dengan kualitas proyeksi terbaru HIGH.",
    unit: "pengguna",
  },
  forecast_quality_medium: {
    label: "Kualitas Data Prediksi: MEDIUM",
    description: "Pengguna unik dengan kualitas proyeksi terbaru MEDIUM.",
    unit: "pengguna",
  },
  forecast_quality_low: {
    label: "Kualitas Data Prediksi: LOW",
    description: "Pengguna unik dengan kualitas proyeksi terbaru LOW.",
    unit: "pengguna",
  },
  forecast_quality_insufficient: {
    label: "Kualitas Data Prediksi: INSUFFICIENT",
    description: "Pengguna unik dengan kualitas proyeksi terbaru INSUFFICIENT.",
    unit: "pengguna",
  },
};

export function getAnalyticsMetricMeta(metricKey: string): AnalyticsMetricMeta {
  if (Object.prototype.hasOwnProperty.call(ANALYTICS_METRIC_CATALOG, metricKey)) {
    return ANALYTICS_METRIC_CATALOG[metricKey];
  }
  if (metricKey.startsWith("account_age_group:")) {
    const group = metricKey.slice("account_age_group:".length);
    return {
      label: `Kelompok Usia: ${group}`,
      description:
        "Distribusi akun berdasarkan kelompok usia (hanya ditampilkan jika kohort >= 5).",
      unit: "pengguna",
    };
  }
  if (metricKey.startsWith("guidance_module_learners:")) {
    const moduleId = metricKey.slice("guidance_module_learners:".length);
    return {
      label: `Modul Panduan (${moduleId.slice(0, 8)}…)`,
      description:
        "Jumlah pengguna unik pembaca/penyelesai pada modul panduan terpublikasi (kohort >= 5).",
      unit: "pengguna",
    };
  }
  return {
    label: metricKey,
    description: "Metrik agregat terproteksi privasi (kohort minimum n >= 5).",
    unit: "pengguna",
  };
}

export function formatSuppressionMeta(reason: AdminSuppressionReason | null): {
  badgeLabel: string;
  explanation: string;
} {
  if (reason === "COMPLEMENTARY_SUPPRESSION") {
    return {
      badgeLabel: "Supresi Komplementer",
      explanation:
        "Nilai disembunyikan untuk mencegah rekonstruksi sel lain melalui pengurangan total (C-02).",
    };
  }
  return {
    badgeLabel: "Disembunyikan (n < 5)",
    explanation:
      "Kohort berada di bawah ambang privasi minimum n >= 5 (termasuk n = 0).",
  };
}

export function formatAdminTimeWindowLabel(window: AdminTimeWindow): string {
  const match = ADMIN_TIME_WINDOW_OPTIONS.find((item) => item.value === window);
  return match ? match.label : window;
}
