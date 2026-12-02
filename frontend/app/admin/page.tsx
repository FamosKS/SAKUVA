import Link from "next/link";
import {
  ArrowRight,
  BarChart3,
  BookOpenCheck,
  ScrollText,
  ShieldCheck,
} from "lucide-react";

import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { Badge } from "@/components/ui/badge";

export const dynamic = "force-dynamic";

export default function AdminPage() {
  return (
    <main className="flex flex-col gap-6">
      <div className="flex flex-col gap-1 border-b border-border pb-4">
        <div className="flex flex-wrap items-center gap-2">
          <h1 className="text-2xl font-bold tracking-tight text-sakuva-dark">
            SAKUVA Admin
          </h1>
          <Badge variant="secondary">Analitik Agregat, Konten &amp; Audit</Badge>
        </div>
        <p className="max-w-2xl text-sm leading-relaxed text-muted-foreground">
          Tinjau analitik agregat terproteksi privasi (n &ge; 5), kelola materi
          panduan finansial kontekstual, atur parameter aturan perilaku dalam
          batas resmi P5-D06 dengan penguncian versi optimistik, serta pantau
          riwayat audit perubahan administratif yang bersifat immutable. Portal
          ini tidak pernah menampilkan transaksi, saldo, atau data keuangan
          pribadi pengguna.
        </p>
      </div>

      <div className="grid grid-cols-1 gap-4 md:grid-cols-2 lg:grid-cols-4">
        <article className="flex flex-col justify-between gap-4 rounded-xl border border-border bg-card p-5 shadow-xs">
          <div className="flex flex-col gap-2">
            <div className="flex items-center gap-2 text-sakuva-forest">
              <BarChart3 className="h-5 w-5" aria-hidden="true" />
              <h2 className="text-base font-semibold text-sakuva-dark">
                Analitik Agregat (F5-03)
              </h2>
            </div>
            <p className="text-sm leading-relaxed text-muted-foreground">
              Pantau ringkasan penggunaan fitur, kualitas data, dan keterlibatan
              panduan secara agregat dengan supresi kohort n &ge; 5 dan batas
              laju akses otomatis.
            </p>
          </div>
          <Link
            href="/admin/analytics"
            prefetch={false}
            className="inline-flex min-h-11 items-center gap-1.5 text-sm font-semibold text-sakuva-forest underline"
          >
            Buka Analitik Agregat
            <ArrowRight className="h-4 w-4" aria-hidden="true" />
          </Link>
        </article>

        <article className="flex flex-col justify-between gap-4 rounded-xl border border-border bg-card p-5 shadow-xs">
          <div className="flex flex-col gap-2">
            <div className="flex items-center gap-2 text-sakuva-forest">
              <BookOpenCheck className="h-5 w-5" aria-hidden="true" />
              <h2 className="text-base font-semibold text-sakuva-dark">
                CMS Panduan Kontekstual
              </h2>
            </div>
            <p className="text-sm leading-relaxed text-muted-foreground">
              Buat, perbarui, publikasikan, dan arsipkan modul serta materi
              panduan non-kuis beserta target tindakan internal dan pemetaan
              konteks yang diizinkan.
            </p>
          </div>
          <Link
            href="/admin/guidance"
            prefetch={false}
            className="inline-flex min-h-11 items-center gap-1.5 text-sm font-semibold text-sakuva-forest underline"
          >
            Buka CMS Panduan
            <ArrowRight className="h-4 w-4" aria-hidden="true" />
          </Link>
        </article>

        <article className="flex flex-col justify-between gap-4 rounded-xl border border-border bg-card p-5 shadow-xs">
          <div className="flex flex-col gap-2">
            <div className="flex items-center gap-2 text-sakuva-forest">
              <ShieldCheck className="h-5 w-5" aria-hidden="true" />
              <h2 className="text-base font-semibold text-sakuva-dark">
                Aturan Perilaku (P5-D06)
              </h2>
            </div>
            <p className="text-sm leading-relaxed text-muted-foreground">
              Tinjau dan sesuaikan parameter aturan perilaku Ritme Saku dalam
              batas operasional resmi P5-D06 secara aman-konkurensi dan
              tercatat otomatis di log audit.
            </p>
          </div>
          <Link
            href="/admin/rules"
            prefetch={false}
            className="inline-flex min-h-11 items-center gap-1.5 text-sm font-semibold text-sakuva-forest underline"
          >
            Kelola Aturan Perilaku
            <ArrowRight className="h-4 w-4" aria-hidden="true" />
          </Link>
        </article>

        <article className="flex flex-col justify-between gap-4 rounded-xl border border-border bg-card p-5 shadow-xs">
          <div className="flex flex-col gap-2">
            <div className="flex items-center gap-2 text-sakuva-forest">
              <ScrollText className="h-5 w-5" aria-hidden="true" />
              <h2 className="text-base font-semibold text-sakuva-dark">
                Log Audit Immutable
              </h2>
            </div>
            <p className="text-sm leading-relaxed text-muted-foreground">
              Periksa riwayat perubahan administratif yang direkam otomatis oleh
              trigger basis data tanpa opsi ubah atau hapus.
            </p>
          </div>
          <Link
            href="/admin/audit"
            prefetch={false}
            className="inline-flex min-h-11 items-center gap-1.5 text-sm font-semibold text-sakuva-forest underline"
          >
            Buka Log Audit
            <ArrowRight className="h-4 w-4" aria-hidden="true" />
          </Link>
        </article>
      </div>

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
