import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import test from "node:test";

import {
  classifySignInError,
  extractSafeSupabaseHost,
  mapSignInError,
  sanitizeDiagnosticMessage,
  signIn,
  signOut,
} from "../lib/auth/actions.ts";

test("signIn rejects missing credentials without calling Supabase", async () => {
  let called = false;
  const client = {
    auth: {
      signInWithPassword: async () => {
        called = true;
        return { error: null };
      },
    },
  };

  const result = await signIn(client, "", "password");

  assert.deepEqual(result, { ok: false, error: "Email dan password wajib diisi." });
  assert.equal(called, false);
});

test("signIn reports Supabase failures without exposing protected content", async () => {
  const client = {
    auth: {
      signInWithPassword: async () => ({
        error: { message: "Invalid login credentials" },
      }),
    },
  };

  assert.deepEqual(await signIn(client, "user@example.test", "password"), {
    ok: false,
    error: "Login gagal. Periksa kembali kredensial Anda.",
  });
});

test("signOut delegates to Supabase Auth", async () => {
  let called = false;
  const client = {
    auth: {
      signOut: async () => {
        called = true;
        return { error: null };
      },
    },
  };

  assert.deepEqual(await signOut(client), { ok: true });
  assert.equal(called, true);
});

test("signIn redirects normalized admin roles to /admin and student roles to /", async () => {
  for (const rawAdmin of ["admin", "ADMIN", " Admin "]) {
    const client = {
      auth: {
        signInWithPassword: async () => ({ error: null }),
        getUser: async () => ({
          data: {
            user: {
              id: "admin-1",
              app_metadata: { role: rawAdmin },
              user_metadata: { role: "user" },
            },
          },
          error: null,
        }),
        signOut: async () => ({ error: null }),
      },
    };

    assert.deepEqual(await signIn(client, "admin@example.test", "secret"), {
      ok: true,
      redirectTo: "/admin",
    });
  }

  for (const appMetadata of [
    { role: "user" },
    { role: "USER" },
    { provider: "email" },
  ]) {
    const client = {
      auth: {
        signInWithPassword: async () => ({ error: null }),
        getUser: async () => ({
          data: {
            user: {
              id: "user-1",
              app_metadata: appMetadata,
              user_metadata: { role: "admin" },
            },
          },
          error: null,
        }),
        signOut: async () => ({ error: null }),
      },
    };

    assert.deepEqual(await signIn(client, "student@example.test", "secret"), {
      ok: true,
      redirectTo: "/dashboard",
    });
  }
});

test("signIn fails closed and clears session when role is unknown or malformed", async () => {
  for (const badMetadata of [
    { role: "superadmin" },
    { role: "" },
    { role: "   " },
    null,
  ]) {
    let signedOut = false;
    const client = {
      auth: {
        signInWithPassword: async () => ({ error: null }),
        getUser: async () => ({
          data: {
            user: {
              id: "bad-1",
              app_metadata: badMetadata,
              user_metadata: { role: "admin" },
            },
          },
          error: null,
        }),
        signOut: async () => {
          signedOut = true;
          return { error: null };
        },
      },
    };

    const result = await signIn(client, "unknown@example.test", "secret");
    assert.equal(result.ok, false);
    assert.equal(signedOut, true);
  }
});

test("signIn exposes safe actionable messages for unconfirmed, banned, rate-limited, and unreachable auth failures", async () => {
  assert.equal(
    mapSignInError({ code: "email_not_confirmed", message: "Email not confirmed" }),
    "Email akun belum dikonfirmasi. Periksa kotak masuk email Anda terlebih dahulu.",
  );
  assert.equal(
    mapSignInError({ code: "user_banned", message: "User is banned" }),
    "Akun ini sedang dinonaktifkan dan tidak dapat digunakan untuk masuk.",
  );
  assert.equal(
    mapSignInError({ status: 429, message: "Too many requests" }),
    "Terlalu banyak percobaan masuk. Tunggu beberapa saat lalu coba lagi.",
  );
  assert.equal(
    mapSignInError(new Error("fetch failed: ECONNREFUSED")),
    "Layanan autentikasi sedang tidak dapat dijangkau. Periksa koneksi layanan autentikasi lalu coba lagi.",
  );

  const throwingClient = {
    auth: {
      signInWithPassword: async () => {
        throw new Error("fetch failed: ECONNREFUSED");
      },
      getUser: async () => ({ data: { user: null }, error: null }),
      signOut: async () => ({ error: null }),
    },
  };
  assert.deepEqual(
    await signIn(throwingClient, "admin@example.test", "secret"),
    {
      ok: false,
      error:
        "Layanan autentikasi sedang tidak dapat dijangkau. Periksa koneksi layanan autentikasi lalu coba lagi.",
    },
  );
});

test("signIn distinguishes post-login session verification outage from invalid role", async () => {
  let signedOut = false;
  const client = {
    auth: {
      signInWithPassword: async () => ({ error: null }),
      getUser: async () => ({
        data: { user: null },
        error: new Error("temporary network timeout"),
      }),
      signOut: async () => {
        signedOut = true;
        return { error: null };
      },
    },
  };

  const result = await signIn(client, "admin@example.test", "secret");
  assert.equal(signedOut, true);
  assert.deepEqual(result, {
    ok: false,
    error:
      "Sesi masuk belum dapat diverifikasi oleh layanan autentikasi. Silakan coba lagi.",
  });
});

test("AdminLayout forbidden view provides switch-account logout control alongside dashboard link", () => {
  const adminLayoutSrc = readFileSync(
    resolve(import.meta.dirname, "../app/admin/layout.tsx"),
    "utf8",
  );
  assert.equal(adminLayoutSrc.includes("Akses terbatas"), true);
  assert.equal(
    adminLayoutSrc.includes("Halaman ini hanya tersedia untuk administrator yang berwenang."),
    true,
  );
  assert.equal(adminLayoutSrc.includes("action={logout}"), true);
  assert.equal(adminLayoutSrc.includes("/dashboard"), true);
});

test("diagnostic helpers extract only Supabase host, scrub secrets, and classify cookie/network/auth stages", async () => {
  assert.equal(
    extractSafeSupabaseHost("https://zustwhsvmpxkqkzwmhva.supabase.co/auth/v1?apikey=secret"),
    "zustwhsvmpxkqkzwmhva.supabase.co",
  );
  assert.equal(
    extractSafeSupabaseHost("http://127.0.0.1:55421"),
    "127.0.0.1:55421",
  );
  assert.equal(extractSafeSupabaseHost("not-a-url"), null);

  assert.equal(
    sanitizeDiagnosticMessage("Bearer abc.def.ghi sb_publishable_123456"),
    "Bearer [REDACTED] [KEY_REDACTED]",
  );

  const dnsErr = classifySignInError(
    Object.assign(new Error("fetch failed"), { cause: { code: "ENOTFOUND" } }),
    { thrown: true },
  );
  assert.equal(dnsErr.category, "network_or_dns");
  assert.equal(dnsErr.errorCode, "enotfound");
  assert.equal(dnsErr.reachedSupabaseAuth, false);

  const events = [];
  let signedOut = false;
  const cookieFailClient = {
    auth: {
      signInWithPassword: async () => ({ error: null }),
      getUser: async () => ({
        data: { user: { id: "admin-1", app_metadata: { role: "admin" } } },
        error: null,
      }),
      signOut: async () => {
        signedOut = true;
        return { error: null };
      },
    },
  };

  const cookieResult = await signIn(
    cookieFailClient,
    "admin@example.test",
    "super-secret-password",
    {
      supabaseHost: "zustwhsvmpxkqkzwmhva.supabase.co",
      getCookieState: () => ({ writeCount: 0, writeError: true }),
      onDiagnostic: (entry) => events.push(entry),
    },
  );
  assert.equal(cookieResult.ok, false);
  assert.equal(signedOut, true);
  assert.match(cookieResult.error, /cookie/i);
  assert.equal(events.length, 1);
  assert.equal(events[0].stage, "cookie_persistence_failed");
  assert.equal(events[0].supabaseHost, "zustwhsvmpxkqkzwmhva.supabase.co");
  assert.equal(JSON.stringify(events[0]).includes("super-secret-password"), false);
  assert.equal(JSON.stringify(events[0]).includes("admin@example.test"), false);
});
