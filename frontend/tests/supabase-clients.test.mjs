import assert from "node:assert/strict";
import test from "node:test";

import { createBrowserSupabaseClient } from "../lib/supabase/browser.ts";
import {
  createReadOnlyAwareCookieStore,
  createServerSupabaseClient,
} from "../lib/supabase/server.ts";

const supabaseUrl = "https://zustwhsvmpxkqkzwmhva.supabase.co";
const publishableKey = "publishable-test-key";

test("browser client uses public Supabase configuration", () => {
  const client = createBrowserSupabaseClient({
    supabaseUrl,
    publishableKey,
  });

  assert.equal(client.supabaseUrl, supabaseUrl);
  assert.equal(client.supabaseKey, publishableKey);
});

test("server client reads and writes SSR cookies through the provided store", () => {
  const cookies = new Map([["sb-access-token", "token"]]);
  const writes = [];
  const cookieStore = {
    getAll() {
      return [...cookies].map(([name, value]) => ({ name, value }));
    },
    setAll(values) {
      writes.push(...values);
    },
  };

  const client = createServerSupabaseClient(cookieStore, {
    supabaseUrl,
    publishableKey,
  });

  assert.equal(typeof client.auth.getSession, "function");
  assert.deepEqual(cookieStore.getAll(), [
    { name: "sb-access-token", value: "token" },
  ]);
  assert.deepEqual(writes, []);
});

test("read-only cookie adapter ignores only Next.js Server Component cookie mutation error", () => {
  const readOnlyStore = createReadOnlyAwareCookieStore({
    getAll: () => [],
    setAll: () => {
      throw new Error(
        "Cookies can only be modified in a Server Action or Route Handler.",
      );
    },
  });

  assert.doesNotThrow(() => {
    readOnlyStore.setAll([{ name: "sb-token", value: "abc" }]);
  });
});

test("read-only cookie adapter rethrows unrelated cookie errors", () => {
  const brokenStore = createReadOnlyAwareCookieStore({
    getAll: () => [],
    setAll: () => {
      throw new Error("Unexpected cookie serialization failure");
    },
  });

  assert.throws(
    () => {
      brokenStore.setAll([{ name: "sb-token", value: "abc" }]);
    },
    /Unexpected cookie serialization failure/,
  );
});
