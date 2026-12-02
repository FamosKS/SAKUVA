import { parseRupiahInput } from "../format/rupiah";
import type {
  BudgetCreate,
  BudgetUpdate,
  CategoryCreate,
  CategoryTransactionType,
  CategoryUpdate,
  ConsentCreate,
  DailySummaryCreate,
  DailyTrackingUpdate,
  ExpenseCreate,
  ForecastRunRequest,
  InsightStatusUpdate,
  InsightStatusUpdateValue,
  LearningCompletionStatus,
  LearningProgressWrite,
  PeriodCreate,
  PeriodStatus,
  PeriodUpdate,
  ProfileUpdate,
  TemplateCreate,
  TemplateUpdate,
  TransactionCreate,
  TransactionUpdate,
} from "../../schemas/financial";
import { CONSENT_POLICY_VERSION, isUnder18AgeGroup } from "./consent";

export type FormValidationResult<T> =
  | { ok: true; data: T }
  | { ok: false; error: string };

const MAX_SHORT_TEXT = 120;
const MAX_NOTE_LENGTH = 500;
const UUID_PATTERN =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const ISO_DATE_PATTERN = /^(\d{4})-(\d{2})-(\d{2})$/;

const ALLOWED_PERIOD_STATUSES: ReadonlySet<PeriodStatus> = new Set([
  "ACTIVE",
  "CLOSED",
  "ARCHIVED",
]);

const ALLOWED_CATEGORY_TYPES: ReadonlySet<CategoryTransactionType> = new Set([
  "INCOME",
  "EXPENSE",
]);

const ALLOWED_TRACKING_UPDATE_STATUSES: ReadonlySet<
  DailyTrackingUpdate["status"]
> = new Set(["COMPLETE", "NO_SPENDING", "INCOMPLETE", "UNKNOWN"]);

const ALLOWED_EXPENSE_ENTRY_MODES: ReadonlySet<string> = new Set([
  "QUICK_ADD",
  "MANUAL",
  "TEMPLATE_CONFIRMED",
]);

const ALLOWED_INSIGHT_STATUS_UPDATES: ReadonlySet<InsightStatusUpdateValue> =
  new Set(["RESOLVED", "DISMISSED"]);

const ALLOWED_LEARNING_COMPLETION_STATUSES: ReadonlySet<LearningCompletionStatus> =
  new Set(["read", "completed"]);

function readField(formData: FormData, key: string): string {
  const raw = formData.get(key);
  return typeof raw === "string" ? raw.trim() : "";
}

function readOptionalNote(
  formData: FormData,
  key: string,
): FormValidationResult<string | null> {
  const value = readField(formData, key);
  if (!value) {
    return { ok: true, data: null };
  }
  if (value.length > MAX_NOTE_LENGTH) {
    return {
      ok: false,
      error: `Catatan maksimal ${MAX_NOTE_LENGTH} karakter.`,
    };
  }
  return { ok: true, data: value };
}

function readRequiredShortText(
  formData: FormData,
  key: string,
  label: string,
): FormValidationResult<string> {
  const value = readField(formData, key);
  if (!value) {
    return { ok: false, error: `${label} wajib diisi.` };
  }
  if (value.length > MAX_SHORT_TEXT) {
    return {
      ok: false,
      error: `${label} maksimal ${MAX_SHORT_TEXT} karakter.`,
    };
  }
  return { ok: true, data: value };
}

export function isValidUuid(value: string): boolean {
  return UUID_PATTERN.test(value.trim());
}

export function isValidIsoDate(value: string): boolean {
  const match = ISO_DATE_PATTERN.exec(value.trim());
  if (!match) {
    return false;
  }
  const year = Number(match[1]);
  const month = Number(match[2]);
  const day = Number(match[3]);
  if (month < 1 || month > 12 || day < 1 || day > 31) {
    return false;
  }
  const probe = new Date(Date.UTC(year, month - 1, day));
  return (
    probe.getUTCFullYear() === year &&
    probe.getUTCMonth() === month - 1 &&
    probe.getUTCDate() === day
  );
}

export function isCheckboxChecked(formData: FormData, key: string): boolean {
  const values = formData.getAll(key);
  return values.some(
    (entry) =>
      typeof entry === "string" &&
      (entry.toLowerCase() === "on" || entry.toLowerCase() === "true"),
  );
}

export function parseEntityId(
  formData: FormData,
  key: string,
  label = "ID data",
): FormValidationResult<string> {
  const value = readField(formData, key);
  if (!value || !isValidUuid(value)) {
    return { ok: false, error: `${label} tidak valid.` };
  }
  return { ok: true, data: value };
}

export type ParsedOnboardingInput = {
  profile: ProfileUpdate;
  consentsToRecord: ConsentCreate[];
};

export function parseOnboardingForm(
  formData: FormData,
): FormValidationResult<ParsedOnboardingInput> {
  const displayName = readRequiredShortText(
    formData,
    "display_name",
    "Nama tampilan",
  );
  if (!displayName.ok) {
    return displayName;
  }

  const educationLevel = readRequiredShortText(
    formData,
    "education_level",
    "Jenjang pendidikan",
  );
  if (!educationLevel.ok) {
    return educationLevel;
  }

  const ageGroup = readRequiredShortText(formData, "age_group", "Kelompok usia");
  if (!ageGroup.ok) {
    return ageGroup;
  }

  const privacyAccepted = isCheckboxChecked(formData, "privacy_notice");
  if (!privacyAccepted) {
    return {
      ok: false,
      error:
        "Anda harus mencentang persetujuan pemberitahuan privasi secara eksplisit sebelum melanjutkan.",
    };
  }

  const requiresGuardian = isUnder18AgeGroup(ageGroup.data);
  const guardianAccepted = isCheckboxChecked(
    formData,
    "guardian_acknowledgement",
  );
  if (requiresGuardian && !guardianAccepted) {
    return {
      ok: false,
      error:
        "Untuk kelompok usia di bawah 18 tahun, persetujuan/pengakuan orang tua atau wali wajib dicentang secara eksplisit.",
    };
  }

  const consentsToRecord: ConsentCreate[] = [
    {
      consent_type: "privacy_notice",
      status: "accepted",
      policy_version: CONSENT_POLICY_VERSION,
    },
  ];

  if (requiresGuardian && guardianAccepted) {
    consentsToRecord.push({
      consent_type: "guardian_acknowledgement",
      status: "accepted",
      policy_version: CONSENT_POLICY_VERSION,
    });
  }

  return {
    ok: true,
    data: {
      profile: {
        display_name: displayName.data,
        education_level: educationLevel.data,
        age_group: ageGroup.data,
      },
      consentsToRecord,
    },
  };
}

export function parseProfileSettingsForm(
  formData: FormData,
): FormValidationResult<ProfileUpdate> {
  const displayName = readRequiredShortText(
    formData,
    "display_name",
    "Nama tampilan",
  );
  if (!displayName.ok) {
    return displayName;
  }

  const educationLevel = readRequiredShortText(
    formData,
    "education_level",
    "Jenjang pendidikan",
  );
  if (!educationLevel.ok) {
    return educationLevel;
  }

  const ageGroup = readRequiredShortText(formData, "age_group", "Kelompok usia");
  if (!ageGroup.ok) {
    return ageGroup;
  }

  return {
    ok: true,
    data: {
      display_name: displayName.data,
      education_level: educationLevel.data,
      age_group: ageGroup.data,
    },
  };
}

export function parsePeriodCreateForm(
  formData: FormData,
): FormValidationResult<PeriodCreate> {
  const name = readRequiredShortText(formData, "name", "Nama periode");
  if (!name.ok) {
    return name;
  }

  const startDate = readField(formData, "start_date");
  const endDate = readField(formData, "end_date");
  if (!isValidIsoDate(startDate) || !isValidIsoDate(endDate)) {
    return {
      ok: false,
      error: "Tanggal mulai dan tanggal selesai periode wajib valid (YYYY-MM-DD).",
    };
  }
  if (endDate < startDate) {
    return {
      ok: false,
      error: "Tanggal selesai periode tidak boleh lebih awal dari tanggal mulai.",
    };
  }

  const openingBalance = parseRupiahInput(
    readField(formData, "opening_balance") || "0",
    { allowZero: true, allowNegative: false },
  );
  if (openingBalance === null) {
    return {
      ok: false,
      error: "Saldo awal harus berupa bilangan bulat Rupiah (minimal Rp0).",
    };
  }

  return {
    ok: true,
    data: {
      name: name.data,
      start_date: startDate,
      end_date: endDate,
      opening_balance: openingBalance,
    },
  };
}

export function parsePeriodUpdateForm(
  formData: FormData,
): FormValidationResult<{ id: string; payload: PeriodUpdate }> {
  const id = parseEntityId(formData, "period_id", "ID periode");
  if (!id.ok) {
    return id;
  }

  const base = parsePeriodCreateForm(formData);
  if (!base.ok) {
    return base;
  }

  const rawStatus = readField(formData, "status").toUpperCase();
  const status = rawStatus
    ? (ALLOWED_PERIOD_STATUSES.has(rawStatus as PeriodStatus)
        ? (rawStatus as PeriodStatus)
        : null)
    : undefined;

  if (status === null) {
    return { ok: false, error: "Status periode tidak valid." };
  }

  return {
    ok: true,
    data: {
      id: id.data,
      payload: {
        ...base.data,
        ...(status !== undefined ? { status } : {}),
      },
    },
  };
}

export function parseCategoryCreateForm(
  formData: FormData,
): FormValidationResult<CategoryCreate> {
  const name = readRequiredShortText(formData, "name", "Nama kategori");
  if (!name.ok) {
    return name;
  }

  const rawType = readField(formData, "transaction_type").toUpperCase();
  if (!ALLOWED_CATEGORY_TYPES.has(rawType as CategoryTransactionType)) {
    return {
      ok: false,
      error: "Jenis kategori wajib dipilih (Pemasukan atau Pengeluaran).",
    };
  }

  return {
    ok: true,
    data: {
      name: name.data,
      transaction_type: rawType as CategoryTransactionType,
    },
  };
}

export function parseCategoryUpdateForm(
  formData: FormData,
): FormValidationResult<{ id: string; payload: CategoryUpdate }> {
  const id = parseEntityId(formData, "category_id", "ID kategori");
  if (!id.ok) {
    return id;
  }

  const base = parseCategoryCreateForm(formData);
  if (!base.ok) {
    return base;
  }

  const rawActive = readField(formData, "is_active").toLowerCase();
  const isActive =
    rawActive === "true" || rawActive === "on"
      ? true
      : rawActive === "false"
        ? false
        : undefined;

  return {
    ok: true,
    data: {
      id: id.data,
      payload: {
        ...base.data,
        ...(isActive !== undefined ? { is_active: isActive } : {}),
      },
    },
  };
}

export function parseIncomeCreateForm(
  formData: FormData,
): FormValidationResult<TransactionCreate> {
  const periodId = parseEntityId(formData, "period_id", "Periode");
  if (!periodId.ok) {
    return periodId;
  }

  const categoryId = parseEntityId(formData, "category_id", "Kategori");
  if (!categoryId.ok) {
    return categoryId;
  }

  const amount = parseRupiahInput(readField(formData, "amount"), {
    allowZero: false,
    allowNegative: false,
  });
  if (amount === null) {
    return {
      ok: false,
      error: "Nominal pemasukan wajib bilangan bulat Rupiah lebih dari Rp0.",
    };
  }

  const transactionDate = readField(formData, "transaction_date");
  if (!isValidIsoDate(transactionDate)) {
    return { ok: false, error: "Tanggal pemasukan tidak valid." };
  }

  const note = readOptionalNote(formData, "note");
  if (!note.ok) {
    return note;
  }

  return {
    ok: true,
    data: {
      period_id: periodId.data,
      category_id: categoryId.data,
      amount,
      transaction_date: transactionDate,
      note: note.data,
    },
  };
}

export function parseExpenseCreateForm(
  formData: FormData,
): FormValidationResult<ExpenseCreate> {
  const periodId = parseEntityId(formData, "period_id", "Periode");
  if (!periodId.ok) {
    return periodId;
  }

  const categoryId = parseEntityId(formData, "category_id", "Kategori");
  if (!categoryId.ok) {
    return categoryId;
  }

  const amount = parseRupiahInput(readField(formData, "amount"), {
    allowZero: false,
    allowNegative: false,
  });
  if (amount === null) {
    return {
      ok: false,
      error: "Nominal pengeluaran wajib bilangan bulat Rupiah lebih dari Rp0.",
    };
  }

  const transactionDate = readField(formData, "transaction_date");
  if (!isValidIsoDate(transactionDate)) {
    return { ok: false, error: "Tanggal pengeluaran tidak valid." };
  }

  const descriptionField = readField(formData, "description")
    ? "description"
    : "note";
  const description = readOptionalNote(formData, descriptionField);
  if (!description.ok) {
    return description;
  }

  const rawEntryMode = readField(formData, "entry_mode").toUpperCase() || "QUICK_ADD";
  if (rawEntryMode === "DAILY_SUMMARY") {
    return {
      ok: false,
      error:
        "Mode DAILY_SUMMARY hanya boleh dicatat melalui halaman Tracking Harian.",
    };
  }
  if (!ALLOWED_EXPENSE_ENTRY_MODES.has(rawEntryMode)) {
    return { ok: false, error: "Mode pencatatan pengeluaran tidak valid." };
  }

  const rawTemplateId = readField(formData, "template_id");
  let templateId: string | null = null;
  if (rawTemplateId) {
    if (!isValidUuid(rawTemplateId)) {
      return { ok: false, error: "ID template transaksi tidak valid." };
    }
    templateId = rawTemplateId;
  }

  return {
    ok: true,
    data: {
      period_id: periodId.data,
      category_id: categoryId.data,
      amount,
      transaction_date: transactionDate,
      description: description.data,
      entry_mode: rawEntryMode,
      ...(templateId !== null ? { template_id: templateId } : {}),
    },
  };
}

export function parseTransactionUpdateForm(
  formData: FormData,
  idKey: string,
): FormValidationResult<{ id: string; payload: TransactionUpdate }> {
  const id = parseEntityId(formData, idKey, "ID transaksi");
  if (!id.ok) {
    return id;
  }

  const base = parseIncomeCreateForm(formData);
  if (!base.ok) {
    return base;
  }

  return {
    ok: true,
    data: {
      id: id.data,
      payload: base.data,
    },
  };
}

export function parseTemplateCreateForm(
  formData: FormData,
): FormValidationResult<TemplateCreate> {
  const name = readRequiredShortText(formData, "name", "Nama template");
  if (!name.ok) {
    return name;
  }

  const categoryId = parseEntityId(formData, "category_id", "Kategori template");
  if (!categoryId.ok) {
    return categoryId;
  }

  const rawAmount = readField(formData, "suggested_amount");
  let suggestedAmount: number | undefined;
  if (rawAmount) {
    const parsed = parseRupiahInput(rawAmount, {
      allowZero: false,
      allowNegative: false,
    });
    if (parsed === null) {
      return {
        ok: false,
        error: "Nominal saran template wajib bilangan bulat Rupiah lebih dari Rp0.",
      };
    }
    suggestedAmount = parsed;
  }

  return {
    ok: true,
    data: {
      name: name.data,
      category_id: categoryId.data,
      ...(suggestedAmount !== undefined
        ? { suggested_amount: suggestedAmount }
        : {}),
    },
  };
}

export function parseTemplateUpdateForm(
  formData: FormData,
): FormValidationResult<{ id: string; payload: TemplateUpdate }> {
  const id = parseEntityId(formData, "template_id", "ID template");
  if (!id.ok) {
    return id;
  }

  const base = parseTemplateCreateForm(formData);
  if (!base.ok) {
    return base;
  }

  return {
    ok: true,
    data: {
      id: id.data,
      payload: base.data,
    },
  };
}

export function parseBudgetCreateForm(
  formData: FormData,
): FormValidationResult<BudgetCreate> {
  const periodId = parseEntityId(formData, "period_id", "Periode anggaran");
  if (!periodId.ok) {
    return periodId;
  }

  const rawCategoryId = readField(formData, "category_id");
  let categoryId: string | null = null;
  if (rawCategoryId) {
    if (!isValidUuid(rawCategoryId)) {
      return { ok: false, error: "Kategori anggaran tidak valid." };
    }
    categoryId = rawCategoryId;
  }

  const budgetAmount = parseRupiahInput(readField(formData, "budget_amount"), {
    allowZero: false,
    allowNegative: false,
  });
  if (budgetAmount === null) {
    return {
      ok: false,
      error: "Nominal anggaran wajib bilangan bulat Rupiah lebih dari Rp0.",
    };
  }

  return {
    ok: true,
    data: {
      period_id: periodId.data,
      category_id: categoryId,
      budget_amount: budgetAmount,
    },
  };
}

export function parseBudgetUpdateForm(
  formData: FormData,
): FormValidationResult<{ id: string; payload: BudgetUpdate }> {
  const id = parseEntityId(formData, "budget_id", "ID anggaran");
  if (!id.ok) {
    return id;
  }

  const base = parseBudgetCreateForm(formData);
  if (!base.ok) {
    return base;
  }

  return {
    ok: true,
    data: {
      id: id.data,
      payload: base.data,
    },
  };
}

export function parseDailyTrackingUpdateForm(
  formData: FormData,
): FormValidationResult<{ trackingDate: string; payload: DailyTrackingUpdate }> {
  const trackingDate = readField(formData, "tracking_date");
  if (!isValidIsoDate(trackingDate)) {
    return { ok: false, error: "Tanggal tracking harian tidak valid." };
  }

  const status = readField(formData, "status").toUpperCase();
  if (status === "DAILY_SUMMARY") {
    return {
      ok: false,
      error:
        "Gunakan formulir Ringkasan Harian untuk mencatat status DAILY_SUMMARY.",
    };
  }
  if (
    !ALLOWED_TRACKING_UPDATE_STATUSES.has(status as DailyTrackingUpdate["status"])
  ) {
    return { ok: false, error: "Status tracking harian tidak valid." };
  }

  return {
    ok: true,
    data: {
      trackingDate,
      payload: { status: status as DailyTrackingUpdate["status"] },
    },
  };
}

export function parseDailySummaryCreateForm(
  formData: FormData,
): FormValidationResult<{ trackingDate: string; payload: DailySummaryCreate }> {
  const trackingDate = readField(formData, "tracking_date");
  if (!isValidIsoDate(trackingDate)) {
    return { ok: false, error: "Tanggal ringkasan harian tidak valid." };
  }

  const periodId = parseEntityId(formData, "period_id", "Periode");
  if (!periodId.ok) {
    return periodId;
  }

  const totalAmount = parseRupiahInput(readField(formData, "total_amount"), {
    allowZero: false,
    allowNegative: false,
  });
  if (totalAmount === null) {
    return {
      ok: false,
      error:
        "Total pengeluaran harian wajib bilangan bulat Rupiah lebih dari Rp0.",
    };
  }

  const note = readOptionalNote(formData, "note");
  if (!note.ok) {
    return note;
  }

  return {
    ok: true,
    data: {
      trackingDate,
      payload: {
        period_id: periodId.data,
        total_amount: totalAmount,
        note: note.data,
      },
    },
  };
}

export function parseBehaviorAnalyzeForm(
  formData: FormData,
): FormValidationResult<{ periodId: string }> {
  const periodId = parseEntityId(formData, "period_id", "Periode");
  if (!periodId.ok) {
    return periodId;
  }

  return {
    ok: true,
    data: { periodId: periodId.data },
  };
}

export function parseInsightStatusUpdateForm(
  formData: FormData,
): FormValidationResult<{ insightId: string; payload: InsightStatusUpdate }> {
  const insightId = parseEntityId(formData, "insight_id", "ID insight");
  if (!insightId.ok) {
    return insightId;
  }

  const status = readField(formData, "status");
  if (
    !ALLOWED_INSIGHT_STATUS_UPDATES.has(status as InsightStatusUpdateValue)
  ) {
    return {
      ok: false,
      error:
        "Status insight hanya dapat diubah menjadi Selesai (RESOLVED) atau Diabaikan (DISMISSED).",
    };
  }

  return {
    ok: true,
    data: {
      insightId: insightId.data,
      payload: { status: status as InsightStatusUpdateValue },
    },
  };
}

export function parseForecastRunForm(
  formData: FormData,
): FormValidationResult<ForecastRunRequest> {
  const periodId = parseEntityId(formData, "period_id", "Periode");
  if (!periodId.ok) {
    return periodId;
  }

  const asOfDate = readField(formData, "as_of_date");
  if (!isValidIsoDate(asOfDate)) {
    return {
      ok: false,
      error: "Tanggal acuan prediksi (as_of_date) wajib valid (YYYY-MM-DD).",
    };
  }

  return {
    ok: true,
    data: {
      period_id: periodId.data,
      as_of_date: asOfDate,
    },
  };
}

export function parseLearningProgressForm(
  formData: FormData,
): FormValidationResult<{ lessonId: string; payload: LearningProgressWrite }> {
  const lessonId = parseEntityId(formData, "lesson_id", "ID panduan");
  if (!lessonId.ok) {
    return lessonId;
  }

  const rawStatus = readField(formData, "completion_status").toLowerCase();
  if (
    !ALLOWED_LEARNING_COMPLETION_STATUSES.has(
      rawStatus as LearningCompletionStatus,
    )
  ) {
    return {
      ok: false,
      error:
        "Status progres panduan hanya dapat berupa dibaca (read) atau selesai (completed).",
    };
  }

  return {
    ok: true,
    data: {
      lessonId: lessonId.data,
      payload: {
        completion_status: rawStatus as LearningCompletionStatus,
      },
    },
  };
}
