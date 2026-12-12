import assert from "node:assert/strict";
import { afterEach, test } from "node:test";
import React from "react";
import { JSDOM } from "jsdom";

const dom = new JSDOM("<!doctype html><html><body></body></html>", {
  url: "http://localhost:3000/settings",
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
const { isCategory } = await import("../schemas/financial.ts");
const { CategoryManagementList } = await import(
  "../components/portal/category-management-list.tsx"
);
const { PasswordInput } = await import(
  "../components/auth/password-input.tsx"
);

afterEach(() => {
  cleanup();
});

test("UX-W02: isCategory validates is_system boolean and remains backwards-compatible", () => {
  assert.equal(
    isCategory({
      id: "cat-sys",
      name: "Makan",
      transaction_type: "EXPENSE",
      is_active: true,
      is_system: true,
    }),
    true,
  );
  assert.equal(
    isCategory({
      id: "cat-user",
      name: "Kopi",
      transaction_type: "EXPENSE",
      is_active: true,
      is_system: false,
    }),
    true,
  );
  assert.equal(
    isCategory({
      id: "cat-legacy",
      name: "Transport",
      transaction_type: "EXPENSE",
      is_active: true,
    }),
    true,
  );
  assert.equal(
    isCategory({
      id: "cat-bad",
      name: "Invalid",
      transaction_type: "EXPENSE",
      is_active: true,
      is_system: "yes",
    }),
    false,
  );
});

test("UX-W02 / WEB-007: system categories render read-only without edit/deactivate controls while user categories stay editable", () => {
  const noop = async () => {};
  const { container } = render(
    React.createElement(CategoryManagementList, {
      categories: [
        {
          id: "sys-food",
          name: "Makan",
          transaction_type: "EXPENSE",
          is_active: true,
          is_system: true,
        },
        {
          id: "usr-coffee",
          name: "Kopi Kampus",
          transaction_type: "EXPENSE",
          is_active: true,
          is_system: false,
        },
      ],
      updateCategoryAction: noop,
      deleteCategoryAction: noop,
    }),
  );

  const systemCard = container.querySelector('[data-category-origin="system"]');
  const userCard = container.querySelector('[data-category-origin="user"]');
  assert.ok(systemCard, "Expected system category card");
  assert.ok(userCard, "Expected user-owned category card");

  assert.match(systemCard.textContent ?? "", /Bawaan Sistem/);
  assert.match(systemCard.textContent ?? "", /hanya-baca/i);
  assert.equal(systemCard.querySelectorAll("form").length, 0);
  assert.equal(systemCard.querySelectorAll("button").length, 0);
  assert.equal(systemCard.querySelectorAll("input").length, 0);

  assert.equal(userCard.querySelectorAll("form").length, 2);
  assert.match(userCard.textContent ?? "", /Perbarui/);
  assert.match(userCard.textContent ?? "", /Nonaktifkan/);
});

test("UX-W01: PasswordInput toggles visibility with accessible aria-label and aria-pressed", () => {
  const { container } = render(
    React.createElement(PasswordInput, {
      id: "login-password",
      name: "password",
      placeholder: "Masukkan kata sandi",
      required: true,
    }),
  );

  const input = container.querySelector("#login-password");
  const toggleButton = container.querySelector('button[type="button"]');
  assert.ok(input instanceof HTMLInputElement);
  assert.ok(toggleButton instanceof HTMLButtonElement);

  assert.equal(input.type, "password");
  assert.equal(input.required, true);
  assert.equal(toggleButton.getAttribute("aria-pressed"), "false");
  assert.equal(
    toggleButton.getAttribute("aria-label"),
    "Tampilkan kata sandi",
  );

  fireEvent.click(toggleButton);
  assert.equal(input.type, "text");
  assert.equal(toggleButton.getAttribute("aria-pressed"), "true");
  assert.equal(
    toggleButton.getAttribute("aria-label"),
    "Sembunyikan kata sandi",
  );

  fireEvent.click(toggleButton);
  assert.equal(input.type, "password");
  assert.equal(toggleButton.getAttribute("aria-pressed"), "false");
  assert.equal(
    toggleButton.getAttribute("aria-label"),
    "Tampilkan kata sandi",
  );
});
