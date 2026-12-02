import {
  isActionTarget,
  isAllowlistedContextPair,
  type ActionTarget,
  type BehaviorRuleUpdate,
  type GuidanceContextMappingWrite,
  type LearningModuleWrite,
  type LessonWrite,
} from "../../schemas/admin";
import {
  isCheckboxChecked,
  isValidUuid,
  parseEntityId,
  type FormValidationResult,
} from "../portal/forms";

const MAX_TITLE_LENGTH = 200;
const MAX_DESCRIPTION_LENGTH = 1000;
const MAX_CONTENT_LENGTH = 10000;

function readField(formData: FormData, key: string): string {
  const raw = formData.get(key);
  return typeof raw === "string" ? raw.trim() : "";
}

export function parseAdminModuleCreateForm(
  formData: FormData,
): FormValidationResult<LearningModuleWrite> {
  const title = readField(formData, "title");
  if (!title) {
    return { ok: false, error: "Judul modul panduan wajib diisi." };
  }
  if (title.length > MAX_TITLE_LENGTH) {
    return {
      ok: false,
      error: `Judul modul maksimal ${MAX_TITLE_LENGTH} karakter.`,
    };
  }

  const rawDescription = readField(formData, "description");
  if (rawDescription.length > MAX_DESCRIPTION_LENGTH) {
    return {
      ok: false,
      error: `Deskripsi modul maksimal ${MAX_DESCRIPTION_LENGTH} karakter.`,
    };
  }

  const isPublished = isCheckboxChecked(formData, "is_published");

  return {
    ok: true,
    data: {
      title,
      description: rawDescription ? rawDescription : null,
      is_published: isPublished,
    },
  };
}

export function parseAdminModuleUpdateForm(
  formData: FormData,
): FormValidationResult<{ id: string; payload: LearningModuleWrite }> {
  const id = parseEntityId(formData, "module_id", "ID modul");
  if (!id.ok) {
    return id;
  }

  const base = parseAdminModuleCreateForm(formData);
  if (!base.ok) {
    return base;
  }

  return {
    ok: true,
    data: { id: id.data, payload: base.data },
  };
}

export function parseAdminModuleIdForm(
  formData: FormData,
): FormValidationResult<{ id: string }> {
  const id = parseEntityId(formData, "module_id", "ID modul");
  if (!id.ok) {
    return id;
  }
  return { ok: true, data: { id: id.data } };
}

function parseContextMappings(
  formData: FormData,
): FormValidationResult<GuidanceContextMappingWrite[]> {
  const rawValues = formData.getAll("context_mapping");
  const mappings: GuidanceContextMappingWrite[] = [];
  const seen = new Set<string>();

  for (const entry of rawValues) {
    if (typeof entry !== "string") {
      continue;
    }
    const trimmed = entry.trim();
    if (!trimmed) {
      continue;
    }
    const separator = trimmed.indexOf(":");
    if (separator <= 0) {
      return {
        ok: false,
        error: "Format pemetaan konteks tidak valid.",
      };
    }
    const contextType = trimmed.slice(0, separator).trim().toUpperCase();
    const contextKey = trimmed.slice(separator + 1).trim().toUpperCase();
    if (!isAllowlistedContextPair(contextType, contextKey)) {
      return {
        ok: false,
        error:
          "Pemetaan konteks harus berasal dari daftar aturan perilaku atau kualitas prediksi yang diizinkan.",
      };
    }
    const dedupKey = `${contextType}:${contextKey}`;
    if (!seen.has(dedupKey)) {
      seen.add(dedupKey);
      mappings.push({ context_type: contextType, context_key: contextKey });
    }
  }

  return { ok: true, data: mappings };
}

export function parseAdminLessonCreateForm(
  formData: FormData,
): FormValidationResult<LessonWrite> {
  const moduleId = readField(formData, "module_id");
  if (!moduleId || !isValidUuid(moduleId)) {
    return { ok: false, error: "Modul induk panduan wajib dipilih." };
  }

  const title = readField(formData, "title");
  if (!title) {
    return { ok: false, error: "Judul panduan wajib diisi." };
  }
  if (title.length > MAX_TITLE_LENGTH) {
    return {
      ok: false,
      error: `Judul panduan maksimal ${MAX_TITLE_LENGTH} karakter.`,
    };
  }

  const content = readField(formData, "content");
  if (!content) {
    return { ok: false, error: "Isi materi panduan wajib diisi." };
  }
  if (content.length > MAX_CONTENT_LENGTH) {
    return {
      ok: false,
      error: `Isi panduan maksimal ${MAX_CONTENT_LENGTH} karakter.`,
    };
  }

  const rawSeq = readField(formData, "sequence_number");
  const parsedSeq = Number(rawSeq);
  if (!/^\d+$/.test(rawSeq) || !Number.isSafeInteger(parsedSeq) || parsedSeq < 1) {
    return {
      ok: false,
      error: "Nomor urut panduan harus berupa bilangan bulat minimal 1.",
    };
  }

  const rawActionTarget = readField(formData, "action_target").toUpperCase();
  if (!isActionTarget(rawActionTarget)) {
    return {
      ok: false,
      error:
        "Target tindakan harus berasal dari rute internal SAKUVA yang diizinkan (tanpa tautan eksternal).",
    };
  }

  const parsedMappings = parseContextMappings(formData);
  if (!parsedMappings.ok) {
    return parsedMappings;
  }

  return {
    ok: true,
    data: {
      module_id: moduleId,
      title,
      content,
      sequence_number: parsedSeq,
      action_target: rawActionTarget as ActionTarget,
      context_mappings: parsedMappings.data,
    },
  };
}

export function parseAdminLessonUpdateForm(
  formData: FormData,
): FormValidationResult<{ id: string; payload: LessonWrite }> {
  const id = parseEntityId(formData, "lesson_id", "ID panduan");
  if (!id.ok) {
    return id;
  }

  const base = parseAdminLessonCreateForm(formData);
  if (!base.ok) {
    return base;
  }

  return {
    ok: true,
    data: { id: id.data, payload: base.data },
  };
}

export function parseAdminLessonIdForm(
  formData: FormData,
): FormValidationResult<{ id: string }> {
  const id = parseEntityId(formData, "lesson_id", "ID panduan");
  if (!id.ok) {
    return id;
  }
  return { ok: true, data: { id: id.data } };
}

export const P5_D06_BOUNDS = {
  BUDGET_EXCEEDED: {
    threshold: { min: 1.0, max: 1.25, step: 0.01, defaultValue: 1.0 },
  },
  HIGH_SPENDING_PACE: {
    threshold_gap: { min: 0.1, max: 0.45, step: 0.01, defaultValue: 0.2 },
    minimum_elapsed_ratio: { min: 0.15, max: 0.45, step: 0.01, defaultValue: 0.2 },
    maxCombinedRatio: 0.9,
  },
  CATEGORY_SPENDING_SPIKE: {
    increase_threshold: { min: 0.15, max: 1.5, step: 0.01, defaultValue: 0.3 },
    min_previous_daily_average: {
      min: 5000,
      max: 100000,
      step: 1000,
      defaultValue: 10000,
    },
    min_current_spending_days: { min: 2, max: 5, step: 1, defaultValue: 2 },
  },
} as const;

const DECIMAL_NUMBER_RE = /^-?\d+(?:\.\d+)?$/;
const POSITIVE_INT_RE = /^\d+$/;

function parseStrictDecimal(
  raw: string,
  label: string,
): FormValidationResult<number> {
  if (!raw || !DECIMAL_NUMBER_RE.test(raw)) {
    return { ok: false, error: `${label} harus berupa angka desimal yang valid.` };
  }
  const value = Number(raw);
  if (!Number.isFinite(value)) {
    return { ok: false, error: `${label} harus berupa angka terbatas yang valid.` };
  }
  return { ok: true, data: value };
}

function parseStrictInt(
  raw: string,
  label: string,
): FormValidationResult<number> {
  if (!raw || !POSITIVE_INT_RE.test(raw)) {
    return {
      ok: false,
      error: `${label} harus berupa bilangan bulat tanpa desimal.`,
    };
  }
  const value = Number(raw);
  if (!Number.isSafeInteger(value)) {
    return { ok: false, error: `${label} harus berupa bilangan bulat yang valid.` };
  }
  return { ok: true, data: value };
}

function toScaledInt(value: number): number {
  return Math.round(value * 10000);
}

export function parseAdminBehaviorRuleUpdateForm(
  formData: FormData,
): FormValidationResult<{ ruleKey: string; payload: BehaviorRuleUpdate }> {
  const ruleKey = readField(formData, "rule_key").toUpperCase();
  if (
    ruleKey !== "BUDGET_EXCEEDED" &&
    ruleKey !== "HIGH_SPENDING_PACE" &&
    ruleKey !== "CATEGORY_SPENDING_SPIKE"
  ) {
    return { ok: false, error: "Kunci aturan perilaku tidak dikenali." };
  }

  const expectedVersionResult = parseStrictInt(
    readField(formData, "expected_version"),
    "Versi aturan (expected_version)",
  );
  if (!expectedVersionResult.ok || expectedVersionResult.data < 1) {
    return {
      ok: false,
      error: "Versi aturan tidak valid. Muat ulang halaman sebelum menyimpan.",
    };
  }
  const expected_version = expectedVersionResult.data;

  // Guard against tampered immutable fields if submitted in FormData
  const rawSeverity = readField(formData, "severity");
  if (rawSeverity) {
    const expectedSeverity =
      ruleKey === "BUDGET_EXCEEDED" ? "CRITICAL" : "WARNING";
    if (rawSeverity.toUpperCase() !== expectedSeverity) {
      return {
        ok: false,
        error: "Tingkat perhatian (severity) bersifat immutable dan tidak dapat diubah.",
      };
    }
  }

  if (ruleKey === "BUDGET_EXCEEDED") {
    const rawActive = readField(formData, "is_active").toLowerCase();
    if (rawActive === "false" || rawActive === "0" || rawActive === "off") {
      return {
        ok: false,
        error:
          "Aturan BUDGET_EXCEEDED wajib selalu aktif dan tidak dapat dinonaktifkan.",
      };
    }

    const threshold = parseStrictDecimal(
      readField(formData, "threshold"),
      "Ambang anggaran (threshold)",
    );
    if (!threshold.ok) {
      return threshold;
    }
    const scaled = toScaledInt(threshold.data);
    if (scaled < 10000 || scaled > 12500) {
      return {
        ok: false,
        error:
          "Ambang anggaran (threshold) harus berada antara 1.00 dan 1.25 (100%–125%).",
      };
    }

    return {
      ok: true,
      data: {
        ruleKey,
        payload: {
          expected_version,
          parameters: { threshold: threshold.data },
          is_active: true,
        },
      },
    };
  }

  if (ruleKey === "HIGH_SPENDING_PACE") {
    const gap = parseStrictDecimal(
      readField(formData, "threshold_gap"),
      "Selisih laju minimum (threshold_gap)",
    );
    if (!gap.ok) {
      return gap;
    }
    const minElapsed = parseStrictDecimal(
      readField(formData, "minimum_elapsed_ratio"),
      "Rasio waktu minimum (minimum_elapsed_ratio)",
    );
    if (!minElapsed.ok) {
      return minElapsed;
    }

    const scaledGap = toScaledInt(gap.data);
    const scaledElapsed = toScaledInt(minElapsed.data);

    if (scaledGap + scaledElapsed > 9000) {
      return {
        ok: false,
        error:
          "Jumlah threshold_gap + minimum_elapsed_ratio tidak boleh melebihi 0.90 agar peringatan dini tetap terjangkau sebelum batas anggaran.",
      };
    }
    if (scaledGap < 1000 || scaledGap > 4500) {
      return {
        ok: false,
        error:
          "Selisih laju minimum (threshold_gap) harus berada antara 0.10 dan 0.45.",
      };
    }
    if (scaledElapsed < 1500 || scaledElapsed > 4500) {
      return {
        ok: false,
        error:
          "Rasio waktu minimum (minimum_elapsed_ratio) harus berada antara 0.15 dan 0.45 untuk mencegah kebisingan hari pertama.",
      };
    }

    return {
      ok: true,
      data: {
        ruleKey,
        payload: {
          expected_version,
          parameters: {
            threshold_gap: gap.data,
            minimum_elapsed_ratio: minElapsed.data,
          },
          is_active: isCheckboxChecked(formData, "is_active"),
        },
      },
    };
  }

  // CATEGORY_SPENDING_SPIKE
  const rawWindowDays = readField(formData, "window_days");
  if (rawWindowDays && rawWindowDays !== "7") {
    return {
      ok: false,
      error: "Parameter struktural window_days terkunci permanen pada nilai 7.",
    };
  }
  const rawMinConfirmed = readField(formData, "min_confirmed_days");
  if (rawMinConfirmed && rawMinConfirmed !== "5") {
    return {
      ok: false,
      error:
        "Parameter struktural min_confirmed_days terkunci permanen pada nilai 5.",
    };
  }

  const inc = parseStrictDecimal(
    readField(formData, "increase_threshold"),
    "Ambang lonjakan (increase_threshold)",
  );
  if (!inc.ok) {
    return inc;
  }
  const scaledInc = toScaledInt(inc.data);
  if (scaledInc < 1500 || scaledInc > 15000) {
    return {
      ok: false,
      error:
        "Ambang lonjakan (increase_threshold) harus berada antara 0.15 dan 1.50 (15%–150%).",
    };
  }

  const minPrev = parseStrictInt(
    readField(formData, "min_previous_daily_average"),
    "Rata-rata harian minimum sebelumnya (Rp)",
  );
  if (!minPrev.ok) {
    return minPrev;
  }
  if (minPrev.data < 5000 || minPrev.data > 100000) {
    return {
      ok: false,
      error:
        "Rata-rata harian minimum sebelumnya harus berupa bilangan bulat Rupiah antara Rp5.000 dan Rp100.000.",
    };
  }

  const minDays = parseStrictInt(
    readField(formData, "min_current_spending_days"),
    "Minimum hari transaksi (min_current_spending_days)",
  );
  if (!minDays.ok) {
    return minDays;
  }
  if (minDays.data < 2 || minDays.data > 5) {
    return {
      ok: false,
      error:
        "Minimum hari transaksi (min_current_spending_days) harus berupa bilangan bulat antara 2 dan 5 hari.",
    };
  }

  return {
    ok: true,
    data: {
      ruleKey,
      payload: {
        expected_version,
        parameters: {
          increase_threshold: inc.data,
          min_previous_daily_average: minPrev.data,
          min_current_spending_days: minDays.data,
        },
        is_active: isCheckboxChecked(formData, "is_active"),
      },
    },
  };
}
