import type { SupabaseClientConfig } from "../supabase/browser";
import type { CookieValue } from "../supabase/cookie-store";

export type ProxyAuthClient = {
  auth: {
    getUser(): Promise<unknown>;
  };
};

export type ProxySessionRefreshResult =
  | { ok: true }
  | { ok: false; reason: "config_unavailable" | "auth_unavailable" };

export function isAdminPathname(pathname: string): boolean {
  return pathname === "/admin" || pathname.startsWith("/admin/");
}

export function shouldRedirectUnauthenticatedAdmin(
  pathname: string,
  hasSupabaseAuthCookie: boolean,
): boolean {
  return !hasSupabaseAuthCookie && isAdminPathname(pathname);
}

/**
 * Accumulates cookie mutations across multiple setAll() calls in a single
 * proxy pass so recreating NextResponse.next() never drops earlier cookie
 * clears or chunk updates during Supabase token refresh.
 */
export function mergeUpdatedCookies<T extends CookieValue>(
  accumulated: Map<string, T>,
  incoming: readonly T[],
): T[] {
  for (const cookie of incoming) {
    accumulated.set(cookie.name, cookie);
  }
  return Array.from(accumulated.values());
}

export async function refreshProxySession(deps: {
  getConfig: () => SupabaseClientConfig;
  createClient: (config: SupabaseClientConfig) => ProxyAuthClient;
}): Promise<ProxySessionRefreshResult> {
  let config: SupabaseClientConfig;
  try {
    config = deps.getConfig();
  } catch {
    return { ok: false, reason: "config_unavailable" };
  }

  try {
    const supabase = deps.createClient(config);
    await supabase.auth.getUser();
    return { ok: true };
  } catch {
    return { ok: false, reason: "auth_unavailable" };
  }
}
