"use client";

import { useMemo, useState } from "react";
import Link from "next/link";
import {
  AlertTriangle,
  ArrowRight,
  Calculator,
  Info,
  RotateCcw,
  SlidersHorizontal,
} from "lucide-react";

import type { Period } from "../../schemas/financial";
import { formatRupiah, parseRupiahInput } from "../../lib/format/rupiah";
import {
  canUseActualStartingBalance,
  runWhatIfSimulation,
  type ActualFinancialSnapshot,
  type WhatIfMode,
  type WhatIfPeriodUnit,
} from "../../lib/portal/what-if-engine";
import {
  buildWhatIfDisclosureLines,
  formatPurchaseShareExplanation,
  formatPurchaseShareValue,
  formatSavingsAllocationExplanation,
  formatTargetEstimateText,
  whatIfModeLabel,
  whatIfUnitLabel,
} from "../../lib/portal/what-if-presenter";
import { Alert, AlertDescription, AlertTitle } from "../ui/alert";
import { Badge } from "../ui/badge";
import { Button } from "../ui/button";
import { Card, CardContent, CardHeader, CardTitle } from "../ui/card";
import { Input } from "../ui/input";
import { Label } from "../ui/label";

export type WhatIfWorkspaceProps = {
  periods: Period[];
  selectedPeriod: Period | null;
  actual: ActualFinancialSnapshot;
  loadError: string | null;
};

const DEFAULT_RAW_FIELDS: Record<string, string> = {
  manualStartingBalance: "800000",
  periodicIncome: "0",
  recurringExpense: "300000",
  expenseReduction: "75000",
  plannedPurchase: "250000",
  unexpectedExpense: "0",
  currentSavings: "300000",
  savingsTarget: "1200000",
  baseSavingsContribution: "150000",
};

const MODES: readonly WhatIfMode[] = [
  "purchase",
  "target",
  "reduction",
  "combined",
] as const;

function parseFieldValue(
  rawFields: Record<string, string>,
  key: string,
  label: string,
  active: boolean,
  parseErrors: Record<string, string>,
): number {
  if (!active) {
    return 0;
  }
  const raw = (rawFields[key] ?? "").trim();
  if (!raw) {
    parseErrors[key] = `${label} wajib diisi dengan angka bulat (minimal Rp0).`;
    return 0;
  }
  const parsed = parseRupiahInput(raw, {
    allowZero: true,
    allowNegative: false,
  });
  if (parsed === null) {
    parseErrors[key] =
      `${label} harus berupa integer Rupiah bulat minimal Rp0 (tanpa desimal).`;
    return 0;
  }
  return parsed;
}

export function WhatIfWorkspace({
  periods,
  selectedPeriod,
  actual,
  loadError,
}: WhatIfWorkspaceProps) {
  const canUseActual = canUseActualStartingBalance(actual);
  const [mode, setMode] = useState<WhatIfMode>("purchase");
  const [periodUnit, setPeriodUnit] = useState<WhatIfPeriodUnit>("monthly");
  const [useActualBalance, setUseActualBalance] = useState<boolean>(canUseActual);
  const [allocateReductionToSavings, setAllocateReductionToSavings] =
    useState<boolean>(false);
  const [rawFields, setRawFields] = useState<Record<string, string>>({
    ...DEFAULT_RAW_FIELDS,
  });
  const [rawCategoryCuts, setRawCategoryCuts] = useState<
    Record<string, string>
  >({});

  const effectiveUseActual = useActualBalance && canUseActual;
  const isPurchase = mode === "purchase";
  const isTarget = mode === "target";
  const isReduction = mode === "reduction";
  const isCombined = mode === "combined";

  const showBalance = isPurchase || isReduction || isCombined;
  const showPurchase = isPurchase || isCombined;
  const showReduction = isReduction || isCombined;
  const showTarget = isTarget || isReduction || isCombined;
  const showCombinedExtras = isCombined;

  const { output, combinedErrors } = useMemo(() => {
    const parseErrors: Record<string, string> = {};

    const manualStartingBalance = parseFieldValue(
      rawFields,
      "manualStartingBalance",
      "Saldo simulasi awal",
      !effectiveUseActual && showBalance,
      parseErrors,
    );
    const periodicIncome = parseFieldValue(
      rawFields,
      "periodicIncome",
      "Pemasukan per periode",
      showCombinedExtras,
      parseErrors,
    );
    const recurringExpense = parseFieldValue(
      rawFields,
      "recurringExpense",
      "Pengeluaran rutin",
      showReduction,
      parseErrors,
    );
    const expenseReduction = parseFieldValue(
      rawFields,
      "expenseReduction",
      "Pengurangan pengeluaran",
      showReduction,
      parseErrors,
    );
    const plannedPurchase = parseFieldValue(
      rawFields,
      "plannedPurchase",
      "Nominal pembelian terencana",
      showPurchase,
      parseErrors,
    );
    const unexpectedExpense = parseFieldValue(
      rawFields,
      "unexpectedExpense",
      "Pengeluaran tak terduga",
      showCombinedExtras,
      parseErrors,
    );
    const currentSavings = parseFieldValue(
      rawFields,
      "currentSavings",
      "Tabungan saat ini",
      showTarget,
      parseErrors,
    );
    const savingsTarget = parseFieldValue(
      rawFields,
      "savingsTarget",
      "Target tabungan",
      showTarget,
      parseErrors,
    );
    const baseSavingsContribution = parseFieldValue(
      rawFields,
      "baseSavingsContribution",
      "Kontribusi tabungan rutin",
      showTarget,
      parseErrors,
    );

    const parsedCategoryReductions: Record<string, number> = {};
    for (const cat of actual.categories) {
      const rawCut = (rawCategoryCuts[cat.categoryId] ?? "0").trim();
      const fieldKey = `categoryReduction:${cat.categoryId}`;
      if (!rawCut) {
        parsedCategoryReductions[cat.categoryId] = 0;
        continue;
      }
      const parsedCut = parseRupiahInput(rawCut, {
        allowZero: true,
        allowNegative: false,
      });
      if (parsedCut === null) {
        parseErrors[fieldKey] =
          `Pengurangan ${cat.categoryName} harus berupa integer Rupiah bulat minimal Rp0.`;
        parsedCategoryReductions[cat.categoryId] = 0;
      } else {
        parsedCategoryReductions[cat.categoryId] = parsedCut;
      }
    }

    const engineOut = runWhatIfSimulation(actual, {
      periodUnit,
      useActualBalanceAsStarting: effectiveUseActual,
      manualStartingBalance,
      periodicIncome,
      recurringExpense,
      expenseReduction,
      plannedPurchase,
      unexpectedExpense,
      currentSavings,
      savingsTarget,
      baseSavingsContribution,
      allocateReductionToSavings: showReduction && allocateReductionToSavings,
      categoryReductions: parsedCategoryReductions,
    });

    const mergedErrors: Record<string, string> = {
      ...engineOut.errors,
      ...parseErrors,
    };

    const finalOutput =
      Object.keys(mergedErrors).length === 0
        ? engineOut
        : {
            ...engineOut,
            isValid: false,
            errors: mergedErrors,
            result: null,
          };

    return { output: finalOutput, combinedErrors: mergedErrors };
  }, [
    actual,
    allocateReductionToSavings,
    effectiveUseActual,
    periodUnit,
    rawCategoryCuts,
    rawFields,
    showBalance,
    showCombinedExtras,
    showPurchase,
    showReduction,
    showTarget,
  ]);

  const unit = whatIfUnitLabel(periodUnit);
  const disclosureLines = useMemo(
    () => buildWhatIfDisclosureLines(output),
    [output],
  );

  function updateField(key: string, value: string) {
    setRawFields((prev) => ({ ...prev, [key]: value }));
  }

  function updateCategoryCut(categoryId: string, value: string) {
    setRawCategoryCuts((prev) => ({ ...prev, [categoryId]: value }));
  }

  function applyCategoryTotalToReduction() {
    if (!output.result) {
      return;
    }
    const totalActual = output.result.categoryBreakdown.totalActualExpense;
    const totalCut = output.result.categoryBreakdown.totalCategoryReduction;
    setMode((prev) => (prev === "combined" ? "combined" : "reduction"));
    setRawFields((prev) => ({
      ...prev,
      recurringExpense: String(totalActual),
      expenseReduction: String(totalCut),
    }));
  }

  function handleReset() {
    setRawFields({ ...DEFAULT_RAW_FIELDS });
    setRawCategoryCuts({});
    setPeriodUnit("monthly");
    setAllocateReductionToSavings(false);
    setUseActualBalance(canUseActual);
  }

  const renderRupiahField = (params: {
    fieldKey: string;
    label: string;
    helperText: string;
    quickValues: readonly number[];
  }) => {
    const errorText = combinedErrors[params.fieldKey];
    const inputId = `what-if-input-${params.fieldKey}`;
    return (
      <div className="flex flex-col gap-2" key={params.fieldKey}>
        <Label htmlFor={inputId}>{params.label}</Label>
        <div className="relative">
          <span className="pointer-events-none absolute left-3 top-1/2 -translate-y-1/2 text-xs font-medium text-muted-foreground">
            Rp
          </span>
          <Input
            id={inputId}
            inputMode="numeric"
            value={rawFields[params.fieldKey] ?? ""}
            onChange={(e) => updateField(params.fieldKey, e.target.value)}
            aria-invalid={Boolean(errorText)}
            className="min-h-11 pl-9"
          />
        </div>
        <p className="text-xs text-muted-foreground">{params.helperText}</p>
        {errorText ? (
          <p className="text-xs font-medium text-destructive" role="alert">
            {errorText}
          </p>
        ) : null}
        {params.quickValues.length > 0 ? (
          <div className="flex flex-wrap gap-2">
            {params.quickValues.map((amt) => (
              <button
                key={`${params.fieldKey}-${amt}`}
                type="button"
                onClick={() => updateField(params.fieldKey, String(amt))}
                className="inline-flex min-h-11 items-center rounded-lg border border-border bg-muted/40 px-3 py-1.5 text-xs font-medium text-sakuva-dark transition-colors hover:bg-sakuva-mint/15"
              >
                {formatRupiah(amt)}
              </button>
            ))}
          </div>
        ) : null}
      </div>
    );
  };

  return (
    <main className="mx-auto flex w-full max-w-5xl flex-col gap-6 pb-8">
      <header className="flex flex-wrap items-start justify-between gap-4">
        <div className="flex flex-col gap-1.5">
          <div className="flex flex-wrap items-center gap-2">
            <h1 className="text-2xl font-bold tracking-tight text-sakuva-dark">
              What If?
            </h1>
            <Badge variant="outline">Simulasi Hipotetis · Estimasi</Badge>
          </div>
          <p className="text-sm text-muted-foreground">
            Uji dampak keputusan pembelian, penghematan pengeluaran, dan target
            tabungan dalam integer Rupiah tanpa mengubah catatan aktualmu.
          </p>
        </div>

        <div className="flex flex-wrap items-center gap-2">
          <Button
            type="button"
            variant="outline"
            onClick={handleReset}
            className="min-h-11"
          >
            <RotateCcw className="h-4 w-4" aria-hidden="true" />
            Reset Asumsi
          </Button>
          <Link
            href="/scenario-lab"
            prefetch={false}
            className="inline-flex min-h-11 items-center gap-1.5 rounded-lg border border-sakuva-forest/30 bg-card px-3.5 py-2 text-sm font-medium text-sakuva-forest no-underline transition-colors hover:bg-sakuva-mint/15"
          >
            Buka Scenario Lab
            <ArrowRight className="h-4 w-4" aria-hidden="true" />
          </Link>
        </div>
      </header>

      <Alert
        role="region"
        aria-label="Keterangan Simulasi Hipotetis"
        className="border-sakuva-forest/25 bg-sakuva-mint/10"
      >
        <Info className="h-4 w-4 text-sakuva-forest" aria-hidden="true" />
        <AlertTitle className="text-sakuva-dark">
          Simulasi Hipotetis — Tidak Mengubah Data Aktual
        </AlertTitle>
        <AlertDescription className="text-xs leading-relaxed text-sakuva-dark/90">
          Seluruh perhitungan bersifat estimasi lokal berbasis integer Rupiah.
          Tidak ada transaksi, anggaran, atau saldo aktual yang ditulis ke
          database SAKUVA.
        </AlertDescription>
      </Alert>

      {loadError ? (
        <Alert variant="destructive">
          <AlertTriangle className="h-4 w-4" aria-hidden="true" />
          <AlertTitle>Data Aktual Belum Dapat Dimuat</AlertTitle>
          <AlertDescription>{loadError}</AlertDescription>
        </Alert>
      ) : null}

      <section className="grid gap-4 md:grid-cols-2">
        <Card>
          <CardHeader className="pb-3">
            <div className="flex flex-wrap items-center justify-between gap-2">
              <CardTitle className="text-base text-sakuva-dark">
                Data Aktual (Baca-Saja)
              </CardTitle>
              <Badge variant={canUseActual ? "secondary" : "outline"}>
                {actual.availability === "loaded"
                  ? `Tracking: ${actual.trackingStatus ?? "UNKNOWN"}`
                  : actual.availability === "noActivePeriod"
                    ? "Belum Ada Periode"
                    : "API Tidak Tersedia"}
              </Badge>
            </div>
          </CardHeader>
          <CardContent className="flex flex-col gap-3">
            {periods.length > 0 ? (
              <form method="get" action="/what-if" className="flex flex-wrap items-end gap-2">
                <div className="flex min-w-[200px] flex-1 flex-col gap-1">
                  <Label htmlFor="what-if-period-select" className="text-xs">
                    Periode Acuan (Baca-Saja)
                  </Label>
                  <select
                    id="what-if-period-select"
                    name="period_id"
                    defaultValue={selectedPeriod?.id ?? ""}
                    className="min-h-11 rounded-lg border border-input bg-background px-3 py-2 text-sm text-foreground"
                  >
                    {periods.map((period) => (
                      <option key={period.id} value={period.id}>
                        {period.name} ({period.status})
                      </option>
                    ))}
                  </select>
                </div>
                <Button type="submit" variant="outline" className="min-h-11">
                  Muat Periode
                </Button>
              </form>
            ) : null}

            {actual.availability === "loaded" && actual.availableBalance !== null ? (
              <dl className="grid grid-cols-1 gap-2 rounded-lg border border-border bg-muted/30 p-3 text-sm sm:grid-cols-3">
                <div>
                  <dt className="text-xs text-muted-foreground">Saldo Tersedia</dt>
                  <dd className="font-semibold text-sakuva-dark">
                    {formatRupiah(actual.availableBalance)}
                  </dd>
                </div>
                <div>
                  <dt className="text-xs text-muted-foreground">Total Pemasukan</dt>
                  <dd className="font-semibold text-sakuva-dark">
                    {actual.totalIncome !== null
                      ? formatRupiah(actual.totalIncome)
                      : "—"}
                  </dd>
                </div>
                <div>
                  <dt className="text-xs text-muted-foreground">Total Pengeluaran</dt>
                  <dd className="font-semibold text-sakuva-dark">
                    {actual.totalExpense !== null
                      ? formatRupiah(actual.totalExpense)
                      : "—"}
                  </dd>
                </div>
              </dl>
            ) : (
              <p className="text-xs leading-relaxed text-muted-foreground">
                Data aktual belum tersedia sebagai acuan saldo otomatis. Kamu
                tetap dapat menjalankan simulasi dengan Asumsi Pengguna secara
                eksplisit.
              </p>
            )}

            {output.notices.length > 0 ? (
              <ul className="flex flex-col gap-1.5 text-xs text-sakuva-dark/90">
                {output.notices.map((notice) => (
                  <li
                    key={notice.code}
                    className="rounded-md border border-sakuva-amber/40 bg-sakuva-amber/10 px-3 py-2"
                  >
                    {notice.message}
                  </li>
                ))}
              </ul>
            ) : null}
          </CardContent>
        </Card>

        <Card>
          <CardHeader className="pb-3">
            <CardTitle className="flex items-center gap-2 text-base text-sakuva-dark">
              <SlidersHorizontal className="h-4 w-4 text-sakuva-forest" aria-hidden="true" />
              Mode & Satuan Simulasi
            </CardTitle>
          </CardHeader>
          <CardContent className="flex flex-col gap-4">
            <div className="flex flex-col gap-2">
              <span className="text-xs font-medium text-muted-foreground">
                Pilih Fokus Simulasi
              </span>
              <div className="flex flex-wrap gap-2" role="group" aria-label="Mode simulasi What If">
                {MODES.map((m) => (
                  <button
                    key={m}
                    type="button"
                    aria-pressed={mode === m}
                    onClick={() => setMode(m)}
                    className={`inline-flex min-h-11 items-center rounded-lg border px-3.5 py-2 text-xs font-semibold transition-colors ${
                      mode === m
                        ? "border-sakuva-forest bg-sakuva-forest text-white"
                        : "border-border bg-card text-sakuva-dark hover:bg-muted"
                    }`}
                  >
                    {whatIfModeLabel(m)}
                  </button>
                ))}
              </div>
            </div>

            <div className="flex flex-col gap-2">
              <span className="text-xs font-medium text-muted-foreground">
                Satuan Periode
              </span>
              <div className="flex flex-wrap gap-2" role="group" aria-label="Satuan periode What If">
                {(["monthly", "weekly"] as const).map((u) => (
                  <button
                    key={u}
                    type="button"
                    aria-pressed={periodUnit === u}
                    onClick={() => setPeriodUnit(u)}
                    className={`inline-flex min-h-11 items-center rounded-lg border px-3.5 py-2 text-xs font-semibold transition-colors ${
                      periodUnit === u
                        ? "border-sakuva-forest bg-sakuva-forest text-white"
                        : "border-border bg-card text-sakuva-dark hover:bg-muted"
                    }`}
                  >
                    {u === "monthly" ? "Bulanan" : "Mingguan"}
                  </button>
                ))}
              </div>
            </div>
          </CardContent>
        </Card>
      </section>

      <section className="grid gap-6 lg:grid-cols-12">
        <Card className="lg:col-span-6">
          <CardHeader className="pb-3">
            <CardTitle className="text-base text-sakuva-dark">
              Asumsi Pengguna
            </CardTitle>
          </CardHeader>
          <CardContent className="flex flex-col gap-5">
            {showBalance ? (
              <div className="flex flex-col gap-3 rounded-lg border border-border bg-muted/20 p-3">
                <label className="flex min-h-11 cursor-pointer items-start gap-3">
                  <input
                    type="checkbox"
                    checked={effectiveUseActual}
                    disabled={!canUseActual}
                    onChange={(e) => setUseActualBalance(e.target.checked)}
                    className="mt-1 h-4 w-4 accent-sakuva-forest"
                  />
                  <span className="flex flex-col gap-0.5 text-sm">
                    <span className="font-medium text-sakuva-dark">
                      Gunakan saldo aktual sebagai saldo awal
                    </span>
                    <span className="text-xs text-muted-foreground">
                      {canUseActual
                        ? "Membaca saldo aktual periode terpilih secara baca-saja."
                        : "Dinonaktifkan karena data aktual belum tersedia atau berstatus INCOMPLETE/UNKNOWN (E-01)."}
                    </span>
                  </span>
                </label>

                {!effectiveUseActual
                  ? renderRupiahField({
                      fieldKey: "manualStartingBalance",
                      label: "Saldo Simulasi Awal (Asumsi)",
                      helperText:
                        "Nominal bulat integer Rupiah (mis. Rp800.000).",
                      quickValues: [500_000, 800_000, 1_500_000],
                    })
                  : null}
              </div>
            ) : null}

            {showPurchase
              ? renderRupiahField({
                  fieldKey: "plannedPurchase",
                  label: "Nominal Pembelian Terencana",
                  helperText:
                    "Pembelian hipotetis yang ingin diuji dampaknya.",
                  quickValues: [100_000, 250_000, 400_000],
                })
              : null}

            {showReduction ? (
              <>
                {renderRupiahField({
                  fieldKey: "recurringExpense",
                  label: `Pengeluaran Rutin per ${unit} (Asumsi)`,
                  helperText:
                    "Dasar pengeluaran pos sebelum rencana pengurangan.",
                  quickValues: [200_000, 300_000, 500_000],
                })}
                {renderRupiahField({
                  fieldKey: "expenseReduction",
                  label: `Total Pengurangan Pengeluaran per ${unit}`,
                  helperText:
                    "Tidak boleh melebihi pengeluaran rutin di atas (E-02).",
                  quickValues: [50_000, 75_000, 150_000],
                })}
                <label className="flex min-h-11 cursor-pointer items-start gap-3 rounded-lg border border-border bg-muted/20 p-3">
                  <input
                    type="checkbox"
                    checked={allocateReductionToSavings}
                    onChange={(e) =>
                      setAllocateReductionToSavings(e.target.checked)
                    }
                    className="mt-1 h-4 w-4 accent-sakuva-forest"
                  />
                  <span className="flex flex-col gap-0.5 text-sm">
                    <span className="font-medium text-sakuva-dark">
                      Alokasikan penghematan ini ke kontribusi tabungan
                    </span>
                    <span className="text-xs text-muted-foreground">
                      Aktifkan jika penghematan ingin ditambahkan ke tabungan;
                      jika nonaktif, dana tetap menjadi ruang sisa kas bebas
                      (mencegah penghitungan ganda).
                    </span>
                  </span>
                </label>
              </>
            ) : null}

            {showTarget ? (
              <>
                {renderRupiahField({
                  fieldKey: "savingsTarget",
                  label: "Target Tabungan",
                  helperText: "Isi 0 jika belum ingin mensimulasikan target.",
                  quickValues: [500_000, 1_200_000, 2_000_000],
                })}
                {renderRupiahField({
                  fieldKey: "currentSavings",
                  label: "Tabungan Terkumpul Saat Ini (Asumsi)",
                  helperText: "Dana yang sudah terkumpul untuk target ini.",
                  quickValues: [0, 300_000, 600_000],
                })}
                {renderRupiahField({
                  fieldKey: "baseSavingsContribution",
                  label: `Kontribusi Tabungan Rutin per ${unit}`,
                  helperText:
                    "Kontribusi mandiri di luar penghematan pengeluaran di atas.",
                  quickValues: [0, 100_000, 150_000, 250_000],
                })}
              </>
            ) : null}

            {showCombinedExtras ? (
              <>
                {renderRupiahField({
                  fieldKey: "periodicIncome",
                  label: `Pemasukan / Uang Saku per ${unit} (Asumsi)`,
                  helperText: "Opsional untuk simulasi arus kas periode.",
                  quickValues: [0, 500_000, 1_500_000],
                })}
                {renderRupiahField({
                  fieldKey: "unexpectedExpense",
                  label: "Pengeluaran Tak Terduga (Asumsi)",
                  helperText: "Opsional (mis. Rp75.000 biaya cetak mendadak).",
                  quickValues: [0, 50_000, 75_000],
                })}
              </>
            ) : null}
          </CardContent>
        </Card>

        <div className="flex flex-col gap-5 lg:col-span-6">
          {!output.isValid || !output.result ? (
            <Alert variant="destructive" data-testid="what-if-validation-error">
              <AlertTriangle className="h-4 w-4" aria-hidden="true" />
              <AlertTitle>Periksa Input Simulasi</AlertTitle>
              <AlertDescription>
                Periksa input bertanda merah di sebelah kiri. Engine hanya
                menghitung integer Rupiah bulat yang valid.
              </AlertDescription>
            </Alert>
          ) : (
            <>
              <Card className="border-sakuva-forest/40">
                <CardHeader className="pb-3">
                  <CardTitle className="flex items-center gap-2 text-base text-sakuva-forest">
                    <Calculator className="h-4 w-4" aria-hidden="true" />
                    Hasil Simulasi (Estimasi)
                  </CardTitle>
                </CardHeader>
                <CardContent className="flex flex-col gap-4">
                  {output.result.isDeficit ? (
                    <Alert variant="destructive" data-testid="what-if-deficit-banner">
                      <AlertTriangle className="h-4 w-4" aria-hidden="true" />
                      <AlertTitle>Saldo Simulasi Defisit (Estimasi)</AlertTitle>
                      <AlertDescription>
                        Saldo simulasi defisit sebesar{" "}
                        {formatRupiah(output.result.deficitAmount)} (estimasi).
                        Pertimbangkan menunda pembelian atau menyesuaikan nominal.
                      </AlertDescription>
                    </Alert>
                  ) : null}

                  <dl className="flex flex-col divide-y divide-border text-sm">
                    <div className="flex flex-col gap-1 pb-3">
                      <div className="flex items-baseline justify-between gap-2">
                        <dt className="text-muted-foreground">
                          Sisa Saldo Simulasi
                        </dt>
                        <dd className="text-lg font-bold text-sakuva-dark">
                          {formatRupiah(output.result.remainingBalance)}
                        </dd>
                      </div>
                      <p className="text-xs text-muted-foreground">
                        Dari dana tersedia{" "}
                        {formatRupiah(output.result.availableFunds)} − total
                        pengeluaran{" "}
                        {formatRupiah(output.result.totalSimulatedExpense)}
                      </p>
                    </div>

                    <div className="flex flex-col gap-1 py-3">
                      <div className="flex items-baseline justify-between gap-2">
                        <dt className="text-muted-foreground">
                          Porsi Pembelian terhadap Dana
                        </dt>
                        <dd className="font-semibold text-sakuva-dark">
                          {formatPurchaseShareValue(output.result)}
                        </dd>
                      </div>
                      <p className="text-xs text-muted-foreground">
                        {formatPurchaseShareExplanation(output.result)}
                      </p>
                    </div>

                    <div className="flex flex-col gap-1 py-3">
                      <div className="flex items-baseline justify-between gap-2">
                        <dt className="text-muted-foreground">
                          Kontribusi Tabungan Efektif
                        </dt>
                        <dd className="font-semibold text-sakuva-dark">
                          {formatRupiah(
                            output.result.effectiveSavingsContribution,
                          )}
                          /{unit}
                        </dd>
                      </div>
                      <p className="text-xs text-muted-foreground">
                        {formatSavingsAllocationExplanation(output.result)}
                      </p>
                    </div>

                    {output.result.totalExpenseReduction > 0 ? (
                      <div className="flex flex-col gap-1 py-3">
                        <div className="flex items-baseline justify-between gap-2">
                          <dt className="text-muted-foreground">
                            {output.result.allocatedReductionToSavings > 0
                              ? "Total Pengurangan (Dialokasikan ke Tabungan)"
                              : "Ruang Sisa Kas Bebas (Belum Dialokasikan ke Tabungan)"}
                          </dt>
                          <dd className="font-semibold text-sakuva-forest">
                            {formatRupiah(
                              output.result.allocatedReductionToSavings > 0
                                ? output.result.totalExpenseReduction
                                : output.result.unallocatedExpenseReduction,
                            )}
                            /{unit}
                          </dd>
                        </div>
                        <p className="text-xs text-muted-foreground">
                          {output.result.allocatedReductionToSavings > 0
                            ? `Proyeksi total pengurangan 3 ${unit}: ${formatRupiah(output.result.totalExpenseReduction3Periods)} (termasuk di tabungan efektif, bukan manfaat ganda).`
                            : `Proyeksi ruang sisa kas 3 ${unit}: ${formatRupiah(output.result.unallocatedCashflowHeadroom3Periods)} (terpisah dari tabungan).`}
                        </p>
                      </div>
                    ) : null}

                    <div className="flex flex-col gap-1 pt-3">
                      <div className="flex items-baseline justify-between gap-2">
                        <dt className="text-muted-foreground">
                          Estimasi Waktu Mencapai Target
                        </dt>
                        <dd className="font-semibold text-sakuva-dark">
                          {formatTargetEstimateText(output.result)}
                        </dd>
                      </div>
                      <p className="text-xs text-muted-foreground">
                        {output.result.savingsGap > 0
                          ? `Sisa jarak target: ${formatRupiah(output.result.savingsGap)} · Proyeksi tabungan 3 ${unit}: ${formatRupiah(output.result.projectedSavings3Periods)}`
                          : `Proyeksi tabungan 3 ${unit}: ${formatRupiah(output.result.projectedSavings3Periods)}`}
                      </p>
                    </div>
                  </dl>
                </CardContent>
              </Card>

              <Card>
                <CardHeader className="pb-3">
                  <CardTitle className="text-base text-sakuva-dark">
                    Perbandingan Sebelum vs. Sesudah (Simulasi)
                  </CardTitle>
                </CardHeader>
                <CardContent>
                  <div className="overflow-x-auto">
                    <table className="w-full text-left text-xs">
                      <thead>
                        <tr className="border-b border-border text-muted-foreground">
                          <th className="py-2 pr-2 font-medium">Metrik</th>
                          <th className="px-2 py-2 font-medium">Sebelum</th>
                          <th className="px-2 py-2 font-medium">Sesudah</th>
                          <th className="py-2 pl-2 font-medium">Selisih</th>
                        </tr>
                      </thead>
                      <tbody className="divide-y divide-border">
                        <tr>
                          <td className="py-2 pr-2 font-medium text-sakuva-dark">
                            Total Pengeluaran
                          </td>
                          <td className="px-2 py-2">
                            {formatRupiah(
                              output.result.beforeAfter.baselineExpense,
                            )}
                          </td>
                          <td className="px-2 py-2 font-semibold">
                            {formatRupiah(
                              output.result.beforeAfter.simulatedExpense,
                            )}
                          </td>
                          <td className="py-2 pl-2">
                            {formatRupiah(
                              output.result.beforeAfter.expenseDelta,
                              { showPlus: true },
                            )}
                          </td>
                        </tr>
                        <tr>
                          <td className="py-2 pr-2 font-medium text-sakuva-dark">
                            Sisa Saldo
                          </td>
                          <td className="px-2 py-2">
                            {formatRupiah(
                              output.result.beforeAfter.baselineRemainingBalance,
                            )}
                          </td>
                          <td className="px-2 py-2 font-semibold">
                            {formatRupiah(
                              output.result.beforeAfter
                                .simulatedRemainingBalance,
                            )}
                          </td>
                          <td className="py-2 pl-2">
                            {formatRupiah(
                              output.result.beforeAfter.remainingBalanceDelta,
                              { showPlus: true },
                            )}
                          </td>
                        </tr>
                        <tr>
                          <td className="py-2 pr-2 font-medium text-sakuva-dark">
                            Tabungan / {unit}
                          </td>
                          <td className="px-2 py-2">
                            {formatRupiah(
                              output.result.beforeAfter
                                .baselineSavingsContribution,
                            )}
                          </td>
                          <td className="px-2 py-2 font-semibold">
                            {formatRupiah(
                              output.result.beforeAfter
                                .simulatedSavingsContribution,
                            )}
                          </td>
                          <td className="py-2 pl-2">
                            {formatRupiah(
                              output.result.beforeAfter
                                .savingsContributionDelta,
                              { showPlus: true },
                            )}
                          </td>
                        </tr>
                        <tr>
                          <td className="py-2 pr-2 font-medium text-sakuva-dark">
                            Estimasi Target
                          </td>
                          <td className="px-2 py-2">
                            {output.result.beforeAfter
                              .baselinePeriodsToTarget !== null
                              ? `${output.result.beforeAfter.baselinePeriodsToTarget} ${unit}`
                              : "—"}
                          </td>
                          <td className="px-2 py-2 font-semibold">
                            {output.result.beforeAfter
                              .simulatedPeriodsToTarget !== null
                              ? `${output.result.beforeAfter.simulatedPeriodsToTarget} ${unit}`
                              : "—"}
                          </td>
                          <td className="py-2 pl-2">
                            {output.result.beforeAfter.periodsSaved > 0
                              ? `Lebih cepat ${output.result.beforeAfter.periodsSaved} ${unit}`
                              : "Tetap"}
                          </td>
                        </tr>
                      </tbody>
                    </table>
                  </div>
                </CardContent>
              </Card>
            </>
          )}

          <Card>
            <CardHeader className="pb-3">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <CardTitle className="text-base text-sakuva-dark">
                  Rincian Kategori Pengeluaran (Simulasi)
                </CardTitle>
                <Badge variant="outline">
                  {actual.categories.length} kategori rinci
                </Badge>
              </div>
            </CardHeader>
            <CardContent className="flex flex-col gap-3">
              {actual.categories.length === 0 ? (
                <p className="text-xs leading-relaxed text-muted-foreground">
                  Belum ada rincian pengeluaran per kategori pada periode ini
                  (hari bertipe DAILY_SUMMARY tidak dipecah otomatis menjadi
                  kategori). Kamu tetap dapat menyimulasikan total pengurangan
                  di panel Asumsi Pengguna.
                </p>
              ) : (
                <>
                  <p className="text-xs text-muted-foreground">
                    Atur simulasi pengurangan per kategori (integer Rupiah)
                    untuk melihat perbandingan komposisi pengeluaran sebelum dan
                    sesudah tanpa mengubah transaksi aktual.
                  </p>
                  <div className="flex flex-col gap-3">
                    {actual.categories.map((cat) => {
                      const errKey = `categoryReduction:${cat.categoryId}`;
                      const err = combinedErrors[errKey];
                      const breakdownItem =
                        output.result?.categoryBreakdown.items.find(
                          (item) => item.categoryId === cat.categoryId,
                        );
                      return (
                        <div
                          key={cat.categoryId}
                          className="flex flex-col gap-2 rounded-lg border border-border p-3"
                        >
                          <div className="flex flex-wrap items-center justify-between gap-2 text-sm">
                            <span className="font-semibold text-sakuva-dark">
                              {cat.categoryName}
                            </span>
                            <span className="text-xs text-muted-foreground">
                              Aktual: {formatRupiah(cat.actualAmount)} (
                              {breakdownItem?.actualSharePct ??
                                Math.round(cat.sharePercentage)}
                              %)
                            </span>
                          </div>
                          <div className="flex flex-wrap items-center gap-3">
                            <Label
                              htmlFor={`cat-cut-${cat.categoryId}`}
                              className="text-xs text-muted-foreground"
                            >
                              Simulasi Kurangi (Rp)
                            </Label>
                            <Input
                              id={`cat-cut-${cat.categoryId}`}
                              inputMode="numeric"
                              value={rawCategoryCuts[cat.categoryId] ?? "0"}
                              onChange={(e) =>
                                updateCategoryCut(
                                  cat.categoryId,
                                  e.target.value,
                                )
                              }
                              aria-invalid={Boolean(err)}
                              className="min-h-11 max-w-[180px]"
                            />
                            {breakdownItem ? (
                              <span className="text-xs font-medium text-sakuva-forest">
                                Setelah:{" "}
                                {formatRupiah(breakdownItem.simulatedAmount)} (
                                {breakdownItem.simulatedSharePct}%)
                              </span>
                            ) : null}
                          </div>
                          {err ? (
                            <p
                              className="text-xs font-medium text-destructive"
                              role="alert"
                            >
                              {err}
                            </p>
                          ) : null}
                        </div>
                      );
                    })}
                  </div>

                  {output.result ? (
                    <div className="flex flex-wrap items-center justify-between gap-2 rounded-lg bg-muted/40 p-3 text-xs">
                      <div className="flex flex-col gap-0.5">
                        <span className="font-semibold text-sakuva-dark">
                          Total Kategori: Aktual{" "}
                          {formatRupiah(
                            output.result.categoryBreakdown.totalActualExpense,
                          )}{" "}
                          → Simulasi{" "}
                          {formatRupiah(
                            output.result.categoryBreakdown
                              .totalSimulatedExpense,
                          )}
                        </span>
                        <span className="text-muted-foreground">
                          Total pengurangan kategori:{" "}
                          {formatRupiah(
                            output.result.categoryBreakdown
                              .totalCategoryReduction,
                          )}
                        </span>
                      </div>
                      <Button
                        type="button"
                        variant="outline"
                        size="sm"
                        onClick={applyCategoryTotalToReduction}
                        className="min-h-11"
                      >
                        Terapkan ke Simulasi Pengurangan
                      </Button>
                    </div>
                  ) : null}
                </>
              )}
            </CardContent>
          </Card>

          <details className="rounded-xl border border-border bg-card p-4">
            <summary className="cursor-pointer text-sm font-semibold text-sakuva-dark">
              Penjelasan Sumber Data & Asumsi
            </summary>
            <ul className="mt-3 flex flex-col gap-1.5 text-xs leading-relaxed text-muted-foreground">
              {disclosureLines.map((line) => (
                <li key={line}>• {line}</li>
              ))}
            </ul>
          </details>
        </div>
      </section>
    </main>
  );
}
