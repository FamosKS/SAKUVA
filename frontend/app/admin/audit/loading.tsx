export default function AdminAuditLoading() {
  return (
    <main
      role="status"
      aria-busy="true"
      aria-label="Memuat halaman Log Audit Administratif"
      className="flex flex-col gap-6"
    >
      <div className="h-10 w-64 animate-pulse rounded-lg bg-muted" />
      <div className="flex flex-col gap-3">
        {[1, 2, 3, 4].map((item) => (
          <div key={item} className="h-24 animate-pulse rounded-xl bg-muted/50" />
        ))}
      </div>
    </main>
  );
}
