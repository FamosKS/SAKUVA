type AuthUser = {
  id: string;
  app_metadata?: Record<string, unknown>;
  user_metadata?: Record<string, unknown>;
};

type IdentityClient = {
  auth: {
    getUser(): Promise<{ data: { user: AuthUser | null }; error: unknown }>;
  };
};

export class AuthenticationRequiredError extends Error {
  constructor() {
    super("A verified user session is required.");
    this.name = "AuthenticationRequiredError";
  }
}

export class ForbiddenError extends Error {
  constructor() {
    super("Admin access is required.");
    this.name = "ForbiddenError";
  }
}

export type VerifiedIdentity = {
  id: string;
  role: "user" | "admin";
};

export async function requireUser(
  client: IdentityClient,
): Promise<VerifiedIdentity> {
  const { data, error } = await client.auth.getUser();
  if (error || !data.user) {
    throw new AuthenticationRequiredError();
  }

  return {
    id: data.user.id,
    role: data.user.app_metadata?.role === "admin" ? "admin" : "user",
  };
}

export async function requireAdmin(
  client: IdentityClient,
): Promise<VerifiedIdentity> {
  const identity = await requireUser(client);
  if (identity.role !== "admin") {
    throw new ForbiddenError();
  }

  return identity;
}
