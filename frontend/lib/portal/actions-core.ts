import {
  createServerFastApiClient,
  type Fetcher,
  type TokenAuthClient,
} from "../api/client";
import {
  AuthenticationRequiredError,
  requireStudent,
  type VerifiedIdentity,
} from "../auth/guards";
import {
  createPortalApi,
  formatPortalError,
  loadConsentGateForApi,
  type LoadedConsentGate,
  type PortalApi,
} from "./api";
import type {
  Forecast,
  Insight,
  LearningProgress,
} from "../../schemas/financial";
import { isUnder18AgeGroup } from "./consent";
import {
  parseBehaviorAnalyzeForm,
  parseBudgetCreateForm,
  parseBudgetUpdateForm,
  parseCategoryCreateForm,
  parseCategoryUpdateForm,
  parseDailySummaryCreateForm,
  parseDailyTrackingUpdateForm,
  parseEntityId,
  parseExpenseCreateForm,
  parseForecastRunForm,
  parseIncomeCreateForm,
  parseInsightStatusUpdateForm,
  parseLearningProgressForm,
  parseOnboardingForm,
  parsePeriodCreateForm,
  parsePeriodUpdateForm,
  parseProfileSettingsForm,
  parseTemplateCreateForm,
  parseTemplateUpdateForm,
  parseTransactionUpdateForm,
} from "./forms";

export type ActionAuthClient = TokenAuthClient & {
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

export type ActionContext = {
  authClient: ActionAuthClient;
  apiBaseUrl: string;
  fetcher?: Fetcher;
};

export type PortalActionErrorCode =
  | "UNAUTHENTICATED"
  | "CONSENT_REQUIRED"
  | "GUARDIAN_CONSENT_REQUIRED"
  | "VALIDATION_ERROR"
  | "API_ERROR";

export type PortalActionResult<T = undefined> =
  | {
      ok: true;
      message: string;
      data?: T;
      redirectTo?: string;
    }
  | {
      ok: false;
      code: PortalActionErrorCode;
      error: string;
      redirectTo?: string;
    };

type VerifiedActionSession = {
  identity: VerifiedIdentity;
  api: PortalApi;
};

type AuthorizedPortalSession = VerifiedActionSession & LoadedConsentGate;

async function verifyActionAuthentication(
  ctx: ActionContext,
): Promise<
  | { ok: true; session: VerifiedActionSession }
  | { ok: false; result: PortalActionResult<never> }
> {
  try {
    const identity = await requireStudent(ctx.authClient);
    const fastApiClient = createServerFastApiClient(
      ctx.authClient,
      ctx.apiBaseUrl,
      ctx.fetcher,
    );
    return {
      ok: true,
      session: {
        identity,
        api: createPortalApi(fastApiClient),
      },
    };
  } catch (error) {
    if (error instanceof AuthenticationRequiredError) {
      return {
        ok: false,
        result: {
          ok: false,
          code: "UNAUTHENTICATED",
          error: formatPortalError(error),
          redirectTo: "/login",
        },
      };
    }
    return {
      ok: false,
      result: {
        ok: false,
        code: "UNAUTHENTICATED",
        error: "Sesi pengguna tidak dapat diverifikasi. Silakan masuk kembali.",
        redirectTo: "/login",
      },
    };
  }
}

export async function requireAuthorizedPortalSession(
  ctx: ActionContext,
): Promise<
  | { ok: true; session: AuthorizedPortalSession }
  | { ok: false; result: PortalActionResult<never> }
> {
  const auth = await verifyActionAuthentication(ctx);
  if (!auth.ok) {
    return auth;
  }

  const loaded = await loadConsentGateForApi(auth.session.api);
  if (!loaded.gate.isSatisfied) {
    if (loaded.gate.failureReason === "api_error") {
      return {
        ok: false,
        result: {
          ok: false,
          code: "API_ERROR",
          error:
            "Status persetujuan tidak dapat diverifikasi saat ini. Operasi dibatalkan demi keamanan data Anda.",
        },
      };
    }

    return {
      ok: false,
      result: {
        ok: false,
        code: "CONSENT_REQUIRED",
        error:
          "Profil atau persetujuan privasi wajib Anda belum lengkap. Silakan selesaikan di halaman Onboarding.",
        redirectTo: "/onboarding",
      },
    };
  }

  return {
    ok: true,
    session: {
      ...auth.session,
      ...loaded,
    },
  };
}

/**
 * Tier A — Onboarding Profile & Consent Action.
 * Authenticated users without a profile may invoke this action.
 * Validates ALL profile inputs and explicit consent checkboxes before
 * invoking any API mutation (0 mutations on validation failure).
 */
export async function executeSaveProfileAndConsent(
  ctx: ActionContext,
  formData: FormData,
): Promise<PortalActionResult> {
  const auth = await verifyActionAuthentication(ctx);
  if (!auth.ok) {
    return auth.result;
  }

  const parsed = parseOnboardingForm(formData);
  if (!parsed.ok) {
    return {
      ok: false,
      code: "VALIDATION_ERROR",
      error: parsed.error,
    };
  }

  try {
    await auth.session.api.updateProfile(parsed.data.profile);
  } catch (error) {
    return {
      ok: false,
      code: "API_ERROR",
      error: `Profil belum berhasil disimpan: ${formatPortalError(error)}`,
    };
  }

  try {
    for (const consent of parsed.data.consentsToRecord) {
      await auth.session.api.recordConsent(consent);
    }
  } catch (error) {
    return {
      ok: false,
      code: "API_ERROR",
      error: `Profil tersimpan, tetapi persetujuan belum selesai dicatat (${formatPortalError(error)}). Onboarding belum lengkap—silakan kirim ulang untuk menyelesaikan persetujuan.`,
    };
  }

  return {
    ok: true,
    message: "Profil dan persetujuan berhasil disimpan.",
  };
}

/**
 * Tier B — Settings Profile Update Action.
 * Rejects under-18 age_group transitions BEFORE mutating profile when
 * guardian_acknowledgement is not yet accepted, directing the user to
 * /onboarding for explicit acknowledgement.
 */
export async function executeUpdateProfileSettings(
  ctx: ActionContext,
  formData: FormData,
): Promise<PortalActionResult> {
  const authorized = await requireAuthorizedPortalSession(ctx);
  if (!authorized.ok) {
    return authorized.result;
  }

  const parsed = parseProfileSettingsForm(formData);
  if (!parsed.ok) {
    return {
      ok: false,
      code: "VALIDATION_ERROR",
      error: parsed.error,
    };
  }

  if (
    isUnder18AgeGroup(parsed.data.age_group) &&
    !authorized.session.gate.hasAcceptedGuardianAcknowledgement
  ) {
    return {
      ok: false,
      code: "GUARDIAN_CONSENT_REQUIRED",
      error:
        "Perubahan kelompok usia ke bawah 18 tahun memerlukan persetujuan/pengakuan wali secara eksplisit terlebih dahulu. Silakan selesaikan melalui halaman Onboarding.",
      redirectTo: "/onboarding",
    };
  }

  try {
    await authorized.session.api.updateProfile(parsed.data);
    return {
      ok: true,
      message: "Profil berhasil diperbarui.",
    };
  } catch (error) {
    return {
      ok: false,
      code: "API_ERROR",
      error: formatPortalError(error),
    };
  }
}

export async function executeCreatePeriod(
  ctx: ActionContext,
  formData: FormData,
): Promise<PortalActionResult> {
  const authorized = await requireAuthorizedPortalSession(ctx);
  if (!authorized.ok) {
    return authorized.result;
  }

  const parsed = parsePeriodCreateForm(formData);
  if (!parsed.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: parsed.error };
  }

  try {
    await authorized.session.api.createPeriod(parsed.data);
    return {
      ok: true,
      message: "Periode keuangan berhasil dibuat.",
    };
  } catch (error) {
    return { ok: false, code: "API_ERROR", error: formatPortalError(error) };
  }
}

export async function executeUpdatePeriod(
  ctx: ActionContext,
  formData: FormData,
): Promise<PortalActionResult> {
  const authorized = await requireAuthorizedPortalSession(ctx);
  if (!authorized.ok) {
    return authorized.result;
  }

  const parsed = parsePeriodUpdateForm(formData);
  if (!parsed.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: parsed.error };
  }

  try {
    await authorized.session.api.updatePeriod(
      parsed.data.id,
      parsed.data.payload,
    );
    return { ok: true, message: "Periode keuangan berhasil diperbarui." };
  } catch (error) {
    return { ok: false, code: "API_ERROR", error: formatPortalError(error) };
  }
}

export async function executeDeletePeriod(
  ctx: ActionContext,
  formData: FormData,
): Promise<PortalActionResult> {
  const authorized = await requireAuthorizedPortalSession(ctx);
  if (!authorized.ok) {
    return authorized.result;
  }

  const id = parseEntityId(formData, "period_id", "ID periode");
  if (!id.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: id.error };
  }

  try {
    await authorized.session.api.deletePeriod(id.data);
    return { ok: true, message: "Periode keuangan berhasil dihapus." };
  } catch (error) {
    return { ok: false, code: "API_ERROR", error: formatPortalError(error) };
  }
}

export async function executeCreateCategory(
  ctx: ActionContext,
  formData: FormData,
): Promise<PortalActionResult> {
  const authorized = await requireAuthorizedPortalSession(ctx);
  if (!authorized.ok) {
    return authorized.result;
  }

  const parsed = parseCategoryCreateForm(formData);
  if (!parsed.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: parsed.error };
  }

  try {
    await authorized.session.api.createCategory(parsed.data);
    return { ok: true, message: "Kategori berhasil ditambahkan." };
  } catch (error) {
    return { ok: false, code: "API_ERROR", error: formatPortalError(error) };
  }
}

export async function executeUpdateCategory(
  ctx: ActionContext,
  formData: FormData,
): Promise<PortalActionResult> {
  const authorized = await requireAuthorizedPortalSession(ctx);
  if (!authorized.ok) {
    return authorized.result;
  }

  const parsed = parseCategoryUpdateForm(formData);
  if (!parsed.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: parsed.error };
  }

  try {
    await authorized.session.api.updateCategory(
      parsed.data.id,
      parsed.data.payload,
    );
    return { ok: true, message: "Kategori berhasil diperbarui." };
  } catch (error) {
    return { ok: false, code: "API_ERROR", error: formatPortalError(error) };
  }
}

export async function executeDeleteCategory(
  ctx: ActionContext,
  formData: FormData,
): Promise<PortalActionResult> {
  const authorized = await requireAuthorizedPortalSession(ctx);
  if (!authorized.ok) {
    return authorized.result;
  }

  const id = parseEntityId(formData, "category_id", "ID kategori");
  if (!id.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: id.error };
  }

  try {
    await authorized.session.api.deleteCategory(id.data);
    return { ok: true, message: "Kategori berhasil dinonaktifkan." };
  } catch (error) {
    return { ok: false, code: "API_ERROR", error: formatPortalError(error) };
  }
}

export async function executeCreateIncome(
  ctx: ActionContext,
  formData: FormData,
): Promise<PortalActionResult> {
  const authorized = await requireAuthorizedPortalSession(ctx);
  if (!authorized.ok) {
    return authorized.result;
  }

  const parsed = parseIncomeCreateForm(formData);
  if (!parsed.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: parsed.error };
  }

  try {
    await authorized.session.api.createIncome(parsed.data);
    return { ok: true, message: "Pemasukan berhasil dicatat." };
  } catch (error) {
    return { ok: false, code: "API_ERROR", error: formatPortalError(error) };
  }
}

export async function executeUpdateIncome(
  ctx: ActionContext,
  formData: FormData,
): Promise<PortalActionResult> {
  const authorized = await requireAuthorizedPortalSession(ctx);
  if (!authorized.ok) {
    return authorized.result;
  }

  const parsed = parseTransactionUpdateForm(formData, "income_id");
  if (!parsed.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: parsed.error };
  }

  try {
    await authorized.session.api.updateIncome(
      parsed.data.id,
      parsed.data.payload,
    );
    return { ok: true, message: "Pemasukan berhasil diperbarui." };
  } catch (error) {
    return { ok: false, code: "API_ERROR", error: formatPortalError(error) };
  }
}

export async function executeDeleteIncome(
  ctx: ActionContext,
  formData: FormData,
): Promise<PortalActionResult> {
  const authorized = await requireAuthorizedPortalSession(ctx);
  if (!authorized.ok) {
    return authorized.result;
  }

  const id = parseEntityId(formData, "income_id", "ID pemasukan");
  if (!id.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: id.error };
  }

  try {
    await authorized.session.api.deleteIncome(id.data);
    return { ok: true, message: "Pemasukan berhasil dihapus." };
  } catch (error) {
    return { ok: false, code: "API_ERROR", error: formatPortalError(error) };
  }
}

export async function executeCreateExpense(
  ctx: ActionContext,
  formData: FormData,
): Promise<PortalActionResult> {
  const authorized = await requireAuthorizedPortalSession(ctx);
  if (!authorized.ok) {
    return authorized.result;
  }

  const parsed = parseExpenseCreateForm(formData);
  if (!parsed.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: parsed.error };
  }

  try {
    await authorized.session.api.createExpense(parsed.data);
    return { ok: true, message: "Pengeluaran berhasil dicatat." };
  } catch (error) {
    return { ok: false, code: "API_ERROR", error: formatPortalError(error) };
  }
}

export async function executeUpdateExpense(
  ctx: ActionContext,
  formData: FormData,
): Promise<PortalActionResult> {
  const authorized = await requireAuthorizedPortalSession(ctx);
  if (!authorized.ok) {
    return authorized.result;
  }

  const parsed = parseTransactionUpdateForm(formData, "expense_id");
  if (!parsed.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: parsed.error };
  }

  try {
    await authorized.session.api.updateExpense(
      parsed.data.id,
      parsed.data.payload,
    );
    return { ok: true, message: "Pengeluaran berhasil diperbarui." };
  } catch (error) {
    return { ok: false, code: "API_ERROR", error: formatPortalError(error) };
  }
}

export async function executeDeleteExpense(
  ctx: ActionContext,
  formData: FormData,
): Promise<PortalActionResult> {
  const authorized = await requireAuthorizedPortalSession(ctx);
  if (!authorized.ok) {
    return authorized.result;
  }

  const id = parseEntityId(formData, "expense_id", "ID pengeluaran");
  if (!id.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: id.error };
  }

  try {
    await authorized.session.api.deleteExpense(id.data);
    return { ok: true, message: "Pengeluaran berhasil dihapus." };
  } catch (error) {
    return { ok: false, code: "API_ERROR", error: formatPortalError(error) };
  }
}

export async function executeCreateTemplate(
  ctx: ActionContext,
  formData: FormData,
): Promise<PortalActionResult> {
  const authorized = await requireAuthorizedPortalSession(ctx);
  if (!authorized.ok) {
    return authorized.result;
  }

  const parsed = parseTemplateCreateForm(formData);
  if (!parsed.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: parsed.error };
  }

  try {
    await authorized.session.api.createTemplate(parsed.data);
    return { ok: true, message: "Template transaksi berhasil dibuat." };
  } catch (error) {
    return { ok: false, code: "API_ERROR", error: formatPortalError(error) };
  }
}

export async function executeUpdateTemplate(
  ctx: ActionContext,
  formData: FormData,
): Promise<PortalActionResult> {
  const authorized = await requireAuthorizedPortalSession(ctx);
  if (!authorized.ok) {
    return authorized.result;
  }

  const parsed = parseTemplateUpdateForm(formData);
  if (!parsed.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: parsed.error };
  }

  try {
    await authorized.session.api.updateTemplate(
      parsed.data.id,
      parsed.data.payload,
    );
    return { ok: true, message: "Template transaksi berhasil diperbarui." };
  } catch (error) {
    return { ok: false, code: "API_ERROR", error: formatPortalError(error) };
  }
}

export async function executeDeleteTemplate(
  ctx: ActionContext,
  formData: FormData,
): Promise<PortalActionResult> {
  const authorized = await requireAuthorizedPortalSession(ctx);
  if (!authorized.ok) {
    return authorized.result;
  }

  const id = parseEntityId(formData, "template_id", "ID template");
  if (!id.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: id.error };
  }

  try {
    await authorized.session.api.deleteTemplate(id.data);
    return { ok: true, message: "Template transaksi berhasil dihapus." };
  } catch (error) {
    return { ok: false, code: "API_ERROR", error: formatPortalError(error) };
  }
}

export async function executeCreateBudget(
  ctx: ActionContext,
  formData: FormData,
): Promise<PortalActionResult> {
  const authorized = await requireAuthorizedPortalSession(ctx);
  if (!authorized.ok) {
    return authorized.result;
  }

  const parsed = parseBudgetCreateForm(formData);
  if (!parsed.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: parsed.error };
  }

  try {
    await authorized.session.api.createBudget(parsed.data);
    return { ok: true, message: "Anggaran berhasil dibuat." };
  } catch (error) {
    return { ok: false, code: "API_ERROR", error: formatPortalError(error) };
  }
}

export async function executeUpdateBudget(
  ctx: ActionContext,
  formData: FormData,
): Promise<PortalActionResult> {
  const authorized = await requireAuthorizedPortalSession(ctx);
  if (!authorized.ok) {
    return authorized.result;
  }

  const parsed = parseBudgetUpdateForm(formData);
  if (!parsed.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: parsed.error };
  }

  try {
    await authorized.session.api.updateBudget(
      parsed.data.id,
      parsed.data.payload,
    );
    return { ok: true, message: "Anggaran berhasil diperbarui." };
  } catch (error) {
    return { ok: false, code: "API_ERROR", error: formatPortalError(error) };
  }
}

export async function executeDeleteBudget(
  ctx: ActionContext,
  formData: FormData,
): Promise<PortalActionResult> {
  const authorized = await requireAuthorizedPortalSession(ctx);
  if (!authorized.ok) {
    return authorized.result;
  }

  const id = parseEntityId(formData, "budget_id", "ID anggaran");
  if (!id.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: id.error };
  }

  try {
    await authorized.session.api.deleteBudget(id.data);
    return { ok: true, message: "Anggaran berhasil dihapus." };
  } catch (error) {
    return { ok: false, code: "API_ERROR", error: formatPortalError(error) };
  }
}

export async function executeUpdateDailyTracking(
  ctx: ActionContext,
  formData: FormData,
): Promise<PortalActionResult> {
  const authorized = await requireAuthorizedPortalSession(ctx);
  if (!authorized.ok) {
    return authorized.result;
  }

  const parsed = parseDailyTrackingUpdateForm(formData);
  if (!parsed.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: parsed.error };
  }

  try {
    await authorized.session.api.updateDailyTracking(
      parsed.data.trackingDate,
      parsed.data.payload,
    );
    return { ok: true, message: "Status pencatatan harian berhasil diperbarui." };
  } catch (error) {
    return { ok: false, code: "API_ERROR", error: formatPortalError(error) };
  }
}

export async function executeCreateDailySummary(
  ctx: ActionContext,
  formData: FormData,
): Promise<PortalActionResult> {
  const authorized = await requireAuthorizedPortalSession(ctx);
  if (!authorized.ok) {
    return authorized.result;
  }

  const parsed = parseDailySummaryCreateForm(formData);
  if (!parsed.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: parsed.error };
  }

  try {
    await authorized.session.api.createDailySummary(
      parsed.data.trackingDate,
      parsed.data.payload,
    );
    return {
      ok: true,
      message: "Ringkasan pengeluaran harian berhasil disimpan.",
    };
  } catch (error) {
    return { ok: false, code: "API_ERROR", error: formatPortalError(error) };
  }
}

export async function executeAnalyzeBehavior(
  ctx: ActionContext,
  formData: FormData,
): Promise<PortalActionResult<Insight[]>> {
  const authorized = await requireAuthorizedPortalSession(ctx);
  if (!authorized.ok) {
    return authorized.result;
  }

  const parsed = parseBehaviorAnalyzeForm(formData);
  if (!parsed.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: parsed.error };
  }

  try {
    const insights = await authorized.session.api.analyzeBehavior(
      parsed.data.periodId,
    );
    return {
      ok: true,
      data: insights,
      message:
        insights.length === 0
          ? "Analisis Ritme Saku selesai. Tidak ada pola pengeluaran yang memerlukan perhatian khusus pada periode ini."
          : `Analisis Ritme Saku selesai. Ditemukan ${insights.length} insight aktif untuk periode ini.`,
    };
  } catch (error) {
    return { ok: false, code: "API_ERROR", error: formatPortalError(error) };
  }
}

export async function executeUpdateInsightStatus(
  ctx: ActionContext,
  formData: FormData,
): Promise<PortalActionResult<Insight>> {
  const authorized = await requireAuthorizedPortalSession(ctx);
  if (!authorized.ok) {
    return authorized.result;
  }

  const parsed = parseInsightStatusUpdateForm(formData);
  if (!parsed.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: parsed.error };
  }

  try {
    const insight = await authorized.session.api.updateInsightStatus(
      parsed.data.insightId,
      parsed.data.payload,
    );
    return {
      ok: true,
      data: insight,
      message:
        parsed.data.payload.status === "RESOLVED"
          ? "Insight berhasil ditandai selesai."
          : "Insight berhasil diabaikan.",
    };
  } catch (error) {
    return { ok: false, code: "API_ERROR", error: formatPortalError(error) };
  }
}

export async function executeRunForecast(
  ctx: ActionContext,
  formData: FormData,
): Promise<PortalActionResult<Forecast>> {
  const authorized = await requireAuthorizedPortalSession(ctx);
  if (!authorized.ok) {
    return authorized.result;
  }

  const parsed = parseForecastRunForm(formData);
  if (!parsed.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: parsed.error };
  }

  try {
    const forecast = await authorized.session.api.runForecast(parsed.data);
    const hasProjection =
      forecast.projected_period_expenses !== null &&
      forecast.projected_ending_balance !== null &&
      forecast.cash_runway_days !== null;
    return {
      ok: true,
      data: forecast,
      message: hasProjection
        ? "Prediksi Saku berhasil dihitung. Tinjau estimasi beserta kualitas data dan asumsinya."
        : "Perhitungan Prediksi Saku selesai. Proyeksi angka belum dapat ditampilkan karena syarat data terkonfirmasi atau baseline belum terpenuhi.",
    };
  } catch (error) {
    return { ok: false, code: "API_ERROR", error: formatPortalError(error) };
  }
}

export async function executeRecordLearningProgress(
  ctx: ActionContext,
  formData: FormData,
): Promise<PortalActionResult<LearningProgress>> {
  const authorized = await requireAuthorizedPortalSession(ctx);
  if (!authorized.ok) {
    return authorized.result;
  }

  const parsed = parseLearningProgressForm(formData);
  if (!parsed.ok) {
    return { ok: false, code: "VALIDATION_ERROR", error: parsed.error };
  }

  try {
    const progress = await authorized.session.api.recordLearningProgress(
      parsed.data.lessonId,
      parsed.data.payload,
    );
    return {
      ok: true,
      data: progress,
      message:
        progress.completion_status === "completed"
          ? "Panduan berhasil ditandai selesai dipelajari."
          : "Panduan berhasil ditandai sudah dibaca.",
    };
  } catch (error) {
    return { ok: false, code: "API_ERROR", error: formatPortalError(error) };
  }
}
