import assert from "node:assert/strict";
import test from "node:test";

import {
  ProfileNotFoundApiError,
  getMeForCurrentSession,
  getMeForVerifiedSession,
} from "../lib/api/client.ts";

const responseBody = {
  success: true,
  message: "Identity retrieved successfully.",
  data: {
    id: "00000000-0000-0000-0000-000000000001",
    role: "user",
    profile: {
      id: "00000000-0000-0000-0000-000000000001",
      display_name: "Synthetic User",
      education_level: null,
      age_group: null,
      created_at: "2026-11-20T00:00:00Z",
    },
  },
};

function authClientFor(tokens, verifiedTokenLog) {
  return {
    auth: {
      getClaims: async (accessToken) => {
        verifiedTokenLog.push(accessToken);
        const claims = tokens[accessToken];
        return claims
          ? {
              data: {
                claims: {
                  sub: claims.sub,
                  app_metadata: { role: claims.role },
                },
              },
              error: null,
            }
          : { data: { claims: null }, error: new Error("invalid token") };
      },
    },
  };
}

function responseFor(requests) {
  return async (url, init) => {
    requests.push({
      url,
      authorization: init.headers.Authorization,
      cache: init.cache,
    });
    return new Response(JSON.stringify(responseBody), {
      status: 200,
      headers: { "content-type": "application/json" },
    });
  };
}

test("verifies and forwards the identical access-token snapshot with cache no-store", async () => {
  const verifiedTokens = [];
  const requests = [];
  const result = await getMeForVerifiedSession(
    authClientFor(
      { "token-one": { sub: "user-one", role: "user" } },
      verifiedTokens,
    ),
    "token-one",
    "https://api.example.test",
    responseFor(requests),
  );

  assert.equal(result.data.profile.display_name, "Synthetic User");
  assert.deepEqual(verifiedTokens, ["token-one"]);
  assert.deepEqual(requests, [
    {
      url: "https://api.example.test/api/v1/me",
      authorization: "Bearer token-one",
      cache: "no-store",
    },
  ]);
});

test("isolates Authorization headers for concurrent requests", async () => {
  const verifiedTokens = [];
  const requests = [];
  const fetcher = async (url, init) => {
    await new Promise((resolve) =>
      setTimeout(resolve, init.headers.Authorization.endsWith("one") ? 10 : 1),
    );
    return responseFor(requests)(url, init);
  };

  await Promise.all([
    getMeForVerifiedSession(
      authClientFor(
        { "token-one": { sub: "user-one", role: "user" } },
        verifiedTokens,
      ),
      "token-one",
      "https://api.example.test",
      fetcher,
    ),
    getMeForVerifiedSession(
      authClientFor(
        { "token-two": { sub: "user-two", role: "user" } },
        verifiedTokens,
      ),
      "token-two",
      "https://api.example.test",
      fetcher,
    ),
  ]);

  assert.deepEqual(
    requests.map(({ authorization }) => authorization).sort(),
    ["Bearer token-one", "Bearer token-two"],
  );
});

test("does not call FastAPI when token verification fails or token is empty", async () => {
  const requests = [];
  const invalidClient = authClientFor({}, []);

  await assert.rejects(
    () =>
      getMeForVerifiedSession(
        invalidClient,
        "invalid-token",
        "https://api.example.test",
        responseFor(requests),
      ),
    /Unable to verify access token/,
  );
  await assert.rejects(
    () =>
      getMeForVerifiedSession(
        invalidClient,
        "",
        "https://api.example.test",
        responseFor(requests),
      ),
    /Unable to verify access token/,
  );

  assert.deepEqual(requests, []);
});

test("takes the session token snapshot before verification and forwarding", async () => {
  const verifiedTokens = [];
  const requests = [];
  const events = [];
  const authClient = authClientFor(
    { "session-token": { sub: "user-one", role: "user" } },
    verifiedTokens,
  );
  authClient.auth.getUser = async () => {
    events.push("refresh");
    return { data: { user: { id: "user-one" } }, error: null };
  };
  authClient.auth.getSession = async () => {
    events.push("snapshot");
    return { data: { session: { access_token: "session-token" } }, error: null };
  };

  await getMeForCurrentSession(
    authClient,
    "https://api.example.test",
    responseFor(requests),
  );

  assert.deepEqual(verifiedTokens, ["session-token"]);
  assert.equal(requests[0].authorization, "Bearer session-token");
  assert.equal(requests[0].cache, "no-store");
  assert.deepEqual(events, ["refresh", "snapshot"]);
});

test("failed first concurrent request does not leak or corrupt second caller token", async () => {
  const verifiedTokens = [];
  const requests = [];
  const fetcher = async (url, init) => {
    requests.push({
      url,
      authorization: init.headers.Authorization,
      cache: init.cache,
    });
    if (init.headers.Authorization === "Bearer token-fail") {
      return new Response(
        JSON.stringify({
          success: false,
          message: "Unauthorized",
          error_code: "UNAUTHORIZED",
        }),
        { status: 401, headers: { "content-type": "application/json" } },
      );
    }
    return new Response(JSON.stringify(responseBody), {
      status: 200,
      headers: { "content-type": "application/json" },
    });
  };

  const [first, second] = await Promise.allSettled([
    getMeForVerifiedSession(
      authClientFor(
        { "token-fail": { sub: "user-fail", role: "user" } },
        verifiedTokens,
      ),
      "token-fail",
      "https://api.example.test",
      fetcher,
    ),
    getMeForVerifiedSession(
      authClientFor(
        { "token-ok": { sub: "user-ok", role: "user" } },
        verifiedTokens,
      ),
      "token-ok",
      "https://api.example.test",
      fetcher,
    ),
  ]);

  assert.equal(first.status, "rejected");
  assert.equal(second.status, "fulfilled");
  assert.deepEqual(
    requests.map(({ authorization, cache }) => ({ authorization, cache })),
    [
      { authorization: "Bearer token-fail", cache: "no-store" },
      { authorization: "Bearer token-ok", cache: "no-store" },
    ],
  );
});

test("maps 404 PROFILE_NOT_FOUND to ProfileNotFoundApiError without treating it as auth failure", async () => {
  const verifiedTokens = [];
  const fetcher = async () =>
    new Response(
      JSON.stringify({
        success: false,
        message: "Profile not found",
        error_code: "PROFILE_NOT_FOUND",
      }),
      { status: 404, headers: { "content-type": "application/json" } },
    );

  await assert.rejects(
    () =>
      getMeForVerifiedSession(
        authClientFor(
          { "token-new-user": { sub: "user-new", role: "user" } },
          verifiedTokens,
        ),
        "token-new-user",
        "https://api.example.test",
        fetcher,
      ),
    ProfileNotFoundApiError,
  );
  assert.deepEqual(verifiedTokens, ["token-new-user"]);
});
