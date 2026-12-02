"use server";

import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";

import {
  executeAdminUpdateBehaviorRule,
  type AdminActionResult,
} from "@/lib/admin/actions-core";
import { resolveAdminActionOutcome } from "@/lib/admin/admin-view";
import { getAdminServerActionContext } from "@/lib/admin/server";
import type { AdminBehaviorRule } from "@/schemas/admin";

export async function updateAdminBehaviorRuleAction(
  _prevState: AdminActionResult<AdminBehaviorRule> | null,
  formData: FormData,
): Promise<AdminActionResult<AdminBehaviorRule>> {
  const ctx = await getAdminServerActionContext();
  const result = await executeAdminUpdateBehaviorRule(ctx, formData);
  const outcome = resolveAdminActionOutcome(result);
  if (outcome.redirectTo) {
    redirect(outcome.redirectTo);
  }
  if (outcome.shouldRevalidate) {
    revalidatePath("/admin/rules");
    revalidatePath("/admin/audit");
  }
  return result;
}
