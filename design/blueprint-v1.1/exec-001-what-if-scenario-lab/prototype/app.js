/* ==========================================================================
   SAKUVA EXEC-001 Clickable Prototype Controller
   Priority 1: What If? | Priority 2: Scenario Lab (Max 3 Scenarios)
   Shared Logical Engine: window.SakuvaSimEngine
   Zero External Calls | Zero Actual DB Mutation | Zero Dead Controls
   ========================================================================== */

(function () {
  "use strict";

  const E = window.SakuvaSimEngine;
  const rp = E.formatRupiah;

  function esc(str) {
    return String(str)
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;")
      .replace(/'/g, "&#39;");
  }

  function clone(obj) {
    return JSON.parse(JSON.stringify(obj));
  }

  function createInitialState() {
    const defaultTpl = E.SCENARIO_TEMPLATES[1]; // Target Tabungan Semester (3 scenarios ready to inspect)
    return {
      screen: "WHAT_IF", // WHAT_IF | SCENARIO_LAB | ENGINE | BERANDA
      viewport: "desktop",
      theme: "light",
      wfMode: "PURCHASE", // PURCHASE | TARGET | REDUCTION | ALL
      wfRaw: {
        periodUnit: "MONTHLY",
        trackingStatus: "COMPLETE",
        usingManualAssumptions: false,
        category: "Hiburan",
        purchaseItem: "Headphone Belajar",
        startingBalance: "800000",
        periodicIncome: "0",
        recurringExpense: "300000",
        expenseReduction: "75000",
        plannedPurchase: "250000",
        unexpectedExpense: "0",
        currentSavings: "300000",
        savingsTarget: "1200000",
        baseSavingsContribution: "150000",
        applyReductionToSavings: true,
      },
      slTemplateId: defaultTpl.id,
      slScenarios: clone(defaultTpl.scenarios),
      slEditingId: defaultTpl.scenarios[0].id,
      slEditRaw: null,
    };
  }

  let state = createInitialState();

  function parseNumericField(raw) {
    if (raw === "" || raw === null || raw === undefined) return NaN;
    const str = String(raw).trim();
    if (!/^-?\d+(\.\d+)?$/.test(str)) return NaN;
    return Number(str);
  }

  function buildWhatIfInput() {
    const r = state.wfRaw;
    const isPurchaseOnly = state.wfMode === "PURCHASE";
    const isTargetOnly = state.wfMode === "TARGET";
    const isReductionOnly = state.wfMode === "REDUCTION";

    return {
      name: "Simulasi What If?",
      periodUnit: r.periodUnit,
      trackingStatus: r.trackingStatus,
      usingManualAssumptions: r.usingManualAssumptions,
      category: r.category,
      purchaseItem: r.purchaseItem,
      startingBalance: parseNumericField(r.startingBalance),
      periodicIncome: isPurchaseOnly ? 0 : parseNumericField(r.periodicIncome),
      recurringExpense: isPurchaseOnly ? 0 : parseNumericField(r.recurringExpense),
      expenseReduction: isPurchaseOnly || isTargetOnly ? 0 : parseNumericField(r.expenseReduction),
      plannedPurchase: isTargetOnly || isReductionOnly ? 0 : parseNumericField(r.plannedPurchase),
      unexpectedExpense: state.wfMode === "ALL" ? parseNumericField(r.unexpectedExpense) : 0,
      currentSavings: parseNumericField(r.currentSavings),
      savingsTarget: parseNumericField(r.savingsTarget),
      baseSavingsContribution: parseNumericField(r.baseSavingsContribution),
      applyReductionToSavings: Boolean(r.applyReductionToSavings),
    };
  }

  let toastTimer = null;
  function showToast(msg) {
    const el = document.getElementById("live-toast");
    if (!el) return;
    el.textContent = msg;
    el.hidden = false;
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => {
      el.hidden = true;
    }, 3200);
  }

  /* ---------- Icons ---------- */
  const ICONS = {
    home: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><path d="M3 10.5 12 3l9 7.5"/><path d="M5 9.5V20h14V9.5"/></svg>',
    whatif: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M9.5 9.5a2.5 2.5 0 1 1 3.5 2.3c-.9.4-1 1-1 1.7"/><circle cx="12" cy="17" r="1"/></svg>',
    lab: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><path d="M4 19h16"/><path d="M7 15V9M12 15V5M17 15v-4"/></svg>',
    engine: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><rect x="4" y="4" width="16" height="16" rx="3"/><path d="M9 9h6M9 12h6M9 15h4"/></svg>',
    profile: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><circle cx="12" cy="8" r="4"/><path d="M4 20c1.5-4 5-6 8-6s6.5 2 8 6"/></svg>',
  };

  /* ---------- Shared Provenance & Tracking Context Panel ---------- */
  function renderProvenanceHeader(trackingStatus, usesManual) {
    const meta = E.TRACKING_STATUS_META[trackingStatus] || E.TRACKING_STATUS_META.COMPLETE;
    return `
      <div class="banner banner-sim" role="note">
        <div class="badge-row" style="justify-content: space-between;">
          <span class="banner-title">Simulasi Hipotetis · Semua Output Berupa Estimasi</span>
          <div class="badge-row">
            <span class="badge badge-primary">Data Aktual: Baca-Saja</span>
            <span class="badge badge-warning">${usesManual ? "Asumsi Pengguna: Aktif" : "Asumsi: Opsional"}</span>
            <span class="badge badge-info">Hasil: Estimasi</span>
          </div>
        </div>
        <div>Simulasi tidak menciptakan transaksi aktual dan tidak mengubah saldo SAKUVA. Status periode aktif: <strong>${esc(meta.code)}</strong> (${esc(meta.label)}).</div>
      </div>
    `;
  }

  function renderRupiahField(id, name, label, rawValue, errorMsg, hint, quickVals, provenanceBadge) {
    return `
      <div class="field">
        <label class="field-label" for="${id}">
          <span>${esc(label)}</span>
          ${provenanceBadge ? `<span class="badge ${provenanceBadge.cls}" style="font-size: 11px; min-height: 20px; padding: 1px 8px;">${esc(provenanceBadge.text)}</span>` : ""}
        </label>
        <div class="input-wrap ${errorMsg ? "has-error" : ""}">
          <span class="input-prefix">Rp</span>
          <input id="${id}" name="${name}" type="text" inputmode="numeric" class="text-input tabular" value="${esc(rawValue)}" aria-invalid="${Boolean(errorMsg)}" ${errorMsg ? `aria-describedby="${id}-err"` : ""} data-wf-field="${name}" />
        </div>
        ${quickVals ? `
          <div class="chip-bar">
            ${quickVals.map((v) => `
              <button type="button" class="chip ${String(rawValue) === String(v) ? "is-active" : ""}" style="min-height: 36px; padding: 4px 10px; font-size: 12px;" data-wf-quick="${name}||${v}">${rp(v)}</button>
            `).join("")}
          </div>
        ` : ""}
        ${hint ? `<p class="caption-text">${esc(hint)}</p>` : ""}
        ${errorMsg ? `<p id="${id}-err" class="field-error" role="alert">${esc(errorMsg)}</p>` : ""}
      </div>
    `;
  }

  /* ---------- PRIORITY 1: What If? Screen ---------- */
  function renderWhatIf() {
    const simInput = buildWhatIfInput();
    const sim = E.runSimulation(simInput);
    const meta = E.TRACKING_STATUS_META[state.wfRaw.trackingStatus] || E.TRACKING_STATUS_META.COMPLETE;
    const isPurchase = state.wfMode === "PURCHASE";
    const isTarget = state.wfMode === "TARGET";
    const isReduction = state.wfMode === "REDUCTION";
    const isAll = state.wfMode === "ALL";
    const unitWord = state.wfRaw.periodUnit === "WEEKLY" ? "minggu" : "bulan";

    const balProv = sim.provenance.usesManualAssumptions
      ? { cls: "badge-warning", text: "Asumsi Pengguna" }
      : { cls: "badge-primary", text: "Snapshot Aktual" };

    return `
      <section class="stack">
        ${renderProvenanceHeader(state.wfRaw.trackingStatus, sim.provenance.usesManualAssumptions)}

        <!-- Tracking Status Integrity Switcher (Demo Control) -->
        <div class="card">
          <div class="badge-row" style="justify-content: space-between; margin-bottom: 8px;">
            <div>
              <h2 class="h4">Konteks Status Tracking Periode (Uji Integritas Data SAKUVA)</h2>
              <p class="caption-text">${esc(meta.description)}</p>
            </div>
            <span class="badge ${meta.badgeClass}">${esc(meta.code)}</span>
          </div>
          <div class="chip-bar" role="group" aria-label="Pilih status tracking untuk uji integritas data">
            ${["COMPLETE", "NO_SPENDING", "DAILY_SUMMARY", "INCOMPLETE", "UNKNOWN"].map((st) => `
              <button type="button" class="chip ${state.wfRaw.trackingStatus === st ? "is-active" : ""}" data-wf-status="${st}" aria-pressed="${state.wfRaw.trackingStatus === st}">${st}</button>
            `).join("")}
          </div>
        </div>

        <!-- Focus Journey Selector -->
        <div class="chip-bar" role="tablist" aria-label="Pilih fokus simulasi What If">
          ${[
            ["PURCHASE", "1. Pembelian Terencana"],
            ["TARGET", "2. Target & Waktu Tabungan"],
            ["REDUCTION", "3. Kurangi Pengeluaran"],
            ["ALL", "4. Ubah Semua Asumsi"],
          ].map(([k, lbl]) => `
            <button type="button" role="tab" aria-selected="${state.wfMode === k}" class="chip ${state.wfMode === k ? "is-active" : ""}" data-wf-mode="${k}">${lbl}</button>
          `).join("")}
        </div>

        <div class="grid-split-5-7">
          <!-- Left Column: Inputs & Assumptions -->
          <div class="card stack">
            <div class="badge-row" style="justify-content: space-between;">
              <h2 class="h3">Input &amp; Asumsi Simulasi</h2>
              <div class="btn-row">
                <button type="button" class="btn btn-outline" style="min-height: 36px; padding: 4px 10px; font-size: 12px;" data-wf-unit="MONTHLY" ${state.wfRaw.periodUnit === "MONTHLY" ? 'aria-pressed="true"' : 'aria-pressed="false"'}>Bulanan</button>
                <button type="button" class="btn btn-outline" style="min-height: 36px; padding: 4px 10px; font-size: 12px;" data-wf-unit="WEEKLY" ${state.wfRaw.periodUnit === "WEEKLY" ? 'aria-pressed="true"' : 'aria-pressed="false"'}>Mingguan</button>
              </div>
            </div>

            ${sim.notices.map((n) => `
              <div class="banner ${n.type === "warning" ? "banner-warn" : "banner-sim"}" role="note">
                <div class="banner-title">${n.code === "DAILY_SUMMARY_READ_ONLY" ? "DAILY_SUMMARY (Ringkasan Baca-Saja)" : "Asumsi Pengguna Diperlukan (Bukan Rp0)"}</div>
                <div>${esc(n.message)}</div>
              </div>
            `).join("")}

            ${(isPurchase || isAll) ? `
              ${renderRupiahField("wf-startingBalance", "startingBalance", "Saldo Simulasi Awal", state.wfRaw.startingBalance, sim.errors.startingBalance, "Contoh Blueprint v1.1: Rp800.000 (integer Rupiah).", [500000, 800000, 1500000], balProv)}
              <div class="field">
                <label class="field-label" for="wf-item"><span>Rencana Pembelian</span><span class="badge badge-warning" style="font-size: 11px; min-height: 20px;">Asumsi Pengguna</span></label>
                <div class="input-wrap">
                  <input id="wf-item" type="text" class="text-input" value="${esc(state.wfRaw.purchaseItem)}" data-wf-field="purchaseItem" />
                </div>
              </div>
              <div class="field">
                <label class="field-label" for="wf-category"><span>Kategori</span></label>
                <select id="wf-category" class="select-box" data-wf-field="category">
                  ${["Hiburan", "Makanan", "Kebutuhan Kuliah", "Transportasi", "Lainnya"].map((c) => `
                    <option value="${esc(c)}" ${state.wfRaw.category === c ? "selected" : ""}>${esc(c)}</option>
                  `).join("")}
                </select>
              </div>
              ${renderRupiahField("wf-plannedPurchase", "plannedPurchase", "Nominal Pembelian Terencana", state.wfRaw.plannedPurchase, sim.errors.plannedPurchase, "Contoh Blueprint v1.1: Rp250.000.", [100000, 150000, 250000, 400000], { cls: "badge-warning", text: "Asumsi Pengguna" })}
            ` : ""}

            ${(isReduction || isAll) ? `
              ${renderRupiahField("wf-recurringExpense", "recurringExpense", `Pengeluaran Rutin Pos ${state.wfRaw.category} / ${unitWord}`, state.wfRaw.recurringExpense, sim.errors.recurringExpense, meta.summaryOnlyReadOnly ? "DAILY_SUMMARY baca-saja: gunakan estimasi pos kategori sebagai Asumsi Pengguna." : "Dasar pengeluaran pos sebelum pengurangan.", [200000, 300000, 500000], meta.summaryOnlyReadOnly ? { cls: "badge-warning", text: "Asumsi Kategori" } : balProv)}
              ${renderRupiahField("wf-expenseReduction", "expenseReduction", `Rencana Pengurangan Pengeluaran / ${unitWord}`, state.wfRaw.expenseReduction, sim.errors.expenseReduction, "Penghematan ini dialihkan ke estimasi tabungan jika opsi di bawah aktif.", [50000, 75000, 150000], { cls: "badge-warning", text: "Asumsi Pengguna" })}
            ` : ""}

            ${(isTarget || isReduction || isAll) ? `
              ${renderRupiahField("wf-savingsTarget", "savingsTarget", "Target Tabungan", state.wfRaw.savingsTarget, sim.errors.savingsTarget, "Contoh: Rp1.200.000 untuk buku/perangkat belajar.", [500000, 1200000, 2000000], { cls: "badge-warning", text: "Asumsi Pengguna" })}
              ${renderRupiahField("wf-currentSavings", "currentSavings", "Tabungan Terkumpul Saat Ini", state.wfRaw.currentSavings, sim.errors.currentSavings, "Saldo awal yang disisihkan untuk target ini.", [0, 300000, 600000], { cls: "badge-warning", text: "Asumsi Pengguna" })}
              ${renderRupiahField("wf-baseSavingsContribution", "baseSavingsContribution", `Kontribusi Tabungan Rutin / ${unitWord}`, state.wfRaw.baseSavingsContribution, sim.errors.baseSavingsContribution, "Coba masukkan 0 untuk melihat status perlindungan kontribusi nol.", [0, 100000, 150000, 250000], { cls: "badge-warning", text: "Asumsi Pengguna" })}
            ` : ""}

            ${isAll ? `
              ${renderRupiahField("wf-periodicIncome", "periodicIncome", `Pemasukan / Uang Saku per ${unitWord}`, state.wfRaw.periodicIncome, sim.errors.periodicIncome, "Opsional untuk simulasi arus kas periode.", [0, 500000, 1500000], balProv)}
              ${renderRupiahField("wf-unexpectedExpense", "unexpectedExpense", "Simulasi Pengeluaran Tak Terduga", state.wfRaw.unexpectedExpense, sim.errors.unexpectedExpense, "Opsional (mis. Rp75.000 cetak tugas mendadak).", [0, 50000, 75000], { cls: "badge-warning", text: "Asumsi Pengguna" })}
            ` : ""}

            <div class="btn-row">
              <button type="button" class="btn btn-outline" id="btn-wf-restore-actual">Gunakan Snapshot Aktual</button>
              <button type="button" class="btn btn-secondary" id="btn-wf-send-to-lab" ${sim.valid ? "" : "disabled"}>Kirim ke Scenario Lab →</button>
            </div>
          </div>

          <!-- Right Column: Dynamic Simulation Results -->
          <div class="stack">
            ${!sim.valid ? `
              <div class="banner banner-danger" role="alert">
                <div class="banner-title">Validasi Input Diperlukan</div>
                <div>Perbaiki kolom bertanda merah di sebelah kiri. Engine hanya menghitung angka bulat (integer Rupiah) yang valid dan tidak negatif.</div>
              </div>
            ` : renderWhatIfResults(sim)}
          </div>
        </div>
      </section>
    `;
  }

  function renderWhatIfResults(sim) {
    const r = sim.result;
    const remPct = r.availableFunds > 0 ? Math.max(0, Math.min(100, Math.round((r.remainingBalance * 100) / r.availableFunds))) : 0;

    return `
      ${r.isDeficit ? `
        <div class="banner banner-danger" role="alert">
          <div class="banner-title">Saldo Simulasi Defisit sebesar ${rp(r.deficitAmount)} (Estimasi)</div>
          <div>Total pengeluaran simulasi (${rp(r.totalSimulatedExpense)}) melebihi dana tersedia (${rp(r.availableFunds)}). Pertimbangkan menunda pembelian, mengurangi nominal, atau membandingkan alternatif di Scenario Lab.</div>
        </div>
      ` : ""}

      <article class="card card-sim stack">
        <div class="badge-row" style="justify-content: space-between;">
          <span class="badge badge-info">Hasil Simulasi · Estimasi</span>
          <span class="badge ${sim.provenance.usesManualAssumptions ? "badge-warning" : "badge-primary"}">
            ${sim.provenance.usesManualAssumptions ? "Berbasis Asumsi Pengguna" : "Snapshot Aktual + Asumsi"}
          </span>
        </div>

        <div class="grid-3">
          <div class="card-muted">
            <p class="caption-text">Sisa Saldo Simulasi</p>
            <p class="h2 tabular" style="color: ${r.isDeficit ? "var(--danger)" : "var(--primary)"};">${rp(r.remainingBalance)}</p>
            <p class="caption-text">Dari dana ${rp(r.availableFunds)}</p>
          </div>
          <div class="card-muted">
            <p class="caption-text">Kontribusi Tabungan Efektif</p>
            <p class="h2 tabular" style="color: var(--success);">${rp(r.effectiveSavingsContribution)}</p>
            <p class="caption-text">Per ${esc(r.unitLabel)} (estimasi)</p>
          </div>
          <div class="card-muted">
            <p class="caption-text">Estimasi Waktu Target</p>
            <p class="h3 tabular">${esc(r.targetTimeLabel)}</p>
            <p class="caption-text">${r.savingsGap > 0 ? `Sisa jarak ${rp(r.savingsGap)}` : "Target terpenuhi / belum diatur"}</p>
          </div>
        </div>

        <!-- Visual Comparison SVG + Accessible Summary -->
        <div>
          <h3 class="h4">Perbandingan Dana Tersedia vs Sisa Setelah Simulasi</h3>
          <svg viewBox="0 0 360 76" width="100%" height="76" role="img" aria-labelledby="wf-svg-t wf-svg-d" style="margin-top: 8px;">
            <title id="wf-svg-t">Perbandingan dana tersedia sebelum dan sesudah simulasi What If</title>
            <desc id="wf-svg-d">Dana tersedia ${rp(r.availableFunds)}, total pengeluaran simulasi ${rp(r.totalSimulatedExpense)}, sisa saldo simulasi ${rp(r.remainingBalance)}.</desc>
            <text x="0" y="14" font-size="11" fill="var(--muted-fg)">Dana Tersedia (${rp(r.availableFunds)})</text>
            <rect x="0" y="20" width="360" height="14" rx="7" fill="var(--chart-actual)" />
            <text x="0" y="52" font-size="11" fill="var(--muted-fg)">Sisa Setelah Simulasi (${rp(r.remainingBalance)} · ${remPct}% tersisa)</text>
            <rect x="0" y="58" width="360" height="14" rx="7" fill="var(--surface-muted)" stroke="var(--info)" stroke-dasharray="4 3" />
            <rect x="0" y="58" width="${Math.round(remPct * 3.6)}" height="14" rx="7" fill="var(--info)" />
          </svg>
        </div>

        <!-- Detailed Breakdown Table -->
        <div class="table-wrap">
          <table class="data-table">
            <thead><tr><th>Indikator Simulasi (Estimasi)</th><th class="num">Nilai</th><th>Keterangan</th></tr></thead>
            <tbody>
              <tr>
                <td>Pembelian Terencana</td>
                <td class="num tabular"><strong>${rp(sim.input.plannedPurchase)}</strong></td>
                <td>${r.purchaseSharePct}% dari dana simulasi</td>
              </tr>
              <tr>
                <td>Penghematan Pengeluaran</td>
                <td class="num tabular" style="color: var(--success);"><strong>+${rp(r.extraSavings1Period)} / ${esc(r.unitLabel)}</strong></td>
                <td>Proyeksi 3 ${esc(r.unitLabel)}: +${rp(r.extraSavings3Periods)}</td>
              </tr>
              <tr>
                <td>Proyeksi Tabungan (3 ${esc(r.unitLabel)})</td>
                <td class="num tabular"><strong>${rp(r.projectedSavings3Periods)}</strong></td>
                <td>${r.periodsSavedByReduction !== null && r.periodsSavedByReduction > 0 ? `Lebih cepat ${r.periodsSavedByReduction} ${r.unitLabel} dari ritme awal` : "Berdasarkan kontribusi efektif saat ini"}</td>
              </tr>
            </tbody>
          </table>
        </div>

        ${r.targetStatus === "UNREACHABLE_ZERO_CONTRIBUTION" ? `
          <div class="banner banner-warn" role="status">
            <div class="banner-title">Estimasi Waktu Belum Dapat Dihitung (Kontribusi Rp0/${esc(r.unitLabel)})</div>
            <div>Tambahkan kontribusi tabungan rutin atau rencana pengurangan pengeluaran agar waktu pencapaian target ${rp(sim.input.savingsTarget)} dapat diperkirakan.</div>
          </div>
        ` : ""}

        <details class="disclosure" open>
          <summary>Penjelasan Asumsi, Rumus &amp; Batasan (Transparansi Estimasi)</summary>
          <div class="disclosure-body">
            <ul style="margin: 0; padding-left: 18px; display: flex; flex-direction: column; gap: 5px;">
              ${sim.assumptions.map((a) => `<li>${esc(a)}</li>`).join("")}
            </ul>
          </div>
        </details>
      </article>
    `;
  }

  /* ---------- PRIORITY 2: Scenario Lab (Max 3 Comparison) ---------- */
  function renderScenarioLab() {
    const cmp = E.compareScenarios(state.slScenarios);
    const count = state.slScenarios.length;
    const atCap = count >= E.MAX_SCENARIOS;
    const editingSc = state.slScenarios.find((s) => s.id === state.slEditingId) || state.slScenarios[0];
    const editingEval = cmp.items.find((x) => x.id === editingSc.id);
    const editErrors = editingEval ? editingEval.sim.errors : {};
    const maxExpense = Math.max(1, ...cmp.items.map((x) => (x.sim.result ? x.sim.result.totalSimulatedExpense : 0)));

    return `
      <section class="stack">
        ${renderProvenanceHeader(editingSc.trackingStatus, true)}

        <!-- 1. Guided Experiment Templates -->
        <div class="card">
          <div class="badge-row" style="justify-content: space-between; margin-bottom: 10px;">
            <div>
              <h2 class="h3">1. Pilih Template Eksperimen Terpandu</h2>
              <p class="caption-text">Mulai dari skenario siap pakai agar tidak kewalahan oleh terlalu banyak input kosong.</p>
            </div>
            <span class="badge ${atCap ? "badge-warning" : "badge-primary"} tabular">${count} / ${E.MAX_SCENARIOS} Skenario Aktif</span>
          </div>
          <div class="grid-3">
            ${E.SCENARIO_TEMPLATES.map((tpl) => `
              <button type="button" class="card" style="text-align: left; border-color: ${state.slTemplateId === tpl.id ? "var(--primary)" : "var(--border)"}; background: ${state.slTemplateId === tpl.id ? "var(--secondary)" : "var(--surface)"};" data-sl-tpl="${tpl.id}">
                <span class="badge badge-info">${esc(tpl.badge)}</span>
                <div class="h4" style="margin-top: 8px;">${esc(tpl.title)}</div>
                <p class="caption-text" style="margin-top: 4px;">${esc(tpl.description)}</p>
              </button>
            `).join("")}
          </div>
        </div>

        <!-- 2. Scenario Management Bar & Progressive Disclosure Editor -->
        <div class="card stack">
          <div class="badge-row" style="justify-content: space-between;">
            <h2 class="h3">2. Kelola &amp; Edit Skenario (Maksimal 3)</h2>
            <div class="btn-row">
              <button type="button" class="btn btn-primary" id="btn-sl-add" ${atCap ? "disabled" : ""}>+ Tambah Skenario (${count}/${E.MAX_SCENARIOS})</button>
            </div>
          </div>

          ${atCap ? `
            <div class="banner banner-warn" role="status">
              <div class="banner-title">Batas Maksimal 3 Skenario Tercapai</div>
              <div>Maksimal 3 skenario dapat dibandingkan sekaligus agar perbedaan pengeluaran, tabungan, dan target tetap jernih. Edit atau hapus salah satu skenario untuk mencoba variasi lain.</div>
            </div>
          ` : ""}

          <div class="chip-bar" role="tablist" aria-label="Pilih skenario untuk diedit">
            ${state.slScenarios.map((sc, i) => `
              <button type="button" role="tab" aria-selected="${sc.id === editingSc.id}" class="chip ${sc.id === editingSc.id ? "is-active" : ""}" data-sl-select="${sc.id}">
                ${i === 0 ? "★ " : ""}${esc(sc.name)}
              </button>
            `).join("")}
          </div>

          <!-- Focused Progressive-Disclosure Editor (1 scenario at a time) -->
          <div class="card-muted stack" id="sl-editor-panel">
            <div class="badge-row" style="justify-content: space-between;">
              <div>
                <h3 class="h4">Sedang Mengedit: ${esc(editingSc.name)}</h3>
                <p class="caption-text">Semua perhitungan dijalankan oleh Shared Logical Simulation Engine (identik dengan What If?).</p>
              </div>
              <div class="btn-row">
                <button type="button" class="btn btn-outline" style="min-height: 40px;" data-sl-dup="${editingSc.id}" ${atCap ? "disabled" : ""}>Duplikat</button>
                <button type="button" class="btn btn-danger-outline" style="min-height: 40px;" data-sl-del="${editingSc.id}" ${count <= 1 ? "disabled" : ""}>Hapus</button>
              </div>
            </div>

            <div class="grid-3">
              <div class="field">
                <label class="field-label" for="sle-name">Nama Skenario</label>
                <div class="input-wrap"><input id="sle-name" type="text" class="text-input" value="${esc(editingSc.name)}" data-sl-field="name" /></div>
              </div>
              <div class="field">
                <label class="field-label" for="sle-balance">Saldo / Modal Awal (Rp)</label>
                <div class="input-wrap ${editErrors.startingBalance ? "has-error" : ""}"><span class="input-prefix">Rp</span><input id="sle-balance" type="text" inputmode="numeric" class="text-input tabular" value="${esc(editingSc.startingBalance)}" data-sl-field="startingBalance" /></div>
                ${editErrors.startingBalance ? `<p class="field-error" role="alert">${esc(editErrors.startingBalance)}</p>` : ""}
              </div>
              <div class="field">
                <label class="field-label" for="sle-recurring">Pengeluaran Rutin (Rp)</label>
                <div class="input-wrap ${editErrors.recurringExpense ? "has-error" : ""}"><span class="input-prefix">Rp</span><input id="sle-recurring" type="text" inputmode="numeric" class="text-input tabular" value="${esc(editingSc.recurringExpense)}" data-sl-field="recurringExpense" /></div>
                ${editErrors.recurringExpense ? `<p class="field-error" role="alert">${esc(editErrors.recurringExpense)}</p>` : ""}
              </div>
              <div class="field">
                <label class="field-label" for="sle-reduction">Pengurangan Pengeluaran (Rp)</label>
                <div class="input-wrap ${editErrors.expenseReduction ? "has-error" : ""}"><span class="input-prefix">Rp</span><input id="sle-reduction" type="text" inputmode="numeric" class="text-input tabular" value="${esc(editingSc.expenseReduction)}" data-sl-field="expenseReduction" /></div>
                ${editErrors.expenseReduction ? `<p class="field-error" role="alert">${esc(editErrors.expenseReduction)}</p>` : ""}
              </div>
              <div class="field">
                <label class="field-label" for="sle-purchase">Pembelian Terencana (Rp)</label>
                <div class="input-wrap ${editErrors.plannedPurchase ? "has-error" : ""}"><span class="input-prefix">Rp</span><input id="sle-purchase" type="text" inputmode="numeric" class="text-input tabular" value="${esc(editingSc.plannedPurchase)}" data-sl-field="plannedPurchase" /></div>
                ${editErrors.plannedPurchase ? `<p class="field-error" role="alert">${esc(editErrors.plannedPurchase)}</p>` : ""}
              </div>
              <div class="field">
                <label class="field-label" for="sle-contrib">Kontribusi Tabungan Rutin (Rp)</label>
                <div class="input-wrap ${editErrors.baseSavingsContribution ? "has-error" : ""}"><span class="input-prefix">Rp</span><input id="sle-contrib" type="text" inputmode="numeric" class="text-input tabular" value="${esc(editingSc.baseSavingsContribution)}" data-sl-field="baseSavingsContribution" /></div>
                ${editErrors.baseSavingsContribution ? `<p class="field-error" role="alert">${esc(editErrors.baseSavingsContribution)}</p>` : ""}
              </div>
            </div>

            <details class="disclosure">
              <summary>Asumsi Lanjutan (Pemasukan, Target Tabungan &amp; Biaya Tak Terduga)</summary>
              <div class="disclosure-body">
                <div class="grid-3">
                  <div class="field">
                    <label class="field-label" for="sle-income">Pemasukan / Periode (Rp)</label>
                    <div class="input-wrap"><span class="input-prefix">Rp</span><input id="sle-income" type="text" inputmode="numeric" class="text-input tabular" value="${esc(editingSc.periodicIncome)}" data-sl-field="periodicIncome" /></div>
                  </div>
                  <div class="field">
                    <label class="field-label" for="sle-target">Target Tabungan (Rp)</label>
                    <div class="input-wrap"><span class="input-prefix">Rp</span><input id="sle-target" type="text" inputmode="numeric" class="text-input tabular" value="${esc(editingSc.savingsTarget)}" data-sl-field="savingsTarget" /></div>
                  </div>
                  <div class="field">
                    <label class="field-label" for="sle-unexpected">Biaya Tak Terduga (Rp)</label>
                    <div class="input-wrap"><span class="input-prefix">Rp</span><input id="sle-unexpected" type="text" inputmode="numeric" class="text-input tabular" value="${esc(editingSc.unexpectedExpense)}" data-sl-field="unexpectedExpense" /></div>
                  </div>
                </div>
              </div>
            </details>
          </div>
        </div>

        <!-- 3. Side-by-Side Comparison Matrix -->
        <div class="card card-sim stack">
          <div class="badge-row" style="justify-content: space-between;">
            <div>
              <h2 class="h3">3. Hasil Perbandingan Skenario (Estimasi)</h2>
              <p class="caption-text">Selisih dihitung terhadap <strong>${esc(cmp.items[0].name)}</strong>. Tidak ada satu skenario yang dipaksakan sebagai satu-satunya pilihan benar.</p>
            </div>
            <span class="badge badge-info">Estimasi Deterministik</span>
          </div>

          <div class="grid-3">
            ${cmp.items.map((item) => {
              const res = item.sim.result;
              if (!res) {
                return `<article class="card"><h3 class="h4">${esc(item.name)}</h3><p class="field-error">Input belum valid — perbaiki di editor.</p></article>`;
              }
              const d = item.deltas;
              return `
                <article class="card stack" style="gap: 10px;">
                  <div class="badge-row" style="justify-content: space-between;">
                    <span class="badge ${item.isBaseline ? "badge-primary" : "badge-info"}">${item.isBaseline ? "Baseline" : "Pembanding"}</span>
                    <span class="badge badge-muted">per ${esc(res.unitLabel)}</span>
                  </div>
                  <h3 class="h4">${esc(item.name)}</h3>
                  <div class="list-stack" style="gap: 6px;">
                    <div class="row-item">
                      <span class="caption-text">Total Pengeluaran</span>
                      <div style="text-align: right;">
                        <strong class="tabular">${rp(res.totalSimulatedExpense)}</strong>
                        ${d ? `<div class="caption-text tabular" style="color: ${d.expense <= 0 ? "var(--success)" : "var(--warning)"};">${d.expense === 0 ? "Sama" : d.expense < 0 ? `Lebih hemat ${rp(Math.abs(d.expense))}` : `+${rp(d.expense)}`}</div>` : ""}
                      </div>
                    </div>
                    <div class="row-item">
                      <span class="caption-text">Sisa Saldo Simulasi</span>
                      <div style="text-align: right;">
                        <strong class="tabular" style="color: ${res.isDeficit ? "var(--danger)" : "var(--fg)"};">${rp(res.remainingBalance)}</strong>
                        ${d ? `<div class="caption-text tabular" style="color: ${d.remainingBalance >= 0 ? "var(--success)" : "var(--danger)"};">${d.remainingBalance === 0 ? "Sama" : d.remainingBalance > 0 ? `+${rp(d.remainingBalance)}` : rp(d.remainingBalance)}</div>` : ""}
                      </div>
                    </div>
                    <div class="row-item">
                      <span class="caption-text">Tabungan / ${esc(res.unitLabel)}</span>
                      <div style="text-align: right;">
                        <strong class="tabular">${rp(res.effectiveSavingsContribution)}</strong>
                        ${d && d.contribution !== 0 ? `<div class="caption-text tabular" style="color: ${d.contribution > 0 ? "var(--success)" : "var(--warning)"};">${d.contribution > 0 ? "+" : ""}${rp(d.contribution)}</div>` : ""}
                      </div>
                    </div>
                    <div class="row-item">
                      <span class="caption-text">Estimasi Target</span>
                      <div style="text-align: right;">
                        <strong class="tabular">${esc(res.targetTimeLabel)}</strong>
                        ${d && d.periodsToTarget !== null && d.periodsToTarget !== 0 ? `<div class="caption-text" style="color: ${d.periodsToTarget < 0 ? "var(--success)" : "var(--warning)"};">${d.periodsToTarget < 0 ? `Lebih cepat ${Math.abs(d.periodsToTarget)} ${res.unitLabel}` : `Lebih lama ${d.periodsToTarget} ${res.unitLabel}`}</div>` : ""}
                      </div>
                    </div>
                  </div>
                  <details class="disclosure">
                    <summary>Asumsi skenario ini</summary>
                    <div class="disclosure-body">
                      <ul style="margin: 0; padding-left: 16px;">
                        ${item.sim.assumptions.slice(0, 4).map((a) => `<li>${esc(a)}</li>`).join("")}
                      </ul>
                    </div>
                  </details>
                </article>
              `;
            }).join("")}
          </div>

          <!-- Accessible Grouped SVG Bar Chart -->
          <div class="card">
            <h3 class="h4">Grafik Perbandingan Total Pengeluaran Simulasi</h3>
            <svg viewBox="0 0 360 ${cmp.items.length * 42 + 12}" width="100%" height="${cmp.items.length * 42 + 12}" role="img" aria-labelledby="sl-svg-t sl-svg-d" style="margin-top: 8px;">
              <title id="sl-svg-t">Perbandingan total pengeluaran antar skenario</title>
              <desc id="sl-svg-d">${cmp.items.map((x) => `${x.name}: ${x.sim.result ? rp(x.sim.result.totalSimulatedExpense) : "invalid"}`).join("; ")}</desc>
              ${cmp.items.map((item, idx) => {
                const exp = item.sim.result ? item.sim.result.totalSimulatedExpense : 0;
                const w = Math.max(8, Math.round((exp / maxExpense) * 340));
                const y = idx * 42;
                return `
                  <text x="0" y="${y + 13}" font-size="11" fill="var(--fg)">${esc(item.name)} — ${rp(exp)}</text>
                  <rect x="0" y="${y + 19}" width="${w}" height="14" rx="6" fill="${idx === 0 ? "var(--chart-actual)" : idx === 1 ? "var(--info)" : "var(--chart-projection)"}" />
                `;
              }).join("")}
            </svg>
          </div>

          <!-- Full Accessible Comparison Table -->
          <div class="table-wrap">
            <table class="data-table">
              <thead>
                <tr>
                  <th>Skenario</th>
                  <th class="num">Total Pengeluaran</th>
                  <th class="num">Sisa Saldo</th>
                  <th class="num">Tabungan / Periode</th>
                  <th>Estimasi Waktu Target</th>
                </tr>
              </thead>
              <tbody>
                ${cmp.items.map((x) => {
                  const r = x.sim.result;
                  return `
                    <tr>
                      <td><strong>${esc(x.name)}</strong></td>
                      <td class="num tabular">${r ? rp(r.totalSimulatedExpense) : "—"}</td>
                      <td class="num tabular">${r ? rp(r.remainingBalance) : "—"}</td>
                      <td class="num tabular">${r ? rp(r.effectiveSavingsContribution) : "—"}</td>
                      <td>${r ? esc(r.targetTimeLabel) : "Input belum valid"}</td>
                    </tr>
                  `;
                }).join("")}
              </tbody>
            </table>
          </div>
        </div>
      </section>
    `;
  }

  /* ---------- Shared Engine Inspector Screen ---------- */
  function renderEngineInspector() {
    const wfSim = E.runSimulation(buildWhatIfInput());
    const slCmp = E.compareScenarios(state.slScenarios);
    return `
      <section class="stack">
        <div class="card">
          <span class="badge badge-primary">Arsitektur Bersama · EXEC-001</span>
          <h2 class="h2" style="margin-top: 8px;">Shared Logical Simulation Engine</h2>
          <p class="body-sm muted-text" style="margin-top: 4px;">Baik <strong>What If?</strong> (keputusan tunggal) maupun <strong>Scenario Lab</strong> (perbandingan maks. 3 skenario) memanggil fungsi deterministik yang sama: <code>validateSimulationInput() → runSimulation() → compareScenarios()</code>.</p>
          <div class="grid-2" style="margin-top: 14px;">
            <div class="card-muted">
              <h3 class="h4">1. Output Terkini What If?</h3>
              <p class="caption-text">Status validasi: <strong>${wfSim.valid ? "VALID" : "INVALID"}</strong> · Tracking: <strong>${esc(wfSim.provenance.trackingStatus)}</strong></p>
              <p class="caption-text tabular" style="margin-top: 6px;">Sisa Saldo: <strong>${wfSim.result ? rp(wfSim.result.remainingBalance) : "—"}</strong> · Target: <strong>${wfSim.result ? esc(wfSim.result.targetTimeLabel) : "—"}</strong></p>
            </div>
            <div class="card-muted">
              <h3 class="h4">2. Output Terkini Scenario Lab</h3>
              <p class="caption-text">Skenario aktif: <strong>${slCmp.count}/${slCmp.maxScenarios}</strong> · Semua valid: <strong>${slCmp.valid ? "YA" : "TIDAK"}</strong></p>
              <p class="caption-text" style="margin-top: 6px;">Seluruh item dievaluasi lewat <code>runSimulation()</code> sehingga bebas kontradiksi rumus.</p>
            </div>
          </div>
        </div>
        <div class="card">
          <h3 class="h3">Invarian Integritas Keuangan SAKUVA yang Ditegakkan</h3>
          <ul class="body-sm" style="margin: 10px 0 0; padding-left: 18px; display: flex; flex-direction: column; gap: 6px;">
            <li>Integer Rupiah murni (tanpa floating-point desimal).</li>
            <li>Tidak pernah menciptakan transaksi aktual atau mengubah saldo nyata.</li>
            <li>Status <code>UNKNOWN</code> dan <code>INCOMPLETE</code> tidak pernah diubah menjadi Rp0.</li>
            <li>Status <code>DAILY_SUMMARY</code> bersifat baca-saja (summary-only contract).</li>
            <li>Tidak ada koneksi bank nyata, tidak ada penyimpanan kredensial, tidak ada eksposur data individual ke admin.</li>
          </ul>
        </div>
      </section>
    `;
  }

  /* ---------- Beranda Context Anchor ---------- */
  function renderBerandaContext() {
    const snap = E.ILLUSTRATIVE_ACTUAL_SNAPSHOT;
    return `
      <section class="stack">
        <div class="hero-card">
          <div class="badge-row" style="justify-content: space-between;">
            <span class="badge" style="background: rgb(100 216 163 / 20%); color: #64D8A3;">Data Aktual (Ilustrasi Demo)</span>
            <span class="caption-text" style="color: rgb(255 255 255 / 80%);">${esc(snap.periodLabel)}</span>
          </div>
          <p class="caption-text" style="color: rgb(255 255 255 / 82%); margin-top: 10px;">Saldo tersedia aktual (baca-saja untuk simulasi)</p>
          <p class="h1 tabular" style="margin-top: 4px;">${rp(snap.startingBalance)}</p>
          <p class="caption-text" style="color: rgb(255 255 255 / 84%); margin-top: 4px;">Pemasukan periode ${rp(snap.periodicIncome)} · Pengeluaran aktual ${rp(snap.recurringExpense)} · Tidak berubah saat menjalankan simulasi.</p>
        </div>

        <div class="grid-2">
          <article class="card stack">
            <span class="badge badge-primary">Priority 1 · Keputusan Tunggal</span>
            <h2 class="h3">What If?</h2>
            <p class="body-sm muted-text">Simulasikan pembelian terencana (Rp250.000), target tabungan, pengurangan pengeluaran, dan estimasi waktu mencapai target.</p>
            <button type="button" class="btn btn-primary btn-full" data-screen="WHAT_IF">Buka What If?</button>
          </article>

          <article class="card stack">
            <span class="badge badge-info">Priority 2 · Bandingkan Maks. 3 Skenario</span>
            <h2 class="h3">Scenario Lab</h2>
            <p class="body-sm muted-text">Pilih template terpandu, ubah asumsi, dan bandingkan hingga 3 skenario sisi-ke-sisi secara jernih.</p>
            <button type="button" class="btn btn-secondary btn-full" data-screen="SCENARIO_LAB">Buka Scenario Lab</button>
          </article>
        </div>
      </section>
    `;
  }

  /* ---------- Shell Renderers ---------- */
  function renderSidebar() {
    const nav = document.getElementById("sidebar-nav");
    if (!nav) return;
    const items = [
      { id: "WHAT_IF", label: "What If? (Priority 1)", badge: "P1" },
      { id: "SCENARIO_LAB", label: "Scenario Lab (Priority 2)", badge: "P2" },
      { id: "ENGINE", label: "Shared Simulation Engine", badge: "Core" },
      { id: "BERANDA", label: "Konteks Beranda Aktual", badge: "" },
    ];
    nav.innerHTML = `
      <div>
        <div class="sidebar-group-title">EXEC-001 · Simulasi</div>
        <div class="sidebar-list">
          ${items.map((it) => `
            <button type="button" class="sidebar-item ${state.screen === it.id ? "is-active" : ""}" data-screen="${it.id}" ${state.screen === it.id ? 'aria-current="page"' : ""}>
              <span>${esc(it.label)}</span>
              ${it.badge ? `<span class="badge badge-primary" style="font-size: 11px; min-height: 20px; padding: 1px 7px;">${it.badge}</span>` : ""}
            </button>
          `).join("")}
        </div>
      </div>
    `;
  }

  function renderTopBar() {
    const bar = document.getElementById("app-topbar");
    if (!bar) return;
    const titles = {
      WHAT_IF: ["What If? — Simulasi Keputusan Tunggal", "Priority 1 · Shared Logical Simulation Engine"],
      SCENARIO_LAB: ["Scenario Lab — Perbandingan Skenario", `Priority 2 · ${state.slScenarios.length}/${E.MAX_SCENARIOS} Skenario Aktif`],
      ENGINE: ["Shared Logical Simulation Engine", "User Input → Validation → Simulation → Result"],
      BERANDA: ["Beranda SAKUVA (Konteks Data Aktual)", "Periode Des 2026 · Data Ilustrasi"],
    };
    const [t, sub] = titles[state.screen] || titles.WHAT_IF;
    bar.innerHTML = `
      <div>
        <h1 class="topbar-title">${esc(t)}</h1>
        <div class="topbar-sub">${esc(sub)}</div>
      </div>
      <span class="badge badge-info">Estimasi · In-Memory</span>
    `;
  }

  function renderBottomNav() {
    const nav = document.getElementById("mobile-bottom-nav");
    if (!nav) return;
    // Strictly 5 tabs honoring SAKUVA's 5-tab mobile architecture
    const tabs = [
      { id: "BERANDA", label: "Beranda", icon: ICONS.home },
      { id: "WHAT_IF", label: "What If?", icon: ICONS.whatif },
      { id: "SCENARIO_LAB", label: "Scenario", icon: ICONS.lab },
      { id: "ENGINE", label: "Engine", icon: ICONS.engine },
      { id: "BERANDA", label: "Aktual", icon: ICONS.profile, isProfileInfo: true },
    ];
    nav.innerHTML = tabs.map((t) => `
      <button type="button" class="nav-tab ${!t.isProfileInfo && state.screen === t.id ? "is-active" : ""}" data-screen="${t.id}" ${t.isProfileInfo ? 'data-toast="Profil & persetujuan (termasuk <18 tahun) tetap mengikuti tata kelola SAKUVA."' : ""}>
        ${t.icon}
        <span>${t.label}</span>
      </button>
    `).join("");
  }

  function render() {
    document.documentElement.setAttribute("data-viewport", state.viewport);
    document.documentElement.setAttribute("data-theme", state.theme);
    renderSidebar();
    renderTopBar();
    renderBottomNav();

    const main = document.getElementById("main-content");
    if (!main) return;
    if (state.screen === "WHAT_IF") main.innerHTML = renderWhatIf();
    else if (state.screen === "SCENARIO_LAB") main.innerHTML = renderScenarioLab();
    else if (state.screen === "ENGINE") main.innerHTML = renderEngineInspector();
    else main.innerHTML = renderBerandaContext();
  }

  /* ---------- Event Delegation ---------- */
  document.addEventListener("click", (e) => {
    const btn = e.target.closest("button");
    if (!btn) return;

    if (btn.dataset.toast) showToast(btn.dataset.toast);

    if (btn.id === "btn-vp-mobile") {
      state.viewport = "mobile";
      btn.classList.add("is-active");
      btn.setAttribute("aria-pressed", "true");
      document.getElementById("btn-vp-desktop").classList.remove("is-active");
      document.getElementById("btn-vp-desktop").setAttribute("aria-pressed", "false");
      render();
      return;
    }

    if (btn.id === "btn-vp-desktop") {
      state.viewport = "desktop";
      btn.classList.add("is-active");
      btn.setAttribute("aria-pressed", "true");
      document.getElementById("btn-vp-mobile").classList.remove("is-active");
      document.getElementById("btn-vp-mobile").setAttribute("aria-pressed", "false");
      render();
      return;
    }

    if (btn.id === "btn-theme-light") {
      state.theme = "light";
      btn.classList.add("is-active");
      btn.setAttribute("aria-pressed", "true");
      document.getElementById("btn-theme-dark").classList.remove("is-active");
      document.getElementById("btn-theme-dark").setAttribute("aria-pressed", "false");
      render();
      return;
    }

    if (btn.id === "btn-theme-dark") {
      state.theme = "dark";
      btn.classList.add("is-active");
      btn.setAttribute("aria-pressed", "true");
      document.getElementById("btn-theme-light").classList.remove("is-active");
      document.getElementById("btn-theme-light").setAttribute("aria-pressed", "false");
      render();
      return;
    }

    if (btn.id === "btn-reset-all") {
      const vp = state.viewport;
      const th = state.theme;
      state = createInitialState();
      state.viewport = vp;
      state.theme = th;
      render();
      showToast("Semua simulasi di-reset ke nilai default ilustrasi.");
      return;
    }

    if (btn.dataset.screen) {
      state.screen = btn.dataset.screen;
      render();
      return;
    }

    if (btn.dataset.wfMode) {
      state.wfMode = btn.dataset.wfMode;
      render();
      return;
    }

    if (btn.dataset.wfStatus) {
      state.wfRaw.trackingStatus = btn.dataset.wfStatus;
      const meta = E.TRACKING_STATUS_META[btn.dataset.wfStatus];
      if (meta && meta.requiresManualAssumptions) {
        state.wfRaw.usingManualAssumptions = true;
      }
      render();
      return;
    }

    if (btn.dataset.wfUnit) {
      state.wfRaw.periodUnit = btn.dataset.wfUnit;
      render();
      return;
    }

    if (btn.dataset.wfQuick) {
      const [field, val] = btn.dataset.wfQuick.split("||");
      state.wfRaw[field] = val;
      state.wfRaw.usingManualAssumptions = true;
      render();
      return;
    }

    if (btn.id === "btn-wf-restore-actual") {
      state.wfRaw.trackingStatus = "COMPLETE";
      state.wfRaw.usingManualAssumptions = false;
      state.wfRaw.startingBalance = String(E.ILLUSTRATIVE_ACTUAL_SNAPSHOT.startingBalance);
      state.wfRaw.recurringExpense = String(E.ILLUSTRATIVE_ACTUAL_SNAPSHOT.categoryBaseline[state.wfRaw.category] || 300000);
      render();
      showToast("Nilai dikembalikan ke snapshot Data Aktual ilustrasi.");
      return;
    }

    if (btn.id === "btn-wf-send-to-lab") {
      const wfInp = buildWhatIfInput();
      const baseCopy = Object.assign({}, wfInp, { id: "sc-from-wf-1", name: "A · Dari What If? (Baseline)" });
      const altCopy = Object.assign({}, wfInp, {
        id: "sc-from-wf-2",
        name: "B · Alternatif Hemat + Tunda",
        plannedPurchase: Math.max(0, Math.round((wfInp.plannedPurchase * 0.5) / 5000) * 5000),
        baseSavingsContribution: wfInp.baseSavingsContribution + 50000,
        usingManualAssumptions: true,
      });
      state.slTemplateId = "custom-from-wf";
      state.slScenarios = [baseCopy, altCopy];
      state.slEditingId = baseCopy.id;
      state.screen = "SCENARIO_LAB";
      render();
      showToast("Asumsi What If? dikirim ke Scenario Lab untuk dibandingkan.");
      return;
    }

    if (btn.dataset.slTpl) {
      const tpl = E.SCENARIO_TEMPLATES.find((t) => t.id === btn.dataset.slTpl);
      if (tpl) {
        state.slTemplateId = tpl.id;
        state.slScenarios = clone(tpl.scenarios);
        state.slEditingId = state.slScenarios[0].id;
        render();
        showToast(`Template "${tpl.title}" dimuat.`);
      }
      return;
    }

    if (btn.dataset.slSelect) {
      state.slEditingId = btn.dataset.slSelect;
      render();
      return;
    }

    if (btn.id === "btn-sl-add") {
      if (state.slScenarios.length >= E.MAX_SCENARIOS) return;
      const base = clone(state.slScenarios[0]);
      const nextNum = state.slScenarios.length + 1;
      base.id = `sc-custom-${Date.now()}`;
      base.name = `${String.fromCharCode(64 + nextNum)} · Variasi Hemat Baru`;
      base.expenseReduction = Math.min(base.recurringExpense, base.expenseReduction + 50000);
      base.usingManualAssumptions = true;
      state.slScenarios.push(base);
      state.slEditingId = base.id;
      render();
      showToast(`Skenario baru ditambahkan (${state.slScenarios.length}/${E.MAX_SCENARIOS}).`);
      return;
    }

    if (btn.dataset.slDup) {
      if (state.slScenarios.length >= E.MAX_SCENARIOS) return;
      const src = state.slScenarios.find((s) => s.id === btn.dataset.slDup);
      if (!src) return;
      const copy = clone(src);
      copy.id = `sc-dup-${Date.now()}`;
      copy.name = `${src.name} (Salinan)`;
      copy.usingManualAssumptions = true;
      state.slScenarios.push(copy);
      state.slEditingId = copy.id;
      render();
      showToast("Skenario diduplikasi.");
      return;
    }

    if (btn.dataset.slDel) {
      if (state.slScenarios.length <= 1) return;
      state.slScenarios = state.slScenarios.filter((s) => s.id !== btn.dataset.slDel);
      state.slEditingId = state.slScenarios[0].id;
      render();
      showToast("Skenario dihapus dari sesi perbandingan.");
      return;
    }
  });

  document.addEventListener("change", (e) => {
    const el = e.target;
    if (el.dataset && el.dataset.wfField) {
      state.wfRaw[el.dataset.wfField] = el.value;
      state.wfRaw.usingManualAssumptions = true;
      render();
      return;
    }
    if (el.dataset && el.dataset.slField) {
      const sc = state.slScenarios.find((s) => s.id === state.slEditingId);
      if (!sc) return;
      const f = el.dataset.slField;
      if (f === "name") {
        sc.name = el.value.trim() || "Skenario";
      } else {
        const parsed = parseNumericField(el.value);
        sc[f] = parsed;
        sc.usingManualAssumptions = true;
      }
      render();
    }
  });

  render();
})();
