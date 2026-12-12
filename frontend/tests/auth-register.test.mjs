import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import { resolve } from "node:path";
import { afterEach, test } from "node:test";
import React from "react";
import { JSDOM } from "jsdom";

const dom = new JSDOM("<!doctype html><html><body></body></html>", {
  url: "http://localhost:3000/register",
});
globalThis.IS_REACT_ACT_ENVIRONMENT = true;
globalThis.window = dom.window;
globalThis.self = dom.window;
globalThis.document = dom.window.document;
globalThis.HTMLElement = dom.window.HTMLElement;
globalThis.Element = dom.window.Element;
globalThis.HTMLInputElement = dom.window.HTMLInputElement;
globalThis.HTMLFormElement = dom.window.HTMLFormElement;
globalThis.HTMLButtonElement = dom.window.HTMLButtonElement;
globalThis.HTMLAnchorElement = dom.window.HTMLAnchorElement;
globalThis.Node = dom.window.Node;
globalThis.Event = dom.window.Event;
globalThis.CustomEvent = dom.window.CustomEvent;
globalThis.MutationObserver = dom.window.MutationObserver;
Object.defineProperty(globalThis, "navigator", {
  value: dom.window.navigator,
  configurable: true,
});

const { cleanup, fireEvent, render, waitFor } = await import(
  "@testing-library/react"
);

const frontendRoot = resolve(import.meta.dirname, "..");

afterEach(() => {
  cleanup();
});

async function loadRegisterModules() {
  const registerLib = await import("../lib/auth/register.ts");
  const registerFormMod = await import("../components/auth/register-form.tsx");
  const authShellMod = await import("../components/auth-shell.tsx");
  return {
    ...registerLib,
    RegisterForm: registerFormMod.RegisterForm,
    AuthShell: authShellMod.AuthShell,
  };
}

test("REG-01 & REG-03 & REG-14: /register route exists and renders required heading, subtitle, fields, CTA, login link, and responsive shell", async () => {
  const pagePath = resolve(frontendRoot, "app/register/page.tsx");
  assert.equal(existsSync(pagePath), true, "app/register/page.tsx must exist");
  const pageSource = readFileSync(pagePath, "utf8");
  assert.match(pageSource, /Buat Akun SAKUVA/);
  assert.match(pageSource, /Mulai kelola uangmu dengan lebih terarah\./);

  const { AuthShell, RegisterForm } = await loadRegisterModules();
  const { container, getByLabelText, getByRole } = render(
    React.createElement(
      AuthShell,
      {
        title: "Buat Akun SAKUVA",
        subtitle: "Mulai kelola uangmu dengan lebih terarah.",
      },
      React.createElement(RegisterForm, {
        createClient: () => {
          throw new Error("should not call client on render");
        },
      }),
    ),
  );

  assert.equal(
    getByRole("heading", { level: 1 }).textContent,
    "Buat Akun SAKUVA",
  );
  assert.match(
    container.textContent ?? "",
    /Mulai kelola uangmu dengan lebih terarah\./,
  );
  assert.ok(getByLabelText("Nama lengkap") instanceof HTMLInputElement);
  assert.ok(getByLabelText("Email") instanceof HTMLInputElement);
  assert.ok(getByLabelText("Password") instanceof HTMLInputElement);
  assert.ok(getByLabelText("Konfirmasi password") instanceof HTMLInputElement);

  const submitButton = getByRole("button", { name: "Buat Akun" });
  assert.equal(submitButton.getAttribute("type"), "submit");

  const loginLink = getByRole("link", { name: "Masuk" });
  assert.equal(loginLink.getAttribute("href"), "/login");
  assert.match(container.textContent ?? "", /Sudah punya akun\?\s*Masuk/);

  assert.ok(container.querySelector(".auth-shell-main"));
  const toggleButtons = container.querySelectorAll(
    'button[aria-label="Tampilkan kata sandi"]',
  );
  assert.equal(toggleButtons.length, 2);
});

test("REG-02 & REG-13: /login links to /register while preserving existing login form and admin signIn behavior", async () => {
  const loginSource = readFileSync(
    resolve(frontendRoot, "app/login/page.tsx"),
    "utf8",
  );
  assert.match(loginSource, /Belum punya akun\?/);
  assert.match(loginSource, /href="\/register"/);
  assert.match(loginSource, />\s*Daftar\s*</);
  assert.match(loginSource, /Masuk ke SAKUVA/);
  assert.match(loginSource, /action=\{login\}/);

  const { signIn } = await import("../lib/auth/actions.ts");
  const adminClient = {
    auth: {
      signInWithPassword: async () => ({ error: null }),
      getUser: async () => ({
        data: {
          user: {
            id: "admin-1",
            app_metadata: { role: "admin" },
          },
        },
        error: null,
      }),
      signOut: async () => ({ error: null }),
    },
  };
  assert.deepEqual(await signIn(adminClient, "admin@example.test", "secret"), {
    ok: true,
    redirectTo: "/admin",
  });
});

test("REG-04: required-field validation rejects empty inputs without calling Supabase", async () => {
  const { RegisterForm } = await loadRegisterModules();
  let signUpCalls = 0;
  const { container, getByRole } = render(
    React.createElement(RegisterForm, {
      createClient: () => ({
        auth: {
          signUp: async () => {
            signUpCalls += 1;
            return { data: { user: null, session: null }, error: null };
          },
          signOut: async () => ({ error: null }),
        },
      }),
    }),
  );

  fireEvent.click(getByRole("button", { name: "Buat Akun" }));

  assert.equal(signUpCalls, 0);
  const text = container.textContent ?? "";
  assert.match(text, /Nama lengkap wajib diisi\./);
  assert.match(text, /Email wajib diisi\./);
  assert.match(text, /Password wajib diisi\./);
  assert.match(text, /Konfirmasi password wajib diisi\./);
});

test("REG-05: invalid email format is rejected before calling Supabase", async () => {
  const { RegisterForm } = await loadRegisterModules();
  let signUpCalls = 0;
  const { container, getByLabelText, getByRole } = render(
    React.createElement(RegisterForm, {
      createClient: () => ({
        auth: {
          signUp: async () => {
            signUpCalls += 1;
            return { data: { user: null, session: null }, error: null };
          },
          signOut: async () => ({ error: null }),
        },
      }),
    }),
  );

  fireEvent.change(getByLabelText("Nama lengkap"), {
    target: { value: "Alya Pratama" },
  });
  fireEvent.change(getByLabelText("Email"), {
    target: { value: "bukan-email-valid" },
  });
  fireEvent.change(getByLabelText("Password"), {
    target: { value: "rahasia123" },
  });
  fireEvent.change(getByLabelText("Konfirmasi password"), {
    target: { value: "rahasia123" },
  });
  fireEvent.click(getByRole("button", { name: "Buat Akun" }));

  assert.equal(signUpCalls, 0);
  assert.match(container.textContent ?? "", /Format email tidak valid\./);
});

test("REG-06: password policy (< 6 chars) and password mismatch are rejected before calling Supabase", async () => {
  const { validateRegistrationInput } = await loadRegisterModules();

  const shortResult = validateRegistrationInput({
    fullName: "Alya Pratama",
    email: "alya@example.test",
    password: "12345",
    confirmPassword: "12345",
  });
  assert.equal(shortResult.ok, false);
  assert.equal(shortResult.fieldErrors.password, "Password minimal 6 karakter.");

  const mismatchResult = validateRegistrationInput({
    fullName: "Alya Pratama",
    email: "alya@example.test",
    password: "password123",
    confirmPassword: "password456",
  });
  assert.equal(mismatchResult.ok, false);
  assert.equal(
    mismatchResult.fieldErrors.confirmPassword,
    "Konfirmasi password tidak cocok.",
  );
});

test("REG-07 & REG-08 & POST-REG: loading state prevents duplicates, clears auto-created session via signOut, shows success without redirecting, and exposes Masuk ke SAKUVA link", async () => {
  const { RegisterForm } = await loadRegisterModules();
  let signUpCalls = 0;
  const signOutCalls = [];
  let resolveSignUp;
  const pendingSignUp = new Promise((resolvePromise) => {
    resolveSignUp = resolvePromise;
  });

  const { container, getByLabelText, getByRole, queryByRole } = render(
    React.createElement(RegisterForm, {
      createClient: () => ({
        auth: {
          signUp: async () => {
            signUpCalls += 1;
            return pendingSignUp;
          },
          signOut: async (options) => {
            signOutCalls.push(options);
            return { error: null };
          },
        },
      }),
    }),
  );

  fireEvent.change(getByLabelText("Nama lengkap"), {
    target: { value: "Alya Pratama" },
  });
  fireEvent.change(getByLabelText("Email"), {
    target: { value: "alya@example.test" },
  });
  fireEvent.change(getByLabelText("Password"), {
    target: { value: "rahasia123" },
  });
  fireEvent.change(getByLabelText("Konfirmasi password"), {
    target: { value: "rahasia123" },
  });

  const form = container.querySelector("form");
  assert.ok(form instanceof HTMLFormElement);

  fireEvent.submit(form);
  fireEvent.submit(form);
  fireEvent.submit(form);

  assert.equal(signUpCalls, 1);
  assert.equal(form.getAttribute("aria-busy"), "true");
  const loadingBtn = getByRole("button", { name: "Membuat Akun..." });
  assert.equal(loadingBtn.disabled, true);

  resolveSignUp({
    data: {
      user: {
        id: "user-123",
        app_metadata: { provider: "email" },
        identities: [{ id: "id-1" }],
      },
      session: { access_token: "synthetic-token" },
    },
    error: null,
  });

  await waitFor(() => {
    const statusBanner = container.querySelector('[role="status"]');
    assert.ok(statusBanner, "Expected registration success status banner");
    assert.match(statusBanner.textContent ?? "", /berhasil dibuat/i);
  });

  // Must remain on /register (no silent redirect to / or /onboarding)
  assert.equal(window.location.pathname, "/register");
  // Must clear the auto-created signup session locally so user must explicitly sign in
  assert.deepEqual(signOutCalls, [{ scope: "local" }]);
  // Must expose explicit "Masuk ke SAKUVA" link to /login
  const loginCta = getByRole("link", { name: "Masuk ke SAKUVA" });
  assert.equal(loginCta.getAttribute("href"), "/login");
  // Form submit button should no longer be shown in dedicated success state
  assert.equal(queryByRole("button", { name: "Buat Akun" }), null);
});

test("REG-09 & REG-12 & POST-REG LOGIN: signUp sends safe student payload, clears signup session without redirect, and newly registered credentials can log in as student", async () => {
  const { registerWithSupabase } = await loadRegisterModules();
  const { signIn } = await import("../lib/auth/actions.ts");

  const capturedPayloads = [];
  const signOutCalls = [];
  const registeredAccounts = new Map();

  const fakeClient = {
    auth: {
      signUp: async (payload) => {
        capturedPayloads.push(payload);
        registeredAccounts.set(payload.email, {
          id: "user-new",
          password: payload.password,
          app_metadata: { provider: "email" },
          user_metadata: { role: "admin", ...payload.options.data },
        });
        return {
          data: {
            user: {
              id: "user-new",
              app_metadata: { provider: "email" },
              user_metadata: { role: "admin", display_name: "Alya Pratama" },
              identities: [{ id: "id-1" }],
            },
            session: { access_token: "synthetic-session-token" },
          },
          error: null,
        };
      },
      signOut: async (options) => {
        signOutCalls.push(options);
        return { error: null };
      },
      signInWithPassword: async ({ email, password }) => {
        const account = registeredAccounts.get(email);
        if (!account || account.password !== password) {
          return { error: { message: "Invalid login credentials" } };
        }
        return { error: null };
      },
      getUser: async () => {
        const account = registeredAccounts.get("alya@example.test");
        return {
          data: { user: account ?? null },
          error: null,
        };
      },
    },
  };

  const result = await registerWithSupabase(
    fakeClient,
    {
      fullName: "  Alya Pratama  ",
      email: "  Alya@Example.Test  ",
      password: "PasswordAman123",
      confirmPassword: "PasswordAman123",
    },
    { emailRedirectTo: "http://localhost:3000/login" },
  );

  assert.equal(capturedPayloads.length, 1);
  assert.deepEqual(capturedPayloads[0], {
    email: "alya@example.test",
    password: "PasswordAman123",
    options: {
      data: {
        display_name: "Alya Pratama",
      },
      emailRedirectTo: "http://localhost:3000/login",
    },
  });
  assert.equal("role" in capturedPayloads[0].options.data, false);
  assert.equal("app_metadata" in capturedPayloads[0].options, false);
  assert.deepEqual(signOutCalls, [{ scope: "local" }]);

  assert.equal(result.ok, true);
  assert.equal(result.status, "registered");
  assert.equal(result.requiresEmailConfirmation, false);
  assert.equal(result.sessionCleared, true);
  assert.equal("redirectTo" in result, false);

  // Explicit subsequent login with newly created credentials succeeds as student ("/dashboard"), never "/admin"
  const loginResult = await signIn(
    fakeClient,
    "alya@example.test",
    "PasswordAman123",
  );
  assert.deepEqual(loginResult, { ok: true, redirectTo: "/dashboard" });
});

test("REG-10: email confirmation flow preserves confirmation notice and Masuk ke SAKUVA link without calling signOut", async () => {
  const { RegisterForm } = await loadRegisterModules();
  let signOutCalls = 0;
  const { container, getByLabelText, getByRole } = render(
    React.createElement(RegisterForm, {
      createClient: () => ({
        auth: {
          signUp: async () => ({
            data: {
              user: {
                id: "user-confirm",
                identities: [{ id: "id-confirm" }],
              },
              session: null,
            },
            error: null,
          }),
          signOut: async () => {
            signOutCalls += 1;
            return { error: null };
          },
        },
      }),
    }),
  );

  fireEvent.change(getByLabelText("Nama lengkap"), {
    target: { value: "Budi Santoso" },
  });
  fireEvent.change(getByLabelText("Email"), {
    target: { value: "budi@example.test" },
  });
  fireEvent.change(getByLabelText("Password"), {
    target: { value: "rahasia123" },
  });
  fireEvent.change(getByLabelText("Konfirmasi password"), {
    target: { value: "rahasia123" },
  });
  fireEvent.click(getByRole("button", { name: "Buat Akun" }));

  await waitFor(() => {
    const statusBanner = container.querySelector('[role="status"]');
    assert.ok(statusBanner);
    assert.match(statusBanner.textContent ?? "", /konfirmasi/i);
  });
  assert.equal(signOutCalls, 0);
  const loginCta = getByRole("link", { name: "Masuk ke SAKUVA" });
  assert.equal(loginCta.getAttribute("href"), "/login");
});

test("REG-11: duplicate email, obfuscated existing user, and network failures produce clear Indonesian errors without false success or signOut", async () => {
  const { registerWithSupabase } = await loadRegisterModules();
  const validInput = {
    fullName: "Alya Pratama",
    email: "alya@example.test",
    password: "PasswordAman123",
    confirmPassword: "PasswordAman123",
  };
  let signOutCalls = 0;

  const dupRes = await registerWithSupabase(
    {
      auth: {
        signUp: async () => ({
          data: { user: null, session: null },
          error: { message: "User already registered" },
        }),
        signOut: async () => {
          signOutCalls += 1;
          return { error: null };
        },
      },
    },
    validInput,
  );
  assert.equal(dupRes.ok, false);
  assert.match(dupRes.error, /sudah terdaftar/i);

  const obfRes = await registerWithSupabase(
    {
      auth: {
        signUp: async () => ({
          data: {
            user: { id: "existing-user", identities: [] },
            session: null,
          },
          error: null,
        }),
        signOut: async () => {
          signOutCalls += 1;
          return { error: null };
        },
      },
    },
    validInput,
  );
  assert.equal(obfRes.ok, false);
  assert.match(obfRes.error, /sudah terdaftar/i);

  const netRes = await registerWithSupabase(
    {
      auth: {
        signUp: async () => {
          throw new TypeError("Failed to fetch");
        },
        signOut: async () => {
          signOutCalls += 1;
          return { error: null };
        },
      },
    },
    validInput,
  );
  assert.equal(netRes.ok, false);
  assert.match(netRes.error, /koneksi|terhubung/i);
  assert.equal(signOutCalls, 0);
});
