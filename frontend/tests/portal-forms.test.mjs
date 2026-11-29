import assert from "node:assert/strict";
import test from "node:test";

import {
  parseBudgetCreateForm,
  parseDailySummaryCreateForm,
  parseDailyTrackingUpdateForm,
  parseExpenseCreateForm,
  parseIncomeCreateForm,
  parseOnboardingForm,
  parsePeriodCreateForm,
} from "../lib/portal/forms.ts";

const PERIOD_ID = "11111111-1111-4111-8111-111111111111";
const CATEGORY_ID = "22222222-2222-4222-8222-222222222222";
const TEMPLATE_ID = "33333333-3333-4333-8333-333333333333";

function makeForm(entries) {
  const form = new FormData();
  for (const [key, value] of Object.entries(entries)) {
    form.set(key, value);
  }
  return form;
}

test("parseOnboardingForm validates all fields and enforces explicit unchecked-by-default consents", () => {
  const missingPrivacy = parseOnboardingForm(
    makeForm({
      display_name: "Dira",
      education_level: "Mahasiswa",
      age_group: "19-20",
    }),
  );
  assert.equal(missingPrivacy.ok, false);

  const missingGuardian = parseOnboardingForm(
    makeForm({
      display_name: "Dira",
      education_level: "SMA/SMK",
      age_group: "17-18",
      privacy_notice: "true",
    }),
  );
  assert.equal(missingGuardian.ok, false);

  const validUnder18 = parseOnboardingForm(
    makeForm({
      display_name: "Dira",
      education_level: "SMA/SMK",
      age_group: "17-18",
      privacy_notice: "true",
      guardian_acknowledgement: "true",
      user_id: "99999999-9999-4999-8999-999999999999",
      role: "admin",
    }),
  );
  assert.equal(validUnder18.ok, true);
  if (validUnder18.ok) {
    assert.deepEqual(validUnder18.data.profile, {
      display_name: "Dira",
      education_level: "SMA/SMK",
      age_group: "17-18",
    });
    assert.equal(validUnder18.data.consentsToRecord.length, 2);
    assert.equal(validUnder18.data.consentsToRecord[0].consent_type, "privacy_notice");
    assert.equal(
      validUnder18.data.consentsToRecord[1].consent_type,
      "guardian_acknowledgement",
    );
  }
});

test("parseExpenseCreateForm uses description, rejects DAILY_SUMMARY, and accepts confirmed template metadata", () => {
  const rejectedMode = parseExpenseCreateForm(
    makeForm({
      period_id: PERIOD_ID,
      category_id: CATEGORY_ID,
      amount: "25.000",
      transaction_date: "2026-11-24",
      description: "Makan siang",
      entry_mode: "DAILY_SUMMARY",
    }),
  );
  assert.equal(rejectedMode.ok, false);

  const validExpense = parseExpenseCreateForm(
    makeForm({
      period_id: PERIOD_ID,
      category_id: CATEGORY_ID,
      amount: "Rp 25.000",
      transaction_date: "2026-11-24",
      description: "Kopi kampus",
      entry_mode: "TEMPLATE_CONFIRMED",
      template_id: TEMPLATE_ID,
    }),
  );
  assert.equal(validExpense.ok, true);
  if (validExpense.ok) {
    assert.equal(validExpense.data.amount, 25000);
    assert.equal(validExpense.data.description, "Kopi kampus");
    assert.equal(validExpense.data.entry_mode, "TEMPLATE_CONFIRMED");
    assert.equal(validExpense.data.template_id, TEMPLATE_ID);
    assert.equal("note" in validExpense.data, false);
  }
});

test("parseIncomeCreateForm uses note and rejects non-integer or zero Rupiah amounts", () => {
  const zeroAmount = parseIncomeCreateForm(
    makeForm({
      period_id: PERIOD_ID,
      category_id: CATEGORY_ID,
      amount: "0",
      transaction_date: "2026-11-24",
    }),
  );
  assert.equal(zeroAmount.ok, false);

  const floatAmount = parseIncomeCreateForm(
    makeForm({
      period_id: PERIOD_ID,
      category_id: CATEGORY_ID,
      amount: "10000.50",
      transaction_date: "2026-11-24",
    }),
  );
  assert.equal(floatAmount.ok, false);

  const validIncome = parseIncomeCreateForm(
    makeForm({
      period_id: PERIOD_ID,
      category_id: CATEGORY_ID,
      amount: "1.500.000",
      transaction_date: "2026-11-24",
      note: "Uang saku",
    }),
  );
  assert.equal(validIncome.ok, true);
  if (validIncome.ok) {
    assert.equal(validIncome.data.amount, 1500000);
    assert.equal(validIncome.data.note, "Uang saku");
  }
});

test("parsePeriodCreateForm, parseBudgetCreateForm, and tracking parsers validate dates and amounts", () => {
  const invertedPeriod = parsePeriodCreateForm(
    makeForm({
      name: "November",
      start_date: "2026-11-30",
      end_date: "2026-11-01",
      opening_balance: "0",
    }),
  );
  assert.equal(invertedPeriod.ok, false);

  const overallBudget = parseBudgetCreateForm(
    makeForm({
      period_id: PERIOD_ID,
      category_id: "",
      budget_amount: "500.000",
    }),
  );
  assert.equal(overallBudget.ok, true);
  if (overallBudget.ok) {
    assert.equal(overallBudget.data.category_id, null);
    assert.equal(overallBudget.data.budget_amount, 500000);
  }

  const invalidTrackingPut = parseDailyTrackingUpdateForm(
    makeForm({
      tracking_date: "2026-11-24",
      status: "DAILY_SUMMARY",
    }),
  );
  assert.equal(invalidTrackingPut.ok, false);

  const validSummary = parseDailySummaryCreateForm(
    makeForm({
      tracking_date: "2026-11-24",
      period_id: PERIOD_ID,
      total_amount: "45000",
      note: "Ringkasan hari sibuk",
    }),
  );
  assert.equal(validSummary.ok, true);
  if (validSummary.ok) {
    assert.equal(validSummary.data.payload.total_amount, 45000);
  }
});
