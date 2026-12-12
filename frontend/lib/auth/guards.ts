export type AuthUser = {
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
  constructor(message = "Admin access is required.") {
    super(message);
    this.name = "ForbiddenError";
  }
}

export type AppRole = "user" | "admin";

export type VerifiedIdentity = {
  id: string;
  role: AppRole;
};

export type RouteAccessDecision =
  | { status: "allow"; identity: VerifiedIdentity }
  | { status: "redirect"; location: "/login" | "/admin" }
  | { status: "forbidden" };

// Mirrors backend JWTVerifier: absent app_metadata or roleless Supabase signups default to "user",
// while malformed metadata or empty/unknown roles fail closed.
export function resolveTrustedRole(appMetadata: unknown): AppRole | null {
  if (appMetadata === undefined) {
    return "user";
  }
  if (
    typeof appMetadata !== "object" ||
    appMetadata === null ||
    Array.isArray(appMetadata)
  ) {
    return null;
  }

  const metadata = appMetadata as Record<string, unknown>;
  if (!Object.prototype.hasOwnProperty.call(metadata, "role")) {
    return "user";
  }

  const rawRole = metadata.role;
  if (typeof rawRole !== "string") {
    return null;
  }

  const normalized = rawRole.trim().toLowerCase();
  if (normalized === "admin" || normalized === "user") {
    return normalized;
  }

  return null;
}

export async function requireUser(
  client: IdentityClient,
): Promise<VerifiedIdentity> {
  const { data, error } = await client.auth.getUser();
  if (error || !data.user) {
    throw new AuthenticationRequiredError();
  }

  const role = resolveTrustedRole(data.user.app_metadata);
  if (role === null) {
    throw new ForbiddenError("A recognized application role is required.");
  }

  return {
    id: data.user.id,
    role,
  };
}

export async function requireStudent(
  client: IdentityClient,
): Promise<VerifiedIdentity> {
  const identity = await requireUser(client);
  if (identity.role !== "user") {
    throw new ForbiddenError("Student access is required.");
  }

  return identity;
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

export async function resolveStudentRouteAccess(
  client: IdentityClient,
): Promise<RouteAccessDecision> {
  try {
    const identity = await requireUser(client);
    if (identity.role === "admin") {
      return { status: "redirect", location: "/admin" };
    }
    return { status: "allow", identity };
  } catch (error) {
    if (error instanceof AuthenticationRequiredError) {
      return { status: "redirect", location: "/login" };
    }
    if (error instanceof ForbiddenError) {
      return { status: "forbidden" };
    }
    throw error;
  }
}

export async function resolveAdminRouteAccess(
  client: IdentityClient,
): Promise<RouteAccessDecision> {
  try {
    const identity = await requireAdmin(client);
    return { status: "allow", identity };
  } catch (error) {
    if (error instanceof AuthenticationRequiredError) {
      return { status: "redirect", location: "/login" };
    }
    if (error instanceof ForbiddenError) {
      return { status: "forbidden" };
    }
    throw error;
  }
}
