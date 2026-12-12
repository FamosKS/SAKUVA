/// Immutable domain models for the Scenario Lab MVP.
///
/// Stateless, pure integer-Rupiah models with strict separation between
/// hypothetical scenario parameters, user allocations, and simulated outcomes.
/// Contains zero quiz, score, grade, or pass/fail structures (FR-19 REMOVED).
enum ScenarioCategoryRole { essential, flexible, savings }

enum ScenarioLabStep {
  intro,
  allocation,
  event,
  adjustment,
  comparison,
  reflection,
}

class ScenarioCategory {
  const ScenarioCategory({
    required this.id,
    required this.label,
    required this.role,
    required this.helperHint,
  });

  final String id;
  final String label;
  final ScenarioCategoryRole role;
  final String helperHint;
}

class ScenarioMandatoryEvent {
  const ScenarioMandatoryEvent({
    required this.title,
    required this.description,
    required this.amount,
  });

  final String title;
  final String description;

  /// Integer Rupiah for the unavoidable unexpected expense (E).
  final int amount;
}

class ScenarioOptionalDecision {
  const ScenarioOptionalDecision({
    required this.title,
    required this.description,
    required this.amount,
    required this.acceptLabel,
    required this.declineLabel,
  });

  final String title;
  final String description;

  /// Integer Rupiah for the optional spending choice (O) when accepted.
  final int amount;
  final String acceptLabel;
  final String declineLabel;
}

class ScenarioDefinition {
  const ScenarioDefinition({
    required this.id,
    required this.title,
    required this.shortSummary,
    required this.contextNote,
    required this.durationDays,
    required this.initialFunds,
    required this.categories,
    required this.mandatoryEvent,
    this.optionalDecision,
    this.savingsGoalTarget,
    required this.neutralExampleAllocations,
    required this.reflectionPrompts,
    this.isCustom = false,
  });

  final String id;
  final String title;
  final String shortSummary;
  final String contextNote;
  final int durationDays;

  /// Starting hypothetical allowance funds (M), integer Rupiah.
  final int initialFunds;
  final List<ScenarioCategory> categories;
  final ScenarioMandatoryEvent mandatoryEvent;

  /// Optional spending choice (O), strictly separate from [mandatoryEvent] (SL-02).
  final ScenarioOptionalDecision? optionalDecision;

  /// Optional non-mandatory savings intent (SL-03); never a pass/fail gate.
  final int? savingsGoalTarget;

  /// Non-prescriptive starter split for Q1 opt-in helper only (never auto-filled).
  final Map<String, int> neutralExampleAllocations;

  /// Static, read-only, non-graded reflection prompts (F-SL-L02).
  final List<String> reflectionPrompts;
  final bool isCustom;
}

class CustomScenarioDraft {
  const CustomScenarioDraft({
    required this.title,
    required this.durationDays,
    required this.initialFunds,
    required this.mandatoryEventTitle,
    required this.mandatoryEventAmount,
    this.includeOptionalDecision = false,
    this.optionalDecisionTitle = 'Pilihan Tambahan Opsional',
    this.optionalDecisionAmount = 0,
    this.savingsGoalTarget,
  });

  final String title;
  final int durationDays;
  final int initialFunds;
  final String mandatoryEventTitle;
  final int mandatoryEventAmount;
  final bool includeOptionalDecision;
  final String optionalDecisionTitle;
  final int optionalDecisionAmount;
  final int? savingsGoalTarget;
}

class ScenarioComparisonSnapshot {
  const ScenarioComparisonSnapshot({
    required this.snapshotId,
    required this.label,
    required this.scenarioId,
    required this.scenarioTitle,
    required this.durationDays,
    required this.result,
  });

  final String snapshotId;
  final String label;
  final String scenarioId;
  final String scenarioTitle;
  final int durationDays;
  final ScenarioLabResult result;
}

class ScenarioRoleTotals {
  const ScenarioRoleTotals({
    required this.essential,
    required this.flexible,
    required this.savings,
  });

  final int essential;
  final int flexible;
  final int savings;

  int get total => essential + flexible + savings;
}

class ScenarioCategoryComparison {
  const ScenarioCategoryComparison({
    required this.category,
    required this.initialAmount,
    required this.finalAmount,
  });

  final ScenarioCategory category;
  final int initialAmount;
  final int finalAmount;

  int get delta => finalAmount - initialAmount;
}

class ScenarioLabProvenance {
  const ScenarioLabProvenance({
    required this.scenarioId,
    required this.usesPredefinedParametersOnly,
  });

  final String scenarioId;
  final bool usesPredefinedParametersOnly;
  bool get isHypotheticalEstimate => true;
  bool get modifiesActualRecords => false;
  bool get persistsUserData => false;
}

class ScenarioLabResult {
  const ScenarioLabResult({
    required this.initialFunds,
    required this.initialAllocatedTotal,
    required this.initialUnallocated,
    required this.mandatoryEventAmount,
    required this.rawAdjustmentNeededBeforeStep4,
    required this.unallocatedCoversMandatoryEvent,
    required this.optionalDecisionAccepted,
    required this.optionalDecisionAmount,
    required this.finalAllocatedTotal,
    required this.finalUnallocated,
    required this.shortfall,
    required this.totalCommittedOutflows,
    required this.initialRoleTotals,
    required this.finalRoleTotals,
    required this.categoryComparisons,
    required this.savingsGoalTarget,
    required this.initialSavingsTotal,
    required this.finalSavingsTotal,
    required this.savingsGoalDelta,
  });

  /// Initial hypothetical funds (M).
  final int initialFunds;

  /// Sum of Step 2 category allocations (sum(A_i)).
  final int initialAllocatedTotal;

  /// Initial unallocated funds (U = M - sum(A_i) >= 0).
  final int initialUnallocated;

  /// Mandatory unexpected expense (E >= 0), counted strictly once.
  final int mandatoryEventAmount;

  /// Positive Rupiah needed from allocations before Step 4 adjustment: max(0, E - U).
  /// Never framed as a deficit prior to adjustment (F-SL-H01).
  final int rawAdjustmentNeededBeforeStep4;

  /// True when initial U alone covers E without trimming any Step 2 allocation.
  final bool unallocatedCoversMandatoryEvent;

  /// True when optional decision O is explicitly accepted (SL-02).
  final bool optionalDecisionAccepted;

  /// Committed optional choice amount (O when accepted, else 0).
  final int optionalDecisionAmount;

  /// Sum of Step 4 category allocations (sum(F_i)).
  final int finalAllocatedTotal;

  /// Final remaining unallocated funds (U' >= 0; mutually exclusive with [shortfall]).
  final int finalUnallocated;

  /// Unfunded simulated shortfall (D >= 0; mutually exclusive with [finalUnallocated]).
  final int shortfall;

  /// Sum of simulated outflows (E + O), kept distinct from planned allocations sum(F_i).
  final int totalCommittedOutflows;

  final ScenarioRoleTotals initialRoleTotals;
  final ScenarioRoleTotals finalRoleTotals;
  final List<ScenarioCategoryComparison> categoryComparisons;

  /// Optional non-mandatory savings intent (e.g., Rp120.000 in SL-03).
  final int? savingsGoalTarget;
  final int initialSavingsTotal;
  final int finalSavingsTotal;

  /// Signed delta against [savingsGoalTarget] (finalSavingsTotal - target), or null.
  final int? savingsGoalDelta;

  bool get hasShortfall => shortfall > 0;
  bool get isBalanced => shortfall == 0;
}

class ScenarioLabOutput {
  const ScenarioLabOutput({
    required this.isValid,
    required this.initialValid,
    required this.finalValid,
    required this.initialErrors,
    required this.finalErrors,
    required this.provenance,
    required this.result,
  });

  final bool isValid;
  final bool initialValid;
  final bool finalValid;
  final Map<String, String> initialErrors;
  final Map<String, String> finalErrors;
  final ScenarioLabProvenance provenance;
  final ScenarioLabResult? result;
}
