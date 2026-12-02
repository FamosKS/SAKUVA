"use server";

import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";

import {
  executeAdminArchiveLesson,
  executeAdminArchiveModule,
  executeAdminCreateLesson,
  executeAdminCreateModule,
  executeAdminUpdateLesson,
  executeAdminUpdateModule,
  type AdminActionResult,
} from "@/lib/admin/actions-core";
import { resolveAdminActionOutcome } from "@/lib/admin/admin-view";
import { getAdminServerActionContext } from "@/lib/admin/server";
import type { LearningModule, LessonDetail } from "@/schemas/admin";

function finalizeAdminMutation<T>(result: AdminActionResult<T>): AdminActionResult<T> {
  const outcome = resolveAdminActionOutcome(result);
  if (outcome.redirectTo) {
    redirect(outcome.redirectTo);
  }
  if (outcome.shouldRevalidate) {
    revalidatePath("/admin/guidance");
    revalidatePath("/admin/audit");
  }
  return result;
}

export async function createAdminModuleAction(
  _prevState: AdminActionResult<LearningModule> | null,
  formData: FormData,
): Promise<AdminActionResult<LearningModule>> {
  const ctx = await getAdminServerActionContext();
  return finalizeAdminMutation(await executeAdminCreateModule(ctx, formData));
}

export async function updateAdminModuleAction(
  _prevState: AdminActionResult<LearningModule> | null,
  formData: FormData,
): Promise<AdminActionResult<LearningModule>> {
  const ctx = await getAdminServerActionContext();
  return finalizeAdminMutation(await executeAdminUpdateModule(ctx, formData));
}

export async function archiveAdminModuleAction(
  _prevState: AdminActionResult | null,
  formData: FormData,
): Promise<AdminActionResult> {
  const ctx = await getAdminServerActionContext();
  return finalizeAdminMutation(await executeAdminArchiveModule(ctx, formData));
}

export async function createAdminLessonAction(
  _prevState: AdminActionResult<LessonDetail> | null,
  formData: FormData,
): Promise<AdminActionResult<LessonDetail>> {
  const ctx = await getAdminServerActionContext();
  return finalizeAdminMutation(await executeAdminCreateLesson(ctx, formData));
}

export async function updateAdminLessonAction(
  _prevState: AdminActionResult<LessonDetail> | null,
  formData: FormData,
): Promise<AdminActionResult<LessonDetail>> {
  const ctx = await getAdminServerActionContext();
  return finalizeAdminMutation(await executeAdminUpdateLesson(ctx, formData));
}

export async function archiveAdminLessonAction(
  _prevState: AdminActionResult | null,
  formData: FormData,
): Promise<AdminActionResult> {
  const ctx = await getAdminServerActionContext();
  return finalizeAdminMutation(await executeAdminArchiveLesson(ctx, formData));
}
