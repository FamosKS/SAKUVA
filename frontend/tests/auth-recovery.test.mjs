import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import { resolve } from "node:path";
import { afterEach, test } from "node:test";
import React from "react";
import { JSDOM } from "jsdom";

const dom = new JSDOM("<!doctype html><html><body></body></html>", {
  url: "http://localhost:3001/forgot-password",
});
globalThis.IS_REACT_ACT_ENVIRONMENT = true;
globalThis.window = dom.window;
globalThis.self = dom.window;
globalThis.document = dom.window.document;
globalThis.HTMLElement = dom.window.HTMLElement;
globalThis.Element = dom.window.Element;
globalThis.HTMLInputElement = dom.window.HTMLInputElement;
globalThis.HTMLButtonElement = dom.window.HTMLButtonElement;
globalThis.HTMLAnchorElement = dom.window.HTMLAnchorElement;
globalThis.HTMLFormElement = dom.window.HTMLFormElement;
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
const {
  buildPasswordRecoveryRedirectUrl,
  buildResetCallbackForwardUrl,
  parseRecoveryHashState,
  requestPasswordRecovery,
  sanitizeRecoveryNextPath,
  updateRecoveredPassword,
  verifyRecoveryCallback,
} = await import("../lib/auth/recovery.ts");
const { ForgotPasswordForm } = await import(
  "../components/auth/forgot-password-form.tsx"
);
const { ResetPasswordForm } = await import(
  "../components/auth/reset-password-form.tsx"
);

const frontendRoot = resolve(import.meta.dirname, "..");

afterEach(() => {
  cleanup();
  dom.reconfigure({ url: "http://localhost:3001/reset-password" });
});

test("REC-01: recovery routes exist and login links to /forgot-password without hardcoding localhost:3000", () => {
  for (const relPath of [
    "app/forgot-password/page.tsx",
    "app/reset-password/page.tsx",
    "app/auth/callback/route.ts",
    "lib/auth/recovery.ts",
    "components/auth/forgot-password-form.tsx",
    "components/auth/reset-password-form.tsx",
  ]) {
    assert.equal(
      existsSync(resolve(frontendRoot, relPath)),
      true,
      `${relPath} must exist`,
    );
    const src = readFileSync(resolve(frontendRoot, relPath), "utf8");
    assert.equal(
      src.includes("localhost:3000"),
      false,
      `${relPath} must never hardcode localhost:3000`,
    );
  }

  const loginPageSrc = readFileSync(
    resolve(frontendRoot, "app/login/page.tsx"),
    "utf8",
  );
  assert.equal(loginPageSrc.includes('href="/forgot-password"'), true);

  const proxySrc = readFileSync(resolve(frontendRoot, "proxy.ts"), "utf8");
  assert.equal(proxySrc.includes('"/auth/callback"'), true);
  assert.equal(proxySrc.includes('"/reset-password"'), true);
});

test("REC-02: buildPasswordRecoveryRedirectUrl targets /reset-password on SAKUVA origin and explicitly blocks port 3000", () => {
  assert.equal(
    buildPasswordRecoveryRedirectUrl("http://localhost:3001"),
    "http://localhost:3001/reset-password",
  );
  assert.equal(
    buildPasswordRecoveryRedirectUrl("https://sakuva.example.id/login"),
    "https://sakuva.example.id/reset-password",
  );
  assert.throws(() => buildPasswordRecoveryRedirectUrl("http://localhost:3000"));
  assert.throws(() => buildPasswordRecoveryRedirectUrl("http://127.0.0.1:3000"));
  assert.throws(() => buildPasswordRecoveryRedirectUrl("javascript:alert(1)"));
  assert.throws(() => buildPasswordRecoveryRedirectUrl("not-a-url"));

  assert.equal(sanitizeRecoveryNextPath("/reset-password"), "/reset-password");
  assert.equal(sanitizeRecoveryNextPath("https://evil.example"), "/reset-password");
  assert.equal(sanitizeRecoveryNextPath("//evil.example"), "/reset-password");
  assert.equal(sanitizeRecoveryNextPath("/admin"), "/reset-password");
});

test("REC-03: requestPasswordRecovery sends http://localhost:3001/reset-password, rejects port 3000, and validates email", async () => {
  let capturedEmail = null;
  let capturedRedirectTo = null;
  const client = {
    auth: {
      resetPasswordForEmail: async (email, options) => {
        capturedEmail = email;
        capturedRedirectTo = options?.redirectTo ?? null;
        return { error: null };
      },
    },
  };

  assert.equal(
    (await requestPasswordRecovery(client, "invalid-email", "http://localhost:3001"))
      .ok,
    false,
  );
  assert.equal(
    (await requestPasswordRecovery(client, "admin@example.test", "http://localhost:3000"))
      .ok,
    false,
  );
  assert.equal(capturedEmail, null);

  const okRes = await requestPasswordRecovery(
    client,
    "  Admin@Example.Test ",
    "http://localhost:3001",
  );
  assert.equal(okRes.ok, true);
  assert.equal(capturedEmail, "admin@example.test");
  assert.equal(capturedRedirectTo, "http://localhost:3001/reset-password");
});

test("REC-04: /reset-password callback forwarding and verifyRecoveryCallback handle PKCE, token_hash, expired, and invalid links", async () => {
  assert.equal(
    buildResetCallbackForwardUrl({ code: "pkce-123" }),
    "/auth/callback?code=pkce-123&next=%2Freset-password",
  );
  assert.equal(
    buildResetCallbackForwardUrl({ tokenHash: "hash-abc", type: "recovery" }),
    "/auth/callback?token_hash=hash-abc&type=recovery&next=%2Freset-password",
  );
  assert.equal(
    buildResetCallbackForwardUrl({ tokenHash: "hash-abc", type: "signup" }),
    null,
  );
  assert.equal(buildResetCallbackForwardUrl({}), null);

  const client = {
    auth: {
      exchangeCodeForSession: async (code) => {
        if (code === "valid-pkce") return { error: null };
        if (code === "expired-pkce") {
          return { error: { code: "otp_expired", message: "Email link is expired" } };
        }
        return { error: { message: "Invalid code" } };
      },
      verifyOtp: async (params) => {
        if (params.token_hash === "valid-hash") return { error: null };
        if (params.token_hash === "expired-hash") {
          return { error: { code: "otp_expired", message: "Token has expired" } };
        }
        return { error: { message: "Token invalid or already used" } };
      },
    },
  };

  assert.deepEqual(
    await verifyRecoveryCallback(client, { code: "valid-pkce" }),
    { ok: true, flow: "pkce_code" },
  );
  assert.deepEqual(
    await verifyRecoveryCallback(client, { code: "expired-pkce" }),
    { ok: false, reason: "expired" },
  );
  assert.deepEqual(
    await verifyRecoveryCallback(client, { code: "used-pkce" }),
    { ok: false, reason: "verification_failed" },
  );
  assert.deepEqual(
    await verifyRecoveryCallback(client, {
      tokenHash: "valid-hash",
      type: "recovery",
    }),
    { ok: true, flow: "token_hash" },
  );
  assert.deepEqual(
    await verifyRecoveryCallback(client, {
      tokenHash: "expired-hash",
      type: "recovery",
    }),
    { ok: false, reason: "expired" },
  );
  assert.deepEqual(
    await verifyRecoveryCallback(client, {
      tokenHash: "valid-hash",
      type: "magiclink",
    }),
    { ok: false, reason: "missing_params" },
  );
});

test("REC-05: parseRecoveryHashState and updateRecoveredPassword handle hash errors/tokens, validation, updateUser, and local signOut", async () => {
  assert.deepEqual(
    parseRecoveryHashState("#error=access_denied&error_code=otp_expired&error_description=Email+link+is+invalid+or+has+expired"),
    { kind: "error", code: "expired" },
  );
  assert.deepEqual(
    parseRecoveryHashState("#error=access_denied&error_code=invalid_request"),
    { kind: "error", code: "invalid" },
  );
  assert.deepEqual(
    parseRecoveryHashState("#access_token=synthetic&refresh_token=synthetic&type=recovery"),
    { kind: "recovery_tokens" },
  );
  assert.deepEqual(parseRecoveryHashState(""), { kind: "none" });

  let updatedPassword = null;
  let signOutScope = null;
  const client = {
    auth: {
      updateUser: async ({ password }) => {
        updatedPassword = password;
        return { error: null };
      },
      signOut: async (options) => {
        signOutScope = options?.scope ?? null;
        return { error: null };
      },
    },
  };

  const mismatch = await updateRecoveredPassword(client, "NewPass123!", "Other123!");
  assert.equal(mismatch.ok, false);
  assert.equal(updatedPassword, null);

  const ok = await updateRecoveredPassword(client, "NewPass123!", "NewPass123!");
  assert.equal(ok.ok, true);
  assert.equal(updatedPassword, "NewPass123!");
  assert.equal(signOutScope, "local");
});

test("REC-06: ForgotPasswordForm and ResetPasswordForm handle recovery request, expired hash errors, password update, and /login link", async () => {
  let sentRedirect = null;
  const forgotRender = render(
    React.createElement(ForgotPasswordForm, {
      getOrigin: () => "http://localhost:3001",
      createClient: () => ({
        auth: {
          resetPasswordForEmail: async (_email, opts) => {
            sentRedirect = opts?.redirectTo ?? null;
            return { error: null };
          },
        },
      }),
    }),
  );

  fireEvent.change(forgotRender.getByLabelText("Email"), {
    target: { value: "admin@example.test" },
  });
  fireEvent.click(
    forgotRender.getByRole("button", { name: "Kirim Tautan Pemulihan" }),
  );

  await waitFor(() => {
    assert.match(
      forgotRender.container.textContent ?? "",
      /Tautan Pemulihan Dikirim/,
    );
  });
  assert.equal(sentRedirect, "http://localhost:3001/reset-password");
  assert.match(
    forgotRender.container.textContent ?? "",
    /http:\/\/localhost:3001\/reset-password/,
  );
  cleanup();

  // Expired hash fragment must fail closed even if initialSessionReady was true
  dom.reconfigure({
    url: "http://localhost:3001/reset-password#error=access_denied&error_code=otp_expired",
  });
  const expiredRender = render(
    React.createElement(ResetPasswordForm, {
      initialSessionReady: true,
    }),
  );
  await waitFor(() => {
    assert.match(
      expiredRender.container.textContent ?? "",
      /Tautan Pemulihan Tidak Valid/,
    );
    assert.match(
      expiredRender.container.textContent ?? "",
      /sudah kedaluwarsa/i,
    );
  });
  assert.equal(
    expiredRender
      .getByRole("link", { name: "Minta Tautan Pemulihan Baru" })
      .getAttribute("href"),
    "/forgot-password",
  );
  cleanup();

  // Reset form with verified recovery session
  dom.reconfigure({ url: "http://localhost:3001/reset-password" });
  let savedPassword = null;
  const resetRender = render(
    React.createElement(ResetPasswordForm, {
      initialSessionReady: true,
      createClient: () => ({
        auth: {
          getUser: async () => ({ data: { user: { id: "u-1" } }, error: null }),
          onAuthStateChange: () => ({
            data: { subscription: { unsubscribe: () => {} } },
          }),
          updateUser: async ({ password }) => {
            savedPassword = password;
            return { error: null };
          },
          signOut: async () => ({ error: null }),
        },
      }),
    }),
  );

  fireEvent.change(resetRender.getByLabelText("Kata sandi baru"), {
    target: { value: "SakuvaBaru2026!" },
  });
  fireEvent.change(resetRender.getByLabelText("Konfirmasi kata sandi baru"), {
    target: { value: "SakuvaBaru2026!" },
  });
  fireEvent.click(
    resetRender.getByRole("button", { name: "Simpan Kata Sandi Baru" }),
  );

  await waitFor(() => {
    assert.match(
      resetRender.container.textContent ?? "",
      /Kata Sandi Berhasil Diperbarui/,
    );
  });
  assert.equal(savedPassword, "SakuvaBaru2026!");
  assert.equal(
    resetRender.getByRole("link", { name: "Masuk ke SAKUVA" }).getAttribute("href"),
    "/login",
  );
});
