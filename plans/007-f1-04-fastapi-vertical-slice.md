# Plan 007 - F1-04 FastAPI Auth and Identity Vertical Slice

**Plan ID:** `007`  
**Revision:** `2`  
**Status:** `COMPLETED`  
**Date:** 2026-11-19  
**Related roadmap task:** `F1-04`  
**Dependencies:** `F1-02` completed; `F1-03` completed and deployed to the
authorized Supabase project.

## Goal

Create the first runnable SAKUVA FastAPI slice: verify a Supabase access token,
derive identity from the verified `sub`, forward that exact caller token to
Supabase PostgREST, and implement the contract-preserving `GET /api/v1/me`
endpoint.

## Current readiness

- The next roadmap task is `F1-04 — Establish FastAPI modular monolith, JWT
  verification, and request-scoped PostgREST client`.
- The repository currently has no `backend/` directory, FastAPI application,
  Python dependency manifest, JWT verifier, or PostgREST client.
- Supabase PostgreSQL/Auth and migrations `0001-0006` are available on the
  authorized remote project; this plan does not change the database schema.
- [contracts/openapi.json](../contracts/openapi.json) is the API source of
  truth. Before implementation, read the actual definitions of `GET /me`,
  `IdentityEnvelope`, `VerifiedIdentity`, `Profile`, and the `401`
  `Unauthorized` response. `/me` returns `IdentityEnvelope` containing the
  verified JWT `sub`, trusted role, and the caller's `Profile`.

## Implementation notes — contract verification evidence

The following was read directly from `contracts/openapi.json` before this
revision; implementation must preserve these exact shapes:

- `GET /me`: `200` references `Identity`; `401` references `Unauthorized`.
- `IdentityEnvelope`: extends `SuccessEnvelope`; `data` is
  `VerifiedIdentity`. `SuccessEnvelope` requires `success`, `message`, and
  `data`.
- `VerifiedIdentity`: required fields are `id` (UUID), `role` (string), and
  `profile` (`Profile`); additional properties are not allowed.
- `Profile`: required fields are `id` (UUID) and `created_at` (date-time);
  `display_name`, `education_level`, and `age_group` are nullable strings;
  additional properties are not allowed.
- `Unauthorized` (`401`): response body is `ErrorEnvelope`, which requires
  `success: false`, `message`, and `error_code`; additional properties are
  allowed by the contract.

The profile repository and response model must map exactly these profile fields
and must not expose database columns outside the contract.

## Scope

### In scope

1. Establish a minimal `backend/` FastAPI application under `/api/v1`.
2. Add environment-driven Supabase URL, publishable key, JWKS URL, issuer,
   audience, and PostgREST URL configuration.
3. Implement cached JWKS signature verification with validation of issuer,
   audience, expiry, subject, allowed algorithm, and `kid`.
4. Implement request-scoped HTTPX access to Supabase PostgREST using the
   publishable key and the exact caller Bearer token, with lifecycle-managed
   client/resource cleanup.
5. Implement `GET /api/v1/me` and its Pydantic response envelope from the
   F1-02 contract.
6. Add focused unit and integration tests using synthetic JWTs and test
   PostgREST responses; no real token or personal data is stored.

### Out of scope

- FastAPI registration, login, refresh, logout, password storage, or custom
  JWT issuance.
- Financial CRUD, admin analytics, behavior, forecast, learning, or Flutter
  integration endpoints.
- Supabase migrations, seed changes, remote SQL, or direct database access
  from FastAPI.
- Service-role access for normal user requests.
- Docker, deployment, Git commit, or Git push.

## Architecture decision

Use one modular-monolith slice with thin router, auth dependency, identity
service, profile repository, and request-scoped PostgREST client. `/me` is the
first slice because it proves the complete boundary—verified Supabase Auth
identity, caller-scoped PostgREST/RLS, and an existing OpenAPI response—without
inventing a new business workflow or changing the deployed schema.

## Files

### Create

- `backend/requirements.txt` — FastAPI, Uvicorn, HTTPX, PyJWT with crypto
  support, Pydantic settings, and test dependencies.
- `backend/app/main.py` — FastAPI application and `/api/v1` router assembly.
- `backend/app/core/config.py` — typed environment configuration.
- `backend/app/core/auth.py` — JWKS cache, JWT verification, and authenticated
  principal dependency.
- `backend/app/core/postgrest.py` — request-scoped HTTPX PostgREST client.
- `backend/app/schemas/common.py` — success/error envelope types.
- `backend/app/schemas/identity.py` — `Profile` and `VerifiedIdentity` models.
- `backend/app/repositories/profiles.py` — caller-scoped profile lookup.
- `backend/app/services/identity.py` — identity composition from principal and
  profile.
- `backend/app/api/v1/me.py` — thin `GET /me` router.
- `backend/tests/unit/test_auth.py` — JWT claim and key-validation tests.
- `backend/tests/unit/test_postgrest_client.py` — header isolation tests.
- `backend/tests/integration/test_me.py` — endpoint contract and auth tests.
- `backend/.env.example` — variable names with non-secret placeholders only.

### Do not modify

- `contracts/openapi.json`
- `supabase/` migrations, seed, and tests
- Flutter application files
- `docs/DEVELOPMENT_ROADMAP.md` until implementation verification is complete

## Implementation tasks

### Task 1 — Contract-first backend foundation and configuration

- [ ] Write a failing import/startup test proving `app.main:app` exposes
  `/api/v1/me`.
- [ ] Read and record the actual `/me`, `IdentityEnvelope`,
  `VerifiedIdentity`, `Profile`, and `Unauthorized` definitions from
  `contracts/openapi.json`; use their exact field names, types, envelope
  structure, and HTTP 401 error shape as the model boundary.
- [ ] Add the dependency manifest, package structure, typed settings, and
  application factory.
- [ ] Configure and validate:
  - `SUPABASE_URL`: project base URL, expected for the authorized project as
    `https://zustwhsvmpxkqkzwmhva.supabase.co`;
  - `SUPABASE_PUBLISHABLE_KEY`: non-secret publishable key used as the
    PostgREST `apikey`, never a service-role key;
  - `SUPABASE_JWKS_URL`: JWKS endpoint, expected as
    `https://zustwhsvmpxkqkzwmhva.supabase.co/auth/v1/.well-known/jwks.json`;
  - `SUPABASE_ISSUER`: JWT issuer, expected as
    `https://zustwhsvmpxkqkzwmhva.supabase.co/auth/v1`;
  - `SUPABASE_AUDIENCE`: configured Supabase JWT audience, normally
    `authenticated`;
  - `POSTGREST_URL`: explicit PostgREST base URL, or
    `${SUPABASE_URL}/rest/v1` when omitted.
- [ ] Validate all required settings before serving requests; require
  `POSTGREST_URL` to use HTTPS, resolve to the same Supabase project hostname
  as `SUPABASE_URL`, and end at the `/rest/v1` PostgREST endpoint. Permit HTTP
  only for an explicitly local test host such as `localhost` or `127.0.0.1`.
  Reject missing, malformed, cross-project, non-HTTPS, or non-PostgREST URLs at
  startup so caller tokens cannot be sent to an unauthorized host.
- [ ] Run the focused startup test and confirm it passes.

### Task 2 — Verified Supabase JWT dependency

- [ ] Write tests for: missing Bearer token → `401`; invalid signature →
  `401`; `alg=none` → `401`; disallowed algorithm → `401`; unknown `kid`
  followed by exactly one JWKS refresh and then rejection → `401`; wrong
  issuer/audience/expiry or invalid/missing `sub` → `401`; valid token yields
  principal `{user_id: UUID(sub), role: app_metadata.role or user}`; an
  algorithm/key-type mismatch → `401`.
- [ ] Implement JWKS retrieval/cache and PyJWT verification. Allow only the
  configured algorithm set defined by application policy; never derive the
  allowed algorithm from the JWT header. Match token `kid` to a JWKS key and
  require the token algorithm to be compatible with that key's type (for
  example, RSA algorithms with RSA keys). Refresh JWKS once on an unknown
  `kid`, then reject if still absent. Reject `none`, bad signatures, wrong
  issuer/audience, expired tokens, invalid subjects, and algorithm/key-type
  mismatches.
- [ ] Derive the application role only from trusted `app_metadata.role`.
  Normalize a missing role to `user` only because the current contract and
  SAKUVA policy permit the non-admin default. Never use `user_metadata`,
  unverified claims, or client input to grant admin access.
- [ ] Run `pytest backend/tests/unit/test_auth.py -q`.

### Task 3 — Request-scoped PostgREST access

- [ ] Write a test that builds two requests with different caller tokens and
  asserts each request sends its own `apikey` and `Authorization` headers,
  with no token from the other request.
- [ ] Write a lifecycle test proving the request-scoped HTTPX client and
  response/resource context are closed after success and after an exception.
- [ ] Implement an HTTPX client factory/context with no mutable global caller
  authorization state. Use `SUPABASE_PUBLISHABLE_KEY` for `apikey` and the
  verified caller token for `Authorization`; close the client through FastAPI
  dependency/lifespan cleanup.
- [ ] Run `pytest backend/tests/unit/test_postgrest_client.py -q`.

### Task 4 — `/api/v1/me` vertical slice

- [ ] Write endpoint tests asserting:
  - valid caller returns HTTP 200 and the exact `IdentityEnvelope` shape read
    from `contracts/openapi.json`;
  - `data.id` equals verified JWT `sub`;
  - profile is read from PostgREST with a caller-scoped request;
  - missing/invalid auth returns HTTP 401 with the contract's
    `Unauthorized`/`ErrorEnvelope` shape;
  - a caller cannot select another `user_id` through request input.
- [ ] Implement `GET /api/v1/me` through the auth dependency, identity service,
  and profile repository. The router must not contain PostgREST or JWT logic.
- [ ] Run `pytest backend/tests/integration/test_me.py -q`.

### Task 5 — Slice verification and handoff

- [ ] Run `python -m json.tool contracts\openapi.json > $null`.
- [ ] Run the complete backend test suite with `pytest backend/tests -q`.
- [ ] Start the service with Uvicorn and verify `/api/v1/me` returns `401`
  without a token; use only synthetic test credentials for authenticated
  verification.
- [ ] Update the F1-04 roadmap row and this plan with actual files, commands,
  results, and remaining limitations. Do not mark F1-04 complete unless the
  acceptance criteria below are evidenced.

## Acceptance criteria

1. A runnable FastAPI service exposes `/api/v1/me` under the F1-02 contract.
2. The endpoint and Pydantic models exactly match the actual F1-02 definitions
   of `/me`, `IdentityEnvelope`, `VerifiedIdentity`, `Profile`, and the 401
   `Unauthorized`/`ErrorEnvelope` response.
3. Supabase JWT signature, configured algorithm, issuer, audience, expiry,
   subject, and `kid` are verified through JWKS with one-refresh
   key-rotation-compatible caching.
4. Application role is sourced only from `app_metadata.role`; missing role
   defaults to non-admin `user` only under the documented contract/policy.
   `user_metadata` and unverified claims cannot grant admin access.
5. Configuration validates the authorized project URL, JWKS URL, issuer,
   audience, publishable key, and derived or explicit PostgREST URL before
   serving requests; PostgREST must be the same project, use HTTPS except for
   localhost tests, and terminate at `/rest/v1`.
6. `user_id` is derived only from verified `sub`; no request body or query
   parameter can override it.
7. PostgREST requests use request-scoped headers with the publishable key and
   exact caller access token, preserving RLS; two concurrent callers cannot
   leak Authorization state, and resources close on success and failure.
8. The endpoint returns the contract's `VerifiedIdentity` and `Profile` shape
   and maps unauthenticated/invalid requests to the contract's unauthorized
   response.
9. No custom auth lifecycle, password storage, service-role normal user path,
   migration, or F1-02 contract change is introduced.
10. Focused and complete backend tests pass, and the service starts locally.
11. Contract verification evidence records the actual `/me`, identity,
    profile, and unauthorized response shapes from `contracts/openapi.json`;
    response mapping is tested against those shapes.

## Risks and mitigations

- **JWT configuration drift:** require the authorized project's issuer,
  audience, JWKS URL, and allowed algorithm configuration; fail startup/config
  validation when absent or inconsistent.
- **Key rotation:** cache JWKS by key ID and refresh exactly once on unknown
  `kid`; never cache a caller token or share mutable Authorization headers.
- **RLS bypass:** prohibit service-role access in the normal repository path and
  test the outgoing headers.
- **Contract drift:** validate response models and endpoint tests against the
  existing OpenAPI names and envelope shape; do not edit the contract.
- **Scope expansion:** defer all domain CRUD and engines until this slice is
  runnable and reviewed.

## Validation commands

```powershell
python -m json.tool contracts\openapi.json > $null
pytest backend/tests -q
uvicorn app.main:app --app-dir backend --host 127.0.0.1 --port 8000
```

## Implementation verification notes

- Implemented the approved vertical slice in `backend/` with typed settings,
  startup validation, JWKS JWT verification, request-scoped PostgREST access,
  profile lookup, and the contract-shaped `/api/v1/me` route.
- Contract evidence remains the definitions recorded above from
  `contracts/openapi.json`; no contract file was modified.
- `python -m json.tool contracts\openapi.json > $null` — passed.
- `PYTHONPATH=backend python -m pytest backend\tests -q` — passed, 14 tests.
- Uvicorn startup with synthetic configuration succeeded; an unauthenticated
  `GET /api/v1/me` returned HTTP 401.
- Production dependency-wiring integration test passed using a synthetic JWT,
  mocked JWKS/PostgREST HTTPX transport, and verified caller authorization
  headers; no dependency overrides or remote services were used.
- Final review fixes added malformed-token 401 handling, application-lifetime
  JWKS caching, failed-response cleanup, and authorized-project hostname
  validation.
- No migration, seed, remote database, deployment, Git, Flutter, or
  service-role operation was performed.

## Approval

- **Decision:** Approved by project owner
- **Status:** `COMPLETED`
- **Approver:** Project owner
- **Implementation authorization:** Granted for Revision 2
- **Operational authorization:** No deployment, remote database operation,
  Git commit/push, or migration/schema change was authorized by this plan.

## Revision history

| Revision | Date | Change |
|---|---|---|
| 0 | 2026-11-19 | Initial F1-04 FastAPI Auth and Identity vertical-slice plan. |
| 1 | 2026-11-19 | Clarified trusted `app_metadata.role` handling, contract-first response modeling, secure JWKS algorithm/`kid` validation and refresh, authorized Supabase configuration, and HTTPX lifecycle/isolation tests. Scope and architecture unchanged. |
| 2 | 2026-11-19 | Added same-project HTTPS/PostgREST URL validation, JWT algorithm/key-type compatibility checks, and recorded direct OpenAPI contract verification evidence. Scope, architecture, tasks, and security decisions remain unchanged. |
| 2 implementation | 2026-11-19 | Implemented the approved Revision 2 slice; added backend tests and recorded 12 passing tests plus runtime 401 verification. |
| 2 closeout | 2026-11-23 | Reconciled header/footer status to `COMPLETED` (Plan 001 vocabulary) and recorded `14` tests at F1-04 closeout plus Plan 010 `PH-01D` stabilization (`ErrorEnvelope` for `401`/`403`/`404`/`409`/`422`, `16/16` passing tests, local Uvicorn `401` probe; live JWKS remains `UNVERIFIED_LIVE_JWKS`). |

