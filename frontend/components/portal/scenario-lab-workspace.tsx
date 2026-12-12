"use client";

import { useMemo, useState } from "react";
import Link from "next/link";
import {
  AlertTriangle,
  ArrowLeft,
  ArrowRight,
  BookmarkPlus,
  FlaskConical,
  Info,
  RotateCcw,
  SlidersHorizontal,
  Trash2,
} from "lucide-react";

import { formatRupiah, parseRupiahInput } from "../../lib/format/rupiah";
import {
  SCENARIO_LAB_PRESETS,
  SCENARIO_SL01,
} from "../../lib/portal/scenario-lab-catalog";
import {
  buildCustomScenarioDefinition,
  evaluateScenarioLab,
  SCENARIO_QUICK_STEP_RUPIAH,
} from "../../lib/portal/scenario-lab-engine";
import {
  SCENARIO_LAB_STEPS,
  type ScenarioComparisonSnapshot,
  type ScenarioDefinition,
  type ScenarioLabStep,
} from "../../lib/portal/scenario-lab-models";
import {
  buildScenarioDisclosureLines,
  NEUTRAL_EXAMPLE_BUTTON_LABEL,
  optionalDecisionSummaryCopy,
  savingsIntentSummaryCopy,
  scenarioRoleLabel,
  scenarioStepTitle,
  shortfallExplanationCopy,
  step3EventImpactCopy,
  step4BalanceStatusCopy,
} from "../../lib/portal/scenario-lab-presenter";
import { MAX_SIMULATION_RUPIAH } from "../../lib/portal/what-if-engine";
import { Alert, AlertDescription, AlertTitle } from "../ui/alert";
import { Badge } from "../ui/badge";
import { Button } from "../ui/button";
import { Card, CardContent, CardHeader, CardTitle } from "../ui/card";
import { Input } from "../ui/input";
import { Label } from "../ui/label";

const MAX_SAVED_SNAPSHOTS = 4;

function zeroRawMap(definition: ScenarioDefinition): Record<string, string> {
  const map: Record<string, string> = {};
  for (const cat of definition.categories) {
    map[cat.id] = "0";
  }
  return map;
}

function parseAllocationMap(
  definition: ScenarioDefinition,
  rawMap: Record<string, string>,
): { parsed: Record<string, number>; errors: Record<string, string> } {
  const parsed: Record<string, number> = {};
  const errors: Record<string, string> = {};
  for (const cat of definition.categories) {
    const trimmed = (rawMap[cat.id] ?? "").trim();
    if (!trimmed) {
      errors[cat.id] =
        `${cat.label} wajib diisi dengan angka bulat minimal Rp0.`;
      parsed[cat.id] = 0;
      continue;
    }
    const val = parseRupiahInput(trimmed, {
      allowZero: true,
      allowNegative: false,
    });
    if (val === null) {
      errors[cat.id] =
        `${cat.label} harus berupa integer Rupiah bulat minimal Rp0 (tanpa desimal).`;
      parsed[cat.id] = 0;
    } else {
      parsed[cat.id] = val;
    }
  }
  return { parsed, errors };
}

export function ScenarioLabWorkspace() {
  const [scenario, setScenario] = useState<ScenarioDefinition>(SCENARIO_SL01);
  const [step, setStep] = useState<ScenarioLabStep>("intro");
  const [initialRaw, setInitialRaw] = useState<Record<string, string>>(() =>
    zeroRawMap(SCENARIO_SL01),
  );
  const [finalRaw, setFinalRaw] = useState<Record<string, string>>(() =>
    zeroRawMap(SCENARIO_SL01),
  );
  const [acceptOptionalDecision, setAcceptOptionalDecision] =
    useState<boolean>(false);

  // Additive custom scenario creator (pure in-memory hypothetical parameters).
  const [showCustomBuilder, setShowCustomBuilder] = useState<boolean>(false);
  const [customTitle, setCustomTitle] = useState<string>("Skenario Mingguan Saya");
  const [customDuration, setCustomDuration] = useState<string>("7");
  const [customInitialFunds, setCustomInitialFunds] = useState<string>("700000");
  const [customEventTitle, setCustomEventTitle] = useState<string>(
    "Kebutuhan Mendadak",
  );
  const [customEventAmount, setCustomEventAmount] = useState<string>("100000");
  const [customIncludeOptional, setCustomIncludeOptional] =
    useState<boolean>(false);
  const [customOptionalTitle, setCustomOptionalTitle] = useState<string>(
    "Pilihan Nongkrong / Promo",
  );
  const [customOptionalAmount, setCustomOptionalAmount] =
    useState<string>("150000");
  const [customSavingsTarget, setCustomSavingsTarget] =
    useState<string>("150000");
  const [customErrors, setCustomErrors] = useState<Record<string, string>>({});

  // Temporary in-memory snapshots for side-by-side scenario comparison (never persisted).
  const [savedSnapshots, setSavedSnapshots] = useState<
    ScenarioComparisonSnapshot[]
  >([]);

  const { output, initialFieldErrors, finalFieldErrors } = useMemo(() => {
    const initParsed = parseAllocationMap(scenario, initialRaw);
    const finalParsed = parseAllocationMap(scenario, finalRaw);
    const engineOut = evaluateScenarioLab({
      definition: scenario,
      initialAllocations: initParsed.parsed,
      finalAllocations: finalParsed.parsed,
      acceptOptionalDecision,
    });

    const mergedInit = { ...engineOut.initialErrors, ...initParsed.errors };
    const mergedFinal = { ...engineOut.finalErrors, ...finalParsed.errors };
    const initValid = Object.keys(mergedInit).length === 0;
    const finValid = Object.keys(mergedFinal).length === 0;

    return {
      initialFieldErrors: mergedInit,
      finalFieldErrors: mergedFinal,
      output:
        initValid && finValid
          ? engineOut
          : {
              ...engineOut,
              isValid: false,
              initialValid: initValid,
              finalValid: finValid,
              initialErrors: mergedInit,
              finalErrors: mergedFinal,
              result: null,
            },
    };
  }, [acceptOptionalDecision, finalRaw, initialRaw, scenario]);

  function selectScenario(next: ScenarioDefinition) {
    setScenario(next);
    setStep("intro");
    setInitialRaw(zeroRawMap(next));
    setFinalRaw(zeroRawMap(next));
    setAcceptOptionalDecision(false);
  }

  function handleApplyCustomScenario() {
    const errors: Record<string, string> = {};
    const parsedDays = /^\d+$/.test(customDuration.trim())
      ? Number(customDuration.trim())
      : -1;
    const parsedFunds = parseRupiahInput(customInitialFunds, {
      allowZero: false,
      allowNegative: false,
    });
    const parsedEvent = parseRupiahInput(customEventAmount, {
      allowZero: true,
      allowNegative: false,
    });
    const parsedOptional = customIncludeOptional
      ? parseRupiahInput(customOptionalAmount, {
          allowZero: true,
          allowNegative: false,
        })
      : 0;
    const trimmedSavings = customSavingsTarget.trim();
    const parsedSavings = trimmedSavings
      ? parseRupiahInput(trimmedSavings, {
          allowZero: true,
          allowNegative: false,
        })
      : null;

    if (parsedFunds === null) {
      errors.initialFunds =
        "Modal skenario harus berupa integer Rupiah bulat minimal Rp1.";
    }
    if (parsedEvent === null) {
      errors.mandatoryEventAmount =
        "Biaya tak terduga harus berupa integer Rupiah bulat minimal Rp0.";
    }
    if (customIncludeOptional && parsedOptional === null) {
      errors.optionalDecisionAmount =
        "Pilihan opsional harus berupa integer Rupiah bulat minimal Rp0.";
    }
    if (trimmedSavings && parsedSavings === null) {
      errors.savingsGoalTarget =
        "Niat tabungan harus berupa integer Rupiah bulat minimal Rp0.";
    }

    if (Object.keys(errors).length > 0) {
      setCustomErrors(errors);
      return;
    }

    const built = buildCustomScenarioDefinition({
      title: customTitle,
      durationDays: parsedDays,
      initialFunds: parsedFunds as number,
      mandatoryEventTitle: customEventTitle,
      mandatoryEventAmount: parsedEvent as number,
      includeOptionalDecision: customIncludeOptional,
      optionalDecisionTitle: customOptionalTitle,
      optionalDecisionAmount: (parsedOptional ?? 0) as number,
      savingsGoalTarget: parsedSavings,
    });

    if (!built.ok) {
      setCustomErrors(built.errors);
      return;
    }

    setCustomErrors({});
    setShowCustomBuilder(false);
    selectScenario(built.definition);
  }

  function updateInitial(catId: string, raw: string) {
    setInitialRaw((prev) => ({ ...prev, [catId]: raw }));
    if (step === "intro" || step === "allocation") {
      setFinalRaw((prev) => ({ ...prev, [catId]: raw }));
    }
  }

  function updateFinal(catId: string, raw: string) {
    setFinalRaw((prev) => ({ ...prev, [catId]: raw }));
  }

  function stepInitialAllocation(catId: string, delta: number) {
    const current =
      parseRupiahInput(initialRaw[catId] ?? "0", {
        allowZero: true,
        allowNegative: false,
      }) ?? 0;
    let next = current + delta;
    if (next < 0) next = 0;
    if (delta > 0) {
      let otherValidSum = 0;
      for (const cat of scenario.categories) {
        if (cat.id === catId) continue;
        const val = parseRupiahInput(initialRaw[cat.id] ?? "0", {
          allowZero: true,
          allowNegative: false,
        });
        if (val !== null) otherValidSum += val;
      }
      const maxForCat = Math.max(0, scenario.initialFunds - otherValidSum);
      if (next > maxForCat) next = maxForCat;
    }
    if (next > MAX_SIMULATION_RUPIAH) next = MAX_SIMULATION_RUPIAH;
    updateInitial(catId, String(next));
  }

  function stepFinalAllocation(catId: string, delta: number) {
    const current =
      parseRupiahInput(finalRaw[catId] ?? "0", {
        allowZero: true,
        allowNegative: false,
      }) ?? 0;
    let next = current + delta;
    if (next < 0) next = 0;
    if (next > scenario.initialFunds) next = scenario.initialFunds;
    if (next > MAX_SIMULATION_RUPIAH) next = MAX_SIMULATION_RUPIAH;
    updateFinal(catId, String(next));
  }

  function applyNeutralExample() {
    const nextMap: Record<string, string> = {};
    for (const cat of scenario.categories) {
      nextMap[cat.id] = String(scenario.neutralExampleAllocations[cat.id] ?? 0);
    }
    setInitialRaw(nextMap);
    if (step === "intro" || step === "allocation") {
      setFinalRaw(nextMap);
    }
  }

  function proceedFromAllocation() {
    if (!output.initialValid) return;
    setFinalRaw({ ...initialRaw });
    setAcceptOptionalDecision(false);
    setStep("event");
  }

  function resetAdjustmentsToInitial() {
    setFinalRaw({ ...initialRaw });
    setAcceptOptionalDecision(false);
  }

  function handleSaveSnapshot() {
    if (!output.isValid || !output.result) return;
    const res = output.result;
    const optionTag = scenario.optionalDecision
      ? res.optionalDecisionAccepted
        ? " · Ikut Opsional"
        : " · Tunda Opsional"
      : "";
    const nextIndex = savedSnapshots.length + 1;
    const snapshot: ScenarioComparisonSnapshot = {
      snapshotId: `${scenario.id}-${Date.now()}-${nextIndex}`,
      label: `${scenario.id} · Variasi #${nextIndex}${optionTag}`,
      scenarioId: scenario.id,
      scenarioTitle: scenario.title,
      durationDays: scenario.durationDays,
      result: res,
    };
    setSavedSnapshots((prev) => [...prev.slice(-(MAX_SAVED_SNAPSHOTS - 1)), snapshot]);
  }

  function removeSnapshot(snapshotId: string) {
    setSavedSnapshots((prev) => prev.filter((s) => s.snapshotId !== snapshotId));
  }

  return (
    <main className="mx-auto flex w-full max-w-5xl flex-col gap-6 pb-8">
      <header className="flex flex-wrap items-start justify-between gap-4">
        <div className="flex flex-col gap-1.5">
          <div className="flex flex-wrap items-center gap-2">
            <h1 className="text-2xl font-bold tracking-tight text-sakuva-dark">
              Scenario Lab
            </h1>
            <Badge variant="outline">Latihan Keputusan · Tanpa Skor</Badge>
          </div>
          <p className="text-sm text-muted-foreground">
            Latih keputusan pembagian uang saku menghadapi kejadian tak terduga
            dalam 6 langkah terpandu—murni simulasi tanpa mengubah data aktual.
          </p>
        </div>

        <div className="flex flex-wrap items-center gap-2">
          <Button
            type="button"
            variant="outline"
            onClick={() => selectScenario(scenario)}
            className="min-h-11"
          >
            <RotateCcw className="h-4 w-4" aria-hidden="true" />
            Ulang Skenario
          </Button>
          <Link
            href="/what-if"
            prefetch={false}
            className="inline-flex min-h-11 items-center gap-1.5 rounded-lg border border-sakuva-forest/30 bg-card px-3.5 py-2 text-sm font-medium text-sakuva-forest no-underline transition-colors hover:bg-sakuva-mint/15"
          >
            Buka What If?
            <ArrowRight className="h-4 w-4" aria-hidden="true" />
          </Link>
        </div>
      </header>

      <Alert
        role="region"
        aria-label="Keterangan Simulasi Scenario Lab"
        className="border-sakuva-forest/25 bg-sakuva-mint/10"
      >
        <Info className="h-4 w-4 text-sakuva-forest" aria-hidden="true" />
        <AlertTitle className="text-sakuva-dark">
          Simulasi Hipotetis — Bukan Kuis & Tidak Mengubah Saldo Aktual
        </AlertTitle>
        <AlertDescription className="text-xs leading-relaxed text-sakuva-dark/90">
          Tidak ada skor, nilai lulus/gagal, atau perubahan pada transaksi dan
          anggaran aktualmu di SAKUVA. Seluruh angka menggunakan integer Rupiah.
        </AlertDescription>
      </Alert>

      <nav
        aria-label="Tahapan Scenario Lab"
        className="flex flex-wrap items-center gap-2"
      >
        {SCENARIO_LAB_STEPS.map((s, idx) => {
          const isCurrent = s === step;
          const isAccessible =
            idx <= 1 ||
            (idx <= 3 && output.initialValid) ||
            (idx >= 4 && output.isValid);
          return (
            <button
              key={s}
              type="button"
              disabled={!isAccessible}
              aria-current={isCurrent ? "step" : undefined}
              onClick={() => {
                if (isAccessible) setStep(s);
              }}
              className={`inline-flex min-h-11 items-center rounded-lg border px-3 py-1.5 text-xs font-semibold transition-colors ${
                isCurrent
                  ? "border-sakuva-forest bg-sakuva-forest text-white"
                  : isAccessible
                    ? "border-border bg-card text-sakuva-dark hover:bg-muted"
                    : "cursor-not-allowed border-border/60 bg-muted/40 text-muted-foreground"
              }`}
            >
              {scenarioStepTitle(s)}
            </button>
          );
        })}
      </nav>

      {(step === "allocation" || step === "adjustment") && (
        <div
          data-testid="scenario-lab-sticky-bar"
          className="sticky top-2 z-10 rounded-xl border border-sakuva-forest/30 bg-card/95 p-4 shadow-sm backdrop-blur"
        >
          {step === "allocation" ? (
            <div className="flex flex-wrap items-center justify-between gap-2 text-sm">
              <span className="font-semibold text-sakuva-dark">
                Modal: {formatRupiah(scenario.initialFunds)} · Teralokasi:{" "}
                {output.result
                  ? formatRupiah(output.result.initialAllocatedTotal)
                  : "Periksa input"}
              </span>
              <Badge
                variant={
                  output.initialValid && output.result ? "secondary" : "outline"
                }
              >
                {output.result
                  ? `Sisa bebas: ${formatRupiah(output.result.initialUnallocated)}`
                  : initialFieldErrors._total ?? "Periksa alokasi"}
              </Badge>
            </div>
          ) : (
            <div className="flex flex-wrap items-center justify-between gap-2 text-sm">
              <span className="font-semibold text-sakuva-dark">
                {output.result
                  ? step4BalanceStatusCopy(output.result)
                  : "Periksa input penyesuaian alokasi."}
              </span>
              {output.result ? (
                <Badge
                  variant={output.result.hasShortfall ? "accent" : "secondary"}
                >
                  {output.result.hasShortfall
                    ? `Kekurangan: ${formatRupiah(output.result.shortfall)}`
                    : `Sisa Bebas: ${formatRupiah(output.result.finalUnallocated)}`}
                </Badge>
              ) : null}
            </div>
          )}
        </div>
      )}

      {step === "intro" ? (
        <section className="flex flex-col gap-5">
          <Card>
            <CardHeader className="pb-3">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <CardTitle className="flex items-center gap-2 text-base text-sakuva-dark">
                  <FlaskConical className="h-4 w-4 text-sakuva-forest" aria-hidden="true" />
                  Pilih Skenario Latihan atau Buat Parameter Kustom
                </CardTitle>
                <Button
                  type="button"
                  variant="outline"
                  onClick={() => setShowCustomBuilder((v) => !v)}
                  className="min-h-11"
                >
                  <SlidersHorizontal className="h-4 w-4" aria-hidden="true" />
                  {showCustomBuilder
                    ? "Tutup Pembuat Kustom"
                    : "Buat Skenario Kustom"}
                </Button>
              </div>
            </CardHeader>
            <CardContent className="flex flex-col gap-4">
              <div className="grid gap-3 md:grid-cols-3">
                {SCENARIO_LAB_PRESETS.map((preset) => {
                  const selected = scenario.id === preset.id;
                  return (
                    <button
                      key={preset.id}
                      type="button"
                      aria-pressed={selected}
                      onClick={() => selectScenario(preset)}
                      className={`flex min-h-11 flex-col gap-1.5 rounded-xl border p-4 text-left transition-colors ${
                        selected
                          ? "border-sakuva-forest bg-sakuva-mint/10"
                          : "border-border bg-card hover:bg-muted/40"
                      }`}
                    >
                      <div className="flex items-center justify-between gap-2">
                        <Badge variant={selected ? "default" : "outline"}>
                          {preset.id}
                        </Badge>
                        <span className="text-xs font-medium text-muted-foreground">
                          {preset.durationDays} hari
                        </span>
                      </div>
                      <span className="text-sm font-semibold text-sakuva-dark">
                        {preset.title}
                      </span>
                      <span className="text-xs leading-relaxed text-muted-foreground">
                        {preset.shortSummary}
                      </span>
                    </button>
                  );
                })}
              </div>

              {showCustomBuilder ? (
                <div
                  data-testid="scenario-lab-custom-builder"
                  className="flex flex-col gap-4 rounded-xl border border-sakuva-forest/30 bg-muted/20 p-4"
                >
                  <h2 className="text-sm font-semibold text-sakuva-dark">
                    Parameter Skenario Kustom (Hipotetis · Sementara)
                  </h2>
                  <div className="grid gap-3 sm:grid-cols-2">
                    <div className="flex flex-col gap-1">
                      <Label htmlFor="custom-title">Nama Skenario</Label>
                      <Input
                        id="custom-title"
                        value={customTitle}
                        onChange={(e) => setCustomTitle(e.target.value)}
                        className="min-h-11"
                      />
                    </div>
                    <div className="flex flex-col gap-1">
                      <Label htmlFor="custom-duration">Durasi (hari)</Label>
                      <Input
                        id="custom-duration"
                        inputMode="numeric"
                        value={customDuration}
                        onChange={(e) => setCustomDuration(e.target.value)}
                        className="min-h-11"
                      />
                      {customErrors.durationDays ? (
                        <p className="text-xs text-destructive" role="alert">
                          {customErrors.durationDays}
                        </p>
                      ) : null}
                    </div>
                    <div className="flex flex-col gap-1">
                      <Label htmlFor="custom-funds">Modal Awal (Rp)</Label>
                      <Input
                        id="custom-funds"
                        inputMode="numeric"
                        value={customInitialFunds}
                        onChange={(e) => setCustomInitialFunds(e.target.value)}
                        className="min-h-11"
                      />
                      {customErrors.initialFunds ? (
                        <p className="text-xs text-destructive" role="alert">
                          {customErrors.initialFunds}
                        </p>
                      ) : null}
                    </div>
                    <div className="flex flex-col gap-1">
                      <Label htmlFor="custom-event-amount">
                        Biaya Tak Terduga Wajib (Rp)
                      </Label>
                      <Input
                        id="custom-event-amount"
                        inputMode="numeric"
                        value={customEventAmount}
                        onChange={(e) => setCustomEventAmount(e.target.value)}
                        className="min-h-11"
                      />
                      {customErrors.mandatoryEventAmount ? (
                        <p className="text-xs text-destructive" role="alert">
                          {customErrors.mandatoryEventAmount}
                        </p>
                      ) : null}
                    </div>
                    <div className="flex flex-col gap-1">
                      <Label htmlFor="custom-event-title">
                        Nama Kejadian Wajib
                      </Label>
                      <Input
                        id="custom-event-title"
                        value={customEventTitle}
                        onChange={(e) => setCustomEventTitle(e.target.value)}
                        className="min-h-11"
                      />
                    </div>
                    <div className="flex flex-col gap-1">
                      <Label htmlFor="custom-savings-target">
                        Niat Tabungan Opsional (Rp, kosongkan jika tidak ada)
                      </Label>
                      <Input
                        id="custom-savings-target"
                        inputMode="numeric"
                        value={customSavingsTarget}
                        onChange={(e) => setCustomSavingsTarget(e.target.value)}
                        className="min-h-11"
                      />
                      {customErrors.savingsGoalTarget ? (
                        <p className="text-xs text-destructive" role="alert">
                          {customErrors.savingsGoalTarget}
                        </p>
                      ) : null}
                    </div>
                  </div>

                  <label className="flex min-h-11 cursor-pointer items-center gap-2 text-sm text-sakuva-dark">
                    <input
                      type="checkbox"
                      checked={customIncludeOptional}
                      onChange={(e) =>
                        setCustomIncludeOptional(e.target.checked)
                      }
                      className="h-4 w-4 accent-sakuva-forest"
                    />
                    Sertakan pilihan pengeluaran opsional (seperti SL-02)
                  </label>

                  {customIncludeOptional ? (
                    <div className="grid gap-3 sm:grid-cols-2">
                      <div className="flex flex-col gap-1">
                        <Label htmlFor="custom-optional-title">
                          Nama Pilihan Opsional
                        </Label>
                        <Input
                          id="custom-optional-title"
                          value={customOptionalTitle}
                          onChange={(e) =>
                            setCustomOptionalTitle(e.target.value)
                          }
                          className="min-h-11"
                        />
                      </div>
                      <div className="flex flex-col gap-1">
                        <Label htmlFor="custom-optional-amount">
                          Nominal Pilihan Opsional (Rp)
                        </Label>
                        <Input
                          id="custom-optional-amount"
                          inputMode="numeric"
                          value={customOptionalAmount}
                          onChange={(e) =>
                            setCustomOptionalAmount(e.target.value)
                          }
                          className="min-h-11"
                        />
                        {customErrors.optionalDecisionAmount ? (
                          <p className="text-xs text-destructive" role="alert">
                            {customErrors.optionalDecisionAmount}
                          </p>
                        ) : null}
                      </div>
                    </div>
                  ) : null}

                  <div className="flex flex-wrap gap-2">
                    <Button
                      type="button"
                      onClick={handleApplyCustomScenario}
                      className="min-h-11"
                    >
                      Terapkan Skenario Kustom
                    </Button>
                  </div>
                </div>
              ) : null}
            </CardContent>
          </Card>

          <Card>
            <CardHeader className="pb-3">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <CardTitle className="text-base text-sakuva-dark">
                  {scenario.id} · {scenario.title}
                </CardTitle>
                <Badge variant="secondary">
                  Modal {formatRupiah(scenario.initialFunds)} ·{" "}
                  {scenario.durationDays} hari
                </Badge>
              </div>
            </CardHeader>
            <CardContent className="flex flex-col gap-4">
              <p className="text-sm leading-relaxed text-muted-foreground">
                {scenario.contextNote}
              </p>
              {scenario.savingsGoalTarget ? (
                <p className="rounded-lg border border-sakuva-forest/20 bg-sakuva-mint/10 px-3 py-2 text-xs text-sakuva-dark">
                  Niat tabungan awal:{" "}
                  <strong>{formatRupiah(scenario.savingsGoalTarget)}</strong>{" "}
                  (bersifat fleksibel, bukan target lulus/gagal).
                </p>
              ) : null}
              <div className="flex justify-end">
                <Button
                  type="button"
                  onClick={() => setStep("allocation")}
                  className="min-h-11"
                >
                  Mulai Rencana Alokasi
                  <ArrowRight className="h-4 w-4" aria-hidden="true" />
                </Button>
              </div>
            </CardContent>
          </Card>
        </section>
      ) : null}

      {step === "allocation" ? (
        <Card>
          <CardHeader className="pb-3">
            <div className="flex flex-wrap items-center justify-between gap-2">
              <CardTitle className="text-base text-sakuva-dark">
                Langkah 2: Susun Rencana Alokasi Awal
              </CardTitle>
              <Button
                type="button"
                variant="outline"
                onClick={applyNeutralExample}
                className="min-h-11"
              >
                {NEUTRAL_EXAMPLE_BUTTON_LABEL}
              </Button>
            </div>
          </CardHeader>
          <CardContent className="flex flex-col gap-4">
            <p className="text-xs leading-relaxed text-muted-foreground">
              Semua pos dimulai dari Rp0 agar kamu bebas menentukan prioritasmu
              sendiri. Total alokasi awal tidak boleh melebihi modal{" "}
              {formatRupiah(scenario.initialFunds)}.
            </p>

            {initialFieldErrors._total ? (
              <Alert variant="destructive">
                <AlertTriangle className="h-4 w-4" aria-hidden="true" />
                <AlertTitle>Total Alokasi Melebihi Modal</AlertTitle>
                <AlertDescription>{initialFieldErrors._total}</AlertDescription>
              </Alert>
            ) : null}

            <div className="flex flex-col gap-3">
              {scenario.categories.map((cat) => {
                const err = initialFieldErrors[cat.id];
                return (
                  <div
                    key={cat.id}
                    className="flex flex-col gap-2 rounded-xl border border-border p-4"
                  >
                    <div className="flex flex-wrap items-center justify-between gap-2">
                      <div>
                        <Label
                          htmlFor={`init-${cat.id}`}
                          className="text-sm font-semibold text-sakuva-dark"
                        >
                          {cat.label}
                        </Label>
                        <p className="text-xs text-muted-foreground">
                          {cat.helperHint}
                        </p>
                      </div>
                      <Badge variant="outline">
                        {scenarioRoleLabel(cat.role)}
                      </Badge>
                    </div>
                    <div className="flex flex-wrap items-center gap-2">
                      <Button
                        type="button"
                        variant="outline"
                        onClick={() =>
                          stepInitialAllocation(
                            cat.id,
                            -SCENARIO_QUICK_STEP_RUPIAH,
                          )
                        }
                        className="min-h-11"
                      >
                        -Rp25.000
                      </Button>
                      <Input
                        id={`init-${cat.id}`}
                        inputMode="numeric"
                        value={initialRaw[cat.id] ?? "0"}
                        onChange={(e) => updateInitial(cat.id, e.target.value)}
                        aria-invalid={Boolean(err)}
                        className="min-h-11 max-w-[200px]"
                      />
                      <Button
                        type="button"
                        variant="outline"
                        onClick={() =>
                          stepInitialAllocation(
                            cat.id,
                            SCENARIO_QUICK_STEP_RUPIAH,
                          )
                        }
                        className="min-h-11"
                      >
                        +Rp25.000
                      </Button>
                    </div>
                    {err ? (
                      <p className="text-xs text-destructive" role="alert">
                        {err}
                      </p>
                    ) : null}
                  </div>
                );
              })}
            </div>

            <div className="flex flex-wrap items-center justify-between gap-2 pt-2">
              <Button
                type="button"
                variant="outline"
                onClick={() => setStep("intro")}
                className="min-h-11"
              >
                <ArrowLeft className="h-4 w-4" aria-hidden="true" />
                Kembali
              </Button>
              <Button
                type="button"
                disabled={!output.initialValid}
                onClick={proceedFromAllocation}
                className="min-h-11"
              >
                Lanjut ke Kejadian Tak Terduga
                <ArrowRight className="h-4 w-4" aria-hidden="true" />
              </Button>
            </div>
          </CardContent>
        </Card>
      ) : null}

      {step === "event" && output.result ? (
        <Card>
          <CardHeader className="pb-3">
            <CardTitle className="text-base text-sakuva-dark">
              Langkah 3: Kejadian Tak Terduga Muncul
            </CardTitle>
          </CardHeader>
          <CardContent className="flex flex-col gap-4">
            <div className="rounded-xl border border-sakuva-amber/40 bg-sakuva-amber/10 p-4">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <h2 className="text-sm font-semibold text-sakuva-dark">
                  {scenario.mandatoryEvent.title}
                </h2>
                <Badge variant="accent">
                  Biaya Wajib {formatRupiah(scenario.mandatoryEvent.amount)}
                </Badge>
              </div>
              <p className="mt-1.5 text-sm text-sakuva-dark/90">
                {scenario.mandatoryEvent.description}
              </p>
            </div>

            {scenario.optionalDecision ? (
              <div className="rounded-xl border border-border bg-muted/30 p-4">
                <div className="flex flex-wrap items-center justify-between gap-2">
                  <h3 className="text-sm font-semibold text-sakuva-dark">
                    {scenario.optionalDecision.title}
                  </h3>
                  <Badge variant="outline">
                    Pilihan Opsional{" "}
                    {formatRupiah(scenario.optionalDecision.amount)}
                  </Badge>
                </div>
                <p className="mt-1.5 text-sm text-muted-foreground">
                  {scenario.optionalDecision.description}
                </p>
              </div>
            ) : null}

            <p
              data-testid="scenario-lab-step3-impact"
              className="rounded-lg border border-border bg-card p-3 text-sm leading-relaxed text-sakuva-dark"
            >
              {step3EventImpactCopy(output.result)}
            </p>

            <div className="flex flex-wrap items-center justify-between gap-2">
              <Button
                type="button"
                variant="outline"
                onClick={() => setStep("allocation")}
                className="min-h-11"
              >
                <ArrowLeft className="h-4 w-4" aria-hidden="true" />
                Ubah Alokasi Awal
              </Button>
              <Button
                type="button"
                onClick={() => setStep("adjustment")}
                className="min-h-11"
              >
                Lanjut ke Penyesuaian
                <ArrowRight className="h-4 w-4" aria-hidden="true" />
              </Button>
            </div>
          </CardContent>
        </Card>
      ) : null}

      {step === "adjustment" ? (
        <Card>
          <CardHeader className="pb-3">
            <div className="flex flex-wrap items-center justify-between gap-2">
              <CardTitle className="text-base text-sakuva-dark">
                Langkah 4: Sesuaikan Rencana Keputusan
              </CardTitle>
              <Button
                type="button"
                variant="outline"
                onClick={resetAdjustmentsToInitial}
                className="min-h-11"
              >
                Reset ke Awal
              </Button>
            </div>
          </CardHeader>
          <CardContent className="flex flex-col gap-4">
            {scenario.optionalDecision ? (
              <div className="flex flex-col gap-2 rounded-xl border border-border bg-muted/20 p-4">
                <span className="text-sm font-semibold text-sakuva-dark">
                  {scenario.optionalDecision.title}
                </span>
                <div className="flex flex-wrap gap-2">
                  <button
                    type="button"
                    aria-pressed={!acceptOptionalDecision}
                    onClick={() => setAcceptOptionalDecision(false)}
                    className={`inline-flex min-h-11 items-center rounded-lg border px-3.5 py-2 text-xs font-semibold ${
                      !acceptOptionalDecision
                        ? "border-sakuva-forest bg-sakuva-forest text-white"
                        : "border-border bg-card text-sakuva-dark"
                    }`}
                  >
                    {scenario.optionalDecision.declineLabel}
                  </button>
                  <button
                    type="button"
                    aria-pressed={acceptOptionalDecision}
                    onClick={() => setAcceptOptionalDecision(true)}
                    className={`inline-flex min-h-11 items-center rounded-lg border px-3.5 py-2 text-xs font-semibold ${
                      acceptOptionalDecision
                        ? "border-sakuva-forest bg-sakuva-forest text-white"
                        : "border-border bg-card text-sakuva-dark"
                    }`}
                  >
                    {scenario.optionalDecision.acceptLabel}
                  </button>
                </div>
              </div>
            ) : null}

            <div className="flex flex-col gap-3">
              {scenario.categories.map((cat) => {
                const err = finalFieldErrors[cat.id];
                return (
                  <div
                    key={cat.id}
                    className="flex flex-col gap-2 rounded-xl border border-border p-4"
                  >
                    <div className="flex flex-wrap items-center justify-between gap-2">
                      <Label
                        htmlFor={`final-${cat.id}`}
                        className="text-sm font-semibold text-sakuva-dark"
                      >
                        {cat.label}
                      </Label>
                      <span className="text-xs text-muted-foreground">
                        Awal: {formatRupiah(
                          parseRupiahInput(initialRaw[cat.id] ?? "0", {
                            allowZero: true,
                            allowNegative: false,
                          }) ?? 0,
                        )}
                      </span>
                    </div>
                    <div className="flex flex-wrap items-center gap-2">
                      <Button
                        type="button"
                        variant="outline"
                        onClick={() =>
                          stepFinalAllocation(
                            cat.id,
                            -SCENARIO_QUICK_STEP_RUPIAH,
                          )
                        }
                        className="min-h-11"
                      >
                        -Rp25.000
                      </Button>
                      <Input
                        id={`final-${cat.id}`}
                        inputMode="numeric"
                        value={finalRaw[cat.id] ?? "0"}
                        onChange={(e) => updateFinal(cat.id, e.target.value)}
                        aria-invalid={Boolean(err)}
                        className="min-h-11 max-w-[200px]"
                      />
                      <Button
                        type="button"
                        variant="outline"
                        onClick={() =>
                          stepFinalAllocation(
                            cat.id,
                            SCENARIO_QUICK_STEP_RUPIAH,
                          )
                        }
                        className="min-h-11"
                      >
                        +Rp25.000
                      </Button>
                    </div>
                    {err ? (
                      <p className="text-xs text-destructive" role="alert">
                        {err}
                      </p>
                    ) : null}
                  </div>
                );
              })}
            </div>

            <div className="flex flex-wrap items-center justify-between gap-2 pt-2">
              <Button
                type="button"
                variant="outline"
                onClick={() => setStep("event")}
                className="min-h-11"
              >
                <ArrowLeft className="h-4 w-4" aria-hidden="true" />
                Kembali ke Kejadian
              </Button>
              <Button
                type="button"
                disabled={!output.isValid}
                onClick={() => setStep("comparison")}
                className="min-h-11"
              >
                Lihat Perbandingan
                <ArrowRight className="h-4 w-4" aria-hidden="true" />
              </Button>
            </div>
          </CardContent>
        </Card>
      ) : null}

      {step === "comparison" && output.result ? (
        <section className="flex flex-col gap-5">
          <Card>
            <CardHeader className="pb-3">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <CardTitle className="text-base text-sakuva-dark">
                  Langkah 5: Perbandingan Sebelum & Sesudah
                </CardTitle>
                <Button
                  type="button"
                  variant="outline"
                  onClick={handleSaveSnapshot}
                  className="min-h-11"
                >
                  <BookmarkPlus className="h-4 w-4" aria-hidden="true" />
                  Simpan ke Perbandingan
                </Button>
              </div>
            </CardHeader>
            <CardContent className="flex flex-col gap-4">
              {output.result.hasShortfall ? (
                <Alert variant="destructive">
                  <AlertTriangle className="h-4 w-4" aria-hidden="true" />
                  <AlertTitle>
                    Kekurangan Dana Simulasi:{" "}
                    {formatRupiah(output.result.shortfall)}
                  </AlertTitle>
                  <AlertDescription>
                    {shortfallExplanationCopy(output.result)}
                  </AlertDescription>
                </Alert>
              ) : null}

              <dl className="grid gap-3 sm:grid-cols-4">
                <div className="rounded-lg border border-border bg-muted/30 p-3">
                  <dt className="text-xs text-muted-foreground">Modal</dt>
                  <dd className="text-sm font-bold text-sakuva-dark">
                    {formatRupiah(output.result.initialFunds)}
                  </dd>
                </div>
                <div className="rounded-lg border border-border bg-muted/30 p-3">
                  <dt className="text-xs text-muted-foreground">
                    Rencana Alokasi Akhir
                  </dt>
                  <dd className="text-sm font-bold text-sakuva-dark">
                    {formatRupiah(output.result.finalAllocatedTotal)}
                  </dd>
                </div>
                <div className="rounded-lg border border-border bg-muted/30 p-3">
                  <dt className="text-xs text-muted-foreground">
                    Pengeluaran Simulasi (E+O)
                  </dt>
                  <dd className="text-sm font-bold text-sakuva-dark">
                    {formatRupiah(output.result.totalCommittedOutflows)}
                  </dd>
                </div>
                <div className="rounded-lg border border-border bg-muted/30 p-3">
                  <dt className="text-xs text-muted-foreground">
                    {output.result.hasShortfall ? "Kekurangan (D)" : "Sisa Bebas (U')"}
                  </dt>
                  <dd className="text-sm font-bold text-sakuva-forest">
                    {formatRupiah(
                      output.result.hasShortfall
                        ? output.result.shortfall
                        : output.result.finalUnallocated,
                    )}
                  </dd>
                </div>
              </dl>

              {scenario.optionalDecision ? (
                <p className="rounded-lg border border-border bg-muted/20 p-3 text-xs leading-relaxed text-sakuva-dark">
                  {optionalDecisionSummaryCopy(scenario, output.result)}
                </p>
              ) : null}

              {output.result.savingsGoalTarget !== null ? (
                <p className="rounded-lg border border-sakuva-forest/20 bg-sakuva-mint/10 p-3 text-xs leading-relaxed text-sakuva-dark">
                  {savingsIntentSummaryCopy(output.result)}
                </p>
              ) : null}

              <div className="flex flex-col gap-2">
                <h3 className="text-sm font-semibold text-sakuva-dark">
                  Ringkasan Peran Pos (Awal → Akhir)
                </h3>
                <div className="grid gap-2 sm:grid-cols-3 text-xs">
                  <div className="rounded-lg border border-border p-3">
                    <div className="text-muted-foreground">Kebutuhan Pokok</div>
                    <div className="mt-1 font-semibold text-sakuva-dark">
                      {formatRupiah(output.result.initialRoleTotals.essential)}{" "}
                      → {formatRupiah(output.result.finalRoleTotals.essential)}
                    </div>
                  </div>
                  <div className="rounded-lg border border-border p-3">
                    <div className="text-muted-foreground">Pos Fleksibel</div>
                    <div className="mt-1 font-semibold text-sakuva-dark">
                      {formatRupiah(output.result.initialRoleTotals.flexible)}{" "}
                      → {formatRupiah(output.result.finalRoleTotals.flexible)}
                    </div>
                  </div>
                  <div className="rounded-lg border border-border p-3">
                    <div className="text-muted-foreground">
                      Tabungan / Cadangan
                    </div>
                    <div className="mt-1 font-semibold text-sakuva-dark">
                      {formatRupiah(output.result.initialRoleTotals.savings)} →{" "}
                      {formatRupiah(output.result.finalRoleTotals.savings)}
                    </div>
                  </div>
                </div>
              </div>

              <div className="flex flex-col gap-2">
                <h3 className="text-sm font-semibold text-sakuva-dark">
                  Rincian Per Pos
                </h3>
                <div className="flex flex-col gap-2">
                  {output.result.categoryComparisons.map((row) => (
                    <div
                      key={row.category.id}
                      className="flex flex-wrap items-center justify-between gap-2 rounded-lg border border-border px-3 py-2.5 text-xs"
                    >
                      <span className="font-semibold text-sakuva-dark">
                        {row.category.label}
                      </span>
                      <span className="text-muted-foreground">
                        {formatRupiah(row.initialAmount)} →{" "}
                        <strong className="text-sakuva-dark">
                          {formatRupiah(row.finalAmount)}
                        </strong>{" "}
                        ({formatRupiah(row.delta, { showPlus: true })})
                      </span>
                    </div>
                  ))}
                </div>
              </div>

              <details className="rounded-lg border border-border p-3">
                <summary className="cursor-pointer text-xs font-semibold text-sakuva-dark">
                  Penjelasan Transparansi Perhitungan
                </summary>
                <ul className="mt-2 flex flex-col gap-1 text-xs text-muted-foreground">
                  {buildScenarioDisclosureLines(scenario, output.result).map(
                    (line) => (
                      <li key={line}>• {line}</li>
                    ),
                  )}
                </ul>
              </details>

              <div className="flex flex-wrap items-center justify-between gap-2 pt-2">
                <Button
                  type="button"
                  variant="outline"
                  onClick={() => setStep("adjustment")}
                  className="min-h-11"
                >
                  Coba Variasi Keputusan Lain
                </Button>
                <Button
                  type="button"
                  onClick={() => setStep("reflection")}
                  className="min-h-11"
                >
                  Lanjut ke Refleksi Mandiri
                  <ArrowRight className="h-4 w-4" aria-hidden="true" />
                </Button>
              </div>
            </CardContent>
          </Card>

          {savedSnapshots.length > 0 ? (
            <Card data-testid="scenario-lab-multi-comparison">
              <CardHeader className="pb-3">
                <div className="flex flex-wrap items-center justify-between gap-2">
                  <CardTitle className="text-base text-sakuva-dark">
                    Perbandingan Antar Skenario / Variasi (Sementara di Memori)
                  </CardTitle>
                  <Button
                    type="button"
                    variant="outline"
                    size="sm"
                    onClick={() => setSavedSnapshots([])}
                    className="min-h-11"
                  >
                    <Trash2 className="h-4 w-4" aria-hidden="true" />
                    Kosongkan
                  </Button>
                </div>
              </CardHeader>
              <CardContent>
                <div className="overflow-x-auto">
                  <table className="w-full text-left text-xs">
                    <thead>
                      <tr className="border-b border-border text-muted-foreground">
                        <th className="py-2 pr-2 font-medium">Variasi</th>
                        <th className="px-2 py-2 font-medium">Modal</th>
                        <th className="px-2 py-2 font-medium">Pengeluaran</th>
                        <th className="px-2 py-2 font-medium">Pokok</th>
                        <th className="px-2 py-2 font-medium">Fleksibel</th>
                        <th className="px-2 py-2 font-medium">Tabungan</th>
                        <th className="px-2 py-2 font-medium">Sisa / Kurang</th>
                        <th className="py-2 pl-2 font-medium">Aksi</th>
                      </tr>
                    </thead>
                    <tbody className="divide-y divide-border">
                      {savedSnapshots.map((snap) => (
                        <tr key={snap.snapshotId}>
                          <td className="py-2 pr-2 font-semibold text-sakuva-dark">
                            {snap.label}
                          </td>
                          <td className="px-2 py-2">
                            {formatRupiah(snap.result.initialFunds)}
                          </td>
                          <td className="px-2 py-2">
                            {formatRupiah(snap.result.totalCommittedOutflows)}
                          </td>
                          <td className="px-2 py-2">
                            {formatRupiah(snap.result.finalRoleTotals.essential)}
                          </td>
                          <td className="px-2 py-2">
                            {formatRupiah(snap.result.finalRoleTotals.flexible)}
                          </td>
                          <td className="px-2 py-2">
                            {formatRupiah(snap.result.finalRoleTotals.savings)}
                          </td>
                          <td className="px-2 py-2 font-semibold">
                            {snap.result.hasShortfall
                              ? `Kurang ${formatRupiah(snap.result.shortfall)}`
                              : `Sisa ${formatRupiah(snap.result.finalUnallocated)}`}
                          </td>
                          <td className="py-2 pl-2">
                            <button
                              type="button"
                              onClick={() => removeSnapshot(snap.snapshotId)}
                              className="inline-flex min-h-11 items-center rounded-md px-2 text-xs font-medium text-muted-foreground hover:text-destructive"
                            >
                              Hapus
                            </button>
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              </CardContent>
            </Card>
          ) : null}
        </section>
      ) : null}

      {step === "reflection" ? (
        <Card data-testid="scenario-lab-reflection-card">
          <CardHeader className="pb-3">
            <CardTitle className="text-base text-sakuva-dark">
              Langkah 6: Refleksi Mandiri (Baca-Saja · Tanpa Penilaian)
            </CardTitle>
          </CardHeader>
          <CardContent className="flex flex-col gap-4">
            <p className="text-xs leading-relaxed text-muted-foreground">
              Gunakan pertanyaan berikut sebagai bahan refleksi pribadi. Tidak
              ada jawaban benar/salah, tidak ada kuis, dan tidak ada data yang
              dikirim ke server.
            </p>
            <ol className="flex list-decimal flex-col gap-3 pl-5 text-sm leading-relaxed text-sakuva-dark">
              {scenario.reflectionPrompts.map((prompt) => (
                <li key={prompt}>{prompt}</li>
              ))}
            </ol>
            <div className="flex flex-wrap items-center justify-between gap-2 pt-2">
              <Button
                type="button"
                variant="outline"
                onClick={() => setStep("comparison")}
                className="min-h-11"
              >
                <ArrowLeft className="h-4 w-4" aria-hidden="true" />
                Kembali ke Perbandingan
              </Button>
              <Button
                type="button"
                onClick={() => selectScenario(scenario)}
                className="min-h-11"
              >
                Selesai & Pilih Skenario Lain
              </Button>
            </div>
          </CardContent>
        </Card>
      ) : null}
    </main>
  );
}
