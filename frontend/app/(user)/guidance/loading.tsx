export default function GuidanceLoading() {
  return (
    <main
      role="status"
      aria-busy="true"
      aria-label="Memuat halaman Panduan Saku"
      className="flex flex-col gap-6"
    >
      <div className="flex flex-wrap items-start justify-between gap-4 border-b border-border pb-4">
        <div className="flex flex-col gap-2">
          <div className="h-8 w-52 animate-pulse rounded-lg bg-muted" />
          <div className="h-4 w-80 max-w-full animate-pulse rounded bg-muted" />
        </div>
        <div className="h-11 w-52 animate-pulse rounded-lg bg-muted" />
      </div>

      <div className="grid grid-cols-1 gap-3 rounded-xl border border-border bg-card p-4 sm:grid-cols-3">
        {[1, 2, 3].map((item) => (
          <div
            key={item}
            className="h-16 animate-pulse rounded-lg bg-muted/60"
          />
        ))}
      </div>

      <div className="flex flex-col gap-4">
        {[1, 2].map((item) => (
          <div
            key={item}
            className="h-36 animate-pulse rounded-xl border border-border bg-muted/40"
          />
        ))}
      </div>
    </main>
  );
}
