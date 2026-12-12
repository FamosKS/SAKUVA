"use server";

import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";

import {
  executeRunForecast,
  type PortalActionResult,
} from "@/lib/portal/actions-core";
import { resolveForecastActionOutcome } from "@/lib/portal/forecast-view";
import { getServerActionContext } from "@/lib/portal/server";
import type { Forecast } from "@/schemas/financial";

export async function runForecastAction(
  _prevState: PortalActionResult<Forecast> | null,
  formData: FormData,
): Promise<PortalActionResult<Forecast>> {
  const ctx = await getServerActionContext();
  const result = await executeRunForecast(ctx, formData);
  const outcome = resolveForecastActionOutcome(result);

  if (outcome.redirectTo) {
    redirect(outcome.redirectTo);
  }
  if (outcome.shouldRevalidate) {
    revalidatePath("/forecast");
    revalidatePath("/dashboard");
  }
  return result;
}
