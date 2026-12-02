export default function AdminRulesLoading() {
  return (
    <main
      role="status"
      aria-busy="true"
      aria-label="Memuat halaman Aturan Perilaku"
      className="flex flex-col gap-6"
    >
      <div className="h-10 w-64 animate-pulse rounded-lg bg-muted" />
      <div className="flex flex-col gap-4">
        {[1, 2, 3].map((item) => (
          <div key={item} className="h-44 animate-pulse rounded-xl bg-muted/50" />
        ))}
      </div>
    </main>
  );
}
