import "server-only";

export {
  FastApiError,
  ProfileNotFoundApiError,
  createServerFastApiClient,
  getFastApiBaseUrl,
  getMeForCurrentSession,
  getMeForVerifiedSession,
  requestFastApiForCurrentSession,
  requestFastApiForVerifiedSession,
  verifyAccessTokenSnapshot,
  type FastApiFetchInit,
  type FastApiRequestOptions,
  type Fetcher,
  type HttpMethod,
  type IdentityEnvelope,
  type Profile,
  type QueryParams,
  type TokenAuthClient,
  type VerifiedCaller,
} from "./client";
