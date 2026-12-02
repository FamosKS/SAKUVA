import {
  FastApiError,
  createServerFastApiClient,
  type Fetcher,
  type TokenAuthClient,
} from "../api/client";
import {
  AuthenticationRequiredError,
  ForbiddenError,
  requireAdmin,
  type VerifiedIdentity,
} from "../auth/guards";
import {
  createAdminApi,
  formatAdminError,
  type AdminApi,
} from "./api";
import {
  parseAdminBehaviorRuleUpdateForm,
  parseAdminLessonCreateForm,
  parseAdminLessonIdForm,
  parseAdminLessonUpdateForm,
  parseAdminModuleCreateForm,
  parseAdminModuleIdForm,
  parseAdminModuleUpdateForm,
} from "./forms";
import type {
  AdminBehaviorRule,
  LearningModule,
  LessonDetail,
} from "../../schemas/admin";

export type AdminActionAuthClient = TokenAuthClient & {
  auth: TokenAuthClient["auth"] & {
    getUser(): Promise<{
      data: {
        user: {
          id: string;
          app_metadata?: Record<string, unknown>;
          user_metadata?: Record<string, unknown>;
        } | null;
      };
      error: unknown;
    }>;
  };
};

export type AdminActionContext = {
  authClient: AdminActionAuthClient;
  apiBaseUrl: string;
  fetcher?: Fetcher;
};

export type AdminActionErrorCode =
  | "UNAUTHENTICATED"
  | "FORBIDDEN"
  | "VALIDATION_ERROR"
  | "CONFLICT"
  | "API_ERROR";

export type AdminActionResult<T = undefined> =
  | {
      ok: true;
      message: string;
      data?: T;
      redirectTo?: string;
    }
  | {
      ok: false;
      code: AdminActionErrorCode;
      error: string;
      redirectTo?: string;
    };

type VerifiedAdminSession = {
  identity: VerifiedIdentity;
  api: AdminApi;
};

async function requireVerifiedAdminSession(
  ctx: AdminActionContext,
): Promise<
  | { ok: true; session: VerifiedAdminSession }
  | { ok: false; result: AdminActionResult<never> }
> {
  try {
    const identity = await requireAdmin(ctx.authClient);
    const fastApiClient = createServerFastApiClient(
      ctx.authClient,
      ctx.apiBaseUrl,
      ctx.fetcher,
    );
    return {
      ok: true,
      session: {
        identity,
        api: createAdminApi(fastApiClient),
      },
    };
  } catch (error) {
    if (error instanceof ForbiddenError) {
      return {
        ok: false,
        result: {
          ok: false,
          code: "FORBIDDEN",
          error: formatAdminError(error),
        },
      };
    }
    if (error instanceof AuthenticationRequiredError) {
      return {
        ok: false,
        result: {
          ok: false,
          code: "UNAUTHENTICATED",
          error: formatAdminError(error),
          redirectTo: "/login",
        },
      };
    }
    return {
      ok: false,
      result: {
        ok: false,
        code: "UNAUTHENTICATED",
        error: "Sesi administrator tidak dapat diverifikasi.",
        redirectTo: "/login",
      },
    };
  }
}

export async function executeAdminCreateModule(
  ctx: AdminActionContext,
  formData: FormData,
): Promise<AdminActionResult<LearningModule>> {
  const auth = await requireVerifiedAdminSession(ctx);
  if (!auth.ok) {
    return auth.result;
  }

  const parsed = parseAdminModuleCreateForm(formData);
  if (!parsed.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: parsed.error };
  }

  try {
    const created = await auth.session.api.createModule(parsed.data);
    return {
      ok: true,
      data: created,
      message: created.is_published
        ? "Modul panduan berhasil dibuat dan dipublikasikan."
        : "Draf modul panduan berhasil dibuat.",
    };
  } catch (error) {
    return { ok: false, code: "API_ERROR", error: formatAdminError(error) };
  }
}

export async function executeAdminUpdateModule(
  ctx: AdminActionContext,
  formData: FormData,
): Promise<AdminActionResult<LearningModule>> {
  const auth = await requireVerifiedAdminSession(ctx);
  if (!auth.ok) {
    return auth.result;
  }

  const parsed = parseAdminModuleUpdateForm(formData);
  if (!parsed.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: parsed.error };
  }

  try {
    const updated = await auth.session.api.updateModule(
      parsed.data.id,
      parsed.data.payload,
    );
    return {
      ok: true,
      data: updated,
      message: updated.is_published
        ? "Modul panduan berhasil diperbarui dan dipublikasikan."
        : "Modul panduan berhasil diperbarui sebagai draf.",
    };
  } catch (error) {
    return { ok: false, code: "API_ERROR", error: formatAdminError(error) };
  }
}

export async function executeAdminArchiveModule(
  ctx: AdminActionContext,
  formData: FormData,
): Promise<AdminActionResult> {
  const auth = await requireVerifiedAdminSession(ctx);
  if (!auth.ok) {
    return auth.result;
  }

  const parsed = parseAdminModuleIdForm(formData);
  if (!parsed.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: parsed.error };
  }

  try {
    await auth.session.api.archiveModule(parsed.data.id);
    return {
      ok: true,
      message:
        "Modul panduan berhasil diarsipkan (tidak lagi tampil di portal pengguna).",
    };
  } catch (error) {
    return { ok: false, code: "API_ERROR", error: formatAdminError(error) };
  }
}

export async function executeAdminCreateLesson(
  ctx: AdminActionContext,
  formData: FormData,
): Promise<AdminActionResult<LessonDetail>> {
  const auth = await requireVerifiedAdminSession(ctx);
  if (!auth.ok) {
    return auth.result;
  }

  const parsed = parseAdminLessonCreateForm(formData);
  if (!parsed.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: parsed.error };
  }

  try {
    const created = await auth.session.api.createLesson(parsed.data);
    return {
      ok: true,
      data: created,
      message: "Materi panduan kontekstual berhasil ditambahkan.",
    };
  } catch (error) {
    return { ok: false, code: "API_ERROR", error: formatAdminError(error) };
  }
}

export async function executeAdminUpdateLesson(
  ctx: AdminActionContext,
  formData: FormData,
): Promise<AdminActionResult<LessonDetail>> {
  const auth = await requireVerifiedAdminSession(ctx);
  if (!auth.ok) {
    return auth.result;
  }

  const parsed = parseAdminLessonUpdateForm(formData);
  if (!parsed.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: parsed.error };
  }

  try {
    const updated = await auth.session.api.updateLesson(
      parsed.data.id,
      parsed.data.payload,
    );
    return {
      ok: true,
      data: updated,
      message: "Materi panduan dan pemetaan konteks berhasil diperbarui.",
    };
  } catch (error) {
    return { ok: false, code: "API_ERROR", error: formatAdminError(error) };
  }
}

export async function executeAdminArchiveLesson(
  ctx: AdminActionContext,
  formData: FormData,
): Promise<AdminActionResult> {
  const auth = await requireVerifiedAdminSession(ctx);
  if (!auth.ok) {
    return auth.result;
  }

  const parsed = parseAdminLessonIdForm(formData);
  if (!parsed.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: parsed.error };
  }

  try {
    await auth.session.api.archiveLesson(parsed.data.id);
    return {
      ok: true,
      message: "Materi panduan berhasil diarsipkan.",
    };
  } catch (error) {
    return { ok: false, code: "API_ERROR", error: formatAdminError(error) };
  }
}

export async function executeAdminUpdateBehaviorRule(
  ctx: AdminActionContext,
  formData: FormData,
): Promise<AdminActionResult<AdminBehaviorRule>> {
  const auth = await requireVerifiedAdminSession(ctx);
  if (!auth.ok) {
    return auth.result;
  }

  const parsed = parseAdminBehaviorRuleUpdateForm(formData);
  if (!parsed.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: parsed.error };
  }

  try {
    const updated = await auth.session.api.updateBehaviorRule(
      parsed.data.ruleKey,
      parsed.data.payload,
    );
    return {
      ok: true,
      data: updated,
      message: `Konfigurasi aturan ${updated.rule_key} berhasil disimpan (Versi v${updated.version}).`,
    };
  } catch (error) {
    if (error instanceof FastApiError && error.status === 409) {
      return {
        ok: false,
        code: "CONFLICT",
        error:
          "Konflik versi (HTTP 409): aturan ini telah diperbarui oleh administrator lain. Perubahan Anda tidak menimpa versi terbaru—silakan muat ulang halaman untuk meninjau versi terkini.",
      };
    }
    return { ok: false, code: "API_ERROR", error: formatAdminError(error) };
  }
}
