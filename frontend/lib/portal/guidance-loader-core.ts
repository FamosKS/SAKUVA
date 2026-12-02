import { isValidUuid } from "./forms";
import type {
  ContextualGuidanceItem,
  LearningModule,
  LearningProgress,
  LessonDetail,
  Period,
} from "../../schemas/financial";

export type GuidancePageLoaderDeps = {
  listPeriods(): Promise<Period[]>;
  listLearningModules(): Promise<LearningModule[]>;
  getContextualGuidance(periodId?: string): Promise<ContextualGuidanceItem[]>;
  listLearningProgress(): Promise<LearningProgress[]>;
  getLearningLesson(lessonId: string): Promise<LessonDetail>;
  isNotFoundError(error: unknown): boolean;
  formatError(error: unknown): string;
};

export type GuidancePageData = {
  periods: Period[];
  selectedPeriod: Period | null;
  contextualGuidance: ContextualGuidanceItem[];
  modules: LearningModule[];
  progress: LearningProgress[];
  selectedLesson: LessonDetail | null;
  lessonNotFound: boolean;
  loadError: string | null;
};

/**
 * Pure dependency-injected loader for the Panduan Saku `/guidance` Server
 * Component. Contains zero server-only or API-client imports so it remains
 * directly testable in Node without weakening Next.js server/client isolation.
 */
export async function loadGuidancePageDataCore(
  deps: GuidancePageLoaderDeps,
  rawPeriodId: string | undefined,
  rawLessonId?: string | undefined,
): Promise<GuidancePageData> {
  const requestedPeriodId =
    rawPeriodId && isValidUuid(rawPeriodId) ? rawPeriodId : undefined;
  const requestedLessonId =
    rawLessonId && isValidUuid(rawLessonId) ? rawLessonId : undefined;

  let periods: Period[] = [];
  let selectedPeriod: Period | null = null;
  let contextualGuidance: ContextualGuidanceItem[] = [];
  let modules: LearningModule[] = [];
  let progress: LearningProgress[] = [];
  let selectedLesson: LessonDetail | null = null;
  let lessonNotFound = false;
  let loadError: string | null = null;

  try {
    periods = await deps.listPeriods();
    selectedPeriod =
      (requestedPeriodId
        ? periods.find((period) => period.id === requestedPeriodId)
        : undefined) ??
      periods.find((period) => period.status === "ACTIVE") ??
      periods[0] ??
      null;

    const [modulesResult, progressResult, contextualResult, lessonResult] =
      await Promise.all([
        deps.listLearningModules(),
        deps.listLearningProgress(),
        deps.getContextualGuidance(selectedPeriod?.id),
        requestedLessonId
          ? deps.getLearningLesson(requestedLessonId).catch((error: unknown) => {
              if (deps.isNotFoundError(error)) {
                lessonNotFound = true;
                return null;
              }
              throw error;
            })
          : Promise.resolve(null),
      ]);

    modules = modulesResult;
    progress = progressResult;
    contextualGuidance = contextualResult;
    selectedLesson = lessonResult;
  } catch (error) {
    loadError = deps.formatError(error);
  }

  return {
    periods,
    selectedPeriod,
    contextualGuidance,
    modules,
    progress,
    selectedLesson,
    lessonNotFound,
    loadError,
  };
}
