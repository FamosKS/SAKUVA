"use server";

import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";

import {
  executeRecordLearningProgress,
  type PortalActionResult,
} from "@/lib/portal/actions-core";
import { resolveGuidanceActionOutcome } from "@/lib/portal/guidance-view";
import { getServerActionContext } from "@/lib/portal/server";
import type { LearningProgress } from "@/schemas/financial";

export async function recordLearningProgressAction(
  _prevState: PortalActionResult<LearningProgress> | null,
  formData: FormData,
): Promise<PortalActionResult<LearningProgress>> {
  const ctx = await getServerActionContext();
  const result = await executeRecordLearningProgress(ctx, formData);
  const outcome = resolveGuidanceActionOutcome(result);

  if (outcome.redirectTo) {
    redirect(outcome.redirectTo);
  }
  if (outcome.shouldRevalidate) {
    revalidatePath("/guidance");
    revalidatePath("/insights");
    revalidatePath("/forecast");
  }
  return result;
}
