"use client";

import { useState } from "react";
import Link from "next/link";
import { ChevronLeft, ChevronRight, Lock, RefreshCw, ScrollText } from "lucide-react";

import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import {
  formatAdminTimestamp,
  formatAuditActionMeta,
  formatAuditResourceLabel,
} from "@/lib/admin/admin-view";
import type { AdminAuditLog } from "@/schemas/admin";

type AdminAuditViewerProps = {
  logs: AdminAuditLog[];
  page: number;
  pageSize: number;
  hasNextPage: boolean;
  loadError: string | null;
};

export function AdminAuditViewer({
  logs,
  page,
  pageSize,
  hasNextPage,
  loadError,
}: AdminAuditViewerProps) {
  const [selectedLogId, setSelectedLogId] = useState<string | null>(
    logs[0]?.id ?? null,
  );
  const selectedLog =
    logs.find((item) => item.id === selectedLogId) ?? logs[0] ?? null;

  return (
    <main className="flex flex-col gap-6">
      <div className="flex flex-wrap items-start justify-between gap-4 border-b border-border pb-4">
        <div className="flex max-w-2xl flex-col gap-1">
          <div className="flex flex-wrap items-center gap-2">
            <h1 className="text-2xl font-bold tracking-tight text-sakuva-dark">
              Log Audit Administratif
            </h1>
            <Badge variant="secondary">
              <Lock className="mr-1 h-3 w-3" aria-hidden="true" />
              Immutable · Baca-Saja
            </Badge>
          </div>
          <p className="text-sm leading-relaxed text-muted-foreground">
            Catatan audit administratif direkam otomatis oleh trigger basis data
            dan tidak dapat diubah atau dihapus. Log ini hanya memuat metadata
            perubahan administratif tanpa data keuangan pribadi pengguna.
          </p>
        </div>
      </div>

      {loadError ? (
        <Alert variant="destructive">
          <AlertTitle>Gagal Memuat Log Audit</AlertTitle>
          <AlertDescription className="flex flex-wrap items-center justify-between gap-3">
            <span>{loadError}</span>
            <Link
              href={`/admin/audit?page=${page}`}
              prefetch={false}
              className="inline-flex min-h-11 items-center gap-1.5 rounded-lg border border-destructive/40 bg-card px-3 py-2 text-xs font-semibold text-destructive no-underline hover:bg-destructive/10"
            >
              <RefreshCw className="h-3.5 w-3.5" aria-hidden="true" />
              Muat Ulang
            </Link>
          </AlertDescription>
        </Alert>
      ) : null}

      {logs.length === 0 && !loadError ? (
        <div className="rounded-xl border border-border bg-muted/40 p-6">
          <h2 className="text-base font-semibold text-sakuva-dark">
            Belum ada catatan audit pada halaman ini
          </h2>
          <p className="mt-1 text-sm text-muted-foreground">
            Setiap tindakan pembuatan, pembaruan, publikasi, atau pengarsipan di
            CMS Panduan maupun pembaruan Aturan Perilaku akan muncul otomatis di
            sini.
          </p>
        </div>
      ) : null}

      {logs.length > 0 ? (
        <div className="grid grid-cols-1 gap-4 lg:grid-cols-3">
          <section
            aria-label="Daftar catatan audit"
            className="flex flex-col gap-2 lg:col-span-2"
          >
            {logs.map((entry) => {
              const actionMeta = formatAuditActionMeta(entry.action);
              const isSelected = selectedLog?.id === entry.id;
              return (
                <article
                  key={entry.id}
                  className={`flex flex-wrap items-center justify-between gap-3 rounded-xl border p-4 ${
                    isSelected
                      ? "border-sakuva-forest bg-sakuva-mint/5"
                      : "border-border bg-card"
                  }`}
                >
                  <div className="flex flex-col gap-1">
                    <div className="flex flex-wrap items-center gap-2">
                      <Badge variant={actionMeta.variant}>
                        {actionMeta.label}
                      </Badge>
                      <Badge variant="outline">
                        {formatAuditResourceLabel(entry.resource_type)}
                      </Badge>
                    </div>
                    <p className="text-xs text-muted-foreground">
                      Waktu: {formatAdminTimestamp(entry.created_at)}
                    </p>
                    <p className="font-mono text-xs text-muted-foreground">
                      Resource ID: {entry.resource_id ?? "—"}
                    </p>
                  </div>
                  <Button
                    type="button"
                    variant={isSelected ? "default" : "outline"}
                    onClick={() => setSelectedLogId(entry.id)}
                  >
                    <ScrollText className="h-4 w-4" aria-hidden="true" />
                    Detail
                  </Button>
                </article>
              );
            })}
          </section>

          {selectedLog ? (
            <aside
              aria-label="Detail catatan audit terpilih"
              className="flex flex-col gap-3 rounded-xl border border-border bg-card p-5"
            >
              <div className="flex items-center justify-between gap-2 border-b border-border pb-2">
                <h2 className="text-sm font-semibold text-sakuva-dark">
                  Inspeksi Detail (Baca-Saja)
                </h2>
                <Badge variant="outline">Immutable</Badge>
              </div>
              <dl className="flex flex-col gap-2.5 text-xs">
                <div>
                  <dt className="text-muted-foreground">ID Catatan Audit</dt>
                  <dd className="break-all font-mono font-medium text-sakuva-dark">
                    {selectedLog.id}
                  </dd>
                </div>
                <div>
                  <dt className="text-muted-foreground">Tindakan</dt>
                  <dd className="font-semibold text-sakuva-dark">
                    {formatAuditActionMeta(selectedLog.action).label}
                  </dd>
                </div>
                <div>
                  <dt className="text-muted-foreground">Jenis Sumber Daya</dt>
                  <dd className="font-semibold text-sakuva-dark">
                    {formatAuditResourceLabel(selectedLog.resource_type)} (
                    {selectedLog.resource_type})
                  </dd>
                </div>
                <div>
                  <dt className="text-muted-foreground">ID Sumber Daya</dt>
                  <dd className="break-all font-mono font-medium text-sakuva-dark">
                    {selectedLog.resource_id ?? "—"}
                  </dd>
                </div>
                <div>
                  <dt className="text-muted-foreground">
                    Admin Terverifikasi (sub)
                  </dt>
                  <dd className="break-all font-mono font-medium text-sakuva-dark">
                    {selectedLog.admin_id}
                  </dd>
                </div>
                <div>
                  <dt className="text-muted-foreground">Waktu Tercatat</dt>
                  <dd className="font-semibold text-sakuva-dark">
                    {formatAdminTimestamp(selectedLog.created_at)}
                  </dd>
                </div>
              </dl>
            </aside>
          ) : null}
        </div>
      ) : null}

      <nav
        aria-label="Navigasi halaman log audit"
        className="flex flex-wrap items-center justify-between gap-3 border-t border-border pt-4"
      >
        <p className="text-xs text-muted-foreground">
          Halaman {page} · Maksimal {pageSize} catatan per halaman
        </p>
        <div className="flex items-center gap-2">
          {page > 1 ? (
            <Link
              href={`/admin/audit?page=${page - 1}`}
              prefetch={false}
              className="inline-flex min-h-11 items-center gap-1 rounded-lg border border-border bg-card px-3 py-2 text-sm font-medium text-sakuva-dark no-underline hover:bg-muted"
            >
              <ChevronLeft className="h-4 w-4" aria-hidden="true" />
              Sebelumnya
            </Link>
          ) : null}
          {hasNextPage ? (
            <Link
              href={`/admin/audit?page=${page + 1}`}
              prefetch={false}
              className="inline-flex min-h-11 items-center gap-1 rounded-lg border border-border bg-card px-3 py-2 text-sm font-medium text-sakuva-dark no-underline hover:bg-muted"
            >
              Berikutnya
              <ChevronRight className="h-4 w-4" aria-hidden="true" />
            </Link>
          ) : null}
        </div>
      </nav>
    </main>
  );
}
