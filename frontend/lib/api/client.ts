import { resolveTrustedRole, type AppRole } from "../auth/guards";
import {
  isApiErrorEnvelope,
  isIdentityEnvelope,
  isRecord,
  type IdentityEnvelope,
  type Profile,
} from "../../schemas/financial";

export type { IdentityEnvelope, Profile };

export type HttpMethod = "GET" | "POST" | "PUT" | "PATCH" | "DELETE";

export type QueryParams = Record<
  string,
  string | number | boolean | null | undefined
>;

export type TokenAuthClient = {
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

export type FastApiFetchInit = {
  method: HttpMethod;
  headers: {
    Authorization: string;
    "Content-Type"?: string;
  };
  body?: string;
  cache: "no-store";
};

export type Fetcher = (
  input: string,
  init: FastApiFetchInit,
) => Promise<Response>;

export type VerifiedCaller = {
  accessToken: string;
  subject: string;
  role: AppRole;
};

export type FastApiRequestOptions<T> = {
  method?: HttpMethod;
  path: string;
  query?: QueryParams;
  body?: unknown;
  validate?: (value: unknown) => value is T;
  expectNoContent?: boolean;
};

export class FastApiError extends Error {
  readonly status: number;
  readonly errorCode: string;
  readonly userMessage: string;
  readonly retryAfterSeconds: number | null;

  constructor(
    status: number,
    errorCode: string,
    userMessage: string,
    retryAfterSeconds: number | null = null,
  ) {
    super(userMessage);
    this.name = "FastApiError";
    this.status = status;
    this.errorCode = errorCode;
    this.userMessage = userMessage;
    this.retryAfterSeconds = retryAfterSeconds;
  }
}

export class ProfileNotFoundApiError extends FastApiError {
  constructor() {
    super(404, "PROFILE_NOT_FOUND", "Profile not found");
    this.name = "ProfileNotFoundApiError";
  }
}

function isProfileNotFoundEnvelope(value: unknown): boolean {
  return (
    isRecord(value) &&
    value.success === false &&
    value.error_code === "PROFILE_NOT_FOUND"
  );
}

export function getFastApiBaseUrl(
  environment: { FASTAPI_BASE_URL?: string } | NodeJS.ProcessEnv = process.env,
): string {
  const raw = (environment.FASTAPI_BASE_URL ?? "http://localhost:8000").trim();
  let parsed: URL;
  try {
    parsed = new URL(raw);
  } catch {
    throw new Error("FASTAPI_BASE_URL must be a valid http or https URL.");
  }
  if (parsed.protocol !== "http:" && parsed.protocol !== "https:") {
    throw new Error("FASTAPI_BASE_URL must use http or https protocol.");
  }
  return raw.replace(/\/+$/, "");
}

function buildApiUrl(
  apiBaseUrl: string,
  path: string,
  query?: QueryParams,
): string {
  if (!path.startsWith("/api/v1/")) {
    throw new Error("FastAPI request path must start with /api/v1/.");
  }
  if (path.split("/").includes("..")) {
    throw new Error("FastAPI request path cannot contain path traversal.");
  }

  const base = apiBaseUrl.replace(/\/+$/, "");
  if (!query) {
    return `${base}${path}`;
  }

  const searchParams = new URLSearchParams();
  for (const [key, value] of Object.entries(query)) {
    if (value !== null && value !== undefined) {
      searchParams.set(key, String(value));
    }
  }
  const serialized = searchParams.toString();
  return serialized ? `${base}${path}?${serialized}` : `${base}${path}`;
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

  const role = resolveTrustedRole(data.claims.app_metadata);
  if (role === null) {
    throw new Error("Unable to verify access token.");
  }

  return {
    accessToken,
    subject: data.claims.sub,
    role,
  };
}

async function snapshotCurrentAccessToken(
  authClient: TokenAuthClient,
): Promise<string> {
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

  return accessTokenSnapshot;
}

export async function requestFastApiWithVerifiedCaller<T>(
  caller: VerifiedCaller,
  apiBaseUrl: string,
  options: FastApiRequestOptions<T>,
  fetcher: Fetcher = fetch,
): Promise<T> {
  if (!caller.accessToken || !caller.subject) {
    throw new Error("Unable to verify access token.");
  }
  const url = buildApiUrl(apiBaseUrl, options.path, options.query);
  const method: HttpMethod = options.method ?? "GET";

  const headers: FastApiFetchInit["headers"] = {
    Authorization: `Bearer ${caller.accessToken}`,
  };
  let serializedBody: string | undefined;
  if (options.body !== undefined) {
    headers["Content-Type"] = "application/json";
    serializedBody = JSON.stringify(options.body);
  }

  const response = await fetcher(url, {
    method,
    headers,
    ...(serializedBody !== undefined ? { body: serializedBody } : {}),
    cache: "no-store",
  });

  if (response.status === 204 && options.expectNoContent) {
    return undefined as T;
  }

  let parsedBody: unknown;
  try {
    parsedBody = await response.json();
  } catch {
    throw new FastApiError(
      response.status,
      "INVALID_RESPONSE",
      "Respons server tidak dapat diproses.",
    );
  }

  if (response.status === 404 && isProfileNotFoundEnvelope(parsedBody)) {
    throw new ProfileNotFoundApiError();
  }

  if (!response.ok) {
    const rawRetryAfter = response.headers.get("Retry-After");
    const parsedRetry =
      rawRetryAfter !== null && /^\d+$/.test(rawRetryAfter.trim())
        ? Number(rawRetryAfter.trim())
        : null;
    const retryAfterSeconds =
      parsedRetry !== null && Number.isSafeInteger(parsedRetry) && parsedRetry >= 1
        ? parsedRetry
        : null;

    if (isApiErrorEnvelope(parsedBody)) {
      throw new FastApiError(
        response.status,
        parsedBody.error_code,
        parsedBody.message,
        retryAfterSeconds,
      );
    }
    throw new FastApiError(
      response.status,
      "API_ERROR",
      "Permintaan ke server gagal.",
      retryAfterSeconds,
    );
  }

  if (options.validate && !options.validate(parsedBody)) {
    throw new FastApiError(
      response.status,
      "INVALID_RESPONSE",
      "Format respons server tidak sesuai.",
    );
  }

  return parsedBody as T;
}

export async function requestFastApiForVerifiedSession<T>(
  authClient: TokenAuthClient,
  accessTokenSnapshot: string,
  apiBaseUrl: string,
  options: FastApiRequestOptions<T>,
  fetcher: Fetcher = fetch,
): Promise<T> {
  buildApiUrl(apiBaseUrl, options.path, options.query);
  const caller = await verifyAccessTokenSnapshot(authClient, accessTokenSnapshot);
  return requestFastApiWithVerifiedCaller(caller, apiBaseUrl, options, fetcher);
}

export async function resolveVerifiedCurrentCaller(
  authClient: TokenAuthClient,
): Promise<VerifiedCaller> {
  const accessTokenSnapshot = await snapshotCurrentAccessToken(authClient);
  return verifyAccessTokenSnapshot(authClient, accessTokenSnapshot);
}

export function createVerifiedFastApiClient(
  caller: VerifiedCaller,
  apiBaseUrl: string = getFastApiBaseUrl(),
  fetcher: Fetcher = fetch,
) {
  return {
    get<T>(
      path: string,
      options?: {
        query?: QueryParams;
        validate?: (value: unknown) => value is T;
      },
    ): Promise<T> {
      return requestFastApiWithVerifiedCaller(
        caller,
        apiBaseUrl,
        {
          method: "GET",
          path,
          query: options?.query,
          validate: options?.validate,
        },
        fetcher,
      );
    },
    post<T>(
      path: string,
      body: unknown,
      options?: {
        query?: QueryParams;
        validate?: (value: unknown) => value is T;
      },
    ): Promise<T> {
      return requestFastApiWithVerifiedCaller(
        caller,
        apiBaseUrl,
        {
          method: "POST",
          path,
          body,
          query: options?.query,
          validate: options?.validate,
        },
        fetcher,
      );
    },
    put<T>(
      path: string,
      body: unknown,
      options?: {
        query?: QueryParams;
        validate?: (value: unknown) => value is T;
      },
    ): Promise<T> {
      return requestFastApiWithVerifiedCaller(
        caller,
        apiBaseUrl,
        {
          method: "PUT",
          path,
          body,
          query: options?.query,
          validate: options?.validate,
        },
        fetcher,
      );
    },
    patch<T>(
      path: string,
      body: unknown,
      options?: {
        query?: QueryParams;
        validate?: (value: unknown) => value is T;
      },
    ): Promise<T> {
      return requestFastApiWithVerifiedCaller(
        caller,
        apiBaseUrl,
        {
          method: "PATCH",
          path,
          body,
          query: options?.query,
          validate: options?.validate,
        },
        fetcher,
      );
    },
    delete(
      path: string,
      options?: { query?: QueryParams },
    ): Promise<void> {
      return requestFastApiWithVerifiedCaller<void>(
        caller,
        apiBaseUrl,
        {
          method: "DELETE",
          path,
          query: options?.query,
          expectNoContent: true,
        },
        fetcher,
      );
    },
  };
}

export async function requestFastApiForCurrentSession<T>(
  authClient: TokenAuthClient,
  apiBaseUrl: string,
  options: FastApiRequestOptions<T>,
  fetcher: Fetcher = fetch,
): Promise<T> {
  const accessTokenSnapshot = await snapshotCurrentAccessToken(authClient);
  return requestFastApiForVerifiedSession(
    authClient,
    accessTokenSnapshot,
    apiBaseUrl,
    options,
    fetcher,
  );
}

export function createServerFastApiClient(
  authClient: TokenAuthClient,
  apiBaseUrl: string = getFastApiBaseUrl(),
  fetcher: Fetcher = fetch,
) {
  return {
    get<T>(
      path: string,
      options?: {
        query?: QueryParams;
        validate?: (value: unknown) => value is T;
      },
    ): Promise<T> {
      return requestFastApiForCurrentSession(
        authClient,
        apiBaseUrl,
        {
          method: "GET",
          path,
          query: options?.query,
          validate: options?.validate,
        },
        fetcher,
      );
    },
    post<T>(
      path: string,
      body: unknown,
      options?: {
        query?: QueryParams;
        validate?: (value: unknown) => value is T;
      },
    ): Promise<T> {
      return requestFastApiForCurrentSession(
        authClient,
        apiBaseUrl,
        {
          method: "POST",
          path,
          body,
          query: options?.query,
          validate: options?.validate,
        },
        fetcher,
      );
    },
    put<T>(
      path: string,
      body: unknown,
      options?: {
        query?: QueryParams;
        validate?: (value: unknown) => value is T;
      },
    ): Promise<T> {
      return requestFastApiForCurrentSession(
        authClient,
        apiBaseUrl,
        {
          method: "PUT",
          path,
          body,
          query: options?.query,
          validate: options?.validate,
        },
        fetcher,
      );
    },
    patch<T>(
      path: string,
      body: unknown,
      options?: {
        query?: QueryParams;
        validate?: (value: unknown) => value is T;
      },
    ): Promise<T> {
      return requestFastApiForCurrentSession(
        authClient,
        apiBaseUrl,
        {
          method: "PATCH",
          path,
          body,
          query: options?.query,
          validate: options?.validate,
        },
        fetcher,
      );
    },
    delete(
      path: string,
      options?: { query?: QueryParams },
    ): Promise<void> {
      return requestFastApiForCurrentSession<void>(
        authClient,
        apiBaseUrl,
        {
          method: "DELETE",
          path,
          query: options?.query,
          expectNoContent: true,
        },
        fetcher,
      );
    },
  };
}

export async function getMeForVerifiedSession(
  authClient: TokenAuthClient,
  accessTokenSnapshot: string,
  apiBaseUrl: string,
  fetcher: Fetcher = fetch,
): Promise<IdentityEnvelope> {
  return requestFastApiForVerifiedSession(
    authClient,
    accessTokenSnapshot,
    apiBaseUrl,
    {
      method: "GET",
      path: "/api/v1/me",
      validate: isIdentityEnvelope,
    },
    fetcher,
  );
}

export async function getMeForCurrentSession(
  authClient: TokenAuthClient,
  apiBaseUrl: string,
  fetcher: Fetcher = fetch,
): Promise<IdentityEnvelope> {
  return requestFastApiForCurrentSession(
    authClient,
    apiBaseUrl,
    {
      method: "GET",
      path: "/api/v1/me",
      validate: isIdentityEnvelope,
    },
    fetcher,
  );
}
