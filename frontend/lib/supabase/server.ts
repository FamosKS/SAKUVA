import { createServerClient, type CookieOptions } from "@supabase/ssr";
import type { SupabaseClient } from "@supabase/supabase-js";
import { cookies } from "next/headers";

import { getSupabaseConfig } from "./config";
import type { SupabaseClientConfig } from "./browser";
import {
  createReadOnlyAwareCookieStore,
  isReadOnlyCookieStoreError,
} from "./cookie-store";

export type CookieValue = {
  name: string;
  value: string;
  options?: CookieOptions;
};

export type CookieStore = {
  getAll(): CookieValue[];
  setAll(values: CookieValue[]): void;
};

export { createReadOnlyAwareCookieStore, isReadOnlyCookieStoreError };

export function createServerSupabaseClient(
  cookieStore: CookieStore,
  config: SupabaseClientConfig,
): SupabaseClient {
  return createServerClient(config.supabaseUrl, config.publishableKey, {
    cookies: {
      getAll: () => cookieStore.getAll(),
      setAll: (values) => cookieStore.setAll(values),
    },
  });
}

export async function getServerSupabaseClient(): Promise<SupabaseClient> {
  const cookieStore = await cookies();
  return createServerSupabaseClient(
    createReadOnlyAwareCookieStore({
      getAll: () => cookieStore.getAll(),
      setAll: (values) => {
        for (const { name, value, options } of values) {
          cookieStore.set(name, value, options);
        }
      },
    }),
    getSupabaseConfig(),
  );
}
