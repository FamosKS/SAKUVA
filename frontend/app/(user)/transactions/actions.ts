"use server";

import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";

import {
  executeCreateExpense,
  executeCreateIncome,
  executeCreateTemplate,
  executeDeleteExpense,
  executeDeleteIncome,
  executeDeleteTemplate,
  executeUpdateExpense,
  executeUpdateIncome,
  executeUpdateTemplate,
  type PortalActionResult,
} from "@/lib/portal/actions-core";
import { getServerActionContext } from "@/lib/portal/server";

function revalidateTransactionViews() {
  revalidatePath("/transactions");
  revalidatePath("/dashboard");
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
      message: result.error,
    });
    redirect(`/transactions?${params.toString()}`);
  }

  const params = new URLSearchParams({
    status: "ok",
    message: result.message,
  });
  redirect(`/transactions?${params.toString()}`);
}

export async function createExpenseFormAction(
  _prevState: PortalActionResult | null,
  formData: FormData,
): Promise<PortalActionResult> {
  const ctx = await getServerActionContext();
  const result = await executeCreateExpense(ctx, formData);

  if (!result.ok && result.code === "UNAUTHENTICATED") {
    redirect("/login");
  }
  if (!result.ok && result.code === "CONSENT_REQUIRED") {
    redirect("/onboarding");
  }
  if (result.ok) {
    revalidateTransactionViews();
  }
  return result;
}

export async function createIncomeFormAction(
  _prevState: PortalActionResult | null,
  formData: FormData,
): Promise<PortalActionResult> {
  const ctx = await getServerActionContext();
  const result = await executeCreateIncome(ctx, formData);

  if (!result.ok && result.code === "UNAUTHENTICATED") {
    redirect("/login");
  }
  if (!result.ok && result.code === "CONSENT_REQUIRED") {
    redirect("/onboarding");
  }
  if (result.ok) {
    revalidateTransactionViews();
  }
  return result;
}

export async function updateIncomeAction(formData: FormData): Promise<void> {
  const ctx = await getServerActionContext();
  const result = await executeUpdateIncome(ctx, formData);
  if (result.ok) {
    revalidateTransactionViews();
  }
  redirectWithFeedback(result);
}

export async function deleteIncomeAction(formData: FormData): Promise<void> {
  const ctx = await getServerActionContext();
  const result = await executeDeleteIncome(ctx, formData);
  if (result.ok) {
    revalidateTransactionViews();
  }
  redirectWithFeedback(result);
}

export async function updateExpenseAction(formData: FormData): Promise<void> {
  const ctx = await getServerActionContext();
  const result = await executeUpdateExpense(ctx, formData);
  if (result.ok) {
    revalidateTransactionViews();
  }
  redirectWithFeedback(result);
}

export async function deleteExpenseAction(formData: FormData): Promise<void> {
  const ctx = await getServerActionContext();
  const result = await executeDeleteExpense(ctx, formData);
  if (result.ok) {
    revalidateTransactionViews();
  }
  redirectWithFeedback(result);
}

export async function createTemplateAction(formData: FormData): Promise<void> {
  const ctx = await getServerActionContext();
  const result = await executeCreateTemplate(ctx, formData);
  if (result.ok) {
    revalidateTransactionViews();
  }
  redirectWithFeedback(result);
}

export async function updateTemplateAction(formData: FormData): Promise<void> {
  const ctx = await getServerActionContext();
  const result = await executeUpdateTemplate(ctx, formData);
  if (result.ok) {
    revalidateTransactionViews();
  }
  redirectWithFeedback(result);
}

export async function deleteTemplateAction(formData: FormData): Promise<void> {
  const ctx = await getServerActionContext();
  const result = await executeDeleteTemplate(ctx, formData);
  if (result.ok) {
    revalidateTransactionViews();
  }
  redirectWithFeedback(result);
}
