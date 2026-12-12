"use server";

import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";

import {
  executeAnalyzeBehavior,
  executeUpdateInsightStatus,
  type PortalActionResult,
} from "@/lib/portal/actions-core";
import { resolveInsightActionOutcome } from "@/lib/portal/insights-view";
import { getServerActionContext } from "@/lib/portal/server";
import type { Insight } from "@/schemas/financial";

function revalidateInsightViews() {
  revalidatePath("/insights");
  revalidatePath("/dashboard");
}

export async function analyzeBehaviorAction(
  _prevState: PortalActionResult<Insight[]> | null,
  formData: FormData,
): Promise<PortalActionResult<Insight[]>> {
  const ctx = await getServerActionContext();
  const result = await executeAnalyzeBehavior(ctx, formData);
  const outcome = resolveInsightActionOutcome(result);

  if (outcome.redirectTo) {
    redirect(outcome.redirectTo);
  }
  if (outcome.shouldRevalidate) {
    revalidateInsightViews();
  }
  return result;
}

export async function updateInsightStatusAction(
  _prevState: PortalActionResult<Insight> | null,
  formData: FormData,
): Promise<PortalActionResult<Insight>> {
  const ctx = await getServerActionContext();
  const result = await executeUpdateInsightStatus(ctx, formData);
  const outcome = resolveInsightActionOutcome(result);

  if (outcome.redirectTo) {
    redirect(outcome.redirectTo);
  }
  if (outcome.shouldRevalidate) {
    revalidateInsightViews();
  }
  return result;
}
