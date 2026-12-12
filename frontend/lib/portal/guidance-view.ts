import type {
  ActionTarget,
  GuidanceContextType,
  LearningCompletionStatus,
  LearningProgress,
} from "../../schemas/financial";
import type { PortalActionResult } from "./actions-core";

export type ActionTargetLink = {
  href: string;
  label: string;
};

export type ContextBadgeMeta = {
  label: string;
  sourceLabel: string;
  variant: "default" | "secondary" | "accent" | "outline";
};

export type CompletionBadgeMeta = {
  label: string;
  variant: "default" | "secondary" | "outline";
};

export type GuidanceActionOutcome = {
  redirectTo: string | null;
  shouldRevalidate: boolean;
};

const ACTION_TARGET_MAP: Record<ActionTarget, ActionTargetLink | null> = {
  BUDGETS: { href: "/budgets", label: "Buka Anggaran" },
  TRACKING: { href: "/tracking", label: "Buka Tracking Harian" },
  TRANSACTIONS: { href: "/transactions", label: "Buka Transaksi" },
  FORECAST: { href: "/forecast", label: "Buka Prediksi Saku" },
  INSIGHTS: { href: "/insights", label: "Buka Ritme Saku" },
  NONE: null,
};

/**
 * Resolves an allowlisted internal SAKUVA route for a guidance `action_target`.
 * Never returns external URLs or unvalidated paths.
 */
export function resolveActionTarget(
  target: ActionTarget | string,
  periodId?: string | null,
): ActionTargetLink | null {
  if (!Object.prototype.hasOwnProperty.call(ACTION_TARGET_MAP, target)) {
    return null;
  }
  const base = ACTION_TARGET_MAP[target as ActionTarget];
  if (!base) {
    return null;
  }
  const trimmedPeriod = periodId?.trim();
  if (trimmedPeriod && (target === "FORECAST" || target === "INSIGHTS")) {
    return {
      href: `${base.href}?period_id=${encodeURIComponent(trimmedPeriod)}`,
      label: base.label,
    };
  }
  return base;
}

export function getContextMeta(
  contextType: GuidanceContextType,
  contextKey: string,
): ContextBadgeMeta {
  if (contextType === "BEHAVIOR_RULE") {
    switch (contextKey) {
      case "BUDGET_EXCEEDED":
        return {
          label: "Anggaran Terlampaui",
          sourceLabel: "Ritme Saku",
          variant: "accent",
        };
      case "HIGH_SPENDING_PACE":
        return {
          label: "Laju Pengeluaran Tinggi",
          sourceLabel: "Ritme Saku",
          variant: "accent",
        };
      case "CATEGORY_SPENDING_SPIKE":
        return {
          label: "Lonjakan Kategori",
          sourceLabel: "Ritme Saku",
          variant: "secondary",
        };
      default:
        return {
          label: contextKey,
          sourceLabel: "Ritme Saku",
          variant: "secondary",
        };
    }
  }

  switch (contextKey) {
    case "OVER_BUDGET_PROJECTION":
      return {
        label: "Proyeksi Melebihi Anggaran",
        sourceLabel: "Prediksi Saku",
        variant: "accent",
      };
    case "INSUFFICIENT":
      return {
        label: "Data Harian Belum Cukup",
        sourceLabel: "Prediksi Saku",
        variant: "outline",
      };
    case "LOW":
      return {
        label: "Kualitas Data Rendah",
        sourceLabel: "Prediksi Saku",
        variant: "secondary",
      };
    default:
      return {
        label: contextKey,
        sourceLabel: "Prediksi Saku",
        variant: "secondary",
      };
  }
}

export function getCompletionStatusMeta(
  status: LearningCompletionStatus | null,
): CompletionBadgeMeta {
  if (status === "completed") {
    return { label: "Selesai dipelajari", variant: "default" };
  }
  if (status === "read") {
    return { label: "Sudah dibaca", variant: "secondary" };
  }
  return { label: "Belum dibaca", variant: "outline" };
}

export function formatGuidanceTimestamp(iso: string | null): string {
  if (!iso) {
    return "Belum tercatat";
  }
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
    timeZone: "Asia/Jakarta",
  }).format(date);
}

export function summarizeLearningProgress(progress: LearningProgress[]): {
  completedCount: number;
  readCount: number;
  statusByLessonId: Map<string, LearningCompletionStatus>;
} {
  let completedCount = 0;
  let readCount = 0;
  const statusByLessonId = new Map<string, LearningCompletionStatus>();

  for (const item of progress) {
    statusByLessonId.set(item.lesson_id, item.completion_status);
    if (item.completion_status === "completed") {
      completedCount += 1;
    } else if (item.completion_status === "read") {
      readCount += 1;
    }
  }

  return { completedCount, readCount, statusByLessonId };
}

export function buildGuidanceHref(options: {
  periodId?: string | null;
  lessonId?: string | null;
}): string {
  const params = new URLSearchParams();
  if (options.periodId) {
    params.set("period_id", options.periodId);
  }
  if (options.lessonId) {
    params.set("lesson", options.lessonId);
  }
  const qs = params.toString();
  return qs ? `/guidance?${qs}` : "/guidance";
}

export function resolveGuidanceActionOutcome<T>(
  result: PortalActionResult<T>,
): GuidanceActionOutcome {
  if (!result.ok && result.redirectTo) {
    return { redirectTo: result.redirectTo, shouldRevalidate: false };
  }
  return { redirectTo: null, shouldRevalidate: result.ok };
}
