import assert from "node:assert/strict";
import test from "node:test";

import {
  evaluateConsentGate,
  isUnder18AgeGroup,
  isValidConsentRecordData,
  isValidIsoTimestamp,
} from "../lib/portal/consent.ts";

const ADULT_PROFILE = {
  id: "11111111-1111-4111-8111-111111111111",
  display_name: "Alya",
  education_level: "Mahasiswa",
  age_group: "19-20",
  created_at: "2026-11-01T00:00:00Z",
};

const UNDER_18_PROFILE = {
  ...ADULT_PROFILE,
  age_group: "17-18",
};

test("CON-01: preserves official backend ordering (first record per type wins without JS re-sorting)", () => {
  // Backend returns recorded_at DESC, id DESC. First privacy_notice is accepted, older is declined.
  const gate = evaluateConsentGate(ADULT_PROFILE, [
    {
      id: "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa2",
      consent_type: "privacy_notice",
      status: "accepted",
      policy_version: "1.0",
      recorded_at: "2026-11-24T01:00:00Z",
    },
    {
      id: "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1",
      consent_type: "privacy_notice",
      status: "declined",
      policy_version: "1.0",
      recorded_at: "2026-11-23T01:00:00Z",
    },
  ]);

  assert.equal(gate.isSatisfied, true);
  assert.equal(gate.hasAcceptedPrivacyNotice, true);
  assert.deepEqual(gate.missingConsents, []);
});

test("CON-02: latest declined or revoked record overrides an earlier accepted record", () => {
  const declinedGate = evaluateConsentGate(ADULT_PROFILE, [
    {
      id: "bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbb2",
      consent_type: "privacy_notice",
      status: "declined",
      policy_version: "1.0",
      recorded_at: "2026-11-24T02:00:00Z",
    },
    {
      id: "bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbb1",
      consent_type: "privacy_notice",
      status: "accepted",
      policy_version: "1.0",
      recorded_at: "2026-11-20T02:00:00Z",
    },
  ]);

  assert.equal(declinedGate.isSatisfied, false);
  assert.equal(declinedGate.failureReason, "consent_missing");
  assert.deepEqual(declinedGate.missingConsents, ["privacy_notice"]);

  const revokedGate = evaluateConsentGate(UNDER_18_PROFILE, [
    {
      id: "cccccccc-cccc-4ccc-8ccc-ccccccccccc3",
      consent_type: "guardian_acknowledgement",
      status: "revoked",
      policy_version: "1.0",
      recorded_at: "2026-11-24T03:00:00Z",
    },
    {
      id: "cccccccc-cccc-4ccc-8ccc-ccccccccccc2",
      consent_type: "guardian_acknowledgement",
      status: "accepted",
      policy_version: "1.0",
      recorded_at: "2026-11-20T03:00:00Z",
    },
    {
      id: "cccccccc-cccc-4ccc-8ccc-ccccccccccc1",
      consent_type: "privacy_notice",
      status: "accepted",
      policy_version: "1.0",
      recorded_at: "2026-11-20T03:00:00Z",
    },
  ]);

  assert.equal(revokedGate.isSatisfied, false);
  assert.equal(revokedGate.requiresGuardianAcknowledgement, true);
  assert.equal(revokedGate.hasAcceptedGuardianAcknowledgement, false);
  assert.deepEqual(revokedGate.missingConsents, ["guardian_acknowledgement"]);
});

test("CON-03: microsecond-differing timestamps are not collapsed or reordered via JS millisecond parsing", () => {
  // Both timestamps parse to identical millisecond value in JS Date.parse(),
  // but backend ordered .123456Z (revoked) strictly ahead of .123455Z (accepted).
  assert.equal(
    Date.parse("2026-11-24T01:00:00.123456Z"),
    Date.parse("2026-11-24T01:00:00.123455Z"),
  );

  const gate = evaluateConsentGate(ADULT_PROFILE, [
    {
      id: "00000000-0000-4000-8000-000000000001",
      consent_type: "privacy_notice",
      status: "revoked",
      policy_version: "1.0",
      recorded_at: "2026-11-24T01:00:00.123456Z",
    },
    {
      id: "ffffffff-ffff-4fff-8fff-ffffffffffff",
      consent_type: "privacy_notice",
      status: "accepted",
      policy_version: "1.0",
      recorded_at: "2026-11-24T01:00:00.123455Z",
    },
  ]);

  assert.equal(gate.isSatisfied, false);
  assert.equal(gate.hasAcceptedPrivacyNotice, false);
});

test("CON-04: id tie-break follows backend order rather than custom JS comparison", () => {
  const gate = evaluateConsentGate(ADULT_PROFILE, [
    {
      id: "22222222-2222-4222-8222-222222222222",
      consent_type: "privacy_notice",
      status: "declined",
      policy_version: "1.0",
      recorded_at: "2026-11-24T05:00:00.000000+07:00",
    },
    {
      id: "11111111-1111-4111-8111-111111111111",
      consent_type: "privacy_notice",
      status: "accepted",
      policy_version: "1.0",
      recorded_at: "2026-11-24T05:00:00.000000+07:00",
    },
  ]);

  assert.equal(gate.isSatisfied, false);
  assert.equal(gate.hasAcceptedPrivacyNotice, false);
});

test("CON-05: invalid record fields or truncated history fail closed", () => {
  assert.equal(isValidIsoTimestamp("2026-02-30T10:00:00Z"), false);
  assert.equal(isValidIsoTimestamp("not-a-timestamp"), false);
  assert.equal(isValidIsoTimestamp("2026-11-24T10:00:00.123456Z"), true);

  const invalidTimestampGate = evaluateConsentGate(ADULT_PROFILE, [
    {
      id: "dddddddd-dddd-4ddd-8ddd-dddddddddddd",
      consent_type: "privacy_notice",
      status: "accepted",
      policy_version: "1.0",
      recorded_at: "invalid-date",
    },
  ]);
  assert.equal(invalidTimestampGate.isSatisfied, false);
  assert.equal(invalidTimestampGate.failureReason, "invalid_data");

  const truncatedMissingGate = evaluateConsentGate(UNDER_18_PROFILE, [
    {
      id: "eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee",
      consent_type: "privacy_notice",
      status: "accepted",
      policy_version: "1.0",
      recorded_at: "2026-11-24T01:00:00Z",
    },
  ], { truncated: true });
  assert.equal(truncatedMissingGate.isSatisfied, false);
  assert.equal(truncatedMissingGate.failureReason, "truncated_history");

  // Under-18 recognition covers all documented groups
  assert.equal(isUnder18AgeGroup("17-18"), true);
  assert.equal(isUnder18AgeGroup("under-18"), true);
  assert.equal(isUnder18AgeGroup("<18"), true);
  assert.equal(isUnder18AgeGroup("19-20"), false);
});

test("CON-06: policy_version must exactly match 1.0 after trimming and rejects outdated or malformed versions", () => {
  const baseRecord = {
    id: "ffffffff-ffff-4fff-8fff-fffffffffff1",
    consent_type: "privacy_notice",
    status: "accepted",
    policy_version: "1.0",
    recorded_at: "2026-11-24T01:00:00Z",
  };

  assert.equal(isValidConsentRecordData(baseRecord), true);
  assert.equal(
    isValidConsentRecordData({ ...baseRecord, policy_version: " 1.0 " }),
    true,
  );

  const trimmedGate = evaluateConsentGate(ADULT_PROFILE, [
    { ...baseRecord, policy_version: " 1.0 " },
  ]);
  assert.equal(trimmedGate.isSatisfied, true);
  assert.equal(trimmedGate.hasAcceptedPrivacyNotice, true);

  for (const invalidVersion of ["2.0", "", "   ", undefined, null, "1.0.0", "v1.0", "1"]) {
    const candidate = { ...baseRecord, policy_version: invalidVersion };
    assert.equal(isValidConsentRecordData(candidate), false);

    const gate = evaluateConsentGate(ADULT_PROFILE, [candidate]);
    assert.equal(gate.isSatisfied, false);
    assert.equal(gate.failureReason, "invalid_data");
  }

  // Under-18 guardian_acknowledgement with outdated version fails closed even if privacy_notice is 1.0
  const outdatedGuardianGate = evaluateConsentGate(UNDER_18_PROFILE, [
    baseRecord,
    {
      ...baseRecord,
      id: "ffffffff-ffff-4fff-8fff-fffffffffff2",
      consent_type: "guardian_acknowledgement",
      policy_version: "2.0",
    },
  ]);
  assert.equal(outdatedGuardianGate.isSatisfied, false);
  assert.equal(outdatedGuardianGate.failureReason, "invalid_data");
});
