import { NextResponse, type NextRequest } from "next/server";

import {
  mergeUpdatedCookies,
  refreshProxySession,
  shouldRedirectUnauthenticatedAdmin,
} from "./lib/auth/proxy-session";
import { getSupabaseConfig } from "./lib/supabase/config";
import {
  createServerSupabaseClient,
  type CookieValue,
} from "./lib/supabase/server";

export async function proxy(request: NextRequest): Promise<NextResponse> {
  let response = NextResponse.next({ request });

  // Do not run token refresh against stale cookies while exchanging an
  // incoming auth callback code/token_hash on /auth/callback or /reset-password.
  const pathname = request.nextUrl.pathname;
  const isIncomingRecoveryCallback =
    pathname === "/auth/callback" ||
    (pathname === "/reset-password" &&
      (request.nextUrl.searchParams.has("code") ||
        request.nextUrl.searchParams.has("token_hash")));
  if (isIncomingRecoveryCallback) {
    return response;
  }

  const allCookies = request.cookies.getAll();
  const hasSupabaseAuthCookie = allCookies.some((cookie) =>
    cookie.name.startsWith("sb-"),
  );
  if (!hasSupabaseAuthCookie) {
    if (
      shouldRedirectUnauthenticatedAdmin(
        request.nextUrl.pathname,
        hasSupabaseAuthCookie,
      )
    ) {
      return NextResponse.redirect(new URL("/login", request.url));
    }
    return response;
  }

  const mutatedCookies = new Map<string, CookieValue>();

  await refreshProxySession({
    getConfig: () => getSupabaseConfig(),
    createClient: (config) =>
      createServerSupabaseClient(
        {
          getAll: () => request.cookies.getAll(),
          setAll: (values: CookieValue[]) => {
            for (const { name, value } of values) {
              request.cookies.set(name, value);
            }

            const allMutated = mergeUpdatedCookies(mutatedCookies, values);
            response = NextResponse.next({ request });
            for (const { name, value, options } of allMutated) {
              response.cookies.set(name, value, options);
            }
          },
        },
        config,
      ),
  });

  return response;
}

export const config = {
  matcher: [
    "/((?!_next/static|_next/image|favicon.ico|.*\\.(?:svg|png|jpg|jpeg|gif|webp|ico|woff2|ttf)$).*)",
  ],
};
