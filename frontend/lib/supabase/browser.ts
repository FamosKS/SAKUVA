import { createBrowserClient } from "@supabase/ssr";
import type { SupabaseClient } from "@supabase/supabase-js";

export type SupabaseClientConfig = {
  supabaseUrl: string;
  publishableKey: string;
};

export function createBrowserSupabaseClient(
  config: SupabaseClientConfig,
): SupabaseClient {
  return createBrowserClient(config.supabaseUrl, config.publishableKey);
}
