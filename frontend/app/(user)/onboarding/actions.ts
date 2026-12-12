"use server";

import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";

import {
  executeCreatePeriod,
  executeSaveProfileAndConsent,
  type PortalActionResult,
} from "@/lib/portal/actions-core";
import { getServerActionContext } from "@/lib/portal/server";

export async function saveProfileAndConsentAction(
  _prevState: PortalActionResult | null,
  formData: FormData,
): Promise<PortalActionResult> {
  const ctx = await getServerActionContext();
  const result = await executeSaveProfileAndConsent(ctx, formData);

  if (!result.ok && result.code === "UNAUTHENTICATED") {
    redirect("/login");
  }

  if (result.ok) {
    revalidatePath("/onboarding");
    revalidatePath("/dashboard");
    revalidatePath("/settings");
  }

  return result;
}

export async function createInitialPeriodAction(
  _prevState: PortalActionResult | null,
  formData: FormData,
): Promise<PortalActionResult> {
  const ctx = await getServerActionContext();
  const result = await executeCreatePeriod(ctx, formData);

  if (!result.ok && result.code === "UNAUTHENTICATED") {
    redirect("/login");
  }

  if (result.ok) {
    revalidatePath("/dashboard");
    revalidatePath("/onboarding");
    revalidatePath("/settings");
    redirect("/dashboard");
  }

  return result;
}
