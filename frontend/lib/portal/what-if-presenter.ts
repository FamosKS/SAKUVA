import { formatRupiah } from "../format/rupiah";
import type {
  WhatIfMode,
  WhatIfPeriodUnit,
  WhatIfSimulationOutput,
  WhatIfSimulationResult,
} from "./what-if-engine";

export function whatIfModeLabel(mode: WhatIfMode): string {
  switch (mode) {
    case "purchase":
      return "Rencana Pembelian";
    case "target":
      return "Target Tabungan";
    case "reduction":
      return "Kurangi Pengeluaran";
    case "combined":
      return "Gabungan";
  }
}

export function whatIfUnitLabel(unit: WhatIfPeriodUnit): string {
  return unit === "weekly" ? "minggu" : "bulan";
}

export function formatPurchaseShareValue(res: WhatIfSimulationResult): string {
  switch (res.purchaseShareStatus) {
    case "unavailableNonPositiveFunds":
      return "Belum dapat dihitung";
    case "exceedsAvailableFunds":
      return `${res.purchaseSharePct}% (melebihi dana)`;
    case "normal":
      return `${res.purchaseSharePct ?? 0}%`;
  }
}

export function formatPurchaseShareExplanation(
  res: WhatIfSimulationResult,
): string {
  switch (res.purchaseShareStatus) {
    case "unavailableNonPositiveFunds":
      return `Dana tersedia simulasi (${formatRupiah(res.availableFunds)}) tidak positif, sehingga persentase porsi pembelian belum dapat dihitung.`;
    case "exceedsAvailableFunds":
      return `Pembelian ini setara ${res.purchaseSharePct}% dari dana tersedia dan melebihi dana sebesar ${formatRupiah(res.purchaseExceedsFundsBy)}.`;
    case "normal":
      return `Pembelian menggunakan sekitar ${res.purchaseSharePct ?? 0}% dari dana tersedia (${formatRupiah(res.availableFunds)}).`;
  }
}

export function formatTargetEstimateText(res: WhatIfSimulationResult): string {
  const unit = whatIfUnitLabel(res.periodUnit);
  switch (res.targetStatus) {
    case "noTarget":
      return "Target belum diatur";
    case "alreadyReached":
      return "Target sudah tercapai";
    case "unreachableZeroContribution":
      return "Belum dapat diperkirakan (kontribusi Rp0)";
    case "estimated":
      return `Estimasi ${res.periodsToTarget} ${unit}`;
  }
}

export function formatSavingsAllocationExplanation(
  res: WhatIfSimulationResult,
): string {
  const unit = whatIfUnitLabel(res.periodUnit);
  if (res.allocatedReductionToSavings > 0) {
    return `Termasuk ${formatRupiah(res.allocatedReductionToSavings)}/$unit yang dialokasikan dari pengurangan pengeluaran (tidak dihitung ganda sebagai sisa kas terpisah).`.replace(
      "$unit",
      unit,
    );
  }
  if (res.unallocatedExpenseReduction > 0) {
    return `Hanya kontribusi tabungan rutin. Penghematan ${formatRupiah(res.unallocatedExpenseReduction)}/${unit} tetap menjadi ruang sisa kas bebas (belum dialokasikan ke tabungan).`;
  }
  return `Berdasarkan asumsi kontribusi tabungan rutin per ${unit}.`;
}

export function buildWhatIfDisclosureLines(
  output: WhatIfSimulationOutput,
): string[] {
  const lines: string[] = [
    "Hasil ini adalah estimasi hipotetis berbasis aturan deterministik (integer Rupiah), bukan nasihat keuangan profesional dan bukan jaminan kemampuan bayar.",
    "Simulasi ini tidak mengubah saldo, transaksi, anggaran, atau riwayat pencatatan aktualmu di SAKUVA.",
  ];

  if (output.provenance.startingBalanceProvenance === "actualSnapshot") {
    lines.push(
      `Saldo awal menggunakan Data Aktual (baca-saja) dari periode ${output.actual.periodName ?? "aktif"} (${formatRupiah(output.actual.availableBalance ?? 0)}).`,
    );
  } else {
    lines.push(
      `Saldo awal menggunakan Asumsi Pengguna (input manual: ${formatRupiah(output.assumptions.manualStartingBalance)}).`,
    );
  }

  for (const notice of output.notices) {
    lines.push(notice.message);
  }

  const res = output.result;
  if (res && res.periodsSavedByReduction > 0) {
    const unit = whatIfUnitLabel(res.periodUnit);
    lines.push(
      `Mengalokasikan pengurangan pengeluaran ke tabungan mempercepat estimasi target sekitar ${res.periodsSavedByReduction} ${unit} lebih singkat dibandingkan kontribusi dasar saja.`,
    );
  }

  return lines;
}
