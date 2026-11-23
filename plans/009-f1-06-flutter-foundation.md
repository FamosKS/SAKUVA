# Plan 009 - F1-06 Flutter Theme, Navigation, and Auth Foundation

**Plan ID:** `009`
**Revision:** `2`
**Status:** `COMPLETED`
**Date:** 2026-11-20
**Related roadmap task:** `F1-06`
**Dependencies:** F1-01 hard; F1-02 architectural; F1-03 architectural; F1-04 integration reference; F1-05 cross-platform reference

## Objective

Establish the minimal Flutter Android foundation for SAKUVA:

- Material 3 theme and SAKUVA semantic design tokens.
- `go_router` navigation with authentication redirects.
- `ChangeNotifier` state management.
- `supabase_flutter` as the only authentication and session provider.
- Login, register, logout, session restoration, SDK-managed refresh lifecycle,
  and loading states.

This task does not implement financial CRUD, FastAPI HTTP clients, transaction,
budget, forecast, dashboard, or learning features.

## Source and Repository Findings

The roadmap currently lists F1-06 as P0 and `NOT_STARTED`, with F1-02 as its
declared dependency. F1-01 is the existing generic Flutter counter scaffold.
Repository evidence also shows:

- Flutter 3.47.2 and Dart 3.13.2 are installed.
- `pubspec.yaml` uses Dart SDK `^3.13.2`.
- `lib/main.dart` is still the Flutter counter demo.
- `test/widget_test.dart` is still the counter smoke test.
- `supabase_flutter` and `go_router` are not currently present in
  `pubspec.yaml` or `pubspec.lock`.
- F1-03 and F1-04 implementations are present and verified.
- F1-05 has implementation evidence under `frontend/`, with 16 tests, lint,
  typecheck, and production build passed. The roadmap and Plan 008 still have
  stale status/verification fields; this plan does not change task status or
  roadmap documentation.

The implementation must replace the counter foundation and test, not create or
migrate a new application workspace.

## Dependency Classification

| Item | Classification | Verification |
|---|---|---|
| F1-01 | Hard dependency | `pubspec.yaml`, `lib/main.dart`, platform directories, and Flutter toolchain exist |
| F1-02 | Architectural dependency | OpenAPI/contract work is completed and F1-06 must remain contract-compatible |
| F1-03 | Architectural dependency | Supabase migrations, local RLS foundation, and remote project baseline are completed |
| F1-04 | Integration reference | FastAPI JWT/identity and caller-token behavior is completed and defines the future Flutter token boundary |
| F1-05 | Cross-platform reference | Next.js foundation implementation evidence exists, but it is not a code dependency of Flutter |

F1-06 can proceed without duplicating F1-05 work. F1-03 and F1-04 are
architectural and integration references rather than dependencies for local
theme/widget unit tests.

## Architecture Decisions

### State management

- Use `ChangeNotifier` only. Do not add Riverpod, Bloc, Provider, GetX, or
  another state-management package.
- `AuthService` is the abstraction for Supabase Auth operations:
  sign-in, sign-up, sign-out, and exposure of Supabase authentication events.
- `SessionController` is the only authentication state owner and
  `ChangeNotifier`.
- `GoRouter.refreshListenable` receives `SessionController`, preventing router
  state from becoming a second authentication state source.
- `SessionController` subscribes to Supabase `onAuthStateChange` using
  `StreamSubscription`; it cancels that subscription in `dispose()`.
- UI pages render `SessionController` state and call its methods. Supabase
  exceptions and auth event details do not enter widgets.

### Authentication state ownership

Create `lib/features/auth/auth_state.dart` with a small, explicit state model:

```dart
enum AuthStatus {
  loading,
  signedOut,
  signedIn,
  failure,
}

class AuthState {
  final AuthStatus status;
  final AuthError? error;
}
```

The exact names and fields may be finalized in implementation, but there must
be one `AuthState` source owned by `SessionController`. The router must not
maintain a separate signed-in/signed-out variable.

### Navigation

- Use `go_router` as the only routing solution.
- Initial route decision waits until `SessionController` receives the Supabase
  initial authentication event and leaves `loading`.
- Signed-out users are redirected to `/login`; `/register` remains accessible.
- Signed-in users are redirected from authentication pages to `/app`.
- Protected routes require `AuthStatus.signedIn`.
- Loading and failure states expose no protected content.
- Logout updates `SessionController` and redirects through router refresh to
  `/login`.
- Redirect logic must avoid loop states for `/login`, `/register`, and `/app`.

### Supabase session lifecycle

- `Supabase.initialize()` is called exactly once during application startup.
- Missing or invalid build-time configuration must be caught before
  initialization and result in `AuthStatus.failure`.
- After initialization, `SessionController` subscribes to
  `Supabase.instance.client.auth.onAuthStateChange`.
- The Supabase `initialSession` authentication event is the single source for
  completion of initial session restoration.
- Until `initialSession` is received:
  - `AuthState.status` remains `loading`;
  - router waits and exposes no protected content;
  - no redirect decision is made.
- `initialSession` with a valid session sets `signedIn`.
- `initialSession` with no session sets `signedOut`.
- Subsequent events update the same controller state:
  - signed-in event: signedIn;
  - signed-out event: signedOut;
  - token refreshed event: preserve signedIn and update the SDK-owned session;
  - invalid or expired session event: signedOut or failure as defined by the
    auth error contract, never protected content.
- Do not call a separate session-restoration method and then subscribe to the
  stream; that creates an avoidable race between two state sources.
- Do not implement custom token refresh, JWT decoding/verification, or manual
  refresh scheduling. Supabase SDK manages refresh and persistence.
- Cancel the stream subscription and dispose the controller resources.
- Unit tests fake initial and subsequent auth events. They do not prove Supabase
  SDK internals.

### Authentication error handling contract

`AuthService` maps Supabase SDK exceptions/events to an application-level
contract; UI receives only stable codes and user-safe messages.

| Condition | Auth error code | UI behavior |
|---|---|---|
| Invalid credentials | `invalid_credentials` | Inline login error; no protected redirect |
| Email already registered | `email_already_registered` | Inline register error; suggest sign in |
| Network failure | `network_failure` | Safe retry-state message |
| Email confirmation required | `email_confirmation_required` | Confirmation message; remain signed out |
| Expired or invalid session | `session_unavailable` | Fail closed; clear protected state; route to login |
| Supabase initialization failure | `initialization_failure` | Startup failure shell; no protected route |
| Unknown auth SDK failure | `unknown_auth_failure` | Generic safe error only |

Raw exceptions, provider internals, exception types, SQL/database details,
stack traces, and internal Supabase messages must not be rendered directly.
Errors are logged only when the repository-approved logging mechanism exists;
access tokens and credential values must never be logged.

Signup that requires email confirmation has no session and must leave the app
in `signedOut`/safe confirmation state. It must not create a signed-in route or
fake session state.

### Secure configuration

- Use `--dart-define=SUPABASE_URL=...` and
  `--dart-define=SUPABASE_PUBLISHABLE_KEY=...`.
- `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` configuration names are
  allowed.
- `SUPABASE_URL` may identify the public Supabase project endpoint.
- `SUPABASE_PUBLISHABLE_KEY` may be included in the Flutter client.
- `--dart-define` does not conceal a value from compiled applications.
- The following are prohibited from source, tests, fixtures, logs, package
  configuration, Git, and runtime example values:
  service-role/secret keys, database passwords, backend secrets, JWT signing
  secrets/private signing keys, and real access/refresh tokens.
- Missing configuration must fail safely before `Supabase.initialize()`.
- Security scanning distinguishes allowed names from forbidden values:
  allowed values are synthetic placeholders and public project endpoints only;
  any real service-role, database password, backend secret, JWT signing secret,
  or production credential value fails the scan.
- Unit and integration tests use synthetic placeholders and mocked sessions.
  No test imports production credentials or real user sessions.

### FastAPI boundary

- F1-06 establishes access to the Supabase SDK session and access token only.
- Do not implement an HTTP/Dio/HTTPX FastAPI client, domain service, API route,
  transaction, budget, forecast, or dashboard call.
- Do not store mutable global Authorization headers or custom API auth state.
- The session accessor is future-facing: later FastAPI integration may read the
  exact SDK access token and place it in a request-scoped Bearer header.
- Do not change `contracts/openapi.json`, FastAPI source, backend
  configuration, Supabase schema, migrations, RLS, or database seed.

## Dependencies

Add dependencies only after implementation approval:

| Dependency | Reason |
|---|---|
| `supabase_flutter` | Sole Supabase Auth/session provider |
| `go_router` | Authentication-aware routing and router refresh |

Compatibility must be checked against Flutter 3.47.2, Dart 3.13.2, Android
toolchain, and `pubspec.lock`. Resolve compatible versions through
`flutter pub add`; do not hand-edit lockfiles.

No Riverpod, Bloc, Provider, GetX, HTTP client, secret-storage, or custom
JWT/refresh dependency is required by F1-06.

## Proposed File Structure

```text
lib/
  main.dart
  app/
    app.dart
    router.dart
    theme/
      sakuva_theme.dart
  core/
    config/
      supabase_config.dart
  features/
    auth/
      auth_service.dart
      auth_state.dart
      session_controller.dart
      login_page.dart
      register_page.dart
test/
  app/
    app_test.dart
    router_test.dart
    theme_test.dart
  features/
    auth/
      auth_service_test.dart
      session_controller_test.dart
      login_page_test.dart
      register_page_test.dart
  integration/
    supabase_session_integration_test.dart
```

The exact package layout may be refined within `lib/` and `test/` if these
responsibility boundaries remain intact.

## File Change Matrix

| Action | Path | Purpose |
|---|---|---|
| Modify | `pubspec.yaml` | Add `supabase_flutter` and `go_router` only |
| Modify | `pubspec.lock` | Generated dependency lockfile |
| Modify | `lib/main.dart` | Initialize once, inject dependencies, and mount root app |
| Create | `lib/app/app.dart` | Root MaterialApp/router shell |
| Create | `lib/app/router.dart` | GoRouter authentication redirect shell |
| Create | `lib/app/theme/sakuva_theme.dart` | Centralized Material 3/SAKUVA theme |
| Create | `lib/core/config/supabase_config.dart` | Build-time config validation |
| Create | `lib/features/auth/auth_service.dart` | Supabase operation abstraction and safe error mapping |
| Create | `lib/features/auth/auth_state.dart` | Single auth-state model |
| Create | `lib/features/auth/session_controller.dart` | Auth state ownership and stream lifecycle |
| Create | `lib/features/auth/login_page.dart` | Minimal login UI |
| Create | `lib/features/auth/register_page.dart` | Minimal register UI |
| Replace | `test/widget_test.dart` | Replace counter smoke test with SAKUVA foundation smoke coverage |
| Create | `test/app/theme_test.dart` | Theme/token tests |
| Create | `test/app/router_test.dart` | Loading/restoration/signed-in/signed-out redirect tests |
| Create | `test/features/auth/auth_service_test.dart` | Auth operation and safe error mapping tests |
| Create | `test/features/auth/session_controller_test.dart` | Unit auth event/state/subscription lifecycle tests |
| Create | `test/features/auth/login_page_test.dart` | Login UI/error mapping test |
| Create | `test/features/auth/register_page_test.dart` | Register confirmation/error mapping test |
| Create | `test/integration/supabase_session_integration_test.dart` | Synthetic SDK session/persistence/lifecycle verification |

| Action | Delete/No-op | Scope |
|---|---|---|
| Delete | None | Do not delete unrelated Flutter/platform files |
| No-op | `frontend/`, `web/`, `backend/`, `contracts/openapi.json`, `supabase/`, deployment files, Git history | Must remain unchanged |

## TDD Implementation Sequence

### Task 1 - Flutter Theme and Application Shell

1. Replace the counter test with a failing SAKUVA root-shell test.
2. Add failing theme tests for `ThemeData.useMaterial3`,
   Deep Forest `#143D35`, Fresh Mint `#64D8A3`,
   Warm Amber `#F2B95E`, and Dark Neutral `#172B27`.
3. Run `flutter test` and verify RED.
4. Implement centralized `SakuvaTheme` and root application shell.
5. Run focused theme and app tests and verify GREEN.
6. Refactor theme only and rerun the focused suite.

### Task 2 - Navigation and Authentication State Boundary

1. Write failing router tests for:
   initial loading, initialSession signed-in, initialSession signed-out,
   signed-in protected route, signed-out protected route, authentication
   redirects, logout, and redirect-loop prevention.
2. Run focused router tests and verify RED.
3. Implement `AuthState`, `SessionController`, protected route, and
   `GoRouter.refreshListenable`.
4. Verify no redirect occurs until initial auth state is resolved.
5. Run focused router/controller tests and verify GREEN.

### Task 3 - Supabase Auth Integration

1. Write failing fake-based unit tests for:
   initial authentication event, signed-in event, signed-out event,
   token-refreshed event, controller state updates, auth stream cancellation,
   invalid credentials, duplicate email, network failure, confirmation required,
   expired/invalid session, and initialization failure.
2. Run focused tests and verify RED.
3. Add compatible `supabase_flutter` and `go_router` dependencies.
4. Implement `SupabaseConfig`, `AuthService`, `auth_state.dart`, and
   `SessionController`.
5. Subscribe once to `onAuthStateChange`; use `initialSession` to settle initial
   loading state and subsequent events for state updates.
6. Implement login/register/logout and subscribe lifecycle cleanup.
7. Run focused unit tests and verify GREEN.
8. Refactor error mapping/UI separation only after unit tests pass.

### Task 4 - Unit and Integration Testing

**Unit testing**

- Initial authentication event.
- Signed-in event.
- Signed-out event.
- Token-refreshed event.
- Controller state updates.
- Subscription cancellation.
- Transient stream error while a session exists.
- Stream error while verifying that raw SDK details are not exposed.
- Unexpected stream completion.
- Intentional subscription cancellation during disposal.
- No protected content after unexpected stream completion.
- No false authentication failure caused by normal disposal.
- Safe error mapping for invalid credentials, duplicate email, network failure,
  confirmation required, invalid session, and initialization failure.
- No remote Supabase dependency.

**Integration testing**

- Supabase SDK session restoration using synthetic/local test configuration.
- SDK-managed refresh lifecycle where the SDK test environment permits it.
- Session persistence and expiration handling.
- Verify SDK behavior only through integration evidence; fake unit events do
  not claim SDK refresh correctness.

Integration tests must not use production credentials or access real user data.
Remote Supabase access is not required for F1-06 acceptance.

### Task 5 - Foundation Verification

Run and record actual outcomes for:

```powershell
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --debug
flutter devices
flutter run -d DEVICE_ID
```

`flutter devices` must be run before selecting `DEVICE_ID`.
`flutter run -d DEVICE_ID` is used only when an available compatible device or
emulator is present. Do not replace the placeholder with a guessed device ID.

Do not claim any command passed unless it was executed and its output is
captured.

## Acceptance Criteria

1. Flutter uses Material 3 and centralized SAKUVA semantic tokens.
2. Navigation uses `go_router`.
3. State management uses `ChangeNotifier`.
4. `SessionController` is the only authentication state owner.
5. `auth_state.dart` contains one explicit auth state model.
6. `AuthService` separates Supabase operations and safe error mapping from UI.
7. `supabase_flutter` is initialized once and is the only session provider.
8. Initial `onAuthStateChange.initialSession` resolves initial loading.
9. No router redirect occurs before initial auth state resolution.
10. There is no race between separate restoration/session calls and subscription.
11. Subsequent auth events update `SessionController`; subscription disposal
    cancels the stream.
12. Token refresh is SDK-managed and has no custom implementation.
13. Unit and integration refresh evidence is labeled separately.
14. Login, register, and logout have automated tests.
15. Email confirmation without a session remains signed out and is user-safe.
16. Missing/invalid Supabase configuration fails safely.
17. Raw Supabase exceptions/internal information are not displayed directly.
18. No service-role key, database password, backend secret, JWT signing secret,
    or real production credential exists in source, tests, fixtures, logs, or
    repository.
19. `--dart-define` is used only for public/build-time configuration and is not
    described as secret concealment.
20. A future FastAPI integration can access the Supabase SDK session/access
    token for a request-scoped Bearer header.
21. No FastAPI HTTP/domain client or financial endpoint is implemented.
22. `frontend/`, `web/`, FastAPI, OpenAPI, Supabase schema/migrations/RLS,
    seed data, deployment, and Git history remain unchanged.
23. All verification claims correspond to executed commands and actual results.

## Security Verification

Before implementation is considered complete, verify:

- Allowed: `SUPABASE_URL`.
- Allowed: `SUPABASE_PUBLISHABLE_KEY`.
- Prohibited: service-role key, secret key, database password, backend secret,
  JWT signing secret/private key, access token, and refresh token.
- Production credentials are absent from source, tests, fixtures, logs, and Git.
- `--dart-define` values are not presented as hidden secrets.
- Supabase RLS remains the database authorization boundary.

Security scanning should match sensitive values and forbidden configuration
names, not merely reject allowed configuration identifiers.

## Amendment - Auth Stream Error Handling and Access Token Lifecycle

This amendment clarifies, but does not replace or broaden, the existing
**Supabase session lifecycle**, **Authentication error handling contract**,
**FastAPI boundary**, and **Security Verification** sections.

### Auth stream error handling

- Every `StreamSubscription` created for
  `Supabase.instance.client.auth.onAuthStateChange` must explicitly handle both
  `onError` and `onDone` in `.listen()`. Stream subscription setup must not rely
  only on an event callback.
- Stream errors, including network failures and SDK token-refresh-related
  failures, must be mapped through `AuthService` to the existing application
  `AuthError` contract. UI-facing code must receive only a stable error code and
  a user-safe message.
- Raw SDK exceptions, stack traces, access or refresh tokens, provider details,
  and internal implementation data must never be exposed to the UI or logs.
- A transient network error during token refresh must not be inferred as an
  explicit user logout. `SessionController` must first determine the SDK's
  actual current session state and the nature of the stream error.
- Unexpected stream completion must be fail closed:
  `SessionController` must clear or invalidate any stale signed-in state and
  must no longer expose protected content based on stale or unverified auth
  state. Use the existing `AuthStatus` model to represent the resulting safe
  state.
- Intentional subscription cancellation, including controller disposal, is not
  unexpected stream completion and must not be mapped to auth failure.
- After disposal, `SessionController` must avoid notifications and state
  transitions. The implementation must ensure the subscription is cancelled
  before or as part of disposal and that late stream callbacks are ignored.
- Authentication state updates must remain owned by `SessionController` and
  represented by `AuthState`/`AuthStatus`; stream errors must not create a
  separate authentication state owner or synchronization mechanism.
- If the stream terminates unexpectedly or cannot continue delivering auth
  events, `SessionController` must fail safely to a non-signed-in state or
  `AuthStatus.failure` and must not leave protected content available based on
  stale or unverified authentication state.
- The existing initial `initialSession` gate remains authoritative: no redirect
  or protected content may occur before initial state resolution. If the initial
  event or stream setup fails, protected content remains hidden and the
  appropriate safe error state is shown.
- Subscription cancellation during `dispose()` remains required. Stream errors
  must not bypass or remove that lifecycle cleanup.

### Access-token retrieval and lifecycle

- F1-06 must not maintain a separate global access-token variable or manually
  cached token copy.
- A future authenticated FastAPI request may retrieve the latest access token
  from `supabase_flutter`'s current SDK session only at the time that request is
  made.
- The retrieved token may be used only in the corresponding request-scoped
  `Authorization: Bearer <token>` header. It must not be copied into a global
  mutable header or shared request client state.
- F1-06 does not implement a FastAPI HTTP client, FastAPI API integration,
  domain service, or request endpoint.
- F1-06 does not implement custom token refresh, JWT parsing/verification,
  token persistence, or manual token renewal. Session refresh and persistence
  remain owned by `supabase_flutter`.
- Reading `currentSession` alone does not guarantee that the access token is
  valid. A future authenticated request must inspect the SDK-managed session
  and token validity before constructing its request-scoped Bearer header.
- An expired, missing, unavailable, or otherwise invalid token must never be
  sent. The future request must not proceed with a stale token or existing
  Authorization header.
- No custom refresh, JWT parsing/verification, token persistence, or global token
  cache is introduced. Session refresh remains the responsibility of
  `supabase_flutter`.

## Risks and Mitigations

| Risk | Mitigation |
|---|---|
| Initial auth state race | Initial auth event is the single restoration gate; router waits in loading |
| Stream subscription leak | Store one subscription and cancel in `dispose()` |
| Redirect loop | Test loading/signed-in/signed-out transitions; keep redirects deterministic |
| Raw auth exceptions exposed | Map every SDK error to stable safe auth error codes |
| Email confirmation session confusion | Explicitly require signed-out/confirmation state until SDK provides session |
| Custom refresh accidentally introduced | Prohibit manual refresh code and test SDK events only |
| Secrets leaked by build configuration | Name-based and value-based scans; synthetic test values only |
| Unit tests overstating SDK coverage | Label unit and SDK integration evidence separately |
| Scope creep into domain/HTTP features | Explicit file/scope exclusions and no FastAPI client |
| Dependency incompatibility | Resolve compatible versions only after implementation approval |

## Out of Scope

- Riverpod, Bloc, Provider, GetX, or another state library.
- Custom auth routing implementation or financial feature routes.
- FastAPI client or domain API services.
- OpenAPI changes.
- Supabase migrations, RLS, schema, seed, or remote operations.
- Flutter web migration or changes under `frontend/`.
- Deployments or Git commits/pushes.

## Implementation Authorization

- **Decision:** Approved explicitly by project owner on 2026-11-20.
- **Status:** `COMPLETED`
- **Implementation authorization:** Granted
- **Operational authorization:** Not granted

## Implementation Verification

- `dart format lib test` — completed; formatted 13 changed Dart files.
- `flutter analyze` — passed with no issues.
- `flutter test` — 24 tests passed.
- Synthetic `supabase_flutter` integration test — passed.
- `flutter build apk --debug` — passed; built
  `build/app/outputs/flutter-apk/app-debug.apk`.
- `flutter devices` — found Windows, Chrome, and Edge; no Android device or
  emulator was available.
- `flutter run -d windows` — could not start because the environment requires
  Developer Mode for plugin symlink support.
- `flutter run -d chrome` — reached Flutter's interactive run state and was
  stopped after startup verification.
- No FastAPI HTTP client or financial domain feature was implemented.

## Historical Governance & Plan 010 Reconciliation (`D-11`, 2026-11-23)

Reconciled truthfully under approved **Plan 010 Revision 3** (`D-11`) using actual repository evidence only:

1. **Plan implementation approval record:** Line 517 records `Approved explicitly by project owner on 2026-11-20`; the exact timestamp, revision identifier in the decision line, and verbatim approval quotation were not recorded prior to the 2026-11-23 audit and are explicitly noted as undocumented (not fabricated).
2. **Separate dependency operational authorization (`pubspec.yaml` / `pubspec.lock`):** `supabase_flutter` and `go_router` were added to `pubspec.yaml` and `pubspec.lock` while line 520 records `Operational authorization: Not granted`. Separate historical dependency operational authorization is explicitly recorded as undocumented in repository evidence prior to 2026-11-23 (not fabricated).
3. **Pre-implementation findings snapshot:** Lines 32–35 (`lib/main.dart`, `test/widget_test.dart`, `pubspec.yaml`/`pubspec.lock`) reflect the pre-implementation repository baseline before F1-06 execution.
4. **Plan 010 Revision 3 (`PH-01B`) stabilization & re-verification (`2026-11-23`):** Resolved the `/auth/loading` redirect dead-end in `lib/app/router.dart`, converted `SakuvaApp` in `lib/app/app.dart` to own/update/dispose `GoRouter` across rebuilds, added `/login`↔`/register` navigation and `/app` logout, and retained strictly HTTPS-only `SupabaseConfig` per owner decision `D-03`. Re-verified cleanly on `2026-11-23`: `dart.exe --suppress-analytics format --output=none --set-exit-if-changed lib test` (`21` files, `0` changed, exit `0`), `flutter analyze` (`0` issues in `6.0s`, exit `0`), and `flutter test` (`33/33` tests passed, exit `0`). No Android device/emulator was available and Windows startup remained blocked by local Developer Mode symlink policy.

## Revision History

| Revision | Date | Status | Change |
|---|---|---|---|
| 0 | 2026-11-20 | Proposed | Initial F1-06 concept derived from roadmap assessment; not saved as a dedicated repository plan. |
| 1 | 2026-11-20 | `PENDING_APPROVAL` | Added `ChangeNotifier`, `go_router`, session lifecycle, `--dart-define` boundaries, FastAPI boundary, file matrix, TDD sequence, acceptance criteria, risks, and verification commands. |
| 2 | 2026-11-20 | `PENDING_APPROVAL` | Classified F1-01 through F1-05 dependencies; made Supabase initial auth event the restoration gate; added one-source `auth_state.dart`; added safe auth error contract; separated unit and integration refresh testing; strengthened credential scanning; and corrected Flutter startup verification commands. |
| Amendment 2 | 2026-11-20 | `PENDING_APPROVAL` | Clarified mandatory `onError` handling for every Supabase auth stream subscription, safe stream termination/error behavior, SDK current-session access-token retrieval, and request-scoped future FastAPI use. |
| Further amendment 2 | 2026-11-20 | `PENDING_APPROVAL` | Added explicit `onDone` handling, intentional-disposal distinction, post-disposal notification prevention, controlled-stream unit tests, and SDK current-session/token-validity clarification. This remains a documentation amendment; implementation authorization remains ungranted. |
| Implementation | 2026-11-20 | `COMPLETED` | Implemented and verified F1-06 foundation: SAKUVA theme, ChangeNotifier auth state, GoRouter auth boundary, Supabase SDK integration, and safe login/register shell. |
| Reconciliation | 2026-11-23 | `COMPLETED` | Reconciled under Plan 010 Revision 3 (`D-11`/`D-03`): documented missing timestamp/verbatim approval details and undocumented historical dependency operational authorization honestly without fabrication, clarified pre-implementation snapshot in lines 32–35, and recorded Plan 010 `PH-01B` stabilization and re-verification (`33/33` tests, `flutter analyze` clean). |
