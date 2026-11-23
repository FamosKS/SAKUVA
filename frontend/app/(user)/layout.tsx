import type { ReactNode } from "react";
import { redirect } from "next/navigation";

import { AppShell } from "../../components/app-shell";
import {
  AuthenticationRequiredError,
  requireUser,
} from "../../lib/auth/guards";
import { getServerSupabaseClient } from "../../lib/supabase/server";

export const dynamic = "force-dynamic";

export default async function UserLayout({
  children,
}: Readonly<{ children: ReactNode }>) {
  let identity;
  try {
    identity = await requireUser(await getServerSupabaseClient());
  } catch (error) {
    if (error instanceof AuthenticationRequiredError) {
      redirect("/login");
    }
    throw error;
  }

  return <AppShell role={identity.role}>{children}</AppShell>;
}
