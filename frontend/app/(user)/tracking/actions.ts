"use server";

import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";

import {
  executeCreateDailySummary,
  executeUpdateDailyTracking,
  type PortalActionResult,
} from "@/lib/portal/actions-core";
import { getServerActionContext } from "@/lib/portal/server";

function revalidateTrackingViews() {
  revalidatePath("/tracking");
  revalidatePath("/dashboard");
}

function redirectWithFeedback(
  trackingDate: string,
  result: PortalActionResult,
): never {
  if (!result.ok) {
    if (result.code === "UNAUTHENTICATED") {
      redirect("/login");
    }
    if (result.code === "CONSENT_REQUIRED") {
      redirect("/onboarding");
    }
    const params = new URLSearchParams({
      date: trackingDate,
      status: "error",
      message: result.error,
    });
    redirect(`/tracking?${params.toString()}`);
  }

  const params = new URLSearchParams({
    date: trackingDate,
    status: "ok",
    message: result.message,
  });
  redirect(`/tracking?${params.toString()}`);
}

export async function updateDailyTrackingAction(
  formData: FormData,
): Promise<void> {
  const rawDate = formData.get("tracking_date");
  const trackingDate = typeof rawDate === "string" ? rawDate.trim() : "";
  const ctx = await getServerActionContext();
  const result = await executeUpdateDailyTracking(ctx, formData);
  if (result.ok) {
    revalidateTrackingViews();
  }
  redirectWithFeedback(trackingDate, result);
}

export async function createDailySummaryAction(
  formData: FormData,
): Promise<void> {
  const rawDate = formData.get("tracking_date");
  const trackingDate = typeof rawDate === "string" ? rawDate.trim() : "";
  const ctx = await getServerActionContext();
  const result = await executeCreateDailySummary(ctx, formData);
  if (result.ok) {
    revalidateTrackingViews();
  }
  redirectWithFeedback(trackingDate, result);
}
