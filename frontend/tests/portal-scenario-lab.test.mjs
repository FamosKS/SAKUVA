import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import { resolve } from "node:path";
import test from "node:test";

import {
  SCENARIO_LAB_PRESETS,
  SCENARIO_SL01,
  SCENARIO_SL02,
  SCENARIO_SL03,
} from "../lib/portal/scenario-lab-catalog.ts";
import {
  buildCustomScenarioDefinition,
  evaluateScenarioLab,
} from "../lib/portal/scenario-lab-engine.ts";
import {
  NEUTRAL_EXAMPLE_BUTTON_LABEL,
  step3EventImpactCopy,
} from "../lib/portal/scenario-lab-presenter.ts";
import { MAX_SIMULATION_RUPIAH } from "../lib/portal/what-if-engine.ts";

const frontendRoot = resolve(import.meta.dirname, "..");

function assertConservationInvariants(res) {
  assert.equal(
    res.initialFunds,
    res.initialAllocatedTotal + res.initialUnallocated,
  );
  assert.equal(
    res.initialFunds + res.shortfall,
    res.finalAllocatedTotal + res.totalCommittedOutflows + res.finalUnallocated,
  );
  assert.equal(res.finalUnallocated * res.shortfall, 0);
  assert.ok(res.finalUnallocated >= 0);
  assert.ok(res.shortfall >= 0);
}

test("Scenario Lab engine enforces integer conservation across SL-01, SL-02, and SL-03", () => {
  assert.equal(SCENARIO_LAB_PRESETS.length, 3);
  assert.equal(
    NEUTRAL_EXAMPLE_BUTTON_LABEL,
    "Isi Contoh Netral — Bukan Patokan",
  );

  // SL-01: balanced adjustment after Rp95.000 mandatory event
  const sl01 = evaluateScenarioLab({
    definition: SCENARIO_SL01,
    initialAllocations: { ...SCENARIO_SL01.neutralExampleAllocations },
    finalAllocations: {
      makan: 175_000,
      transportasi: 75_000,
      kebutuhan_belajar: 50_000,
      hiburan_jajan: 25_000,
      tabungan_cadangan: 80_000,
    },
  });
  assert.equal(sl01.isValid, true);
  assert.equal(sl01.provenance.usesPredefinedParametersOnly, true);
  assert.equal(sl01.provenance.modifiesActualRecords, false);
  assert.equal(sl01.provenance.persistsUserData, false);
  assertConservationInvariants(sl01.result);
  assert.equal(sl01.result.shortfall, 0);
  assert.equal(sl01.result.finalUnallocated, 0);
  assert.equal(sl01.result.rawAdjustmentNeededBeforeStep4, 70_000);
  assert.equal(
    step3EventImpactCopy(sl01.result).toLowerCase().includes("defisit"),
    false,
  );

  // SL-02: optional decision accepted vs declined
  const sl02Declined = evaluateScenarioLab({
    definition: SCENARIO_SL02,
    initialAllocations: { ...SCENARIO_SL02.neutralExampleAllocations },
    finalAllocations: { ...SCENARIO_SL02.neutralExampleAllocations },
    acceptOptionalDecision: false,
  });
  assertConservationInvariants(sl02Declined.result);
  assert.equal(sl02Declined.result.optionalDecisionAmount, 0);
  assert.equal(sl02Declined.result.shortfall, 60_000);

  const sl02Accepted = evaluateScenarioLab({
    definition: SCENARIO_SL02,
    initialAllocations: { ...SCENARIO_SL02.neutralExampleAllocations },
    finalAllocations: { ...SCENARIO_SL02.neutralExampleAllocations },
    acceptOptionalDecision: true,
  });
  assertConservationInvariants(sl02Accepted.result);
  assert.equal(sl02Accepted.result.optionalDecisionAmount, 180_000);
  assert.equal(sl02Accepted.result.shortfall, 240_000);

  // SL-03: non-mandatory savings intent delta
  const sl03 = evaluateScenarioLab({
    definition: SCENARIO_SL03,
    initialAllocations: { ...SCENARIO_SL03.neutralExampleAllocations },
    finalAllocations: {
      makan: 200_000,
      transportasi: 75_000,
      kebutuhan_akademik: 75_000,
      jajan_fleksibel: 50_000,
      alokasi_tabungan: 100_000,
    },
  });
  assertConservationInvariants(sl03.result);
  assert.equal(sl03.result.savingsGoalTarget, 120_000);
  assert.equal(sl03.result.savingsGoalDelta, -20_000);
});

test("Scenario Lab custom scenario builder validates integer parameters and sets custom provenance", () => {
  const invalid = buildCustomScenarioDefinition({
    title: "Invalid",
    durationDays: 0,
    initialFunds: 0,
    mandatoryEventTitle: "Event",
    mandatoryEventAmount: -1,
    includeOptionalDecision: true,
    optionalDecisionTitle: "Opt",
    optionalDecisionAmount: MAX_SIMULATION_RUPIAH + 1,
    savingsGoalTarget: -50,
  });
  assert.equal(invalid.ok, false);
  assert.ok(invalid.errors.durationDays);
  assert.ok(invalid.errors.initialFunds);
  assert.ok(invalid.errors.mandatoryEventAmount);
  assert.ok(invalid.errors.optionalDecisionAmount);
  assert.ok(invalid.errors.savingsGoalTarget);

  const valid = buildCustomScenarioDefinition({
    title: "Latihan Kustom 10 Hari",
    durationDays: 10,
    initialFunds: 700_000,
    mandatoryEventTitle: "Buku Kuliah",
    mandatoryEventAmount: 120_000,
    includeOptionalDecision: true,
    optionalDecisionTitle: "Nonton",
    optionalDecisionAmount: 80_000,
    savingsGoalTarget: 150_000,
  });
  assert.equal(valid.ok, true);
  assert.equal(valid.definition.id, "SL-CUSTOM");
  assert.equal(valid.definition.isCustom, true);

  const evaluated = evaluateScenarioLab({
    definition: valid.definition,
    initialAllocations: { ...valid.definition.neutralExampleAllocations },
    finalAllocations: {
      makan: 200_000,
      transportasi: 100_000,
      kebutuhan_belajar: 100_000,
      hiburan_jajan: 50_000,
      tabungan_cadangan: 50_000,
    },
    acceptOptionalDecision: true,
  });
  assert.equal(evaluated.isValid, true);
  assert.equal(evaluated.provenance.usesPredefinedParametersOnly, false);
  assertConservationInvariants(evaluated.result);
  assert.equal(evaluated.result.totalCommittedOutflows, 200_000);
  assert.equal(evaluated.result.shortfall, 0);

  // Zero write actions and protected SSR route
  const pageSrc = readFileSync(
    resolve(frontendRoot, "app/(user)/scenario-lab/page.tsx"),
    "utf8",
  );
  assert.equal(pageSrc.includes('dynamic = "force-dynamic"'), true);
  assert.equal(pageSrc.includes("requireOnboardingComplete"), true);
  assert.equal(
    existsSync(resolve(frontendRoot, "app/(user)/scenario-lab/actions.ts")),
    false,
  );
});
