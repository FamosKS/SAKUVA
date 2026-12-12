"use server";

import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";

import {
  executeCreateCategory,
  executeCreatePeriod,
  executeDeleteCategory,
  executeDeletePeriod,
  executeUpdateCategory,
  executeUpdatePeriod,
  executeUpdateProfileSettings,
  type PortalActionResult,
} from "@/lib/portal/actions-core";
import { getServerActionContext } from "@/lib/portal/server";

function revalidateSettingsViews() {
  revalidatePath("/settings");
  revalidatePath("/dashboard");
  revalidatePath("/transactions");
  revalidatePath("/budgets");
  revalidatePath("/tracking");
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
      code: result.code,
      message: result.error,
    });
    redirect(`/settings?${params.toString()}`);
  }

  const params = new URLSearchParams({
    status: "ok",
    message: result.message,
  });
  redirect(`/settings?${params.toString()}`);
}

export async function updateProfileAction(formData: FormData): Promise<void> {
  const ctx = await getServerActionContext();
  const result = await executeUpdateProfileSettings(ctx, formData);
  if (result.ok) {
    revalidateSettingsViews();
  }
  redirectWithFeedback(result);
}

export async function createPeriodAction(formData: FormData): Promise<void> {
  const ctx = await getServerActionContext();
  const result = await executeCreatePeriod(ctx, formData);
  if (result.ok) {
    revalidateSettingsViews();
  }
  redirectWithFeedback(result);
}

export async function updatePeriodAction(formData: FormData): Promise<void> {
  const ctx = await getServerActionContext();
  const result = await executeUpdatePeriod(ctx, formData);
  if (result.ok) {
    revalidateSettingsViews();
  }
  redirectWithFeedback(result);
}

export async function deletePeriodAction(formData: FormData): Promise<void> {
  const ctx = await getServerActionContext();
  const result = await executeDeletePeriod(ctx, formData);
  if (result.ok) {
    revalidateSettingsViews();
  }
  redirectWithFeedback(result);
}

export async function createCategoryAction(formData: FormData): Promise<void> {
  const ctx = await getServerActionContext();
  const result = await executeCreateCategory(ctx, formData);
  if (result.ok) {
    revalidateSettingsViews();
  }
  redirectWithFeedback(result);
}

export async function updateCategoryAction(formData: FormData): Promise<void> {
  const ctx = await getServerActionContext();
  const result = await executeUpdateCategory(ctx, formData);
  if (result.ok) {
    revalidateSettingsViews();
  }
  redirectWithFeedback(result);
}

export async function deleteCategoryAction(formData: FormData): Promise<void> {
  const ctx = await getServerActionContext();
  const result = await executeDeleteCategory(ctx, formData);
  if (result.ok) {
    revalidateSettingsViews();
  }
  redirectWithFeedback(result);
}
