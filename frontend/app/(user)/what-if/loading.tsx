export default function WhatIfLoading() {
  return (
    <main
      role="status"
      aria-busy="true"
      aria-label="Memuat halaman simulasi What If"
      className="mx-auto flex w-full max-w-5xl flex-col gap-5 py-2"
    >
      <div className="space-y-2">
        <div className="h-7 w-40 animate-pulse rounded-md bg-muted" />
        <div className="h-4 w-80 max-w-full animate-pulse rounded-md bg-muted/70" />
      </div>
      <div className="h-20 animate-pulse rounded-xl border border-border bg-card" />
      <div className="grid gap-4 md:grid-cols-2">
        <div className="h-44 animate-pulse rounded-xl border border-border bg-card" />
        <div className="h-44 animate-pulse rounded-xl border border-border bg-card" />
      </div>
      <div className="grid gap-6 lg:grid-cols-2">
        <div className="h-80 animate-pulse rounded-xl border border-border bg-card" />
        <div className="h-80 animate-pulse rounded-xl border border-border bg-card" />
      </div>
    </main>
  );
}
