import assert from "node:assert/strict";
import { afterEach, test } from "node:test";
import React from "react";
import { JSDOM } from "jsdom";

const dom = new JSDOM("<!doctype html><html><body></body></html>", {
  url: "http://localhost:3000/scenario-lab",
});
globalThis.IS_REACT_ACT_ENVIRONMENT = true;
globalThis.window = dom.window;
globalThis.self = dom.window;
globalThis.document = dom.window.document;
globalThis.HTMLElement = dom.window.HTMLElement;
globalThis.Element = dom.window.Element;
globalThis.HTMLInputElement = dom.window.HTMLInputElement;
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

const { ScenarioLabWorkspace } = await import(
  "../components/portal/scenario-lab-workspace.tsx"
);
const { default: ScenarioLabLoading } = await import(
  "../app/(user)/scenario-lab/loading.tsx"
);

afterEach(() => {
  cleanup();
});

test("ScenarioLabLoading renders accessible loading state without synthetic Rupiah", () => {
  const view = render(React.createElement(ScenarioLabLoading));
  const main = view.getByRole("status");
  assert.equal(main.getAttribute("aria-busy"), "true");
  assert.equal(/Rp\s?\d/.test(main.textContent ?? ""), false);
});

test("ScenarioLabWorkspace walks all 6 stages, supports custom parameters, multi-variation comparison, and read-only Step 6 reflection", () => {
  const view = render(React.createElement(ScenarioLabWorkspace));

  // Step 1: Open custom builder and apply custom scenario
  fireEvent.click(
    view.getByRole("button", { name: /Buat Skenario Kustom/i }),
  );
  assert.ok(view.getByTestId("scenario-lab-custom-builder"));
  fireEvent.click(
    view.getByRole("button", { name: "Terapkan Skenario Kustom" }),
  );
  assert.ok(view.getByText(/SL-CUSTOM · Skenario Mingguan Saya/));

  // Switch to SL-02 to test binary optional decision + multi-variation comparison
  fireEvent.click(view.getByRole("button", { name: /SL-02/i }));
  fireEvent.click(
    view.getByRole("button", { name: /Mulai Rencana Alokasi/i }),
  );

  // Step 2: sticky bar present & opt-in neutral button matches exact approved copy
  assert.ok(view.getByTestId("scenario-lab-sticky-bar"));
  fireEvent.click(
    view.getByRole("button", { name: "Isi Contoh Netral — Bukan Patokan" }),
  );
  fireEvent.click(
    view.getByRole("button", { name: /Lanjut ke Kejadian Tak Terduga/i }),
  );

  // Step 3: neutral phrasing (never "defisit")
  const step3Text =
    view.getByTestId("scenario-lab-step3-impact").textContent ?? "";
  assert.equal(step3Text.toLowerCase().includes("defisit"), false);
  fireEvent.click(
    view.getByRole("button", { name: /Lanjut ke Penyesuaian/i }),
  );

  // Step 4 -> Step 5: save Variation 1 (decline optional)
  assert.ok(view.getByTestId("scenario-lab-sticky-bar"));
  fireEvent.click(view.getByRole("button", { name: /Lihat Perbandingan/i }));
  fireEvent.click(
    view.getByRole("button", { name: /Simpan ke Perbandingan/i }),
  );
  assert.ok(view.getByTestId("scenario-lab-multi-comparison"));

  // Try Variation 2 (accept optional Rp180.000) and compare side-by-side
  fireEvent.click(
    view.getByRole("button", { name: /Coba Variasi Keputusan Lain/i }),
  );
  fireEvent.click(
    view.getByRole("button", { name: /Ikut \/ Beli \(Rp180\.000\)/i }),
  );
  fireEvent.click(view.getByRole("button", { name: /Lihat Perbandingan/i }));
  fireEvent.click(
    view.getByRole("button", { name: /Simpan ke Perbandingan/i }),
  );
  assert.ok(view.getByText(/SL-02 · Variasi #1/));
  assert.ok(view.getByText(/SL-02 · Variasi #2/));

  // Step 6: read-only reflection prompts, ZERO inputs/textareas
  fireEvent.click(
    view.getByRole("button", { name: /Lanjut ke Refleksi Mandiri/i }),
  );
  const reflectionCard = view.getByTestId("scenario-lab-reflection-card");
  assert.equal(reflectionCard.querySelectorAll("input, textarea").length, 0);
});
