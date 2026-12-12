export default function HealthCheckLoading() {
  return (
    <main
      role="status"
      aria-busy="true"
      aria-label="Memuat halaman Cek Kesehatan Keuangan"
      className="flex flex-col gap-6"
    >
      <div className="flex flex-wrap items-start justify-between gap-4 border-b border-border pb-4">
        <div className="flex flex-col gap-2">
          <div className="h-8 w-64 animate-pulse rounded-lg bg-muted" />
          <div className="h-4 w-96 max-w-full animate-pulse rounded bg-muted" />
        </div>
        <div className="flex flex-wrap items-center gap-2">
          <div className="h-11 w-52 animate-pulse rounded-lg bg-muted" />
          <div className="h-11 w-36 animate-pulse rounded-lg bg-muted" />
        </div>
      </div>

      <div className="h-40 animate-pulse rounded-xl border border-border bg-card p-5" />

      <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
        {[1, 2, 3, 4, 5].map((item) => (
          <div
            key={item}
            className="h-44 animate-pulse rounded-xl border border-border bg-muted/40"
          />
        ))}
      </div>
    </main>
  );
}
