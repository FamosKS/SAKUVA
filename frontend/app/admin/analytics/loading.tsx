export default function AdminAnalyticsLoading() {
  return (
    <main
      role="status"
      aria-busy="true"
      aria-label="Memuat halaman Analitik Agregat Admin"
      className="flex flex-col gap-6"
    >
      <div className="h-10 w-64 animate-pulse rounded-lg bg-muted" />
      <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3">
        {[1, 2, 3, 4, 5, 6].map((item) => (
          <div key={item} className="h-36 animate-pulse rounded-xl bg-muted/50" />
        ))}
      </div>
    </main>
  );
}

