import Link from "next/link";
import { ArrowRight } from "lucide-react";

import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { Badge } from "@/components/ui/badge";

export const dynamic = "force-dynamic";

const ADMIN_MODULES = [
  {
    code: "F5-03",
    title: "Analitik Agregat (F5-03)",
    guardrail: "Supresi kohort n ≥ 5 · 20 permintaan/60 detik · Tercatat audit",
    description:
      "Pantau ringkasan penggunaan fitur, kualitas data, dan keterlibatan panduan secara agregat tanpa akses ke transaksi atau saldo pribadi pengguna.",
    href: "/admin/analytics",
    cta: "Buka Analitik Agregat",
  },
  {
    code: "CMS",
    title: "CMS Panduan Kontekstual",
    guardrail: "Materi non-kuis · Target tindakan internal tervalidasi",
    description:
      "Buat, perbarui, publikasikan, dan arsipkan modul serta materi panduan kontekstual beserta pemetaan aturan dan status prediksi yang diizinkan.",
    href: "/admin/guidance",
    cta: "Buka CMS Panduan",
  },
  {
    code: "P5-D06",
    title: "Aturan Perilaku (P5-D06)",
    guardrail: "Penguncian versi optimistik · Field struktural terkunci",
    description:
      "Tinjau dan sesuaikan parameter aturan perilaku Ritme Saku dalam batas operasional resmi dengan pencatatan audit otomatis.",
    href: "/admin/rules",
    cta: "Kelola Aturan Perilaku",
  },
  {
    code: "AUDIT",
    title: "Log Audit Immutable",
    guardrail: "Append-only trigger basis data · Tanpa ubah/hapus",
    description:
      "Periksa riwayat perubahan administratif dan akses analitik agregat yang direkam secara permanen oleh basis data.",
    href: "/admin/audit",
    cta: "Buka Log Audit",
  },
] as const;

export default function AdminPage() {
  return (
    <main className="flex flex-col gap-6">
      {/* Operational Header Banner */}
      <section
        aria-label="Ringkasan portal administrator SAKUVA"
        className="rounded-2xl bg-surface-inverse p-6 text-surface-inverse-foreground sm:p-7"
      >
        <div className="flex flex-wrap items-center gap-2.5">
          <span className="inline-flex items-center rounded-full bg-white/10 px-3 py-1 text-xs font-bold uppercase tracking-wider text-sakuva-mint">
            Tata Kelola &amp; Privasi
          </span>
          <span className="text-xs font-medium text-white/75">
            Analitik Agregat, Konten &amp; Audit
          </span>
        </div>
        <h1 className="mt-3 text-[1.875rem] font-bold leading-[1.2] tracking-tight text-white sm:text-[2.25rem]">
          SAKUVA Admin
        </h1>
        <p className="mt-2 max-w-3xl text-[15px] leading-relaxed text-white/85 sm:text-base">
          Tinjau analitik agregat terproteksi privasi (n &ge; 5), kelola materi
          panduan finansial kontekstual, atur parameter aturan perilaku dalam
          batas resmi P5-D06 dengan penguncian versi optimistik, serta pantau
          riwayat audit perubahan administratif yang bersifat immutable. Portal
          ini tidak pernah menampilkan transaksi, saldo, atau data keuangan
          pribadi pengguna.
        </p>
      </section>

      {/* Structured Operational Modules Ledger (Zero Icon-Heavy Card Grid) */}
      <section
        aria-labelledby="admin-modules-heading"
        className="overflow-hidden rounded-2xl border border-border-strong/70 bg-card"
      >
        <div className="flex flex-wrap items-center justify-between gap-2 border-b border-border px-5 py-4 sm:px-6">
          <div>
            <h2
              id="admin-modules-heading"
              className="text-lg font-bold tracking-tight text-foreground sm:text-xl"
            >
              Modul Operasional Administrator
            </h2>
            <p className="mt-0.5 text-sm text-muted-foreground">
              Pilih ruang kerja tata kelola sesuai kebutuhan operasional Anda.
            </p>
          </div>
          <Badge variant="outline">4 Modul Aktif</Badge>
        </div>

        <div className="divide-y divide-border">
          {ADMIN_MODULES.map((mod) => (
            <article
              key={mod.href}
              className="grid gap-4 px-5 py-5 transition-colors duration-150 ease-out hover:bg-background/60 sm:px-6 lg:grid-cols-[100px_1fr_auto] lg:items-center lg:gap-6"
            >
              <div>
                <span className="sakuva-number inline-flex rounded-lg border border-primary/20 bg-secondary px-2.5 py-1 text-xs font-bold tracking-wider text-primary">
                  {mod.code}
                </span>
              </div>

              <div className="flex flex-col gap-1.5">
                <h3 className="text-lg font-bold tracking-tight text-foreground">
                  {mod.title}
                </h3>
                <p className="text-[15px] leading-relaxed text-foreground/80">
                  {mod.description}
                </p>
                <p className="text-xs font-semibold text-primary">
                  Kontrol: {mod.guardrail}
                </p>
              </div>

              <div className="lg:justify-self-end">
                <Link
                  href={mod.href}
                  prefetch={false}
                  className="inline-flex min-h-11 w-fit items-center gap-2 rounded-xl border border-input bg-card px-4 py-2 text-[15px] font-semibold text-primary no-underline transition-colors duration-150 ease-out hover:border-primary hover:bg-secondary focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
                >
                  <span>{mod.cta}</span>
                  <ArrowRight className="h-4 w-4" aria-hidden="true" />
                </Link>
              </div>
            </article>
          ))}
        </div>
      </section>

      <Alert variant="info">
        <AlertTitle>Batasan Tata Kelola &amp; Privasi Portal Admin</AlertTitle>
        <AlertDescription>
          Pengaturan parameter aturan perilaku mengikuti batas resmi P5-D06
          dengan field struktural dan status aktif BUDGET_EXCEEDED tetap
          terkunci. Analitik agregat admin (F5-03 / C-02) menerapkan supresi
          kohort n &lt; 5 seragam (termasuk n = 0), supresi komplementer, batas
          20 permintaan/60 detik, dan pencatatan akses immutable tanpa data
          keuangan pribadi maupun metrik kuis.
        </AlertDescription>
      </Alert>
    </main>
  );
}
