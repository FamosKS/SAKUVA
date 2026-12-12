import assert from "node:assert/strict";
import test from "node:test";

import {
  AuthenticationRequiredError,
  ForbiddenError,
  requireAdmin,
  requireStudent,
  requireUser,
  resolveAdminRouteAccess,
  resolveStudentRouteAccess,
  resolveTrustedRole,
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

test("resolveTrustedRole normalizes valid roles and fails closed on malformed or unknown roles", () => {
  assert.equal(resolveTrustedRole({ role: "admin" }), "admin");
  assert.equal(resolveTrustedRole({ role: "ADMIN" }), "admin");
  assert.equal(resolveTrustedRole({ role: " Admin " }), "admin");
  assert.equal(resolveTrustedRole({ role: "user" }), "user");
  assert.equal(resolveTrustedRole({ role: "USER" }), "user");
  assert.equal(resolveTrustedRole({ role: " User " }), "user");

  // Matches backend auth.py: absent app_metadata or roleless Supabase signup defaults to "user"
  assert.equal(resolveTrustedRole(undefined), "user");
  assert.equal(resolveTrustedRole({}), "user");
  assert.equal(resolveTrustedRole({ provider: "email" }), "user");

  // Malformed app_metadata or explicit empty/null/unknown role fails closed
  for (const invalid of [
    null,
    "admin",
    123,
    ["admin"],
    { role: null },
    { role: undefined },
    { role: "" },
    { role: "   " },
    { role: 42 },
    { role: true },
    { role: ["admin"] },
    { role: "superadmin" },
    { role: "moderator" },
  ]) {
    assert.equal(resolveTrustedRole(invalid), null);
  }
});

test("requireUser and requireAdmin normalize case/whitespace and reject empty/unknown/user_metadata escalation", async () => {
  for (const rawAdmin of ["admin", "ADMIN", " Admin "]) {
    const identity = await requireAdmin(
      clientForUser({
        id: "admin-1",
        app_metadata: { role: rawAdmin },
        user_metadata: { role: "user" },
      }),
    );
    assert.deepEqual(identity, { id: "admin-1", role: "admin" });
  }

  for (const rawUser of ["user", "USER", " User "]) {
    const identity = await requireStudent(
      clientForUser({
        id: "user-1",
        app_metadata: { role: rawUser },
        user_metadata: { role: "admin" },
      }),
    );
    assert.deepEqual(identity, { id: "user-1", role: "user" });
  }

  // Role supplied only through user_metadata cannot grant admin access
  await assert.rejects(
    () =>
      requireAdmin(
        clientForUser({
          id: "user-2",
          app_metadata: { provider: "email" },
          user_metadata: { role: "admin" },
        }),
      ),
    ForbiddenError,
  );

  // Empty, whitespace, null, malformed, or unknown app_metadata.role fails closed everywhere
  for (const badMetadata of [
    null,
    { role: null },
    { role: "" },
    { role: "   " },
    { role: "superadmin" },
  ]) {
    await assert.rejects(
      () =>
        requireUser(
          clientForUser({
            id: "bad-1",
            app_metadata: badMetadata,
            user_metadata: { role: "admin" },
          }),
        ),
      ForbiddenError,
    );
    await assert.rejects(
      () =>
        requireAdmin(
          clientForUser({
            id: "bad-1",
            app_metadata: badMetadata,
            user_metadata: { role: "admin" },
          }),
        ),
      ForbiddenError,
    );
    await assert.rejects(
      () =>
        requireStudent(
          clientForUser({
            id: "bad-1",
            app_metadata: badMetadata,
            user_metadata: { role: "user" },
          }),
        ),
      ForbiddenError,
    );
  }
});

test("student and admin route access helpers isolate roles without redirect loops", async () => {
  // Admin cannot enter student-only route -> redirected to /admin
  const adminOnStudent = await resolveStudentRouteAccess(
    clientForUser({ id: "admin-1", app_metadata: { role: " Admin " } }),
  );
  assert.deepEqual(adminOnStudent, { status: "redirect", location: "/admin" });

  // Admin can enter admin-only route (no loop back to /)
  const adminOnAdmin = await resolveAdminRouteAccess(
    clientForUser({ id: "admin-1", app_metadata: { role: " Admin " } }),
  );
  assert.deepEqual(adminOnAdmin, {
    status: "allow",
    identity: { id: "admin-1", role: "admin" },
  });

  // Student enters student-only route
  const studentOnStudent = await resolveStudentRouteAccess(
    clientForUser({ id: "user-1", app_metadata: { role: "USER" } }),
  );
  assert.deepEqual(studentOnStudent, {
    status: "allow",
    identity: { id: "user-1", role: "user" },
  });

  // Student cannot enter admin-only route
  const studentOnAdmin = await resolveAdminRouteAccess(
    clientForUser({ id: "user-1", app_metadata: { role: "user" } }),
  );
  assert.deepEqual(studentOnAdmin, { status: "forbidden" });

  // Unauthenticated redirects to /login on both layouts
  assert.deepEqual(await resolveStudentRouteAccess(clientForUser(null)), {
    status: "redirect",
    location: "/login",
  });
  assert.deepEqual(await resolveAdminRouteAccess(clientForUser(null)), {
    status: "redirect",
    location: "/login",
  });

  // Unknown role is rejected fail-closed on both layouts (no redirect loop)
  assert.deepEqual(
    await resolveStudentRouteAccess(
      clientForUser({ id: "u-unknown", app_metadata: { role: "moderator" } }),
    ),
    { status: "forbidden" },
  );
  assert.deepEqual(
    await resolveAdminRouteAccess(
      clientForUser({ id: "u-unknown", app_metadata: { role: "moderator" } }),
    ),
    { status: "forbidden" },
  );
});
