export default function ForecastLoading() {
  return (
    <main
      role="status"
      aria-busy="true"
      aria-label="Memuat halaman Prediksi Saku"
      className="flex flex-col gap-6"
    >
      <div className="flex flex-wrap items-start justify-between gap-4 border-b border-border pb-4">
        <div className="flex flex-col gap-2">
          <div className="h-8 w-52 animate-pulse rounded-lg bg-muted" />
          <div className="h-4 w-80 max-w-full animate-pulse rounded bg-muted" />
        </div>
        <div className="flex flex-wrap items-center gap-2">
          <div className="h-11 w-48 animate-pulse rounded-lg bg-muted" />
          <div className="h-11 w-44 animate-pulse rounded-lg bg-muted" />
        </div>
      </div>

      <div className="grid grid-cols-1 gap-4 rounded-xl border border-border bg-card p-5 sm:grid-cols-3">
        {[1, 2, 3].map((item) => (
          <div
            key={item}
            className="h-20 animate-pulse rounded-lg bg-muted/60"
          />
        ))}
      </div>

      <div className="flex flex-col gap-4 rounded-xl border-2 border-dashed border-border bg-muted/20 p-5">
        <div className="h-6 w-56 animate-pulse rounded bg-muted" />
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
          {[1, 2, 3, 4].map((item) => (
            <div
              key={item}
              className="h-24 animate-pulse rounded-lg bg-muted/60"
            />
          ))}
        </div>
      </div>
    </main>
  );
}
