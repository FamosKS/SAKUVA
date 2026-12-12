import { formatRupiah } from "../format/rupiah";
import type {
  ScenarioCategoryRole,
  ScenarioDefinition,
  ScenarioLabResult,
  ScenarioLabStep,
} from "./scenario-lab-models";

export const NEUTRAL_EXAMPLE_BUTTON_LABEL =
  "Isi Contoh Netral — Bukan Patokan";

export function scenarioStepTitle(step: ScenarioLabStep): string {
  switch (step) {
    case "intro":
      return "1. Konteks Skenario";
    case "allocation":
      return "2. Rencana Alokasi Awal";
    case "event":
      return "3. Kejadian Tak Terduga";
    case "adjustment":
      return "4. Penyesuaian Keputusan";
    case "comparison":
      return "5. Perbandingan Sebelum & Sesudah";
    case "reflection":
      return "6. Refleksi Mandiri";
  }
}

export function scenarioRoleLabel(role: ScenarioCategoryRole): string {
  switch (role) {
    case "essential":
      return "Kebutuhan Pokok";
    case "flexible":
      return "Pos Fleksibel";
    case "savings":
      return "Tabungan / Cadangan";
  }
}

export function step3EventImpactCopy(res: ScenarioLabResult): string {
  if (res.unallocatedCoversMandatoryEvent) {
    return `Sisa belum dialokasikan (${formatRupiah(res.initialUnallocated)}) cukup untuk menutup biaya tak terduga ${formatRupiah(res.mandatoryEventAmount)} tanpa harus mengurangi pos rencanamu. Kamu tetap bisa meninjau ulang alokasi di langkah berikutnya.`;
  }
  return `Perlu Penyesuaian ${formatRupiah(res.rawAdjustmentNeededBeforeStep4)} dari Pos Alokasi. Sisa belum dialokasikan saat ini ${formatRupiah(res.initialUnallocated)}, sehingga kamu bisa menyesuaikan sebagian pos rencana (misalnya Tabungan / Cadangan atau Pos Fleksibel) pada langkah berikutnya.`;
}

export function step4BalanceStatusCopy(res: ScenarioLabResult): string {
  if (res.hasShortfall) {
    return `Perlu penyesuaian ${formatRupiah(res.shortfall)} lagi agar rencana seimbang.`;
  }
  if (res.finalUnallocated === 0) {
    return `Seluruh dana simulasi (${formatRupiah(res.initialFunds)}) terbagi pas tanpa kekurangan.`;
  }
  return `Rencana tercukupi · Sisa belum dialokasikan ${formatRupiah(res.finalUnallocated)}.`;
}

export function shortfallExplanationCopy(res: ScenarioLabResult): string {
  return `Masih terdapat kekurangan dana simulasi sebesar ${formatRupiah(res.shortfall)}. SAKUVA tidak menutup kekurangan ini secara otomatis—kamu bisa menyesuaikan pos fleksibel, tabungan, atau meninjau pilihan tambahan untuk melihat perbedaannya.`;
}

export function optionalDecisionSummaryCopy(
  scenario: ScenarioDefinition,
  res: ScenarioLabResult,
): string {
  const opt = scenario.optionalDecision;
  if (!opt) {
    return "";
  }
  if (res.optionalDecisionAccepted) {
    if (res.hasShortfall) {
      return `Kamu memilih ${opt.acceptLabel}. Bersama biaya wajib ${formatRupiah(res.mandatoryEventAmount)}, total pengeluaran simulasi menjadi ${formatRupiah(res.totalCommittedOutflows)} sehingga masih terdapat kekurangan dana simulasi ${formatRupiah(res.shortfall)}.`;
    }
    return `Kamu memilih ${opt.acceptLabel} dan menyesuaikannya dari pos lain sehingga biaya wajib ${formatRupiah(res.mandatoryEventAmount)} dan pilihan tambahan tercukupi tanpa kekurangan dana.`;
  }
  return `Kamu memilih ${opt.declineLabel}, sehingga pengeluaran simulasi hanya mencakup kebutuhan wajib ${formatRupiah(res.mandatoryEventAmount)} dan lebih banyak ruang tersisa untuk pos rencanamu.`;
}

export function savingsIntentSummaryCopy(res: ScenarioLabResult): string {
  if (res.savingsGoalTarget === null) {
    return "";
  }
  const delta = res.savingsGoalDelta ?? 0;
  if (delta >= 0) {
    return `Niat tabungan awal (${formatRupiah(res.savingsGoalTarget)}) tetap terjaga dengan alokasi akhir ${formatRupiah(res.finalSavingsTotal)}.`;
  }
  return `Niat tabungan awal (${formatRupiah(res.savingsGoalTarget)}) disesuaikan sementara sebesar ${formatRupiah(delta, { showPlus: true })} menjadi ${formatRupiah(res.finalSavingsTotal)} untuk memberi ruang bagi kebutuhan lain.`;
}

export function buildScenarioDisclosureLines(
  scenario: ScenarioDefinition,
  res: ScenarioLabResult,
): string[] {
  const paramType = scenario.isCustom
    ? "parameter simulasi kustom sementara"
    : "parameter simulasi hipotetis tetap";
  return [
    `Skenario ${scenario.id} (${scenario.title}) menggunakan ${paramType} (Modal ${formatRupiah(res.initialFunds)}, durasi ${scenario.durationDays} hari).`,
    `Rencana Alokasi (${formatRupiah(res.finalAllocatedTotal)}) dipisahkan dari Pengeluaran Simulasi (${formatRupiah(res.totalCommittedOutflows)}: biaya tak terduga ${formatRupiah(res.mandatoryEventAmount)}${res.optionalDecisionAmount > 0 ? ` + pilihan tambahan ${formatRupiah(res.optionalDecisionAmount)}` : ""}).`,
    `Keseimbangan integer Rupiah: Modal ${formatRupiah(res.initialFunds)}${res.hasShortfall ? ` + Kekurangan ${formatRupiah(res.shortfall)}` : ""} = Alokasi ${formatRupiah(res.finalAllocatedTotal)} + Pengeluaran Simulasi ${formatRupiah(res.totalCommittedOutflows)} + Sisa Bebas ${formatRupiah(res.finalUnallocated)}.`,
    "Tidak ada transaksi aktual yang dibuat, saldo SAKUVA tidak berubah, dan refleksi tidak dinilai maupun disimpan ke server.",
  ];
}
