import assert from "node:assert/strict";
import test from "node:test";

import { signIn, signOut } from "../lib/auth/actions.ts";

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
