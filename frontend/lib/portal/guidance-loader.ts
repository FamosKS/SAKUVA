import "server-only";

import { FastApiError } from "../api/client";
import { formatPortalError, type PortalApi } from "./api";
import {
  loadGuidancePageDataCore,
  type GuidancePageData,
} from "./guidance-loader-core";

export type { GuidancePageData };

function isNotFoundApiError(error: unknown): boolean {
  return error instanceof FastApiError && error.status === 404;
}

export function loadGuidancePageData(
  api: Pick<
    PortalApi,
    | "listPeriods"
    | "listLearningModules"
    | "listModuleLessons"
    | "getContextualGuidance"
    | "listLearningProgress"
    | "getLearningLesson"
  >,
  rawPeriodId: string | undefined,
  rawLessonId?: string | undefined,
): Promise<GuidancePageData> {
  return loadGuidancePageDataCore(
    {
      listPeriods: () => api.listPeriods(),
      listLearningModules: () => api.listLearningModules(),
      listModuleLessons: (moduleId) => api.listModuleLessons(moduleId),
      getContextualGuidance: (periodId) => api.getContextualGuidance(periodId),
      listLearningProgress: () => api.listLearningProgress(),
      getLearningLesson: (lessonId) => api.getLearningLesson(lessonId),
      isNotFoundError: isNotFoundApiError,
      formatError: formatPortalError,
    },
    rawPeriodId,
    rawLessonId,
  );
}

/**
 * Fail-soft contextual guidance helper for entry points in `/insights` and
 * `/forecast` so guidance lookup failures never disrupt core financial screens.
 */
export async function loadOptionalContextualGuidance(
  api: Pick<PortalApi, "getContextualGuidance">,
  periodId: string | undefined,
) {
  if (!periodId) {
    return [];
  }
  try {
    return await api.getContextualGuidance(periodId);
  } catch {
    return [];
  }
}
