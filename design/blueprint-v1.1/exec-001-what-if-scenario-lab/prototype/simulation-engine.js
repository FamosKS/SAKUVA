/* ==========================================================================
   SAKUVA Shared Logical Simulation Engine (v1.0 — EXEC-001 Prototype)
   Pipeline: User Input -> Validation -> Simulation -> Result
   Pure, Deterministic, Integer Rupiah Only, Zero Side Effects
   Used identically by BOTH What If? (Priority 1) & Scenario Lab (Priority 2)
   ========================================================================== */

(function (root, factory) {
  if (typeof module === "object" && module.exports) {
    module.exports = factory();
  } else {
    root.SakuvaSimEngine = factory();
  }
})(typeof globalThis !== "undefined" ? globalThis : this, function () {
  "use strict";

  const MAX_SCENARIOS = 3;

  const TRACKING_STATUS_META = {
    COMPLETE: {
      code: "COMPLETE",
      label: "Data Aktual Lengkap",
      badgeClass: "badge-success",
      requiresManualAssumptions: false,
      summaryOnlyReadOnly: false,
      description:
        "Catatan harian terkonfirmasi lengkap. Nilai awal dapat mengambil snapshot Data Aktual (baca-saja) atau diubah ke Asumsi Pengguna.",
    },
    NO_SPENDING: {
      code: "NO_SPENDING",
      label: "Terkonfirmasi Tanpa Pengeluaran",
      badgeClass: "badge-primary",
      requiresManualAssumptions: false,
      summaryOnlyReadOnly: false,
      description:
        "Hari tanpa pengeluaran terkonfirmasi secara eksplisit (valid sebagai Rp0 pada hari tersebut, berbeda dari UNKNOWN).",
    },
    DAILY_SUMMARY: {
      code: "DAILY_SUMMARY",
      label: "Ringkasan Harian (Baca-Saja)",
      badgeClass: "badge-info",
      requiresManualAssumptions: false,
      summaryOnlyReadOnly: true,
      description:
        "Periode memuat DAILY_SUMMARY yang bersifat ringkasan baca-saja. Total periode dipakai sebagai acuan, sementara simulasi per kategori memakai Asumsi Pengguna.",
    },
    INCOMPLETE: {
      code: "INCOMPLETE",
      label: "Catatan Belum Lengkap",
      badgeClass: "badge-warning",
      requiresManualAssumptions: true,
      summaryOnlyReadOnly: false,
      description:
        "Sebagian hari bertanda INCOMPLETE. SAKUVA tidak menganggap hari belum lengkap sebagai Rp0—simulasi menggunakan Asumsi Pengguna berlabel.",
    },
    UNKNOWN: {
      code: "UNKNOWN",
      label: "Status Data Tidak Diketahui",
      badgeClass: "badge-accent",
      requiresManualAssumptions: true,
      summaryOnlyReadOnly: false,
      description:
        "Status data periode UNKNOWN. Hari tanpa catatan tidak pernah dianggap Rp0—gunakan Asumsi Pengguna untuk mencoba simulasi.",
    },
  };

  // Illustrative read-only actual snapshot (clearly labeled mock — never real DB data)
  const ILLUSTRATIVE_ACTUAL_SNAPSHOT = {
    periodLabel: "Periode Des 2026 (Data Ilustrasi Demo)",
    startingBalance: 800000,
    periodicIncome: 1500000,
    recurringExpense: 900000,
    categoryBaseline: {
      Hiburan: 300000,
      Makanan: 450000,
      Transportasi: 150000,
      "Kebutuhan Kuliah": 200000,
    },
  };

  const IDR = new Intl.NumberFormat("id-ID", {
    style: "currency",
    currency: "IDR",
    maximumFractionDigits: 0,
  });

  function formatRupiah(value) {
    const n = Number.isFinite(value) ? Math.trunc(value) : 0;
    const prefix = n < 0 ? "-" : "";
    return prefix + IDR.format(Math.abs(n)).replace(/\s+/g, "");
  }

  function isNonNegativeInt(v) {
    return typeof v === "number" && Number.isFinite(v) && Number.isInteger(v) && v >= 0;
  }

  function validateSimulationInput(input) {
    const errors = {};
    const notices = [];

    if (!input || typeof input !== "object") {
      return { valid: false, errors: { _form: "Input simulasi tidak ditemukan." }, notices };
    }

    const numericFields = [
      ["startingBalance", "Saldo simulasi awal"],
      ["periodicIncome", "Pemasukan / uang saku per periode"],
      ["recurringExpense", "Pengeluaran rutin per periode"],
      ["expenseReduction", "Pengurangan pengeluaran per periode"],
      ["plannedPurchase", "Nominal pembelian terencana"],
      ["unexpectedExpense", "Pengeluaran tak terduga (opsional)"],
      ["currentSavings", "Tabungan saat ini"],
      ["savingsTarget", "Target tabungan"],
      ["baseSavingsContribution", "Kontribusi tabungan rutin"],
    ];

    for (const [key, label] of numericFields) {
      const val = input[key];
      if (!isNonNegativeInt(val)) {
        errors[key] = `${label} harus berupa angka bulat (integer Rupiah) minimal Rp0.`;
      }
    }

    if (
      isNonNegativeInt(input.expenseReduction) &&
      isNonNegativeInt(input.recurringExpense) &&
      input.expenseReduction > input.recurringExpense
    ) {
      errors.expenseReduction = `Pengurangan (${formatRupiah(input.expenseReduction)}) tidak boleh melebihi pengeluaran rutin (${formatRupiah(input.recurringExpense)}).`;
    }

    if (input.periodUnit !== "MONTHLY" && input.periodUnit !== "WEEKLY") {
      errors.periodUnit = "Satuan periode harus Bulanan atau Mingguan.";
    }

    const statusMeta = TRACKING_STATUS_META[input.trackingStatus] || TRACKING_STATUS_META.COMPLETE;
    if (statusMeta.requiresManualAssumptions) {
      notices.push({
        type: "warning",
        code: "MANUAL_ASSUMPTION_REQUIRED",
        message: statusMeta.description,
      });
    }
    if (statusMeta.summaryOnlyReadOnly) {
      notices.push({
        type: "info",
        code: "DAILY_SUMMARY_READ_ONLY",
        message: statusMeta.description,
      });
    }

    return {
      valid: Object.keys(errors).length === 0,
      errors,
      notices,
    };
  }

  function ceilDivPositive(numerator, denominator) {
    return Math.floor((numerator + denominator - 1) / denominator);
  }

  function runSimulation(rawInput) {
    const input = Object.assign(
      {
        name: "Simulasi",
        periodUnit: "MONTHLY",
        trackingStatus: "COMPLETE",
        usingManualAssumptions: false,
        category: "Hiburan",
        purchaseItem: "Headphone Belajar",
        startingBalance: 800000,
        periodicIncome: 0,
        recurringExpense: 0,
        expenseReduction: 0,
        plannedPurchase: 0,
        unexpectedExpense: 0,
        currentSavings: 300000,
        savingsTarget: 1200000,
        baseSavingsContribution: 150000,
        applyReductionToSavings: true,
      },
      rawInput || {}
    );

    const validation = validateSimulationInput(input);
    const statusMeta = TRACKING_STATUS_META[input.trackingStatus] || TRACKING_STATUS_META.COMPLETE;
    const effectiveManualAssumptions = Boolean(input.usingManualAssumptions || statusMeta.requiresManualAssumptions);

    if (!validation.valid) {
      return {
        valid: false,
        errors: validation.errors,
        notices: validation.notices,
        input,
        result: null,
        provenance: {
          trackingStatus: statusMeta.code,
          usesManualAssumptions: effectiveManualAssumptions,
          summaryOnlyReadOnly: statusMeta.summaryOnlyReadOnly,
          isEstimate: true,
          modifiesActualRecords: false,
        },
      };
    }

    const unitLabel = input.periodUnit === "WEEKLY" ? "minggu" : "bulan";
    const adjustedRecurringExpense = input.recurringExpense - input.expenseReduction;
    const totalSimulatedExpense = adjustedRecurringExpense + input.plannedPurchase + input.unexpectedExpense;
    const availableFunds = input.startingBalance + input.periodicIncome;
    const remainingBalance = availableFunds - totalSimulatedExpense;
    const isDeficit = remainingBalance < 0;

    const purchaseSharePct =
      availableFunds > 0
        ? Math.round((input.plannedPurchase * 100) / availableFunds)
        : input.plannedPurchase > 0
        ? 100
        : 0;

    const effectiveSavingsContribution =
      input.baseSavingsContribution + (input.applyReductionToSavings ? input.expenseReduction : 0);

    const savingsGap = Math.max(0, input.savingsTarget - input.currentSavings);
    const savingsProgressPct =
      input.savingsTarget > 0
        ? Math.min(100, Math.round((input.currentSavings * 100) / input.savingsTarget))
        : 0;

    let targetStatus = "NO_TARGET";
    let periodsToTarget = null;
    if (input.savingsTarget > 0) {
      if (savingsGap === 0) {
        targetStatus = "ALREADY_REACHED";
        periodsToTarget = 0;
      } else if (effectiveSavingsContribution <= 0) {
        targetStatus = "UNREACHABLE_ZERO_CONTRIBUTION";
        periodsToTarget = null;
      } else {
        targetStatus = "ESTIMATED";
        periodsToTarget = ceilDivPositive(savingsGap, effectiveSavingsContribution);
      }
    }

    const baselinePeriodsToTarget =
      input.savingsTarget > 0 && savingsGap > 0 && input.baseSavingsContribution > 0
        ? ceilDivPositive(savingsGap, input.baseSavingsContribution)
        : null;

    const periodsSavedByReduction =
      baselinePeriodsToTarget !== null && periodsToTarget !== null
        ? Math.max(0, baselinePeriodsToTarget - periodsToTarget)
        : null;

    const extraSavings1Period = input.expenseReduction;
    const extraSavings3Periods = input.expenseReduction * 3;
    const projectedSavings3Periods = input.currentSavings + effectiveSavingsContribution * 3;

    const targetTimeLabel =
      targetStatus === "NO_TARGET"
        ? "Target belum diatur"
        : targetStatus === "ALREADY_REACHED"
        ? `Tercapai (0 ${unitLabel} tersisa)`
        : targetStatus === "UNREACHABLE_ZERO_CONTRIBUTION"
        ? `Belum dapat diperkirakan (kontribusi Rp0/${unitLabel})`
        : `Estimasi ${periodsToTarget} ${unitLabel}`;

    const assumptions = [
      `Sumber baseline: ${effectiveManualAssumptions ? "Asumsi Pengguna (input manual berlabel)" : statusMeta.summaryOnlyReadOnly ? "Total Periode DAILY_SUMMARY (baca-saja) + Asumsi kategori" : "Snapshot Data Aktual ilustrasi (baca-saja)"}.`,
      `Perhitungan menggunakan integer Rupiah murni (tanpa desimal) dengan satuan periode per ${unitLabel}.`,
      `Pengeluaran total simulasi = (Pengeluaran rutin ${formatRupiah(input.recurringExpense)} − Penghematan ${formatRupiah(input.expenseReduction)}) + Pembelian terencana ${formatRupiah(input.plannedPurchase)} + Tak terduga ${formatRupiah(input.unexpectedExpense)} = ${formatRupiah(totalSimulatedExpense)}.`,
      input.savingsTarget > 0
        ? `Waktu target dihitung dengan pembulatan ke atas: ceil((${formatRupiah(input.savingsTarget)} − ${formatRupiah(input.currentSavings)}) / ${formatRupiah(effectiveSavingsContribution)} per ${unitLabel}).`
        : "Target tabungan diatur Rp0 sehingga estimasi waktu pencapaian tidak dihitung.",
      "Hasil ini adalah estimasi simulasi dan tidak menciptakan transaksi aktual atau mengubah saldo SAKUVA.",
    ];

    return {
      valid: true,
      errors: {},
      notices: validation.notices,
      input,
      provenance: {
        trackingStatus: statusMeta.code,
        usesManualAssumptions: effectiveManualAssumptions,
        summaryOnlyReadOnly: statusMeta.summaryOnlyReadOnly,
        isEstimate: true,
        modifiesActualRecords: false,
      },
      result: {
        unitLabel,
        availableFunds,
        adjustedRecurringExpense,
        totalSimulatedExpense,
        remainingBalance,
        isDeficit,
        deficitAmount: isDeficit ? Math.abs(remainingBalance) : 0,
        purchaseSharePct,
        effectiveSavingsContribution,
        savingsGap,
        savingsProgressPct,
        targetStatus,
        periodsToTarget,
        baselinePeriodsToTarget,
        periodsSavedByReduction,
        targetTimeLabel,
        extraSavings1Period,
        extraSavings3Periods,
        projectedSavings3Periods,
      },
      assumptions,
    };
  }

  function compareScenarios(scenarios) {
    if (!Array.isArray(scenarios) || scenarios.length < 1) {
      return {
        valid: false,
        errors: { _list: "Minimal 1 skenario diperlukan untuk simulasi." },
        items: [],
      };
    }
    if (scenarios.length > MAX_SCENARIOS) {
      return {
        valid: false,
        errors: { _list: `Maksimal ${MAX_SCENARIOS} skenario dapat dibandingkan secara bersamaan.` },
        items: [],
      };
    }

    const evaluated = scenarios.map((sc, idx) => ({
      id: sc.id || `sc-${idx + 1}`,
      name: sc.name || `Skenario ${idx + 1}`,
      isBaseline: idx === 0,
      sim: runSimulation(sc),
    }));

    const allValid = evaluated.every((x) => x.sim.valid);
    const baseRes = evaluated[0].sim.result;

    const items = evaluated.map((entry) => {
      const r = entry.sim.result;
      let deltas = null;
      if (r && baseRes && !entry.isBaseline) {
        deltas = {
          expense: r.totalSimulatedExpense - baseRes.totalSimulatedExpense,
          remainingBalance: r.remainingBalance - baseRes.remainingBalance,
          contribution: r.effectiveSavingsContribution - baseRes.effectiveSavingsContribution,
          periodsToTarget:
            r.periodsToTarget !== null && baseRes.periodsToTarget !== null
              ? r.periodsToTarget - baseRes.periodsToTarget
              : null,
        };
      }
      return Object.assign({}, entry, { deltas });
    });

    return {
      valid: allValid,
      errors: allValid ? {} : { _list: "Periksa input skenario yang ditandai untuk melengkapi perbandingan." },
      baselineId: items[0].id,
      count: items.length,
      maxScenarios: MAX_SCENARIOS,
      items,
    };
  }

  const SCENARIO_TEMPLATES = [
    {
      id: "tpl-7day",
      title: "Atur Uang Saku 7 Hari (Rp500.000)",
      badge: "Blueprint v1.1 Flagship",
      periodUnit: "WEEKLY",
      description:
        "Bandingkan cara mengatur modal simulasi Rp500.000 selama 7 hari saat menghadapi kebutuhan rutin dan biaya tugas mendadak Rp75.000.",
      scenarios: [
        {
          id: "sc-7d-a",
          name: "A · Pola Rutin (Baseline)",
          periodUnit: "WEEKLY",
          trackingStatus: "COMPLETE",
          usingManualAssumptions: true,
          category: "Hiburan",
          purchaseItem: "Jajan & Hiburan Akhir Pekan",
          startingBalance: 500000,
          periodicIncome: 0,
          recurringExpense: 375000,
          expenseReduction: 0,
          plannedPurchase: 50000,
          unexpectedExpense: 75000,
          currentSavings: 100000,
          savingsTarget: 500000,
          baseSavingsContribution: 50000,
          applyReductionToSavings: true,
        },
        {
          id: "sc-7d-b",
          name: "B · Hemat Hiburan Rp50rb",
          periodUnit: "WEEKLY",
          trackingStatus: "COMPLETE",
          usingManualAssumptions: true,
          category: "Hiburan",
          purchaseItem: "Jajan & Hiburan Terukur",
          startingBalance: 500000,
          periodicIncome: 0,
          recurringExpense: 375000,
          expenseReduction: 50000,
          plannedPurchase: 25000,
          unexpectedExpense: 75000,
          currentSavings: 100000,
          savingsTarget: 500000,
          baseSavingsContribution: 50000,
          applyReductionToSavings: true,
        },
      ],
    },
    {
      id: "tpl-target",
      title: "Kejar Target Tabungan Semester (Rp1.200.000)",
      badge: "Target & Waktu",
      periodUnit: "MONTHLY",
      description:
        "Lihat berapa bulan lebih cepat mencapai target Rp1.200.000 saat memangkas pengeluaran fleksibel atau menunda pembelian keinginan.",
      scenarios: [
        {
          id: "sc-tg-a",
          name: "A · Ritme Saat Ini (Baseline)",
          periodUnit: "MONTHLY",
          trackingStatus: "COMPLETE",
          usingManualAssumptions: false,
          category: "Hiburan",
          purchaseItem: "Pembelian Keinginan",
          startingBalance: 800000,
          periodicIncome: 1500000,
          recurringExpense: 1200000,
          expenseReduction: 0,
          plannedPurchase: 250000,
          unexpectedExpense: 0,
          currentSavings: 300000,
          savingsTarget: 1200000,
          baseSavingsContribution: 150000,
          applyReductionToSavings: true,
        },
        {
          id: "sc-tg-b",
          name: "B · Pangkas Hiburan Rp75rb/bln",
          periodUnit: "MONTHLY",
          trackingStatus: "COMPLETE",
          usingManualAssumptions: true,
          category: "Hiburan",
          purchaseItem: "Pembelian Keinginan",
          startingBalance: 800000,
          periodicIncome: 1500000,
          recurringExpense: 1200000,
          expenseReduction: 75000,
          plannedPurchase: 250000,
          unexpectedExpense: 0,
          currentSavings: 300000,
          savingsTarget: 1200000,
          baseSavingsContribution: 150000,
          applyReductionToSavings: true,
        },
        {
          id: "sc-tg-c",
          name: "C · Tunda Belanja + Hemat Rp100rb",
          periodUnit: "MONTHLY",
          trackingStatus: "COMPLETE",
          usingManualAssumptions: true,
          category: "Hiburan",
          purchaseItem: "Ditunda ke Periode Berikutnya",
          startingBalance: 800000,
          periodicIncome: 1500000,
          recurringExpense: 1200000,
          expenseReduction: 100000,
          plannedPurchase: 0,
          unexpectedExpense: 0,
          currentSavings: 300000,
          savingsTarget: 1200000,
          baseSavingsContribution: 200000,
          applyReductionToSavings: true,
        },
      ],
    },
    {
      id: "tpl-purchase",
      title: "Uji Belanja Rp250.000 vs Alternatif Hemat",
      badge: "Dari What If?",
      periodUnit: "MONTHLY",
      description:
        "Bandingkan langsung beli sekarang (Rp250.000), pilih alternatif hemat (Rp150.000), atau tunda dulu dari saldo simulasi Rp800.000.",
      scenarios: [
        {
          id: "sc-pr-a",
          name: "A · Beli Sekarang (Rp250rb)",
          periodUnit: "MONTHLY",
          trackingStatus: "COMPLETE",
          usingManualAssumptions: false,
          category: "Hiburan",
          purchaseItem: "Headphone Belajar",
          startingBalance: 800000,
          periodicIncome: 0,
          recurringExpense: 0,
          expenseReduction: 0,
          plannedPurchase: 250000,
          unexpectedExpense: 0,
          currentSavings: 300000,
          savingsTarget: 1200000,
          baseSavingsContribution: 150000,
          applyReductionToSavings: true,
        },
        {
          id: "sc-pr-b",
          name: "B · Alternatif Hemat (Rp150rb)",
          periodUnit: "MONTHLY",
          trackingStatus: "COMPLETE",
          usingManualAssumptions: true,
          category: "Hiburan",
          purchaseItem: "Headphone Alternatif Hemat",
          startingBalance: 800000,
          periodicIncome: 0,
          recurringExpense: 0,
          expenseReduction: 0,
          plannedPurchase: 150000,
          unexpectedExpense: 0,
          currentSavings: 300000,
          savingsTarget: 1200000,
          baseSavingsContribution: 150000,
          applyReductionToSavings: true,
        },
      ],
    },
  ];

  return {
    MAX_SCENARIOS,
    TRACKING_STATUS_META,
    ILLUSTRATIVE_ACTUAL_SNAPSHOT,
    SCENARIO_TEMPLATES,
    formatRupiah,
    validateSimulationInput,
    runSimulation,
    compareScenarios,
  };
});
