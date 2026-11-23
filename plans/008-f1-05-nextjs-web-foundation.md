# Plan 008 - F1-05 Next.js/TypeScript Web Foundation

**Plan ID:** `008`  
**Revision:** `3`  
**Status:** `SUPERSEDED` *(historical Plan 008 Rev 3 approval undocumented prior to 2026-11-23; `F1-05` stabilized, restored via `npm ci`, and verified under approved Plan 010 Revision 3 on 2026-11-23)*  
**Date:** 2026-11-20  
**Related roadmap task:** `F1-05`  
**Dependencies:** `F1-02` completed; `F1-03` completed; `F1-04` completed
and verified.

## Objective

Create a minimal Next.js/TypeScript web foundation containing separate user
and admin shells, Supabase SSR authentication, protected route handling, and a
caller-token API client for FastAPI. This task does not implement financial
domain features.

## Repository and workspace strategy

- Preserve [web/](../web), which is the existing Flutter Web scaffold.
- Do not overwrite, delete, migrate, or add Next.js files under `web/`.
- Create the new Next.js application in `frontend/`; this is the recommended
  isolated workspace because no existing Next.js project or `docs/plans/`
  convention exists.
- Do not change the root Flutter application, Supabase files, FastAPI files,
  OpenAPI contract, or roadmap during implementation until verification is
  complete.

## Proposed structure

```text
frontend/
  app/
    (user)/layout.tsx
    (user)/page.tsx
    admin/layout.tsx
    admin/page.tsx
    login/page.tsx
    layout.tsx
  components/
    app-shell.tsx
    auth-shell.tsx
  lib/
    api/client.ts
    auth/guards.ts
    supabase/browser.ts
    supabase/server.ts
  proxy.ts
  schemas/
  tests/
  .env.example
  package.json
  tsconfig.json
```

The exact generated files may follow the selected compatible Next.js version,
but the responsibilities and security boundaries above remain fixed.

## Dependencies and compatibility

- Verify Node.js `v24.20.0` and npm `11.19.0` before setup.
- Use Next.js 16 with `proxy.ts` when it is compatible with the detected
  environment. Do not add support for an earlier Next.js version unless a
  concrete compatibility failure is observed and documented as a blocker.
- Required runtime packages: `next`, `react`, `react-dom`,
  `@supabase/ssr`, and `@supabase/supabase-js`.
- Verify compatibility of every selected dependency before installation.
- Use TypeScript and the repository's existing formatting/linting conventions
  where applicable.
- Add only the minimum test dependencies needed for focused component,
  authentication, middleware, and API-client tests.
- Browser-visible configuration may contain only the Supabase URL and
  publishable key. Never expose a service-role or secret key.

## Security decisions

- Supabase Auth remains the only identity/session provider.
- Browser and server clients use `@supabase/ssr` cookie/session patterns.
- Proxy performs session refresh and cookie propagation only; it is not the
  sole authorization boundary.
- Server-protected layouts/pages use verified `getClaims()` or `getUser()` for
  identity and role checks. Never use `getSession()` alone as authorization.
- Admin access is granted only when trusted `app_metadata.role` equals
  `admin`; `user_metadata` and client-provided role values are ignored.
- After identity verification in the same request, `getSession()` may retrieve
  the access token for forwarding, but it never independently authorizes
  access. Complete any required session refresh before taking the request's
  access-token snapshot.
- In one request, obtain the Supabase session and access token together, then
  keep that access-token snapshot for the request. Verify that exact snapshot
  with `getClaims(accessToken)` or an equivalent Supabase server-side
  verification mechanism.
- The verified token snapshot is the sole source for the user's `sub` and
  trusted `app_metadata.role`. Forward that exact verified token to FastAPI
  without retrieving a replacement token after verification.
- The server-only FastAPI client forwards the exact verified caller access
  token in a request-scoped `Authorization: Bearer <token>` header.
- API clients must not use shared mutable Authorization headers or accept an
  untrusted browser-supplied token from a parameter, body, or Authorization
  header. If verification fails or no verified token exists, no FastAPI
  request is made. The client uses the configured FastAPI base URL and does
  not call PostgREST directly for domain data.
- No service-role key, password storage, custom JWT issuance, or auth bypass is
  introduced.
- Missing, invalid, expired, or unverifiable Supabase sessions fail closed and
  never expose protected content or call FastAPI.
- Login uses the Supabase Auth method established by F1-04; logout uses
  Supabase Auth and SSR cookies. No new authentication method is introduced.
- Personal authenticated requests and responses must not use shared caching
  that can expose one user's data to another user.

## Implementation sequence

### Task 1 — Scaffold isolated Next.js workspace

- [ ] Write a failing smoke test proving the new application has a root
  layout and user/admin route entry points.
- [ ] Create `frontend/` with Next.js 16, TypeScript, minimal scripts, and
  `.env.example`; do not touch `web/`.
- [ ] Verify selected dependency compatibility before installation; if Next.js
  16 is incompatible, stop and record the blocker instead of adding legacy
  version support without approval.
- [ ] Add semantic token variables for Deep Forest, Fresh Mint, Warm Amber,
  Dark Neutral, surfaces, text, and focus states without implementing domain
  screens.
- [ ] Run the focused smoke test, TypeScript check, and lint.

### Task 2 — Supabase SSR clients and session boundary

- [ ] Write failing tests for browser client configuration and server client
  cookie access.
- [ ] Implement `lib/supabase/browser.ts` and `lib/supabase/server.ts` using
  `@supabase/ssr` and publishable credentials only.
- [ ] Validate required configuration before serving protected requests.
- [ ] Implement `proxy.ts` using the official SSR session-refresh and
  cookie-propagation pattern. Do not use Proxy as the sole authorization
  boundary.
- [ ] Add minimal login and logout actions using the F1-04 Supabase Auth
  method and SSR cookies; handle authentication failures without exposing
  protected content.
- [ ] Run focused auth-client tests and the TypeScript check.

### Task 3 — Protected user/admin route guards

- [ ] Write failing tests for unauthenticated access, authenticated user
  access, invalid/expired sessions, Supabase verification failure, and
  non-admin access to the entire `/admin` subtree.
- [ ] Implement `lib/auth/guards.ts` with verified identity lookup and
  `app_metadata.role` admin enforcement in server-protected layouts/pages.
- [ ] Put the admin guard in `app/admin/layout.tsx`; do not rely on Proxy for
  admin authorization.
- [ ] Add minimal user and admin shells with supportive navigation and explicit
  unauthorized/forbidden states.
- [ ] Verify `user_metadata.role` cannot grant admin access and all listed
  session/verification failures fail closed. Verify server components and
  admin API calls do not expose data to non-admin users.
- [ ] Run route-guard tests and lint.

### Task 4 — Request-scoped FastAPI client

- [ ] Write failing tests proving the exact caller token is forwarded and
  headers do not leak between two simultaneous requests using different
  tokens, including a failed first request, empty token, verification failure,
  and a browser-supplied fake token.
- [ ] Write a failing identity/token consistency test that records the token
  passed to `getClaims(accessToken)` and the token placed in the FastAPI
  `Authorization` header, asserting they are identical.
- [ ] Implement server-only `lib/api/client.ts` with a request-scoped
  caller-token interface and typed handling for the existing F1-02 response
  envelopes. Reject or ignore browser-supplied Authorization tokens and do
  not store tokens in singleton or global mutable state.
- [ ] In the same request flow, finish any Supabase session refresh, obtain
  the session and access token, store the access-token snapshot, verify that
  snapshot with `getClaims(accessToken)` or an equivalent server-side
  mechanism, and derive `sub` and admin role from that verification result.
- [ ] Forward the exact verified snapshot to FastAPI without fetching a new
  token. If the snapshot is missing, invalid, expired, or verification fails,
  stop before any FastAPI call.
- [ ] Add only the identity call required to connect the shell to
  `GET /api/v1/me`; do not implement financial endpoints.
- [ ] Verify the actual `GET /api/v1/me` request, response envelope, and
  unauthorized error shape against `contracts/openapi.json`. If the
  implementation and contract differ, record a blocker and do not modify the
  contract.
- [ ] Run API-client tests with synthetic tokens and mocked HTTP responses.

### Task 5 — Foundation verification

- [ ] Run the frontend test script, TypeScript check, lint, and production
  build.
- [ ] Verify login, logout, `/login`, a protected user route, and the complete
  `/admin` subtree using synthetic/local configuration.
- [ ] Verify cache isolation between two users and request-scoped token
  isolation, including failed and missing-token requests.
- [ ] Record actual authentication, authorization, cache, TypeScript, lint,
  and build commands, results, limitations, and unrun checks.
- [ ] Confirm `web/`, `contracts/openapi.json`, `supabase/`, Flutter files,
  and backend source outside this task are unchanged.
- [ ] Record actual commands, results, limitations, and remaining work in the
  approved implementation record.

## Testing and acceptance criteria

F1-05 is complete only when:

1. A runnable Next.js/TypeScript application exists under `frontend/` and the
   existing Flutter Web `web/` scaffold is preserved.
2. User and admin shells render with the agreed semantic design tokens.
3. Supabase browser/server clients use `@supabase/ssr` and no secret/service
   role key reaches browser code.
4. Protected routes use verified Supabase identity; `/admin` requires trusted
   `app_metadata.role = admin`.
5. Proxy refreshes sessions and propagates cookies, while verified identity
   and role checks remain in protected server layouts/pages.
6. Missing, invalid, expired, and unverifiable sessions fail closed without
   exposing protected content; `user_metadata.role` cannot grant admin access.
7. Login, logout, SSR cookies, redirects, and authentication failures follow
   the established Supabase Auth method without introducing a new method.
8. The server-only FastAPI client forwards the exact verified caller-token
   snapshot per request, prevents Authorization-header cross-request leakage,
   and makes no request when verification or token retrieval fails.
9. The token passed to Supabase verification, the token used to derive `sub`
   and admin role, and the token forwarded to FastAPI are identical within
   each request.
10. Personal authenticated requests and responses are isolated from shared
   caching across users.
11. The identity call follows the existing F1-02 OpenAPI contract exactly;
    any mismatch is recorded as a blocker without changing the contract.
12. Focused tests cover invalid/expired sessions, Supabase verification
    failure, user-metadata admin attempts, full admin-subtree protection,
    cache isolation, failed/missing-token requests, browser fake tokens,
    two-token isolation, and verified-versus-forwarded token identity.
13. Focused tests, TypeScript checks, lint, and production build pass.
14. No financial domain feature, schema, migration, OpenAPI, remote operation,
   or unrelated client change is introduced.

## Explicit exclusions

- Financial CRUD, dashboard, budgets, transactions, insights, forecasts,
  learning, quizzes, or admin data-management features.
- Supabase schema/RLS/migration changes.
- FastAPI endpoint changes.
- Flutter theme, navigation, or authentication changes.
- Deployment, remote database operations, Git commit, or Git push.
- Migration or replacement of the existing Flutter Web scaffold.

## Risks

- **Workspace collision:** placing Next.js files under `web/` could overwrite
  Flutter artifacts; mitigated by the isolated `frontend/` directory.
- **SSR auth confusion:** using `getSession()` as authorization could accept
  stale client-controlled state or mismatch after refresh; mitigated by using
  Proxy only for refresh/cookies and verified `getClaims()`/`getUser()` plus
  same-request token retrieval in protected server layouts/pages.
- **Role confusion:** reading `user_metadata.role` could grant unauthorized
  admin access; mitigated by fail-closed tests using only trusted
  `app_metadata.role`.
- **Token leakage:** shared mutable headers could cross users; mitigated by
  server-only request-scoped API-client construction and two-token isolation
  tests; browser-supplied tokens are not accepted.
- **Verification failure exposure:** invalid, expired, or unavailable Supabase
  verification could expose protected content; mitigated by explicit
  fail-closed route-guard tests.
- **Cache isolation failure:** shared caching could disclose personal content;
  mitigated by explicit per-user request/response cache tests and disabling
  shared caching for personal authenticated data.
- **Contract drift:** frontend response types could diverge from F1-02;
  mitigated by consuming the existing OpenAPI definitions without modifying
  them.

## Approval

- **Decision:** Not approved *(no Plan 008 Revision 3 approval was recorded prior to the 2026-11-23 repository audit; no retroactive approval is fabricated)*
- **Status:** `SUPERSEDED` *(superseded by Plan 010 Revision 3 for `F1-05` stabilization, verification, and closeout)*
- **Approver:** Undocumented for Plan 008 Revision 3
- **Implementation authorization:** Undocumented for Plan 008 Revision 3
- **Operational authorization:** Undocumented in repository evidence for historical `frontend/` implementation and initial npm package installation prior to 2026-11-23.

## Historical Governance & Plan 010 Reconciliation (`D-11`, 2026-11-23)

Reconciled truthfully under approved **Plan 010 Revision 3** (`D-11`) using actual repository evidence only:

1. **Plan 008 Revision 3 document approval:** Undocumented in repository evidence prior to the 2026-11-23 audit. In accordance with Plan 001 and `D-11`, Plan 008 is not retroactively marked `APPROVED` or `COMPLETED`; its lifecycle status is recorded as `SUPERSEDED` by Plan 010 Revision 3.
2. **Historical `frontend/` implementation & npm dependency authorization:** The `frontend/` workspace and `frontend/package-lock.json` existed on disk before the 2026-11-23 audit without a recorded approval/operational authorization entry in Plan 008. That historical authorization remains explicitly recorded as undocumented.
3. **Authorized stabilization, restoration, and verification under Plan 010 Revision 3 (`2026-11-23`):**
   - Stabilization (`PH-01C` and `PH-01E-01`) aligned SAKUVA HEX tokens (`#143D35`, `#64D8A3`, `#F2B95E`, `#172B27`), separated `components/app-shell.tsx` (authenticated with Logout) and `components/auth-shell.tsx` (unauthenticated), made `(user)/layout.tsx` and `admin/layout.tsx` fail closed with `force-dynamic`, narrowed Server Component read-only cookie-mutation handling (`lib/supabase/cookie-store.ts`), wired `/login?error=`, enforced `cache: "no-store"`, and implemented `D-07` Option B (`ProfileNotFoundApiError` onboarding notice in `(user)/page.tsx`).
   - Owner decisions applied: `D-04` (defer Tailwind CSS v4 + shadcn/ui to `F2-01`), `D-05` (retain server-only `FASTAPI_BASE_URL`), `D-07` Option B (`404 PROFILE_NOT_FOUND` handling).
   - Separate explicit operational authorization (`2026-11-23`) authorized `npm ci` inside `frontend/` using the existing lockfile (`365` packages restored; `package.json` and `package-lock.json` SHA-256 hashes unchanged).
   - Verification results (`2026-11-23`): `npm test` (`24/24` passed, exit `0`), `npm run typecheck` (exit `0`), `npm run lint` (exit `0`), and `npm run build` (Next.js `16.4.6` Turbopack, exit `0`).

## Revision history

| Revision | Date | Change |
|---|---|---|
| 0 | 2026-11-19 | Initial implementation-ready plan for the isolated Next.js/TypeScript web foundation. |
| 1 | 2026-11-20 | Clarified Next.js 16 `proxy.ts` versus earlier `middleware.ts`, separated session refresh from server authorization, constrained token forwarding to verified server-side callers, defined fail-closed behavior, and added focused security acceptance tests. |
| 2 | 2026-11-20 | Selected Next.js 16 with `proxy.ts` as the target, clarified same-request verified token forwarding, full admin-subtree guards, login/logout and SSR caching rules, FastAPI contract blocker handling, and expanded security/cache/token-isolation verification. |
| 3 | 2026-11-20 | Added refresh-before-snapshot ordering, verification of the exact access-token snapshot, same-token identity/role derivation and FastAPI forwarding, fail-closed no-call behavior, and an explicit token-identity consistency test. |
| 3 reconciliation | 2026-11-23 | Reconciled under Plan 010 Revision 3 (`D-11`) as `SUPERSEDED`: recorded truthfully that historical Plan 008 Rev 3 document approval and initial `frontend/` implementation/npm dependency authorization were undocumented prior to 2026-11-23, and documented authorized Plan 010 Revision 3 stabilization, `npm ci` restoration, and passing verification (`24/24` tests, `typecheck`, `lint`, `build`). |
