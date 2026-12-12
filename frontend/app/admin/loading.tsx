export default function AdminLoading() {
  return (
    <main
      role="status"
      aria-busy="true"
      aria-label="Memuat Portal Administrator SAKUVA"
      className="flex flex-col gap-7"
    >
      <div className="flex flex-col gap-2 border-b border-border pb-5">
        <div className="h-9 w-56 animate-pulse rounded-xl bg-muted" />
        <div className="h-5 w-full max-w-2xl animate-pulse rounded-lg bg-muted" />
      </div>

      <div className="grid grid-cols-1 gap-5 md:grid-cols-2">
        {[1, 2, 3, 4].map((item) => (
          <div
            key={item}
            className="h-44 animate-pulse rounded-2xl border border-border bg-card p-6"
          />
        ))}
      </div>
    </main>
  );
}
