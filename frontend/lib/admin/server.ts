import "server-only";

import { redirect } from "next/navigation";

import { createServerFastApiClient, getFastApiBaseUrl } from "../api/client";
import {
  AuthenticationRequiredError,
  ForbiddenError,
  requireAdmin,
  type VerifiedIdentity,
} from "../auth/guards";
import { getServerSupabaseClient } from "../supabase/server";
import type { AdminActionContext } from "./actions-core";
import { createAdminApi, formatAdminError, type AdminApi } from "./api";

export type AdminAccessResult =
  | { ready: true; identity: VerifiedIdentity; api: AdminApi }
  | { ready: false; forbidden: boolean; errorMessage: string };

export async function getAdminServerActionContext(): Promise<AdminActionContext> {
  const supabase = await getServerSupabaseClient();
  return {
    authClient: supabase,
    apiBaseUrl: getFastApiBaseUrl(),
  };
}

export async function requireAdminApi(): Promise<AdminAccessResult> {
  try {
    const supabase = await getServerSupabaseClient();
    const identity = await requireAdmin(supabase);
    const fastApiClient = createServerFastApiClient(
      supabase,
      getFastApiBaseUrl(),
    );
    return {
      ready: true,
      identity,
      api: createAdminApi(fastApiClient),
    };
  } catch (error) {
    if (error instanceof AuthenticationRequiredError) {
      redirect("/login");
    }
    if (error instanceof ForbiddenError) {
      return {
        ready: false,
        forbidden: true,
        errorMessage: formatAdminError(error),
      };
    }
    return {
      ready: false,
      forbidden: false,
      errorMessage: formatAdminError(error),
    };
  }
}
