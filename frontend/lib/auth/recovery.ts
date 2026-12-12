export type RecoveryAuthError = {
  message?: string;
  code?: string;
  status?: number;
} | null;

export type RecoveryRequestClient = {
  auth: {
    resetPasswordForEmail(
      email: string,
      options?: { redirectTo?: string },
    ): Promise<{ error: RecoveryAuthError }>;
  };
};

export type RecoveryCallbackClient = {
  auth: {
    exchangeCodeForSession(code: string): Promise<{ error: RecoveryAuthError }>;
    verifyOtp(params: {
      token_hash: string;
      type: "recovery";
    }): Promise<{ error: RecoveryAuthError }>;
  };
};

export type PasswordUpdateClient = {
  auth: {
    updateUser(attributes: {
      password: string;
    }): Promise<{ error: RecoveryAuthError }>;
    signOut(options?: {
      scope?: "local" | "global" | "others";
    }): Promise<{ error: RecoveryAuthError }>;
  };
};

export type RecoveryRequestResult =
  | { ok: true; message: string; redirectTo: string }
  | { ok: false; error: string };

export type RecoveryCallbackResult =
  | { ok: true; flow: "pkce_code" | "token_hash" }
  | { ok: false; reason: "missing_params" | "expired" | "verification_failed" };

export type PasswordUpdateResult =
  | { ok: true; message: string; sessionCleared: boolean }
  | {
      ok: false;
      error: string;
      fieldErrors?: { password?: string; confirmPassword?: string };
    };

export type RecoveryHashState =
  | { kind: "none" }
  | { kind: "recovery_tokens" }
  | { kind: "error"; code: "expired" | "invalid" };

const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const MIN_PASSWORD_LENGTH = 6;
const MAX_PASSWORD_LENGTH = 72;
const ALLOWED_RECOVERY_NEXT_PATHS: ReadonlySet<string> = new Set([
  "/reset-password",
  "/login",
  "/dashboard",
]);
const LOOPBACK_HOSTS: ReadonlySet<string> = new Set([
  "localhost",
  "127.0.0.1",
  "[::1]",
  "::1",
]);

/**
 * Resolves the active SAKUVA origin for password recovery.
 * Prefers the live browser origin when available (e.g. `http://localhost:3001`
 * in local dev or the real production domain when deployed), with optional
 * fallback to `NEXT_PUBLIC_APP_URL`.
 */
export function resolveRecoveryOrigin(
  browserOrigin?: string | null,
  configuredAppUrl?: string | null,
): string {
  const candidate =
    (browserOrigin ?? "").trim() || (configuredAppUrl ?? "").trim();
  if (!candidate) {
    throw new Error("Origin URL pemulihan kata sandi tidak tersedia.");
  }
  return candidate;
}

/**
 * Builds the canonical, query-free password-recovery destination URL from the
 * current SAKUVA origin (e.g. `http://localhost:3001/reset-password`).
 *
 * Explicitly rejects local port 3000 (occupied by Open WebUI).
 */
export function buildPasswordRecoveryRedirectUrl(origin: string): string {
  const trimmed = origin.trim();
  let parsed: URL;
  try {
    parsed = new URL(trimmed);
  } catch {
    throw new Error("Origin URL pemulihan kata sandi tidak valid.");
  }

  if (parsed.protocol !== "http:" && parsed.protocol !== "https:") {
    throw new Error(
      "Origin URL pemulihan kata sandi harus menggunakan http atau https.",
    );
  }

  if (
    LOOPBACK_HOSTS.has(parsed.hostname.toLowerCase()) &&
    parsed.port === "3000"
  ) {
    throw new Error(
      "Origin pemulihan kata sandi tidak boleh mengarah ke port 3000. Gunakan origin SAKUVA pada port 3001.",
    );
  }

  return new URL("/reset-password", parsed.origin).toString();
}

/**
 * Builds an internal forward URL to `/auth/callback` when `/reset-password`
 * receives a PKCE `?code=` or SSR `?token_hash=&type=recovery` query callback.
 * Keeps cookie-backed verification on the server and strips one-time codes
 * before returning to `/reset-password`.
 */
export function buildResetCallbackForwardUrl(params: {
  code?: string | null;
  tokenHash?: string | null;
  type?: string | null;
}): string | null {
  const code = params.code?.trim() ?? "";
  const tokenHash = params.tokenHash?.trim() ?? "";
  const type = params.type?.trim().toLowerCase() ?? "";

  if (code) {
    const query = new URLSearchParams({
      code,
      next: "/reset-password",
    });
    return `/auth/callback?${query.toString()}`;
  }

  if (tokenHash && type === "recovery") {
    const query = new URLSearchParams({
      token_hash: tokenHash,
      type: "recovery",
      next: "/reset-password",
    });
    return `/auth/callback?${query.toString()}`;
  }

  return null;
}

/**
 * Inspects URL hash fragments delivered by Supabase implicit recovery links
 * (e.g. `#access_token=...&type=recovery` or `#error=access_denied&error_code=otp_expired`)
 * without ever exposing or returning raw token values.
 */
export function parseRecoveryHashState(hash: string): RecoveryHashState {
  const trimmed = hash.replace(/^#/, "").trim();
  if (!trimmed) {
    return { kind: "none" };
  }

  const params = new URLSearchParams(trimmed);
  const error = (params.get("error") ?? "").toLowerCase();
  const errorCode = (params.get("error_code") ?? "").toLowerCase();
  const errorDesc = (params.get("error_description") ?? "").toLowerCase();

  if (error || errorCode) {
    const isExpired =
      errorCode === "otp_expired" ||
      errorDesc.includes("expired") ||
      errorCode.includes("expired");
    return { kind: "error", code: isExpired ? "expired" : "invalid" };
  }

  if (params.get("type") === "recovery" || params.has("access_token")) {
    return { kind: "recovery_tokens" };
  }

  return { kind: "none" };
}

/**
 * Prevents open redirects after auth callback verification by allowing only
 * known internal SAKUVA paths.
 */
export function sanitizeRecoveryNextPath(
  rawNext: string | null | undefined,
  fallback = "/reset-password",
): string {
  if (!rawNext || typeof rawNext !== "string") {
    return fallback;
  }
  const trimmed = rawNext.trim();
  if (
    !trimmed.startsWith("/") ||
    trimmed.startsWith("//") ||
    trimmed.includes("\\")
  ) {
    return fallback;
  }
  return ALLOWED_RECOVERY_NEXT_PATHS.has(trimmed) ? trimmed : fallback;
}

function isExpiredRecoveryError(error: RecoveryAuthError): boolean {
  const code = (error?.code ?? "").toLowerCase();
  const msg = (error?.message ?? "").toLowerCase();
  return (
    code === "otp_expired" ||
    code.includes("expired") ||
    msg.includes("expired")
  );
}

export function mapRecoveryError(error: unknown): string {
  const errObj =
    typeof error === "object" && error !== null
      ? (error as { message?: unknown; code?: unknown; status?: unknown })
      : null;
  const rawMessage =
    typeof errObj?.message === "string"
      ? errObj.message.toLowerCase()
      : error instanceof Error
        ? error.message.toLowerCase()
        : "";
  const rawCode =
    typeof errObj?.code === "string" ? errObj.code.toLowerCase() : "";
  const status = typeof errObj?.status === "number" ? errObj.status : undefined;

  if (
    status === 429 ||
    rawCode === "over_email_send_rate_limit" ||
    rawCode === "over_request_rate_limit" ||
    rawMessage.includes("rate limit") ||
    rawMessage.includes("too many requests") ||
    rawMessage.includes("for security purposes")
  ) {
    return "Terlalu banyak permintaan pemulihan kata sandi. Tunggu beberapa saat lalu coba lagi.";
  }

  if (
    rawMessage.includes("fetch failed") ||
    rawMessage.includes("failed to fetch") ||
    rawMessage.includes("econnrefused") ||
    rawMessage.includes("enotfound") ||
    rawMessage.includes("network") ||
    rawMessage.includes("timeout") ||
    (status !== undefined && status >= 500)
  ) {
    return "Layanan autentikasi sedang tidak dapat dijangkau. Periksa koneksi Anda lalu coba lagi.";
  }

  if (
    rawCode === "same_password" ||
    rawMessage.includes("different from the old password") ||
    rawMessage.includes("same password")
  ) {
    return "Kata sandi baru harus berbeda dari kata sandi sebelumnya.";
  }

  if (
    rawMessage.includes("password") &&
    (rawMessage.includes("weak") ||
      rawMessage.includes("short") ||
      rawMessage.includes("at least") ||
      rawMessage.includes("length"))
  ) {
    return "Kata sandi baru belum memenuhi syarat keamanan. Gunakan minimal 6 karakter yang lebih kuat.";
  }

  if (
    rawCode === "session_not_found" ||
    rawCode === "otp_expired" ||
    rawMessage.includes("auth session missing") ||
    rawMessage.includes("expired") ||
    rawMessage.includes("invalid token")
  ) {
    return "Sesi pemulihan kata sandi tidak valid atau sudah kedaluwarsa. Silakan minta tautan pemulihan baru.";
  }

  return "Permintaan pemulihan kata sandi gagal diproses. Silakan coba lagi.";
}

export async function requestPasswordRecovery(
  client: RecoveryRequestClient,
  email: string,
  origin: string,
): Promise<RecoveryRequestResult> {
  const normalizedEmail = email.trim().toLowerCase();
  if (!normalizedEmail) {
    return { ok: false, error: "Email wajib diisi." };
  }
  if (!EMAIL_PATTERN.test(normalizedEmail)) {
    return { ok: false, error: "Format email tidak valid." };
  }

  let redirectTo: string;
  try {
    redirectTo = buildPasswordRecoveryRedirectUrl(origin);
  } catch {
    return {
      ok: false,
      error: "Alamat redirect pemulihan SAKUVA tidak valid.",
    };
  }

  try {
    const { error } = await client.auth.resetPasswordForEmail(normalizedEmail, {
      redirectTo,
    });
    if (error) {
      return { ok: false, error: mapRecoveryError(error) };
    }
  } catch (caught) {
    return { ok: false, error: mapRecoveryError(caught) };
  }

  return {
    ok: true,
    redirectTo,
    message:
      "Jika email tersebut terdaftar di SAKUVA, tautan pemulihan kata sandi telah dikirim. Periksa kotak masuk atau folder spam Anda.",
  };
}

export async function verifyRecoveryCallback(
  client: RecoveryCallbackClient,
  params: {
    code?: string | null;
    tokenHash?: string | null;
    type?: string | null;
  },
): Promise<RecoveryCallbackResult> {
  const code = params.code?.trim() ?? "";
  const tokenHash = params.tokenHash?.trim() ?? "";
  const type = params.type?.trim().toLowerCase() ?? "";

  if (code) {
    try {
      const { error } = await client.auth.exchangeCodeForSession(code);
      if (error) {
        return {
          ok: false,
          reason: isExpiredRecoveryError(error)
            ? "expired"
            : "verification_failed",
        };
      }
      return { ok: true, flow: "pkce_code" };
    } catch {
      return { ok: false, reason: "verification_failed" };
    }
  }

  if (tokenHash && type === "recovery") {
    try {
      const { error } = await client.auth.verifyOtp({
        token_hash: tokenHash,
        type: "recovery",
      });
      if (error) {
        return {
          ok: false,
          reason: isExpiredRecoveryError(error)
            ? "expired"
            : "verification_failed",
        };
      }
      return { ok: true, flow: "token_hash" };
    } catch {
      return { ok: false, reason: "verification_failed" };
    }
  }

  return { ok: false, reason: "missing_params" };
}

export function validateNewPasswordInput(
  password: string,
  confirmPassword: string,
):
  | {
      ok: true;
      password: string;
    }
  | {
      ok: false;
      fieldErrors: { password?: string; confirmPassword?: string };
    } {
  const fieldErrors: { password?: string; confirmPassword?: string } = {};

  if (!password) {
    fieldErrors.password = "Kata sandi baru wajib diisi.";
  } else if (password.length < MIN_PASSWORD_LENGTH) {
    fieldErrors.password = `Kata sandi baru minimal ${MIN_PASSWORD_LENGTH} karakter.`;
  } else if (password.length > MAX_PASSWORD_LENGTH) {
    fieldErrors.password = `Kata sandi baru maksimal ${MAX_PASSWORD_LENGTH} karakter.`;
  }

  if (!confirmPassword) {
    fieldErrors.confirmPassword = "Konfirmasi kata sandi wajib diisi.";
  } else if (password && confirmPassword !== password) {
    fieldErrors.confirmPassword = "Konfirmasi kata sandi tidak cocok.";
  }

  if (Object.keys(fieldErrors).length > 0) {
    return { ok: false, fieldErrors };
  }

  return { ok: true, password };
}

export async function updateRecoveredPassword(
  client: PasswordUpdateClient,
  password: string,
  confirmPassword: string,
): Promise<PasswordUpdateResult> {
  const validation = validateNewPasswordInput(password, confirmPassword);
  if (!validation.ok) {
    return {
      ok: false,
      error: "Periksa kembali kata sandi baru Anda.",
      fieldErrors: validation.fieldErrors,
    };
  }

  try {
    const { error } = await client.auth.updateUser({
      password: validation.password,
    });
    if (error) {
      return { ok: false, error: mapRecoveryError(error) };
    }
  } catch (caught) {
    return { ok: false, error: mapRecoveryError(caught) };
  }

  let sessionCleared = false;
  try {
    const signOutResult = await client.auth.signOut({ scope: "local" });
    sessionCleared = !signOutResult?.error;
  } catch {
    sessionCleared = false;
  }

  return {
    ok: true,
    sessionCleared,
    message:
      "Kata sandi Anda berhasil diperbarui. Silakan masuk kembali menggunakan kata sandi baru.",
  };
}
