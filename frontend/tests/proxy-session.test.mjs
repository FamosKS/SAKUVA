import assert from "node:assert/strict";
import test from "node:test";

import {
  isAdminPathname,
  mergeUpdatedCookies,
  refreshProxySession,
  shouldRedirectUnauthenticatedAdmin,
} from "../lib/auth/proxy-session.ts";

test("refreshProxySession calls auth.getUser when configuration and Supabase client succeed", async () => {
  let getUserCalled = 0;
  let capturedConfig = null;

  const outcome = await refreshProxySession({
    getConfig: () => ({
      supabaseUrl: "https://example.supabase.co",
      publishableKey: "synthetic-key",
    }),
    createClient: (config) => {
      capturedConfig = config;
      return {
        auth: {
          getUser: async () => {
            getUserCalled += 1;
            return { data: { user: null }, error: null };
          },
        },
      };
    },
  });

  assert.equal(outcome.ok, true);
  assert.equal(getUserCalled, 1);
  assert.deepEqual(capturedConfig, {
    supabaseUrl: "https://example.supabase.co",
    publishableKey: "synthetic-key",
  });
});

test("refreshProxySession fails gracefully without throwing when configuration is missing", async () => {
  const outcome = await refreshProxySession({
    getConfig: () => {
      throw new Error("NEXT_PUBLIC_SUPABASE_URL and NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY are required");
    },
    createClient: () => {
      throw new Error("should not be called");
    },
  });

  assert.equal(outcome.ok, false);
  assert.equal(outcome.reason, "config_unavailable");
});

test("refreshProxySession fails gracefully without throwing when Supabase auth.getUser throws", async () => {
  const outcome = await refreshProxySession({
    getConfig: () => ({
      supabaseUrl: "https://example.supabase.co",
      publishableKey: "synthetic-key",
    }),
    createClient: () => ({
      auth: {
        getUser: async () => {
          throw new Error("fetch failed: ECONNREFUSED");
        },
      },
    }),
  });

  assert.equal(outcome.ok, false);
  assert.equal(outcome.reason, "auth_unavailable");
});

test("proxy redirects unauthenticated requests to /admin and subroutes while allowing authenticated or non-admin paths", () => {
  assert.equal(isAdminPathname("/admin"), true);
  assert.equal(isAdminPathname("/admin/rules"), true);
  assert.equal(isAdminPathname("/admin/analytics"), true);
  assert.equal(isAdminPathname("/administrator"), false);
  assert.equal(isAdminPathname("/dashboard"), false);

  assert.equal(shouldRedirectUnauthenticatedAdmin("/admin", false), true);
  assert.equal(shouldRedirectUnauthenticatedAdmin("/admin/audit", false), true);
  assert.equal(shouldRedirectUnauthenticatedAdmin("/admin", true), false);
  assert.equal(shouldRedirectUnauthenticatedAdmin("/login", false), false);
  assert.equal(shouldRedirectUnauthenticatedAdmin("/", false), false);
});

test("mergeUpdatedCookies retains all mutated auth cookies across multiple setAll calls during session refresh", () => {
  const accumulated = new Map();
  mergeUpdatedCookies(accumulated, [
    { name: "sb-proj-auth-token.1", value: "", options: { maxAge: 0 } },
  ]);
  const finalCookies = mergeUpdatedCookies(accumulated, [
    { name: "sb-proj-auth-token.0", value: "refreshed-chunk-0", options: { path: "/" } },
  ]);

  assert.deepEqual(finalCookies, [
    { name: "sb-proj-auth-token.1", value: "", options: { maxAge: 0 } },
    { name: "sb-proj-auth-token.0", value: "refreshed-chunk-0", options: { path: "/" } },
  ]);
});

