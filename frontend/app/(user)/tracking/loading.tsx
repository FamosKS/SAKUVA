export default function TrackingLoading() {
  return (
    <main
      role="status"
      aria-busy="true"
      aria-label="Memuat halaman Tracking Harian"
      className="flex flex-col gap-6"
    >
      <div className="flex flex-wrap items-start justify-between gap-4">
        <div className="flex flex-col gap-2">
          <div className="h-8 w-64 animate-pulse rounded-lg bg-muted" />
          <div className="h-4 w-96 max-w-full animate-pulse rounded bg-muted" />
        </div>
        <div className="h-11 w-52 animate-pulse rounded-lg bg-muted" />
      </div>

      <div className="h-40 animate-pulse rounded-xl border border-border bg-card p-5" />
      <div className="h-48 animate-pulse rounded-xl border border-border bg-muted/40" />
    </main>
  );
}
