import {
  isActionTarget,
  isGuidanceContextType,
  isLearningModule,
  isLessonDetail,
  isListEnvelope,
  isRecord,
  isSuccessEnvelope,
  type ActionTarget,
  type ApiSuccessEnvelope,
  type GuidanceContextType,
  type LearningModule,
  type LessonDetail,
} from "./financial";

export type LearningModuleWrite = {
  title: string;
  description: string | null;
  is_published: boolean;
};

export type GuidanceContextMappingWrite = {
  context_type: GuidanceContextType;
  context_key: string;
};

export type LessonWrite = {
  module_id: string;
  title: string;
  content: string;
  sequence_number: number;
  action_target: ActionTarget;
  context_mappings?: GuidanceContextMappingWrite[];
};

export type AdminBehaviorRule = {
  rule_key: string;
  parameters: Record<string, unknown>;
  version: number;
  is_active: boolean;
};

export type BehaviorRuleUpdate = {
  expected_version: number;
  parameters?: Record<string, unknown>;
  is_active?: boolean;
};

export type AdminAuditLog = {
  id: string;
  admin_id: string;
  action: string;
  resource_type: string;
  resource_id: string | null;
  created_at: string;
};

export type LearningModuleEnvelope = ApiSuccessEnvelope<LearningModule>;
export type LessonEnvelope = ApiSuccessEnvelope<LessonDetail>;
export type LessonListEnvelope = ApiSuccessEnvelope<LessonDetail[]>;
export type BehaviorRuleEnvelope = ApiSuccessEnvelope<AdminBehaviorRule>;
export type BehaviorRuleListEnvelope = ApiSuccessEnvelope<AdminBehaviorRule[]>;
export type AdminAuditLogListEnvelope = ApiSuccessEnvelope<AdminAuditLog[]>;

export type AdminTimeWindow = "ALL_TIME" | "LAST_7_DAYS" | "LAST_30_DAYS";

export type AdminSuppressionReason =
  | "COHORT_BELOW_THRESHOLD"
  | "COMPLEMENTARY_SUPPRESSION";

export type AdminAggregate = {
  metric: string;
  value: number | null;
  cohort_size: number | null;
  suppressed: boolean;
  suppression_reason: AdminSuppressionReason | null;
  window?: AdminTimeWindow;
};

export type AdminAggregateMeta = {
  has_suppressed_buckets: boolean;
  window: AdminTimeWindow;
};

export type AdminAggregateListEnvelope = {
  success: true;
  message: string;
  data: AdminAggregate[];
  meta: AdminAggregateMeta;
};

export const ALLOWED_BEHAVIOR_CONTEXT_KEYS: ReadonlySet<string> = new Set([
  "BUDGET_EXCEEDED",
  "HIGH_SPENDING_PACE",
  "CATEGORY_SPENDING_SPIKE",
]);

export const ALLOWED_FORECAST_CONTEXT_KEYS: ReadonlySet<string> = new Set([
  "INSUFFICIENT",
  "LOW",
  "OVER_BUDGET_PROJECTION",
]);

export function isAllowlistedContextPair(
  contextType: unknown,
  contextKey: unknown,
): contextType is GuidanceContextType {
  if (!isGuidanceContextType(contextType) || typeof contextKey !== "string") {
    return false;
  }
  return contextType === "BEHAVIOR_RULE"
    ? ALLOWED_BEHAVIOR_CONTEXT_KEYS.has(contextKey)
    : ALLOWED_FORECAST_CONTEXT_KEYS.has(contextKey);
}

export function isLearningModuleEnvelope(
  value: unknown,
): value is LearningModuleEnvelope {
  return isSuccessEnvelope(value, isLearningModule);
}

export function isLessonEnvelope(value: unknown): value is LessonEnvelope {
  return isSuccessEnvelope(value, isLessonDetail);
}

export function isLessonListEnvelope(
  value: unknown,
): value is LessonListEnvelope {
  return isListEnvelope(value, isLessonDetail);
}

export function isAdminBehaviorRule(value: unknown): value is AdminBehaviorRule {
  return (
    isRecord(value) &&
    typeof value.rule_key === "string" &&
    value.rule_key.trim().length > 0 &&
    isRecord(value.parameters) &&
    typeof value.version === "number" &&
    Number.isSafeInteger(value.version) &&
    value.version >= 1 &&
    typeof value.is_active === "boolean"
  );
}

export function isBehaviorRuleEnvelope(
  value: unknown,
): value is BehaviorRuleEnvelope {
  return isSuccessEnvelope(value, isAdminBehaviorRule);
}

export function isBehaviorRuleListEnvelope(
  value: unknown,
): value is BehaviorRuleListEnvelope {
  return isListEnvelope(value, isAdminBehaviorRule);
}

export function isAdminAuditLog(value: unknown): value is AdminAuditLog {
  return (
    isRecord(value) &&
    typeof value.id === "string" &&
    typeof value.admin_id === "string" &&
    typeof value.action === "string" &&
    typeof value.resource_type === "string" &&
    (value.resource_id === null || typeof value.resource_id === "string") &&
    typeof value.created_at === "string"
  );
}

export function isAdminAuditLogListEnvelope(
  value: unknown,
): value is AdminAuditLogListEnvelope {
  return isListEnvelope(value, isAdminAuditLog);
}

export const ALLOWED_ADMIN_TIME_WINDOWS: ReadonlySet<string> = new Set([
  "ALL_TIME",
  "LAST_7_DAYS",
  "LAST_30_DAYS",
]);

export function isAdminTimeWindow(value: unknown): value is AdminTimeWindow {
  return typeof value === "string" && ALLOWED_ADMIN_TIME_WINDOWS.has(value);
}

export function isAdminSuppressionReason(
  value: unknown,
): value is AdminSuppressionReason {
  return (
    value === "COHORT_BELOW_THRESHOLD" ||
    value === "COMPLEMENTARY_SUPPRESSION"
  );
}

export function isAdminAggregate(value: unknown): value is AdminAggregate {
  if (!isRecord(value)) {
    return false;
  }
  const allowedKeys = new Set([
    "metric",
    "value",
    "cohort_size",
    "suppressed",
    "suppression_reason",
    "window",
  ]);
  for (const key of Object.keys(value)) {
    if (!allowedKeys.has(key)) {
      return false;
    }
  }
  if (typeof value.metric !== "string" || value.metric.trim().length === 0) {
    return false;
  }
  if (typeof value.suppressed !== "boolean") {
    return false;
  }
  if (value.window !== undefined && !isAdminTimeWindow(value.window)) {
    return false;
  }

  const rawValue = value.value === undefined ? null : value.value;
  const rawCohort = value.cohort_size === undefined ? null : value.cohort_size;
  const rawReason =
    value.suppression_reason === undefined ? null : value.suppression_reason;

  if (value.suppressed) {
    return (
      rawValue === null &&
      rawCohort === null &&
      isAdminSuppressionReason(rawReason)
    );
  }

  return (
    (rawValue === null || (typeof rawValue === "number" && Number.isFinite(rawValue))) &&
    typeof rawCohort === "number" &&
    Number.isSafeInteger(rawCohort) &&
    rawCohort >= 5 &&
    rawReason === null
  );
}

export function isAdminAggregateMeta(value: unknown): value is AdminAggregateMeta {
  if (!isRecord(value)) {
    return false;
  }
  const keys = Object.keys(value);
  if (keys.some((k) => k !== "has_suppressed_buckets" && k !== "window")) {
    return false;
  }
  return (
    typeof value.has_suppressed_buckets === "boolean" &&
    isAdminTimeWindow(value.window)
  );
}

export function isAdminAggregateListEnvelope(
  value: unknown,
): value is AdminAggregateListEnvelope {
  return (
    isRecord(value) &&
    value.success === true &&
    typeof value.message === "string" &&
    Array.isArray(value.data) &&
    value.data.every(isAdminAggregate) &&
    isAdminAggregateMeta(value.meta)
  );
}

export { isActionTarget, isGuidanceContextType };
export type { ActionTarget, GuidanceContextType, LearningModule, LessonDetail };
