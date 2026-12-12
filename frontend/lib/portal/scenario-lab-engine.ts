import { formatRupiah } from "../format/rupiah";
import { DEFAULT_CUSTOM_CATEGORIES } from "./scenario-lab-catalog";
import type {
  CustomScenarioDraft,
  ScenarioCategoryComparison,
  ScenarioDefinition,
  ScenarioLabOutput,
} from "./scenario-lab-models";
import { MAX_SIMULATION_RUPIAH } from "./what-if-engine";

export const MAX_CUSTOM_SCENARIO_DAYS = 365;
export const SCENARIO_QUICK_STEP_RUPIAH = 25_000;

export type CustomScenarioBuildResult =
  | { ok: true; definition: ScenarioDefinition }
  | { ok: false; errors: Record<string, string> };

/**
 * Builds a validated custom ScenarioDefinition from integer-Rupiah parameters.
 * Strictly hypothetical (isCustom: true) and never mutates actual user records.
 */
export function buildCustomScenarioDefinition(
  draft: CustomScenarioDraft,
): CustomScenarioBuildResult {
  const errors: Record<string, string> = {};
  const title = draft.title.trim() || "Skenario Kustom";
  const mandatoryTitle =
    draft.mandatoryEventTitle.trim() || "Biaya Tak Terduga";
  const optionalTitle =
    draft.optionalDecisionTitle.trim() || "Pilihan Tambahan Opsional";

  if (
    !Number.isSafeInteger(draft.durationDays) ||
    draft.durationDays < 1 ||
    draft.durationDays > MAX_CUSTOM_SCENARIO_DAYS
  ) {
    errors.durationDays = `Durasi skenario harus integer antara 1 hingga ${MAX_CUSTOM_SCENARIO_DAYS} hari.`;
  }

  if (
    !Number.isSafeInteger(draft.initialFunds) ||
    draft.initialFunds < 1 ||
    draft.initialFunds > MAX_SIMULATION_RUPIAH
  ) {
    errors.initialFunds =
      "Modal skenario kustom harus berupa integer Rupiah minimal Rp1 dan tidak melebihi batas simulasi aman.";
  }

  if (
    !Number.isSafeInteger(draft.mandatoryEventAmount) ||
    draft.mandatoryEventAmount < 0 ||
    draft.mandatoryEventAmount > MAX_SIMULATION_RUPIAH
  ) {
    errors.mandatoryEventAmount =
      "Nominal biaya tak terduga harus berupa integer Rupiah bulat minimal Rp0.";
  }

  if (draft.includeOptionalDecision) {
    if (
      !Number.isSafeInteger(draft.optionalDecisionAmount) ||
      draft.optionalDecisionAmount < 0 ||
      draft.optionalDecisionAmount > MAX_SIMULATION_RUPIAH
    ) {
      errors.optionalDecisionAmount =
        "Nominal pilihan opsional harus berupa integer Rupiah bulat minimal Rp0.";
    }
  }

  if (draft.savingsGoalTarget !== null) {
    if (
      !Number.isSafeInteger(draft.savingsGoalTarget) ||
      draft.savingsGoalTarget < 0 ||
      draft.savingsGoalTarget > MAX_SIMULATION_RUPIAH
    ) {
      errors.savingsGoalTarget =
        "Niat tabungan harus berupa integer Rupiah bulat minimal Rp0.";
    }
  }

  if (Object.keys(errors).length > 0) {
    return { ok: false, errors };
  }

  const m = draft.initialFunds;
  const e = draft.mandatoryEventAmount;
  const o = draft.includeOptionalDecision ? draft.optionalDecisionAmount : 0;

  // Deterministic integer neutral starter split summing <= M (leaving 5% buffer).
  const eat = Math.floor((m * 35) / 100);
  const transport = Math.floor((m * 15) / 100);
  const study = Math.floor((m * 15) / 100);
  const flexible = Math.floor((m * 15) / 100);
  const savings = Math.floor((m * 15) / 100);

  return {
    ok: true,
    definition: {
      id: "SL-CUSTOM",
      title,
      shortSummary: `Simulasi kustom ${formatRupiah(m)} untuk ${draft.durationDays} hari dengan biaya tak terduga ${formatRupiah(e)}${draft.includeOptionalDecision ? ` dan pilihan opsional ${formatRupiah(o)}` : ""}.`,
      contextNote: `Kamu mengatur sendiri parameter skenario hipotetis dengan modal ${formatRupiah(m)} untuk ${draft.durationDays} hari. Rencanakan pembagian ke 5 pos sebelum menghadapi kejadian biaya.`,
      durationDays: draft.durationDays,
      initialFunds: m,
      categories: DEFAULT_CUSTOM_CATEGORIES,
      mandatoryEvent: {
        title: mandatoryTitle,
        description: `Biaya tak terduga simulasi sebesar ${formatRupiah(e)} yang perlu ditangani dalam periode ${draft.durationDays} hari.`,
        amount: e,
      },
      optionalDecision: draft.includeOptionalDecision
        ? {
            title: optionalTitle,
            description: `Pilihan pengeluaran opsional sebesar ${formatRupiah(o)} yang dapat kamu pilih atau tunda.`,
            amount: o,
            acceptLabel: `Ikut / Beli (${formatRupiah(o)})`,
            declineLabel: "Tunda / Lewati (Rp0)",
          }
        : null,
      savingsGoalTarget:
        draft.savingsGoalTarget !== null && draft.savingsGoalTarget > 0
          ? draft.savingsGoalTarget
          : null,
      neutralExampleAllocations: {
        makan: eat,
        transportasi: transport,
        kebutuhan_belajar: study,
        hiburan_jajan: flexible,
        tabungan_cadangan: savings,
      },
      reflectionPrompts: [
        "Pos mana yang paling realistis kamu sesuaikan dalam skenario kustom yang kamu buat sendiri ini?",
        "Apakah sisa dana bebas atau pos tabungan pada skenario ini terasa cukup nyaman untuk menghadapi biaya mendadak?",
        "Apa pelajaran utama dari membandingkan rencana awal dengan hasil penyesuaian keputusanmu?",
      ],
      isCustom: true,
    },
  };
}

/**
 * Pure, stateless, deterministic integer-Rupiah engine for Scenario Lab.
 *
 * Enforces exact conservation invariants:
 * - Initial allocation: M = sum(A_i) + U  (with sum(A_i) <= M, U >= 0)
 * - Post-event & adjustment: M + D = sum(F_i) + E + O + U'
 *   where U' >= 0, D >= 0, and U' * D === 0.
 */
export function evaluateScenarioLab(params: {
  definition: ScenarioDefinition;
  initialAllocations: Record<string, number>;
  finalAllocations: Record<string, number>;
  acceptOptionalDecision?: boolean;
}): ScenarioLabOutput {
  const {
    definition,
    initialAllocations,
    finalAllocations,
    acceptOptionalDecision = false,
  } = params;

  const initialErrors: Record<string, string> = {};
  const finalErrors: Record<string, string> = {};

  const provenance = {
    scenarioId: definition.id,
    usesPredefinedParametersOnly: !definition.isCustom,
    isHypotheticalEstimate: true as const,
    modifiesActualRecords: false as const,
    persistsUserData: false as const,
  };

  const m = definition.initialFunds;
  const e = definition.mandatoryEvent.amount;
  const hasOptional = Boolean(definition.optionalDecision);
  const o =
    acceptOptionalDecision && definition.optionalDecision
      ? definition.optionalDecision.amount
      : 0;

  if (!Number.isSafeInteger(m) || m < 0 || m > MAX_SIMULATION_RUPIAH) {
    initialErrors.initialFunds =
      "Modal skenario berada di luar batas simulasi aman.";
  }
  if (!Number.isSafeInteger(e) || e < 0 || e > MAX_SIMULATION_RUPIAH) {
    finalErrors.mandatoryEvent =
      "Biaya tak terduga berada di luar batas simulasi aman.";
  }
  if (!Number.isSafeInteger(o) || o < 0 || o > MAX_SIMULATION_RUPIAH) {
    finalErrors.optionalDecision =
      "Nominal pilihan tambahan berada di luar batas simulasi aman.";
  }

  let initialAllocatedTotal = 0;
  let finalAllocatedTotal = 0;

  let initEssential = 0;
  let initFlexible = 0;
  let initSavings = 0;

  let finalEssential = 0;
  let finalFlexible = 0;
  let finalSavings = 0;

  const comparisons: ScenarioCategoryComparison[] = [];

  for (const cat of definition.categories) {
    const initVal = initialAllocations[cat.id] ?? 0;
    const finalVal = finalAllocations[cat.id] ?? 0;

    if (!Number.isSafeInteger(initVal) || initVal < 0) {
      initialErrors[cat.id] = `${cat.label} tidak boleh bernilai negatif.`;
    } else if (initVal > MAX_SIMULATION_RUPIAH) {
      initialErrors[cat.id] =
        `${cat.label} melebihi batas simulasi maksimum.`;
    } else {
      initialAllocatedTotal += initVal;
    }

    if (!Number.isSafeInteger(finalVal) || finalVal < 0) {
      finalErrors[cat.id] = `${cat.label} tidak boleh bernilai negatif.`;
    } else if (finalVal > MAX_SIMULATION_RUPIAH) {
      finalErrors[cat.id] = `${cat.label} melebihi batas simulasi maksimum.`;
    } else {
      finalAllocatedTotal += finalVal;
    }

    if (cat.role === "essential") {
      initEssential += initVal;
      finalEssential += finalVal;
    } else if (cat.role === "flexible") {
      initFlexible += initVal;
      finalFlexible += finalVal;
    } else {
      initSavings += initVal;
      finalSavings += finalVal;
    }

    comparisons.push({
      category: cat,
      initialAmount: initVal,
      finalAmount: finalVal,
      delta: finalVal - initVal,
    });
  }

  if (Object.keys(initialErrors).length === 0 && initialAllocatedTotal > m) {
    initialErrors._total =
      "Total alokasi awal melebihi dana skenario. Kurangi sebagian pos agar sisa bebas minimal Rp0.";
  }

  const initialValid = Object.keys(initialErrors).length === 0;
  const finalValid = Object.keys(finalErrors).length === 0;
  const isValid = initialValid && finalValid;

  if (!isValid) {
    return {
      isValid: false,
      initialValid,
      finalValid,
      initialErrors,
      finalErrors,
      provenance,
      result: null,
    };
  }

  const initialUnallocated = m - initialAllocatedTotal;
  const rawAdjustmentNeededBeforeStep4 =
    e > initialUnallocated ? e - initialUnallocated : 0;
  const unallocatedCoversMandatoryEvent = initialUnallocated >= e;

  const totalCommittedOutflows = e + o;
  const netBalance = m - finalAllocatedTotal - totalCommittedOutflows;
  const finalUnallocated = netBalance > 0 ? netBalance : 0;
  const shortfall = netBalance < 0 ? -netBalance : 0;

  const target = definition.savingsGoalTarget ?? null;
  const savingsGoalDelta = target !== null ? finalSavings - target : null;

  return {
    isValid: true,
    initialValid: true,
    finalValid: true,
    initialErrors: {},
    finalErrors: {},
    provenance,
    result: {
      initialFunds: m,
      initialAllocatedTotal,
      initialUnallocated,
      mandatoryEventAmount: e,
      rawAdjustmentNeededBeforeStep4,
      unallocatedCoversMandatoryEvent,
      optionalDecisionAccepted: acceptOptionalDecision && hasOptional,
      optionalDecisionAmount: o,
      finalAllocatedTotal,
      finalUnallocated,
      shortfall,
      totalCommittedOutflows,
      initialRoleTotals: {
        essential: initEssential,
        flexible: initFlexible,
        savings: initSavings,
        total: initEssential + initFlexible + initSavings,
      },
      finalRoleTotals: {
        essential: finalEssential,
        flexible: finalFlexible,
        savings: finalSavings,
        total: finalEssential + finalFlexible + finalSavings,
      },
      categoryComparisons: comparisons,
      savingsGoalTarget: target,
      initialSavingsTotal: initSavings,
      finalSavingsTotal: finalSavings,
      savingsGoalDelta,
      hasShortfall: shortfall > 0,
      isBalanced: shortfall === 0,
    },
  };
}
