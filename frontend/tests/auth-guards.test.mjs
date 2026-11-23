import assert from "node:assert/strict";
import test from "node:test";

import {
  AuthenticationRequiredError,
  ForbiddenError,
  requireAdmin,
  requireUser,
} from "../lib/auth/guards.ts";

function clientForUser(user, error = null) {
  return {
    auth: {
      getUser: async () => ({ data: { user }, error }),
    },
  };
}

test("requireUser returns verified identity data", async () => {
  const identity = await requireUser(
    clientForUser({
      id: "user-1",
      app_metadata: { role: "user" },
      user_metadata: {},
    }),
  );

  assert.deepEqual(identity, { id: "user-1", role: "user" });
});

test("requireAdmin accepts only trusted app_metadata role", async () => {
  const identity = await requireAdmin(
    clientForUser({
      id: "admin-1",
      app_metadata: { role: "admin" },
      user_metadata: { role: "user" },
    }),
  );

  assert.deepEqual(identity, { id: "admin-1", role: "admin" });
});

test("requireAdmin rejects user_metadata role escalation", async () => {
  await assert.rejects(
    () =>
      requireAdmin(
        clientForUser({
          id: "user-1",
          app_metadata: { role: "user" },
          user_metadata: { role: "admin" },
        }),
      ),
    ForbiddenError,
  );
});

test("missing or invalid sessions fail closed", async () => {
  await assert.rejects(
    () => requireUser(clientForUser(null, new Error("verification failed"))),
    AuthenticationRequiredError,
  );
});
