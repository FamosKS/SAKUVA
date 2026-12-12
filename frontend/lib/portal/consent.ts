import type { ConsentRecord, ConsentType, Profile } from "../../schemas/financial";

export const CONSENT_POLICY_VERSION = "1.0";
export const CONSENT_PAGE_SIZE = 100;
export const MAX_CONSENT_PAGES = 5;

export const UNDER_18_AGE_GROUPS: ReadonlySet<string> = new Set([
  "17-18",
  "under-18",
  "<18",
]);

export const AGE_GROUP_OPTIONS = [
  { value: "17-18", label: "17–18 tahun (memerlukan persetujuan wali)" },
  { value: "19-20", label: "19–20 tahun" },
  { value: "21+", label: "21 tahun ke atas" },
] as const;

export const EDUCATION_LEVEL_OPTIONS = [
  { value: "SMA/SMK", label: "SMA / SMK / Sederajat" },
  { value: "Mahasiswa", label: "Mahasiswa (D3 / S1)" },
  { value: "Lainnya", label: "Lainnya" },
] as const;

export const UNDER_18_POLICY_VALIDATION_NOTE =
  "Kebijakan persetujuan pengguna di bawah 18 tahun memerlukan validasi legal dan institusional sebelum pilot pengguna nyata.";

export type ConsentGateFailureReason =
  | "profile_missing"
  | "consent_missing"
  | "api_error"
  | "invalid_data"
  | "truncated_history";

export type ConsentGateStatus = {
  isSatisfied: boolean;
  profileMissing: boolean;
  requiresGuardianAcknowledgement: boolean;
  hasAcceptedPrivacyNotice: boolean;
  hasAcceptedGuardianAcknowledgement: boolean;
  missingConsents: ConsentType[];
  failureReason: ConsentGateFailureReason | null;
  requiresInstitutionalLegalValidation: true;
  validationNote: string;
};

const ISO_TIMESTAMP_PATTERN =
  /^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})(?:\.(\d{1,9}))?(?:Z|([+-])(\d{2}):(\d{2}))$/;

export function isUnder18AgeGroup(ageGroup: string | null | undefined): boolean {
  if (!ageGroup) {
    return false;
  }
  return UNDER_18_AGE_GROUPS.has(ageGroup.trim().toLowerCase());
}

/**
 * Validates strict ISO-8601 timestamp format and real calendar values.
 * Used strictly for data integrity validation, never for record ordering.
 */
export function isValidIsoTimestamp(value: string): boolean {
  const match = ISO_TIMESTAMP_PATTERN.exec(value.trim());
  if (!match) {
    return false;
  }

  const year = Number(match[1]);
  const month = Number(match[2]);
  const day = Number(match[3]);
  const hour = Number(match[4]);
  const minute = Number(match[5]);
  const second = Number(match[6]);

  if (month < 1 || month > 12 || day < 1 || day > 31) {
    return false;
  }
  if (hour > 23 || minute > 59 || second > 59) {
    return false;
  }

  const probe = new Date(Date.UTC(year, month - 1, day));
  if (
    probe.getUTCFullYear() !== year ||
    probe.getUTCMonth() !== month - 1 ||
    probe.getUTCDate() !== day
  ) {
    return false;
  }

  if (match[8] !== undefined) {
    const offsetHour = Number(match[9]);
    const offsetMinute = Number(match[10]);
    if (offsetHour > 23 || offsetMinute > 59) {
      return false;
    }
  }

  return true;
}

export function isValidConsentRecordData(record: ConsentRecord): boolean {
  return (
    typeof record.id === "string" &&
    record.id.trim().length > 0 &&
    typeof record.consent_type === "string" &&
    record.consent_type.trim().length > 0 &&
    typeof record.status === "string" &&
    record.status.trim().length > 0 &&
    typeof record.policy_version === "string" &&
    record.policy_version.trim() === CONSENT_POLICY_VERSION &&
    typeof record.recorded_at === "string" &&
    isValidIsoTimestamp(record.recorded_at)
  );
}

export function evaluateConsentGateFailClosed(
  reason: "api_error" | "invalid_data" | "truncated_history",
  profile: Profile | null = null,
): ConsentGateStatus {
  const requiresGuardian = isUnder18AgeGroup(profile?.age_group);
  const missingConsents: ConsentType[] = requiresGuardian
    ? ["privacy_notice", "guardian_acknowledgement"]
    : ["privacy_notice"];

  return {
    isSatisfied: false,
    profileMissing: profile === null,
    requiresGuardianAcknowledgement: requiresGuardian,
    hasAcceptedPrivacyNotice: false,
    hasAcceptedGuardianAcknowledgement: false,
    missingConsents,
    failureReason: reason,
    requiresInstitutionalLegalValidation: true,
    validationNote: UNDER_18_POLICY_VALIDATION_NOTE,
  };
}

/**
 * Evaluates the fail-closed consent gate per P11-D08.
 *
 * Preserves the official backend ordering of GET /api/v1/consents
 * (`recorded_at DESC, id DESC`) by taking the first encountered record
 * for each normalized consent_type without JS Date.parse() re-sorting.
 */
export function evaluateConsentGate(
  profile: Profile | null,
  consentsInBackendOrder: readonly ConsentRecord[],
  options: { truncated?: boolean } = {},
): ConsentGateStatus {
  const latestByType = new Map<string, ConsentRecord>();

  for (const record of consentsInBackendOrder) {
    if (!isValidConsentRecordData(record)) {
      return evaluateConsentGateFailClosed("invalid_data", profile);
    }

    const normalizedType = record.consent_type.trim().toLowerCase();
    if (!latestByType.has(normalizedType)) {
      latestByType.set(normalizedType, record);
    }
  }

  const profileMissing = profile === null;
  const requiresGuardian = isUnder18AgeGroup(profile?.age_group);

  const privacyRecord = latestByType.get("privacy_notice");
  const guardianRecord = latestByType.get("guardian_acknowledgement");

  if (options.truncated) {
    const privacyUnresolved = privacyRecord === undefined;
    const guardianUnresolved = requiresGuardian && guardianRecord === undefined;
    if (privacyUnresolved || guardianUnresolved) {
      return evaluateConsentGateFailClosed("truncated_history", profile);
    }
  }

  const hasAcceptedPrivacyNotice =
    privacyRecord !== undefined &&
    privacyRecord.status.trim().toLowerCase() === "accepted";
  const hasAcceptedGuardianAcknowledgement =
    guardianRecord !== undefined &&
    guardianRecord.status.trim().toLowerCase() === "accepted";

  const missingConsents: ConsentType[] = [];
  if (!hasAcceptedPrivacyNotice) {
    missingConsents.push("privacy_notice");
  }
  if (requiresGuardian && !hasAcceptedGuardianAcknowledgement) {
    missingConsents.push("guardian_acknowledgement");
  }

  const isSatisfied = !profileMissing && missingConsents.length === 0;
  let failureReason: ConsentGateFailureReason | null = null;
  if (!isSatisfied) {
    failureReason = profileMissing ? "profile_missing" : "consent_missing";
  }

  return {
    isSatisfied,
    profileMissing,
    requiresGuardianAcknowledgement: requiresGuardian,
    hasAcceptedPrivacyNotice,
    hasAcceptedGuardianAcknowledgement,
    missingConsents,
    failureReason,
    requiresInstitutionalLegalValidation: true,
    validationNote: UNDER_18_POLICY_VALIDATION_NOTE,
  };
}
