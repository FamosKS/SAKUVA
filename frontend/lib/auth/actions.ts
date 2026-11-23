type AuthError = { message: string } | null;

type AuthClient = {
  auth: {
    signInWithPassword(input: {
      email: string;
      password: string;
    }): Promise<{ error: AuthError }>;
    signOut(): Promise<{ error: AuthError }>;
  };
};

type ActionResult =
  | { ok: true }
  | { ok: false; error: string };

export async function signIn(
  client: AuthClient,
  email: string,
  password: string,
): Promise<ActionResult> {
  if (!email.trim() || !password) {
    return { ok: false, error: "Email dan password wajib diisi." };
  }

  const { error } = await client.auth.signInWithPassword({
    email: email.trim(),
    password,
  });

  if (error) {
    return { ok: false, error: "Login gagal. Periksa kembali kredensial Anda." };
  }

  return { ok: true };
}

export async function signOut(client: AuthClient): Promise<ActionResult> {
  const { error } = await client.auth.signOut();
  return error
    ? { ok: false, error: "Logout gagal. Silakan coba lagi." }
    : { ok: true };
}
