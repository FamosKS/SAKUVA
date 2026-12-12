import { isValidUuid } from "./forms";
import type {
  ContextualGuidanceItem,
  LearningModule,
  LearningProgress,
  LessonDetail,
  ModuleLesson,
  Period,
} from "../../schemas/financial";

export type GuidancePageLoaderDeps = {
  listPeriods(): Promise<Period[]>;
  listLearningModules(): Promise<LearningModule[]>;
  listModuleLessons?(moduleId: string): Promise<ModuleLesson[]>;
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
  moduleLessonsByModuleId: Record<string, ModuleLesson[]>;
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
  const moduleLessonsByModuleId: Record<string, ModuleLesson[]> = {};
  let progress: LearningProgress[] = [];
  let selectedLesson: LessonDetail | null = null;
  let lessonNotFound = false;
  let loadError: string | null = null;

  try {
    const [periodsResult, modulesResult, progressResult, lessonResult] =
      await Promise.all([
        deps.listPeriods(),
        deps.listLearningModules(),
        deps.listLearningProgress(),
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

    periods = periodsResult;
    modules = modulesResult;
    progress = progressResult;
    selectedLesson = lessonResult;

    selectedPeriod =
      (requestedPeriodId
        ? periods.find((period) => period.id === requestedPeriodId)
        : undefined) ??
      periods.find((period) => period.status === "ACTIVE") ??
      periods[0] ??
      null;

    const [contextualResult, lessonEntries] = await Promise.all([
      deps.getContextualGuidance(selectedPeriod?.id),
      deps.listModuleLessons && modules.length > 0
        ? Promise.all(
            modules.map(async (mod) => {
              try {
                const items = await deps.listModuleLessons!(mod.id);
                return [mod.id, items] as const;
              } catch {
                return [mod.id, [] as ModuleLesson[]] as const;
              }
            }),
          )
        : Promise.resolve([] as ReadonlyArray<readonly [string, ModuleLesson[]]>),
    ]);

    contextualGuidance = contextualResult;
    for (const [modId, items] of lessonEntries) {
      moduleLessonsByModuleId[modId] = items;
    }
  } catch (error) {
    loadError = deps.formatError(error);
  }

  return {
    periods,
    selectedPeriod,
    contextualGuidance,
    modules,
    moduleLessonsByModuleId,
    progress,
    selectedLesson,
    lessonNotFound,
    loadError,
  };
}
