import { ForbiddenError, requireUser, type AppRole, type AuthUser } from "./guards";

type AuthError = {
  message?: string;
  code?: string;
  status?: number;
  name?: string;
} | null;

type AuthClient = {
  auth: {
    signInWithPassword(input: {
      email: string;
      password: string;
    }): Promise<{ error: AuthError }>;
    getUser(): Promise<{ data: { user: AuthUser | null }; error: unknown }>;
    signOut(): Promise<{ error: AuthError }>;
  };
};

export type SignInResult =
  | { ok: true; redirectTo: "/dashboard" | "/admin" }
  | { ok: false; error: string };

type ActionResult =
  | { ok: true }
  | { ok: false; error: string };

export type SignInErrorCategory =
  | "invalid_credentials"
  | "email_not_confirmed"
  | "user_banned"
  | "rate_limited"
  | "network_or_dns"
  | "cookie_persistence_failed"
  | "session_verification_failed"
  | "invalid_role";

export type ClassifiedSignInError = {
  category: SignInErrorCategory;
  errorCode: string;
  httpStatus: number | null;
  reachedSupabaseAuth: boolean;
  safeMessage: string | null;
  userMessage: string;
};

export type LoginDiagnosticEvent = {
  event: "sakuva_auth_login_diag";
  stage:
    | "config_missing"
    | "sign_in_error"
    | "sign_in_threw"
    | "cookie_persistence_failed"
    | "session_verify_failed"
    | "session_verify_ok";
  configAvailable: boolean;
  supabaseHost: string | null;
  reachedSupabaseAuth: boolean;
  httpStatus: number | null;
  errorCategory: SignInErrorCategory | "config_missing" | null;
  errorCode: string | null;
  errorMessage: string | null;
  cookieWriteCount: number;
  cookieWriteError: boolean;
  sessionVerified: boolean;
  resolvedRole: AppRole | "invalid" | null;
};

export type SignInOptions = {
  supabaseHost?: string | null;
  getCookieState?: () => { writeCount: number; writeError: boolean };
  onDiagnostic?: (entry: LoginDiagnosticEvent) => void;
};

export function extractSafeSupabaseHost(supabaseUrl: string): string | null {
  try {
    const parsed = new URL(supabaseUrl.trim());
    return parsed.host || null;
  } catch {
    return null;
  }
}

export function sanitizeDiagnosticMessage(raw: unknown): string | null {
  if (typeof raw !== "string") {
    return null;
  }
  const scrubbed = raw
    .replace(/Bearer\s+[A-Za-z0-9\-._~+/]+=*/gi, "Bearer [REDACTED]")
    .replace(/eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+/g, "[JWT_REDACTED]")
    .replace(/sb_(?:publishable|secret)_[A-Za-z0-9_-]+/g, "[KEY_REDACTED]")
    .replace(/\s+/g, " ")
    .trim();
  if (!scrubbed) {
    return null;
  }
  return scrubbed.length > 160 ? `${scrubbed.slice(0, 157)}...` : scrubbed;
}

export function classifySignInError(
  error: unknown,
  options?: { thrown?: boolean },
): ClassifiedSignInError {
  const errObj =
    typeof error === "object" && error !== null
      ? (error as {
          message?: unknown;
          code?: unknown;
          status?: unknown;
          cause?: unknown;
        })
      : null;

  const rawMessageStr =
    typeof errObj?.message === "string"
      ? errObj.message
      : error instanceof Error
        ? error.message
        : "";
  const causeObj =
    typeof errObj?.cause === "object" && errObj.cause !== null
      ? (errObj.cause as { code?: unknown; message?: unknown })
      : null;
  const causeCode =
    typeof causeObj?.code === "string" ? causeObj.code.toLowerCase() : "";
  const causeMessage =
    typeof causeObj?.message === "string" ? causeObj.message.toLowerCase() : "";

  const rawMessage = `${rawMessageStr.toLowerCase()} ${causeCode} ${causeMessage}`.trim();
  const rawCode =
    typeof errObj?.code === "string" ? errObj.code.toLowerCase() : "";
  const status = typeof errObj?.status === "number" ? errObj.status : null;
  const safeMessage = sanitizeDiagnosticMessage(rawMessageStr || causeCode || null);

  if (
    rawCode === "email_not_confirmed" ||
    rawMessage.includes("email not confirmed")
  ) {
    return {
      category: "email_not_confirmed",
      errorCode: rawCode || "email_not_confirmed",
      httpStatus: status,
      reachedSupabaseAuth: true,
      safeMessage,
      userMessage:
        "Email akun belum dikonfirmasi. Periksa kotak masuk email Anda terlebih dahulu.",
    };
  }

  if (
    rawCode === "user_banned" ||
    rawMessage.includes("user is banned") ||
    rawMessage.includes("banned")
  ) {
    return {
      category: "user_banned",
      errorCode: rawCode || "user_banned",
      httpStatus: status,
      reachedSupabaseAuth: true,
      safeMessage,
      userMessage:
        "Akun ini sedang dinonaktifkan dan tidak dapat digunakan untuk masuk.",
    };
  }

  if (
    status === 429 ||
    rawCode === "over_request_rate_limit" ||
    rawMessage.includes("rate limit") ||
    rawMessage.includes("too many requests")
  ) {
    return {
      category: "rate_limited",
      errorCode: rawCode || "over_request_rate_limit",
      httpStatus: status ?? 429,
      reachedSupabaseAuth: true,
      safeMessage,
      userMessage:
        "Terlalu banyak percobaan masuk. Tunggu beberapa saat lalu coba lagi.",
    };
  }

  const isNetworkLike =
    Boolean(options?.thrown) ||
    rawMessage.includes("fetch failed") ||
    rawMessage.includes("failed to fetch") ||
    rawMessage.includes("econnrefused") ||
    rawMessage.includes("enotfound") ||
    rawMessage.includes("eai_again") ||
    rawMessage.includes("etimedout") ||
    rawMessage.includes("econnreset") ||
    rawMessage.includes("und_err_") ||
    rawMessage.includes("network") ||
    rawMessage.includes("timeout");

  if (isNetworkLike) {
    return {
      category: "network_or_dns",
      errorCode: causeCode || rawCode || "network_or_dns_failure",
      httpStatus: status,
      reachedSupabaseAuth: status !== null,
      safeMessage,
      userMessage:
        "Layanan autentikasi sedang tidak dapat dijangkau. Periksa koneksi layanan autentikasi lalu coba lagi.",
    };
  }

  if (status !== null && status >= 500) {
    return {
      category: "network_or_dns",
      errorCode: rawCode || `http_${status}`,
      httpStatus: status,
      reachedSupabaseAuth: true,
      safeMessage,
      userMessage:
        "Layanan autentikasi sedang tidak dapat dijangkau. Periksa koneksi layanan autentikasi lalu coba lagi.",
    };
  }

  return {
    category: "invalid_credentials",
    errorCode: rawCode || "invalid_credentials",
    httpStatus: status,
    reachedSupabaseAuth: status !== null || rawCode.length > 0 || rawMessageStr.length > 0,
    safeMessage,
    userMessage: "Login gagal. Periksa kembali kredensial Anda.",
  };
}

export function mapSignInError(error: unknown): string {
  return classifySignInError(error).userMessage;
}

export async function signIn(
  client: AuthClient,
  email: string,
  password: string,
  options?: SignInOptions,
): Promise<SignInResult> {
  if (!email.trim() || !password) {
    return { ok: false, error: "Email dan password wajib diisi." };
  }

  const supabaseHost = options?.supabaseHost ?? null;
  const readCookies = () =>
    options?.getCookieState?.() ?? { writeCount: 0, writeError: false };

  let error: AuthError;
  try {
    const response = await client.auth.signInWithPassword({
      email: email.trim(),
      password,
    });
    error = response.error;
  } catch (caught) {
    const classified = classifySignInError(caught, { thrown: true });
    const cookieState = readCookies();
    options?.onDiagnostic?.({
      event: "sakuva_auth_login_diag",
      stage: "sign_in_threw",
      configAvailable: true,
      supabaseHost,
      reachedSupabaseAuth: classified.reachedSupabaseAuth,
      httpStatus: classified.httpStatus,
      errorCategory: classified.category,
      errorCode: classified.errorCode,
      errorMessage: classified.safeMessage,
      cookieWriteCount: cookieState.writeCount,
      cookieWriteError: cookieState.writeError,
      sessionVerified: false,
      resolvedRole: null,
    });
    return { ok: false, error: classified.userMessage };
  }

  if (error) {
    const classified = classifySignInError(error);
    const cookieState = readCookies();
    options?.onDiagnostic?.({
      event: "sakuva_auth_login_diag",
      stage: "sign_in_error",
      configAvailable: true,
      supabaseHost,
      reachedSupabaseAuth: classified.reachedSupabaseAuth,
      httpStatus: classified.httpStatus,
      errorCategory: classified.category,
      errorCode: classified.errorCode,
      errorMessage: classified.safeMessage,
      cookieWriteCount: cookieState.writeCount,
      cookieWriteError: cookieState.writeError,
      sessionVerified: false,
      resolvedRole: null,
    });
    return { ok: false, error: classified.userMessage };
  }

  const postSignInCookies = readCookies();
  if (postSignInCookies.writeError) {
    await client.auth.signOut().catch(() => undefined);
    options?.onDiagnostic?.({
      event: "sakuva_auth_login_diag",
      stage: "cookie_persistence_failed",
      configAvailable: true,
      supabaseHost,
      reachedSupabaseAuth: true,
      httpStatus: 200,
      errorCategory: "cookie_persistence_failed",
      errorCode: "cookie_write_failed",
      errorMessage: "Failed to persist session cookie in Server Action",
      cookieWriteCount: postSignInCookies.writeCount,
      cookieWriteError: true,
      sessionVerified: false,
      resolvedRole: null,
    });
    return {
      ok: false,
      error:
        "Sesi masuk gagal disimpan pada cookie browser. Muat ulang halaman lalu coba lagi.",
    };
  }

  try {
    const identity = await requireUser(client);
    const verifiedCookies = readCookies();
    options?.onDiagnostic?.({
      event: "sakuva_auth_login_diag",
      stage: "session_verify_ok",
      configAvailable: true,
      supabaseHost,
      reachedSupabaseAuth: true,
      httpStatus: 200,
      errorCategory: null,
      errorCode: null,
      errorMessage: null,
      cookieWriteCount: verifiedCookies.writeCount,
      cookieWriteError: verifiedCookies.writeError,
      sessionVerified: true,
      resolvedRole: identity.role,
    });
    return {
      ok: true,
      redirectTo: identity.role === "admin" ? "/admin" : "/dashboard",
    };
  } catch (caught) {
    await client.auth.signOut().catch(() => undefined);
    const verifiedCookies = readCookies();
    const isForbidden = caught instanceof ForbiddenError;
    options?.onDiagnostic?.({
      event: "sakuva_auth_login_diag",
      stage: "session_verify_failed",
      configAvailable: true,
      supabaseHost,
      reachedSupabaseAuth: true,
      httpStatus: isForbidden ? 403 : 401,
      errorCategory: isForbidden ? "invalid_role" : "session_verification_failed",
      errorCode: isForbidden ? "invalid_app_role" : "post_login_get_user_failed",
      errorMessage: sanitizeDiagnosticMessage(
        caught instanceof Error ? caught.message : "Session verification failed",
      ),
      cookieWriteCount: verifiedCookies.writeCount,
      cookieWriteError: verifiedCookies.writeError,
      sessionVerified: false,
      resolvedRole: isForbidden ? "invalid" : null,
    });
    if (isForbidden) {
      return {
        ok: false,
        error: "Peran akun tidak valid atau tidak dapat diverifikasi.",
      };
    }
    return {
      ok: false,
      error:
        "Sesi masuk belum dapat diverifikasi oleh layanan autentikasi. Silakan coba lagi.",
    };
  }
}

export async function signOut(client: AuthClient): Promise<ActionResult> {
  const { error } = await client.auth.signOut();
  return error
    ? { ok: false, error: "Logout gagal. Silakan coba lagi." }
    : { ok: true };
}
