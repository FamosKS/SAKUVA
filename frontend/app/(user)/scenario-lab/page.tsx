import { ScenarioLabWorkspace } from "../../../components/portal/scenario-lab-workspace";
import { requireOnboardingComplete } from "../../../lib/portal/server";

export const dynamic = "force-dynamic";

export default async function ScenarioLabPage() {
  const access = await requireOnboardingComplete();
  if (!access.ready) {
    return (
      <main className="mx-auto max-w-4xl py-6" role="alert">
        <div className="rounded-xl border border-destructive/40 bg-destructive/5 p-6">
          <h1 className="text-lg font-semibold text-sakuva-dark">
            Scenario Lab Belum Dapat Dimuat
          </h1>
          <p className="mt-2 text-sm text-muted-foreground">
            {access.errorMessage}
          </p>
        </div>
      </main>
    );
  }

  return <ScenarioLabWorkspace />;
}
