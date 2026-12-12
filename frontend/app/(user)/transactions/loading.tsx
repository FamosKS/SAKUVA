export default function TransactionsLoading() {
  return (
    <main
      role="status"
      aria-busy="true"
      aria-label="Memuat halaman Transaksi"
      className="flex flex-col gap-6"
    >
      <div className="flex flex-col gap-2">
        <div className="h-8 w-56 animate-pulse rounded-lg bg-muted" />
        <div className="h-4 w-96 max-w-full animate-pulse rounded bg-muted" />
      </div>

      <div className="grid gap-6 lg:grid-cols-2">
        <div className="h-72 animate-pulse rounded-xl border border-border bg-card p-5" />
        <div className="h-72 animate-pulse rounded-xl border border-border bg-card p-5" />
      </div>

      <div className="flex flex-col gap-3 rounded-xl border border-border bg-card p-5">
        <div className="h-6 w-48 animate-pulse rounded bg-muted" />
        {[1, 2, 3, 4].map((item) => (
          <div
            key={item}
            className="h-14 animate-pulse rounded-lg bg-muted/50"
          />
        ))}
      </div>
    </main>
  );
}
