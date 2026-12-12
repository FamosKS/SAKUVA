export default function DashboardLoading() {
  return (
    <main
      role="status"
      aria-busy="true"
      aria-label="Memuat halaman Beranda SAKUVA"
      className="flex flex-col gap-7"
    >
      <div className="flex flex-wrap items-start justify-between gap-4 border-b border-border pb-5">
        <div className="flex flex-col gap-2">
          <div className="h-9 w-64 animate-pulse rounded-xl bg-muted" />
          <div className="h-5 w-96 max-w-full animate-pulse rounded-lg bg-muted" />
        </div>
        <div className="h-12 w-56 animate-pulse rounded-xl bg-muted" />
      </div>

      <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        {[1, 2, 3, 4].map((item) => (
          <div
            key={item}
            className="h-32 animate-pulse rounded-2xl border border-border bg-card p-5"
          />
        ))}
      </div>

      <div className="h-28 animate-pulse rounded-2xl border border-border bg-card p-5" />

      <div className="grid gap-6 lg:grid-cols-2">
        <div className="h-56 animate-pulse rounded-2xl border border-border bg-muted/40" />
        <div className="h-56 animate-pulse rounded-2xl border border-border bg-muted/40" />
      </div>
    </main>
  );
}
