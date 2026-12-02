export default function AdminGuidanceLoading() {
  return (
    <main
      role="status"
      aria-busy="true"
      aria-label="Memuat halaman CMS Panduan Kontekstual"
      className="flex flex-col gap-6"
    >
      <div className="h-10 w-64 animate-pulse rounded-lg bg-muted" />
      <div className="grid grid-cols-1 gap-3 sm:grid-cols-3">
        {[1, 2, 3].map((item) => (
          <div key={item} className="h-20 animate-pulse rounded-xl bg-muted/60" />
        ))}
      </div>
      <div className="h-48 animate-pulse rounded-xl bg-muted/50" />
    </main>
  );
}
