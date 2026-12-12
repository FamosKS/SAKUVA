import "server-only";

import { cache } from "react";
import { redirect } from "next/navigation";

import {
  createServerFastApiClient,
  createVerifiedFastApiClient,
  getFastApiBaseUrl,
  verifyAccessTokenSnapshot,
  type TokenAuthClient,
} from "../api/server";
import {
  resolveAdminRouteAccess,
  resolveStudentRouteAccess,
} from "../auth/guards";
import { getServerSupabaseClient } from "../supabase/server";
import type { Profile } from "../../schemas/financial";
import type { ActionAuthClient, ActionContext } from "./actions-core";
import {
  createPortalApi,
  loadConsentGateForApi,
  type LoadedConsentGate,
  type PortalApi,
} from "./api";
import type { ConsentGateStatus } from "./consent";

export const getRequestSupabaseClient = cache(async () =>
  getServerSupabaseClient(),
);

export const getRequestStudentRouteAccess = cache(async () =>
  resolveStudentRouteAccess(await getRequestSupabaseClient()),
);

export const getRequestAdminRouteAccess = cache(async () =>
  resolveAdminRouteAccess(await getRequestSupabaseClient()),
);

export async function getServerActionContext(): Promise<ActionContext> {
  const supabase = await getServerSupabaseClient();
  return {
    authClient: supabase as unknown as ActionAuthClient,
    apiBaseUrl: getFastApiBaseUrl(),
  };
}

export const loadAuthenticatedOnboardingState = cache(
  async (): Promise<{
    api: PortalApi;
    loaded: LoadedConsentGate;
  }> => {
    const supabase = await getRequestSupabaseClient();
    const [access, sessionOutcome] = await Promise.all([
      getRequestStudentRouteAccess(),
      supabase.auth.getSession(),
    ]);
    if (access.status === "redirect") {
      redirect(access.location);
    }
    if (access.status === "forbidden") {
      redirect("/login");
    }

    const { data, error } = sessionOutcome;
    const accessTokenSnapshot = data.session?.access_token;
    if (error || !accessTokenSnapshot) {
      redirect("/login");
    }

    const tokenClient = supabase as unknown as TokenAuthClient;
    let verifiedCaller;
    try {
      verifiedCaller = await verifyAccessTokenSnapshot(
        tokenClient,
        accessTokenSnapshot,
      );
    } catch {
      redirect("/login");
    }

    if (
      verifiedCaller.subject !== access.identity.id ||
      verifiedCaller.role !== "user"
    ) {
      redirect("/login");
    }

    const api = createPortalApi(
      createVerifiedFastApiClient(verifiedCaller, getFastApiBaseUrl()),
    );
    const loaded = await loadConsentGateForApi(api);
    return { api, loaded };
  },
);

export function createUncachedPortalApiForRequest(
  authClient: ActionAuthClient,
): PortalApi {
  return createPortalApi(
    createServerFastApiClient(authClient, getFastApiBaseUrl()),
  );
}

export type PortalPageAccess =
  | {
      ready: true;
      api: PortalApi;
      profile: Profile;
      gate: ConsentGateStatus;
    }
  | {
      ready: false;
      errorMessage: string;
    };

/**
 * Enforces authentication and fail-closed consent gate for non-onboarding
 * user portal routes. Redirects to /onboarding when profile or required
 * consents are missing; fails closed with an error notice if the API cannot
 * be verified.
 */
export async function requireOnboardingComplete(): Promise<PortalPageAccess> {
  const { api, loaded } = await loadAuthenticatedOnboardingState();

  if (!loaded.gate.isSatisfied) {
    if (loaded.gate.failureReason === "api_error") {
      return {
        ready: false,
        errorMessage:
          "Status profil dan persetujuan Anda belum dapat diverifikasi saat ini. Demi keamanan data, halaman belum dapat ditampilkan. Silakan muat ulang beberapa saat lagi.",
      };
    }

    redirect("/onboarding");
  }

  if (loaded.profile === null) {
    redirect("/onboarding");
  }

  return {
    ready: true,
    api,
    profile: loaded.profile,
    gate: loaded.gate,
  };
}

export function jakartaTodayIso(now: Date = new Date()): string {
  try {
    const formatted = new Intl.DateTimeFormat("en-CA", {
      timeZone: "Asia/Jakarta",
      year: "numeric",
      month: "2-digit",
      day: "2-digit",
    }).format(now);
    if (/^\d{4}-\d{2}-\d{2}$/.test(formatted)) {
      return formatted;
    }
  } catch {
    // Fall back to fixed UTC+7 offset if host ICU timezone data is unavailable.
  }

  const shifted = new Date(now.getTime() + 7 * 60 * 60 * 1000);
  const year = shifted.getUTCFullYear();
  const month = String(shifted.getUTCMonth() + 1).padStart(2, "0");
  const day = String(shifted.getUTCDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
}
