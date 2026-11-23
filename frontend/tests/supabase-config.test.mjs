import assert from "node:assert/strict";
import test from "node:test";

import { getSupabaseConfig } from "../lib/supabase/config.ts";

test("Supabase configuration requires URL and publishable key", () => {
  assert.throws(
    () => getSupabaseConfig({}),
    /NEXT_PUBLIC_SUPABASE_URL and NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY/,
  );
});

test("Supabase configuration returns only the public client settings", () => {
  assert.deepEqual(
    getSupabaseConfig({
      NEXT_PUBLIC_SUPABASE_URL: "https://zustwhsvmpxkqkzwmhva.supabase.co",
      NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY: "publishable-test-key",
    }),
    {
      supabaseUrl: "https://zustwhsvmpxkqkzwmhva.supabase.co",
      publishableKey: "publishable-test-key",
    },
  );
});
