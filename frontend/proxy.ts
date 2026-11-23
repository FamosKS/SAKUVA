import { NextResponse, type NextRequest } from "next/server";

import { getSupabaseConfig } from "./lib/supabase/config";
import {
  createServerSupabaseClient,
  type CookieValue,
} from "./lib/supabase/server";

export async function proxy(request: NextRequest): Promise<NextResponse> {
  let response = NextResponse.next({ request });
  const supabase = createServerSupabaseClient(
    {
      getAll: () => request.cookies.getAll(),
      setAll: (values: CookieValue[]) => {
        for (const { name, value } of values) {
          request.cookies.set(name, value);
        }

        response = NextResponse.next({ request });
        for (const { name, value, options } of values) {
          response.cookies.set(name, value, options);
        }
      },
    },
    getSupabaseConfig(),
  );

  await supabase.auth.getUser();
  return response;
}

export const config = {
  matcher: ["/((?!_next/static|_next/image|favicon.ico).*)"],
};
