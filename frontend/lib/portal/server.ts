import "server-only";

import { redirect } from "next/navigation";

import {
  createServerFastApiClient,
  getFastApiBaseUrl,
} from "../api/server";
import {
  AuthenticationRequiredError,
  requireUser,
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

export async function getServerActionContext(): Promise<ActionContext> {
  const supabase = await getServerSupabaseClient();
  return {
    authClient: supabase as unknown as ActionAuthClient,
    apiBaseUrl: getFastApiBaseUrl(),
  };
}

export async function loadAuthenticatedOnboardingState(): Promise<{
  api: PortalApi;
  loaded: LoadedConsentGate;
}> {
  const supabase = await getServerSupabaseClient();
  try {
    await requireUser(supabase);
  } catch (error) {
    if (error instanceof AuthenticationRequiredError) {
      redirect("/login");
    }
    throw error;
  }

  const api = createPortalApi(
    createServerFastApiClient(
      supabase as unknown as ActionAuthClient,
      getFastApiBaseUrl(),
    ),
  );
  const loaded = await loadConsentGateForApi(api);
  return { api, loaded };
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
  return new Intl.DateTimeFormat("en-CA", {
    timeZone: "Asia/Jakarta",
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
  }).format(now);
}
