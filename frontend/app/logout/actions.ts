"use server";

import { cookies } from "next/headers";
import { redirect } from "next/navigation";

import { signOut } from "../../lib/auth/actions";
import { getSupabaseConfig } from "../../lib/supabase/config";
import { createServerSupabaseClient } from "../../lib/supabase/server";

export async function logout(): Promise<void> {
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

  await signOut(client);
  redirect("/login");
}
