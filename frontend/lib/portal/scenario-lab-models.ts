/**
 * Immutable domain types for SAKUVA Scenario Lab (Web parity with Flutter).
 *
 * Pure integer-Rupiah models with zero quiz, score, grade, or pass/fail
 * structures (FR-19 REMOVED). Zero persistence and zero writes to actual data.
 */
export type ScenarioCategoryRole = "essential" | "flexible" | "savings";

export type ScenarioLabStep =
  | "intro"
  | "allocation"
  | "event"
  | "adjustment"
  | "comparison"
  | "reflection";

export const SCENARIO_LAB_STEPS: readonly ScenarioLabStep[] = [
  "intro",
  "allocation",
  "event",
  "adjustment",
  "comparison",
  "reflection",
] as const;

export type ScenarioCategory = {
  id: string;
  label: string;
  role: ScenarioCategoryRole;
  helperHint: string;
};

export type ScenarioMandatoryEvent = {
  title: string;
  description: string;
  amount: number;
};

export type ScenarioOptionalDecision = {
  title: string;
  description: string;
  amount: number;
  acceptLabel: string;
  declineLabel: string;
};

export type ScenarioDefinition = {
  id: string;
  title: string;
  shortSummary: string;
  contextNote: string;
  durationDays: number;
  initialFunds: number;
  categories: readonly ScenarioCategory[];
  mandatoryEvent: ScenarioMandatoryEvent;
  optionalDecision?: ScenarioOptionalDecision | null;
  savingsGoalTarget?: number | null;
  neutralExampleAllocations: Readonly<Record<string, number>>;
  reflectionPrompts: readonly string[];
  isCustom?: boolean;
};

export type ScenarioRoleTotals = {
  essential: number;
  flexible: number;
  savings: number;
  total: number;
};

export type ScenarioCategoryComparison = {
  category: ScenarioCategory;
  initialAmount: number;
  finalAmount: number;
  delta: number;
};

export type ScenarioLabProvenance = {
  scenarioId: string;
  usesPredefinedParametersOnly: boolean;
  isHypotheticalEstimate: true;
  modifiesActualRecords: false;
  persistsUserData: false;
};

export type ScenarioLabResult = {
  initialFunds: number;
  initialAllocatedTotal: number;
  initialUnallocated: number;
  mandatoryEventAmount: number;
  rawAdjustmentNeededBeforeStep4: number;
  unallocatedCoversMandatoryEvent: boolean;
  optionalDecisionAccepted: boolean;
  optionalDecisionAmount: number;
  finalAllocatedTotal: number;
  finalUnallocated: number;
  shortfall: number;
  totalCommittedOutflows: number;
  initialRoleTotals: ScenarioRoleTotals;
  finalRoleTotals: ScenarioRoleTotals;
  categoryComparisons: readonly ScenarioCategoryComparison[];
  savingsGoalTarget: number | null;
  initialSavingsTotal: number;
  finalSavingsTotal: number;
  savingsGoalDelta: number | null;
  hasShortfall: boolean;
  isBalanced: boolean;
};

export type ScenarioLabOutput = {
  isValid: boolean;
  initialValid: boolean;
  finalValid: boolean;
  initialErrors: Readonly<Record<string, string>>;
  finalErrors: Readonly<Record<string, string>>;
  provenance: ScenarioLabProvenance;
  result: ScenarioLabResult | null;
};

export type ScenarioComparisonSnapshot = {
  snapshotId: string;
  label: string;
  scenarioId: string;
  scenarioTitle: string;
  durationDays: number;
  result: ScenarioLabResult;
};

export type CustomScenarioDraft = {
  title: string;
  durationDays: number;
  initialFunds: number;
  mandatoryEventTitle: string;
  mandatoryEventAmount: number;
  includeOptionalDecision: boolean;
  optionalDecisionTitle: string;
  optionalDecisionAmount: number;
  savingsGoalTarget: number | null;
};
