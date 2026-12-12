import { NextResponse, type NextRequest } from "next/server";

import { mergeUpdatedCookies } from "../../../lib/auth/proxy-session";
import {
  sanitizeRecoveryNextPath,
  verifyRecoveryCallback,
} from "../../../lib/auth/recovery";
import { getSupabaseConfig } from "../../../lib/supabase/config";
import {
  createServerSupabaseClient,
  type CookieValue,
} from "../../../lib/supabase/server";

/**
 * Handles Supabase Auth email callbacks (PKCE `?code=...` or SSR
 * `?token_hash=...&type=recovery`) securely on the server without logging
 * recovery tokens or codes, then redirects to the validated internal SAKUVA
 * destination (default `/reset-password`).
 */
export async function GET(request: NextRequest): Promise<NextResponse> {
  const searchParams = request.nextUrl.searchParams;
  const safeNext = sanitizeRecoveryNextPath(
    searchParams.get("next"),
    "/reset-password",
  );

  const authErrorParam =
    searchParams.get("error") ?? searchParams.get("error_code");
  if (authErrorParam) {
    const expiredUrl = new URL("/reset-password", request.url);
    expiredUrl.searchParams.set("error", "expired");
    return NextResponse.redirect(expiredUrl);
  }

  let config;
  try {
    config = getSupabaseConfig();
  } catch {
    const unavailableUrl = new URL("/reset-password", request.url);
    unavailableUrl.searchParams.set("error", "unavailable");
    return NextResponse.redirect(unavailableUrl);
  }

  const mutatedCookies = new Map<string, CookieValue>();
  const supabase = createServerSupabaseClient(
    {
      getAll: () => request.cookies.getAll(),
      setAll: (values: CookieValue[]) => {
        mergeUpdatedCookies(mutatedCookies, values);
      },
    },
    config,
  );

  const outcome = await verifyRecoveryCallback(supabase, {
    code: searchParams.get("code"),
    tokenHash: searchParams.get("token_hash"),
    type: searchParams.get("type"),
  });

  if (!outcome.ok) {
    const invalidUrl = new URL("/reset-password", request.url);
    invalidUrl.searchParams.set(
      "error",
      outcome.reason === "expired" ? "expired" : "invalid",
    );
    return NextResponse.redirect(invalidUrl);
  }

  const destination = new URL(safeNext, request.url);
  const response = NextResponse.redirect(destination);
  for (const { name, value, options } of mutatedCookies.values()) {
    response.cookies.set(name, value, options);
  }
  return response;
}
