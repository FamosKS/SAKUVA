type TokenAuthClient = {
  auth: {
    getUser?(): Promise<{
      data: { user: { id: string } | null };
      error: unknown;
    }>;
    getSession?(): Promise<{
      data: { session: { access_token: string } | null };
      error: unknown;
    }>;
    getClaims(
      accessToken: string,
    ): Promise<{ data: { claims: unknown } | null; error: unknown }>;
  };
};

type Fetcher = (
  input: string,
  init: {
    method: "GET";
    headers: { Authorization: string };
    cache: "no-store";
  },
) => Promise<Response>;

export type Profile = {
  id: string;
  display_name: string | null;
  education_level: string | null;
  age_group: string | null;
  created_at: string;
};

export type IdentityEnvelope = {
  success: true;
  message: string;
  data: {
    id: string;
    role: string;
    profile: Profile;
  };
};

export type VerifiedCaller = {
  accessToken: string;
  subject: string;
  role: "user" | "admin";
};

export class ProfileNotFoundApiError extends Error {
  constructor() {
    super("Profile not found");
    this.name = "ProfileNotFoundApiError";
  }
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null;
}

function isProfileNotFoundEnvelope(value: unknown): boolean {
  return (
    isRecord(value) &&
    value.success === false &&
    value.error_code === "PROFILE_NOT_FOUND"
  );
}

export async function verifyAccessTokenSnapshot(
  authClient: TokenAuthClient,
  accessToken: string,
): Promise<VerifiedCaller> {
  if (!accessToken) {
    throw new Error("Unable to verify access token.");
  }

  const { data, error } = await authClient.auth.getClaims(accessToken);
  if (
    error ||
    !data ||
    !isRecord(data.claims) ||
    typeof data.claims.sub !== "string"
  ) {
    throw new Error("Unable to verify access token.");
  }

  return {
    accessToken,
    subject: data.claims.sub,
    role:
      isRecord(data.claims.app_metadata) &&
      data.claims.app_metadata.role === "admin"
        ? "admin"
        : "user",
  };
}

export async function getMeForVerifiedSession(
  authClient: TokenAuthClient,
  accessTokenSnapshot: string,
  apiBaseUrl: string,
  fetcher: Fetcher = fetch,
): Promise<IdentityEnvelope> {
  const caller = await verifyAccessTokenSnapshot(authClient, accessTokenSnapshot);
  const response = await fetcher(`${apiBaseUrl.replace(/\/$/, "")}/api/v1/me`, {
    method: "GET",
    headers: { Authorization: `Bearer ${caller.accessToken}` },
    cache: "no-store",
  });

  const body: unknown = await response.json();
  if (response.status === 404 && isProfileNotFoundEnvelope(body)) {
    throw new ProfileNotFoundApiError();
  }
  if (!response.ok || !isIdentityEnvelope(body)) {
    throw new Error("FastAPI identity request failed.");
  }

  return body;
}

export async function getMeForCurrentSession(
  authClient: TokenAuthClient,
  apiBaseUrl: string,
  fetcher: Fetcher = fetch,
): Promise<IdentityEnvelope> {
  if (!authClient.auth.getUser || !authClient.auth.getSession) {
    throw new Error("Unable to read the current session.");
  }

  const verifiedUser = await authClient.auth.getUser();
  if (verifiedUser.error || !verifiedUser.data.user) {
    throw new Error("Unable to read the current session.");
  }

  const { data, error } = await authClient.auth.getSession();
  const accessTokenSnapshot = data.session?.access_token;
  if (error || !accessTokenSnapshot) {
    throw new Error("Unable to read the current session.");
  }

  return getMeForVerifiedSession(
    authClient,
    accessTokenSnapshot,
    apiBaseUrl,
    fetcher,
  );
}

function isIdentityEnvelope(value: unknown): value is IdentityEnvelope {
  if (!isRecord(value)) {
    return false;
  }

  return (
    value.success === true &&
    typeof value.message === "string" &&
    isRecord(value.data) &&
    typeof value.data.id === "string" &&
    typeof value.data.role === "string" &&
    isRecord(value.data.profile) &&
    typeof value.data.profile.id === "string" &&
    (typeof value.data.profile.display_name === "string" ||
      value.data.profile.display_name === null) &&
    (typeof value.data.profile.education_level === "string" ||
      value.data.profile.education_level === null) &&
    (typeof value.data.profile.age_group === "string" ||
      value.data.profile.age_group === null) &&
    typeof value.data.profile.created_at === "string"
  );
}
