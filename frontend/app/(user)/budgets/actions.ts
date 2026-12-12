"use server";

import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";

import {
  executeCreateBudget,
  executeDeleteBudget,
  executeUpdateBudget,
  type PortalActionResult,
} from "@/lib/portal/actions-core";
import { getServerActionContext } from "@/lib/portal/server";

function revalidateBudgetViews() {
  revalidatePath("/budgets");
  revalidatePath("/dashboard");
}

function redirectWithFeedback(result: PortalActionResult): never {
  if (!result.ok) {
    if (result.code === "UNAUTHENTICATED") {
      redirect("/login");
    }
    if (result.code === "CONSENT_REQUIRED") {
      redirect("/onboarding");
    }
    const params = new URLSearchParams({
      status: "error",
      message: result.error,
    });
    redirect(`/budgets?${params.toString()}`);
  }

  const params = new URLSearchParams({
    status: "ok",
    message: result.message,
  });
  redirect(`/budgets?${params.toString()}`);
}

export async function createBudgetAction(formData: FormData): Promise<void> {
  const ctx = await getServerActionContext();
  const result = await executeCreateBudget(ctx, formData);
  if (result.ok) {
    revalidateBudgetViews();
  }
  redirectWithFeedback(result);
}

export async function updateBudgetAction(formData: FormData): Promise<void> {
  const ctx = await getServerActionContext();
  const result = await executeUpdateBudget(ctx, formData);
  if (result.ok) {
    revalidateBudgetViews();
  }
  redirectWithFeedback(result);
}

export async function deleteBudgetAction(formData: FormData): Promise<void> {
  const ctx = await getServerActionContext();
  const result = await executeDeleteBudget(ctx, formData);
  if (result.ok) {
    revalidateBudgetViews();
  }
  redirectWithFeedback(result);
}
