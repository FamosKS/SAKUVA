export default function ScenarioLabLoading() {
  return (
    <main
      role="status"
      aria-busy="true"
      aria-label="Memuat halaman Scenario Lab"
      className="mx-auto flex w-full max-w-5xl flex-col gap-5 py-2"
    >
      <div className="space-y-2">
        <div className="h-7 w-44 animate-pulse rounded-md bg-muted" />
        <div className="h-4 w-80 max-w-full animate-pulse rounded-md bg-muted/70" />
      </div>
      <div className="h-20 animate-pulse rounded-xl border border-border bg-card" />
      <div className="flex flex-wrap gap-2">
        <div className="h-10 w-36 animate-pulse rounded-lg bg-muted/70" />
        <div className="h-10 w-36 animate-pulse rounded-lg bg-muted/70" />
        <div className="h-10 w-36 animate-pulse rounded-lg bg-muted/70" />
      </div>
      <div className="h-72 animate-pulse rounded-xl border border-border bg-card" />
    </main>
  );
}
