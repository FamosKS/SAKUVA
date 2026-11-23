import assert from "node:assert/strict";
import test from "node:test";

import { createReadOnlyAwareCookieStore } from "../lib/supabase/cookie-store.ts";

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
