"use server";

import { cookies } from "next/headers";
import { redirect } from "next/navigation";

import { signIn } from "../../lib/auth/actions";
import { getSupabaseConfig } from "../../lib/supabase/config";
import { createServerSupabaseClient } from "../../lib/supabase/server";

export async function login(formData: FormData): Promise<void> {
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
  const result = await signIn(
    client,
    String(formData.get("email") ?? ""),
    String(formData.get("password") ?? ""),
  );

  if (!result.ok) {
    redirect(`/login?error=${encodeURIComponent(result.error)}`);
  }

  redirect("/");
}
