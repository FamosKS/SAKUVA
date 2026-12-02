export default function InsightsLoading() {
  return (
    <main
      role="status"
      aria-busy="true"
      aria-label="Memuat halaman Ritme Saku"
      className="flex flex-col gap-6"
    >
      <div className="flex flex-wrap items-start justify-between gap-4 border-b border-border pb-4">
        <div className="flex flex-col gap-2">
          <div className="h-8 w-56 animate-pulse rounded-lg bg-muted" />
          <div className="h-4 w-80 max-w-full animate-pulse rounded bg-muted" />
        </div>
        <div className="flex items-center gap-2">
          <div className="h-11 w-48 animate-pulse rounded-lg bg-muted" />
          <div className="h-11 w-44 animate-pulse rounded-lg bg-muted" />
        </div>
      </div>

      <div className="flex flex-col gap-4">
        {[1, 2].map((item) => (
          <div
            key={item}
            className="flex flex-col gap-4 rounded-xl border border-border bg-card p-5"
          >
            <div className="flex items-center justify-between gap-2">
              <div className="h-6 w-48 animate-pulse rounded-full bg-muted" />
              <div className="h-4 w-36 animate-pulse rounded bg-muted" />
            </div>
            <div className="h-4 w-full animate-pulse rounded bg-muted" />
            <div className="grid grid-cols-1 gap-3 rounded-lg bg-muted/40 p-3.5 sm:grid-cols-3">
              <div className="h-10 animate-pulse rounded bg-muted" />
              <div className="h-10 animate-pulse rounded bg-muted" />
              <div className="h-10 animate-pulse rounded bg-muted" />
            </div>
            <div className="flex gap-2 pt-2">
              <div className="h-11 w-36 animate-pulse rounded-lg bg-muted" />
              <div className="h-11 w-28 animate-pulse rounded-lg bg-muted" />
            </div>
          </div>
        ))}
      </div>
    </main>
  );
}
