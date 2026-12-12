export type RegistrationInput = {
  fullName: string;
  email: string;
  password: string;
  confirmPassword: string;
};

export type RegistrationFieldErrors = {
  fullName?: string;
  email?: string;
  password?: string;
  confirmPassword?: string;
};

export type RegistrationValidationResult =
  | {
      ok: true;
      data: {
        fullName: string;
        email: string;
        password: string;
      };
    }
  | {
      ok: false;
      fieldErrors: RegistrationFieldErrors;
    };

type SignUpError = {
  message?: string;
  status?: number;
  code?: string;
} | null;

type SignUpUser = {
  id?: string;
  identities?: unknown[] | null;
  app_metadata?: Record<string, unknown>;
  user_metadata?: Record<string, unknown>;
} | null;

export type SignUpPayload = {
  email: string;
  password: string;
  options: {
    data: {
      display_name: string;
    };
    emailRedirectTo?: string;
  };
};

export type SignUpClient = {
  auth: {
    signUp(payload: SignUpPayload): Promise<{
      data: {
        user: SignUpUser;
        session: unknown | null;
      };
      error: SignUpError;
    }>;
    signOut(options?: {
      scope?: "local" | "global" | "others";
    }): Promise<{ error: SignUpError }>;
  };
};

export type RegisterResult =
  | {
      ok: true;
      status: "registered";
      requiresEmailConfirmation: false;
      message: string;
      sessionCleared: boolean;
    }
  | {
      ok: true;
      status: "confirmation_required";
      requiresEmailConfirmation: true;
      message: string;
      sessionCleared: true;
    }
  | {
      ok: false;
      error: string;
      fieldErrors?: RegistrationFieldErrors;
    };

const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const MIN_PASSWORD_LENGTH = 6;
const MAX_PASSWORD_LENGTH = 72;
const MAX_FULL_NAME_LENGTH = 100;

export function validateRegistrationInput(
  input: RegistrationInput,
): RegistrationValidationResult {
  const fieldErrors: RegistrationFieldErrors = {};
  const trimmedName = input.fullName.trim();
  const trimmedEmail = input.email.trim().toLowerCase();
  const password = input.password;
  const confirmPassword = input.confirmPassword;

  if (!trimmedName) {
    fieldErrors.fullName = "Nama lengkap wajib diisi.";
  } else if (trimmedName.length > MAX_FULL_NAME_LENGTH) {
    fieldErrors.fullName = `Nama lengkap maksimal ${MAX_FULL_NAME_LENGTH} karakter.`;
  }

  if (!trimmedEmail) {
    fieldErrors.email = "Email wajib diisi.";
  } else if (!EMAIL_PATTERN.test(trimmedEmail)) {
    fieldErrors.email = "Format email tidak valid.";
  }

  if (!password) {
    fieldErrors.password = "Password wajib diisi.";
  } else if (password.length < MIN_PASSWORD_LENGTH) {
    fieldErrors.password = `Password minimal ${MIN_PASSWORD_LENGTH} karakter.`;
  } else if (password.length > MAX_PASSWORD_LENGTH) {
    fieldErrors.password = `Password maksimal ${MAX_PASSWORD_LENGTH} karakter.`;
  }

  if (!confirmPassword) {
    fieldErrors.confirmPassword = "Konfirmasi password wajib diisi.";
  } else if (password && confirmPassword !== password) {
    fieldErrors.confirmPassword = "Konfirmasi password tidak cocok.";
  }

  if (Object.keys(fieldErrors).length > 0) {
    return { ok: false, fieldErrors };
  }

  return {
    ok: true,
    data: {
      fullName: trimmedName,
      email: trimmedEmail,
      password,
    },
  };
}

export function mapRegistrationError(error: unknown): string {
  const errObj =
    typeof error === "object" && error !== null
      ? (error as { message?: unknown; status?: unknown; code?: unknown })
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
    rawMessage.includes("already registered") ||
    rawMessage.includes("already exists") ||
    rawMessage.includes("already been registered") ||
    rawCode === "user_already_exists" ||
    rawCode === "email_exists"
  ) {
    return "Email ini sudah terdaftar. Silakan masuk menggunakan akun yang ada.";
  }

  if (
    rawMessage.includes("failed to fetch") ||
    rawMessage.includes("fetch failed") ||
    rawMessage.includes("network") ||
    rawMessage.includes("econnrefused") ||
    rawMessage.includes("timeout")
  ) {
    return "Tidak dapat terhubung ke layanan autentikasi. Periksa koneksi Anda lalu coba lagi.";
  }

  if (
    status === 429 ||
    rawMessage.includes("rate limit") ||
    rawMessage.includes("too many requests") ||
    rawCode === "over_email_send_rate_limit"
  ) {
    return "Terlalu banyak percobaan pendaftaran. Silakan tunggu sebentar lalu coba lagi.";
  }

  if (
    rawMessage.includes("password") &&
    (rawMessage.includes("weak") ||
      rawMessage.includes("short") ||
      rawMessage.includes("at least") ||
      rawMessage.includes("character") ||
      rawMessage.includes("length"))
  ) {
    return "Password belum memenuhi syarat keamanan. Gunakan minimal 6 karakter yang lebih kuat.";
  }

  if (
    rawMessage.includes("invalid email") ||
    rawMessage.includes("unable to validate email") ||
    rawCode === "email_address_invalid"
  ) {
    return "Format email tidak valid. Periksa kembali alamat email Anda.";
  }

  return "Pendaftaran gagal. Silakan periksa data Anda lalu coba lagi.";
}

export async function registerWithSupabase(
  client: SignUpClient,
  input: RegistrationInput,
  options?: { emailRedirectTo?: string },
): Promise<RegisterResult> {
  const validation = validateRegistrationInput(input);
  if (!validation.ok) {
    return {
      ok: false,
      error: "Periksa kembali data pendaftaran Anda.",
      fieldErrors: validation.fieldErrors,
    };
  }

  // Public registration strictly sends only display_name in user_metadata;
  // it never assigns roles or trusted app_metadata.
  const payload: SignUpPayload = {
    email: validation.data.email,
    password: validation.data.password,
    options: {
      data: {
        display_name: validation.data.fullName,
      },
      ...(options?.emailRedirectTo
        ? { emailRedirectTo: options.emailRedirectTo }
        : {}),
    },
  };

  let response: Awaited<ReturnType<SignUpClient["auth"]["signUp"]>>;
  try {
    response = await client.auth.signUp(payload);
  } catch (error) {
    return {
      ok: false,
      error: mapRegistrationError(error),
    };
  }

  if (response.error) {
    return {
      ok: false,
      error: mapRegistrationError(response.error),
    };
  }

  const user = response.data?.user ?? null;
  const session = response.data?.session ?? null;

  // When email confirmation is enabled, Supabase may obfuscate duplicate emails
  // by returning a user object with an empty identities array and no session.
  if (user && Array.isArray(user.identities) && user.identities.length === 0) {
    return {
      ok: false,
      error:
        "Email ini sudah terdaftar. Silakan masuk menggunakan akun yang ada.",
    };
  }

  if (session) {
    // When email confirmation is disabled (e.g. local Supabase Docker), signUp()
    // immediately issues a session and writes auth cookies. Clear the local
    // session so the user remains unauthenticated until they explicitly log in
    // on /login with their newly created credentials.
    let sessionCleared = false;
    try {
      const signOutResult = await client.auth.signOut({ scope: "local" });
      sessionCleared = !signOutResult?.error;
    } catch {
      sessionCleared = false;
    }

    return {
      ok: true,
      status: "registered",
      requiresEmailConfirmation: false,
      message:
        "Akun SAKUVA Anda berhasil dibuat. Silakan masuk menggunakan email dan kata sandi yang baru didaftarkan.",
      sessionCleared,
    };
  }

  return {
    ok: true,
    status: "confirmation_required",
    requiresEmailConfirmation: true,
    message:
      "Pendaftaran berhasil! Kami telah mengirim tautan konfirmasi ke email Anda. Silakan periksa kotak masuk Anda, lalu masuk ke SAKUVA.",
    sessionCleared: true,
  };
}
