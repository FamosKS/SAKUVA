"use server";

import { cookies } from "next/headers";
import { redirect } from "next/navigation";

import { signOut } from "../../lib/auth/actions";
import { getSupabaseConfig } from "../../lib/supabase/config";
import { createServerSupabaseClient } from "../../lib/supabase/server";

export type LogoutActionResult =
  | { ok: true }
  | { ok: false; error: string };

async function performServerSignOut(): Promise<LogoutActionResult> {
  const cookieStore = await cookies();
  const client = createServerSupabaseClient(
    {
      getAll: () => cookieStore.getAll(),
      setAll: (values) => {
        for (const { name, value, options } of values) {
          cookieStore.set(name, value, options);
        }
      },
    },
    getSupabaseConfig(),
  );

  return signOut(client);
}

export async function logout(): Promise<void> {
  await performServerSignOut();
  redirect("/login");
}

export async function logoutWithResult(): Promise<LogoutActionResult | void> {
  const result = await performServerSignOut();
  if (!result.ok) {
    return result;
  }
  redirect("/login");
}
