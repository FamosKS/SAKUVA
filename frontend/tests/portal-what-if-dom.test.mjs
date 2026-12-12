import assert from "node:assert/strict";
import { afterEach, test } from "node:test";
import React from "react";
import { JSDOM } from "jsdom";

const dom = new JSDOM("<!doctype html><html><body></body></html>", {
  url: "http://localhost:3000/what-if",
});
globalThis.IS_REACT_ACT_ENVIRONMENT = true;
globalThis.window = dom.window;
globalThis.self = dom.window;
globalThis.document = dom.window.document;
globalThis.HTMLElement = dom.window.HTMLElement;
globalThis.Element = dom.window.Element;
globalThis.HTMLInputElement = dom.window.HTMLInputElement;
globalThis.HTMLSelectElement = dom.window.HTMLSelectElement;
globalThis.HTMLButtonElement = dom.window.HTMLButtonElement;
globalThis.Node = dom.window.Node;
globalThis.Event = dom.window.Event;
globalThis.CustomEvent = dom.window.CustomEvent;
globalThis.MutationObserver = dom.window.MutationObserver;
Object.defineProperty(globalThis, "navigator", {
  value: dom.window.navigator,
  configurable: true,
});

const { cleanup, fireEvent, render } = await import("@testing-library/react");

const { WhatIfWorkspace } = await import(
  "../components/portal/what-if-workspace.tsx"
);
const { default: WhatIfLoading } = await import(
  "../app/(user)/what-if/loading.tsx"
);

afterEach(() => {
  cleanup();
});

const samplePeriod = {
  id: "p-1",
  name: "Desember 2026",
  start_date: "2026-11-18",
  end_date: "2026-12-17",
  opening_balance: 200_000,
  status: "ACTIVE",
};

const sampleActual = {
  availability: "loaded",
  periodId: "p-1",
  periodName: "Desember 2026",
  availableBalance: 800_000,
  totalIncome: 1_500_000,
  totalExpense: 900_000,
  trackingStatus: "COMPLETE",
  categories: [
    {
      categoryId: "cat-food",
      categoryName: "Makan",
      actualAmount: 400_000,
      sharePercentage: 80,
    },
    {
      categoryId: "cat-snack",
      categoryName: "Jajan",
      actualAmount: 100_000,
      sharePercentage: 20,
    },
  ],
};

test("WhatIfLoading renders accessible loading state with zero synthetic Rupiah", () => {
  const view = render(React.createElement(WhatIfLoading));
  const main = view.getByRole("status");
  assert.equal(main.getAttribute("aria-busy"), "true");
  assert.equal(/Rp\s?\d/.test(main.textContent ?? ""), false);
});

test("WhatIfWorkspace computes live purchase, reduction without false deficit, category breakdown, and validation errors", () => {
  const view = render(
    React.createElement(WhatIfWorkspace, {
      periods: [samplePeriod],
      selectedPeriod: samplePeriod,
      actual: sampleActual,
      loadError: null,
    }),
  );

  // Initial purchase mode: 800k - 250k = 550k (31%)
  assert.ok(view.getByText(/Simulasi Hipotetis — Tidak Mengubah Data Aktual/i));
  assert.ok(view.getAllByText("Rp550.000").length >= 1);
  assert.ok(view.getByText("31%"));
  assert.ok(view.getByText("Perbandingan Sebelum vs. Sesudah (Simulasi)"));
  assert.ok(view.getByText("Rincian Kategori Pengeluaran (Simulasi)"));

  // Category reduction simulation updates simulated total and applies to reduction mode
  const catInput = view.container.querySelector("#cat-cut-cat-food");
  assert.ok(catInput);
  fireEvent.change(catInput, { target: { value: "100000" } });
  assert.equal(
    (view.container.textContent ?? "").includes("Setelah: Rp300.000"),
    true,
  );

  fireEvent.click(
    view.getByRole("button", { name: "Terapkan ke Simulasi Pengurangan" }),
  );
  // No false deficit banner in reduction mode!
  assert.equal(view.queryByTestId("what-if-deficit-banner"), null);

  // Invalid decimal Rupiah triggers validation error card
  const reductionInput = view.getByLabelText(/Total Pengurangan Pengeluaran/i);
  fireEvent.change(reductionInput, { target: { value: "12.5" } });
  assert.ok(view.getByTestId("what-if-validation-error"));
});

test("WhatIfWorkspace disables actual balance on UNKNOWN tracking and stays valid in reduction mode without false deficit", () => {
  const view = render(
    React.createElement(WhatIfWorkspace, {
      periods: [samplePeriod],
      selectedPeriod: samplePeriod,
      actual: { ...sampleActual, trackingStatus: "UNKNOWN" },
      loadError: null,
    }),
  );

  const actualCheckbox = view.getByLabelText(
    /Gunakan saldo aktual sebagai saldo awal/i,
  );
  assert.equal(actualCheckbox.disabled, true);
  assert.equal(actualCheckbox.checked, false);

  fireEvent.click(view.getByRole("button", { name: "Kurangi Pengeluaran" }));
  // Manual balance 800k - 225k = 575k -> no false deficit banner!
  assert.equal(view.queryByTestId("what-if-deficit-banner"), null);
  assert.ok(view.getAllByText("Rp575.000").length >= 1);
});
