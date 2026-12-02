"use client";

import { useActionState, useState } from "react";
import Link from "next/link";
import {
  Archive,
  BookOpen,
  CheckCircle2,
  EyeOff,
  Layers,
  Pencil,
  Plus,
  RefreshCw,
} from "lucide-react";

import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Select } from "@/components/ui/select";
import { Textarea } from "@/components/ui/textarea";
import type { AdminActionResult } from "@/lib/admin/actions-core";
import {
  ACTION_TARGET_OPTIONS,
  CONTEXT_MAPPING_OPTIONS,
  formatAdminTimestamp,
} from "@/lib/admin/admin-view";
import type { LearningModule, LessonDetail } from "@/schemas/admin";

type AdminGuidanceWorkspaceProps = {
  modules: LearningModule[];
  lessons: LessonDetail[];
  loadError: string | null;
  createModuleAction: (
    prevState: AdminActionResult<LearningModule> | null,
    formData: FormData,
  ) => Promise<AdminActionResult<LearningModule>>;
  updateModuleAction: (
    prevState: AdminActionResult<LearningModule> | null,
    formData: FormData,
  ) => Promise<AdminActionResult<LearningModule>>;
  archiveModuleAction: (
    prevState: AdminActionResult | null,
    formData: FormData,
  ) => Promise<AdminActionResult>;
  createLessonAction: (
    prevState: AdminActionResult<LessonDetail> | null,
    formData: FormData,
  ) => Promise<AdminActionResult<LessonDetail>>;
  updateLessonAction: (
    prevState: AdminActionResult<LessonDetail> | null,
    formData: FormData,
  ) => Promise<AdminActionResult<LessonDetail>>;
  archiveLessonAction: (
    prevState: AdminActionResult | null,
    formData: FormData,
  ) => Promise<AdminActionResult>;
};

export function AdminGuidanceWorkspace({
  modules,
  lessons,
  loadError,
  createModuleAction,
  updateModuleAction,
  archiveModuleAction,
  createLessonAction,
  updateLessonAction,
  archiveLessonAction,
}: AdminGuidanceWorkspaceProps) {
  const [editingModuleId, setEditingModuleId] = useState<string | null>(null);
  const [editingLessonId, setEditingLessonId] = useState<string | null>(null);

  const [createModState, createModFormAction, createModPending] =
    useActionState(createModuleAction, null);
  const [updateModState, updateModFormAction, updateModPending] =
    useActionState(updateModuleAction, null);
  const [archiveModState, archiveModFormAction, archiveModPending] =
    useActionState(archiveModuleAction, null);
  const [createLessonState, createLessonFormAction, createLessonPending] =
    useActionState(createLessonAction, null);
  const [updateLessonState, updateLessonFormAction, updateLessonPending] =
    useActionState(updateLessonAction, null);
  const [archiveLessonState, archiveLessonFormAction, archiveLessonPending] =
    useActionState(archiveLessonAction, null);

  const feedbackStates: Array<AdminActionResult<unknown> | null> = [
    createModState,
    updateModState,
    archiveModState,
    createLessonState,
    updateLessonState,
    archiveLessonState,
  ];

  const moduleById = new Map(modules.map((mod) => [mod.id, mod]));
  const editingModule = editingModuleId
    ? modules.find((m) => m.id === editingModuleId) ?? null
    : null;
  const editingLesson = editingLessonId
    ? lessons.find((l) => l.id === editingLessonId) ?? null
    : null;

  const publishedCount = modules.filter((m) => m.is_published).length;

  return (
    <main className="flex flex-col gap-6">
      <div className="flex flex-wrap items-start justify-between gap-4 border-b border-border pb-4">
        <div className="flex max-w-2xl flex-col gap-1">
          <div className="flex flex-wrap items-center gap-2">
            <h1 className="text-2xl font-bold tracking-tight text-sakuva-dark">
              CMS Panduan Kontekstual
            </h1>
            <Badge variant="secondary">Non-Kuis · Tercatat Audit</Badge>
          </div>
          <p className="text-sm leading-relaxed text-muted-foreground">
            Kelola modul dan materi panduan finansial kontekstual yang
            terhubung dengan aturan Ritme Saku dan kualitas Prediksi Saku.
            Setiap perubahan direkam otomatis ke Log Audit Immutable.
          </p>
        </div>

        <Link
          href="/admin/audit"
          prefetch={false}
          className="inline-flex min-h-11 items-center gap-1.5 rounded-lg border border-border bg-card px-3.5 py-2 text-sm font-semibold text-sakuva-dark no-underline hover:bg-muted"
        >
          Lihat Log Audit
        </Link>
      </div>

      <dl className="grid grid-cols-1 gap-3 rounded-xl border border-border bg-card p-4 sm:grid-cols-3">
        <div className="flex flex-col gap-0.5 rounded-lg bg-muted/40 p-3">
          <dt className="text-xs font-medium text-muted-foreground">
            Total Modul Panduan
          </dt>
          <dd className="text-xl font-bold tabular-nums text-sakuva-dark">
            {modules.length} modul
          </dd>
        </div>
        <div className="flex flex-col gap-0.5 rounded-lg bg-muted/40 p-3">
          <dt className="text-xs font-medium text-muted-foreground">
            Modul Terpublikasi
          </dt>
          <dd className="text-xl font-bold tabular-nums text-sakuva-forest">
            {publishedCount} modul
          </dd>
        </div>
        <div className="flex flex-col gap-0.5 rounded-lg bg-muted/40 p-3">
          <dt className="text-xs font-medium text-muted-foreground">
            Total Materi Panduan
          </dt>
          <dd className="text-xl font-bold tabular-nums text-sakuva-dark">
            {lessons.length} materi
          </dd>
        </div>
      </dl>

      {feedbackStates.map((state, idx) =>
        state ? (
          <Alert key={idx} variant={state.ok ? "info" : "destructive"}>
            <AlertTitle>
              {state.ok ? "Perubahan Tersimpan" : "Operasi Belum Berhasil"}
            </AlertTitle>
            <AlertDescription>
              {state.ok ? state.message : state.error}
            </AlertDescription>
          </Alert>
        ) : null,
      )}

      {loadError ? (
        <Alert variant="destructive">
          <AlertTitle>Gagal Memuat Data CMS Panduan</AlertTitle>
          <AlertDescription className="flex flex-wrap items-center justify-between gap-3">
            <span>{loadError}</span>
            <Link
              href="/admin/guidance"
              prefetch={false}
              className="inline-flex min-h-11 items-center gap-1.5 rounded-lg border border-destructive/40 bg-card px-3 py-2 text-xs font-semibold text-destructive no-underline hover:bg-destructive/10"
            >
              <RefreshCw className="h-3.5 w-3.5" aria-hidden="true" />
              Muat Ulang
            </Link>
          </AlertDescription>
        </Alert>
      ) : null}

      {/* Section 1: Guidance Modules */}
      <section
        aria-labelledby="admin-modules-heading"
        className="flex flex-col gap-4"
      >
        <div className="flex items-center gap-2">
          <Layers className="h-5 w-5 text-sakuva-forest" aria-hidden="true" />
          <h2
            id="admin-modules-heading"
            className="text-lg font-semibold text-sakuva-dark"
          >
            Modul Panduan
          </h2>
          <Badge variant="outline">{modules.length}</Badge>
        </div>

        <form
          action={createModFormAction}
          className="flex flex-col gap-3 rounded-xl border border-border bg-card p-5"
        >
          <h3 className="flex items-center gap-1.5 text-sm font-semibold text-sakuva-dark">
            <Plus className="h-4 w-4 text-sakuva-forest" aria-hidden="true" />
            Buat Modul Panduan Baru
          </h3>
          <div className="grid grid-cols-1 gap-3 md:grid-cols-2">
            <div className="flex flex-col gap-1">
              <Label htmlFor="create-module-title">Judul Modul</Label>
              <Input
                id="create-module-title"
                name="title"
                required
                maxLength={200}
                placeholder="Contoh: Mengatur Uang Saku Mingguan"
              />
            </div>
            <div className="flex flex-col gap-1">
              <Label htmlFor="create-module-description">
                Deskripsi Singkat (Opsional)
              </Label>
              <Input
                id="create-module-description"
                name="description"
                maxLength={1000}
                placeholder="Ringkasan fokus edukasi modul ini"
              />
            </div>
          </div>
          <label className="inline-flex min-h-11 cursor-pointer items-center gap-2 text-sm text-foreground">
            <input
              type="checkbox"
              name="is_published"
              value="true"
              className="h-4 w-4 accent-sakuva-forest"
            />
            <span>Langsung publikasikan ke portal pengguna</span>
          </label>
          <div>
            <Button
              type="submit"
              disabled={createModPending}
              aria-busy={createModPending}
            >
              {createModPending ? "Menyimpan..." : "Simpan Modul Baru"}
            </Button>
          </div>
        </form>

        {editingModule ? (
          <form
            key={editingModule.id}
            action={updateModFormAction}
            className="flex flex-col gap-3 rounded-xl border-2 border-sakuva-forest/35 bg-sakuva-mint/5 p-5"
          >
            <div className="flex flex-wrap items-center justify-between gap-2">
              <h3 className="text-sm font-semibold text-sakuva-dark">
                Ubah Modul: {editingModule.title}
              </h3>
              <Button
                type="button"
                variant="outline"
                onClick={() => setEditingModuleId(null)}
              >
                Batal Ubah
              </Button>
            </div>
            <input type="hidden" name="module_id" value={editingModule.id} />
            <div className="grid grid-cols-1 gap-3 md:grid-cols-2">
              <div className="flex flex-col gap-1">
                <Label htmlFor="edit-module-title">Judul Modul</Label>
                <Input
                  id="edit-module-title"
                  name="title"
                  defaultValue={editingModule.title}
                  required
                  maxLength={200}
                />
              </div>
              <div className="flex flex-col gap-1">
                <Label htmlFor="edit-module-description">Deskripsi</Label>
                <Input
                  id="edit-module-description"
                  name="description"
                  defaultValue={editingModule.description ?? ""}
                  maxLength={1000}
                />
              </div>
            </div>
            <label className="inline-flex min-h-11 cursor-pointer items-center gap-2 text-sm text-foreground">
              <input
                type="checkbox"
                name="is_published"
                value="true"
                defaultChecked={editingModule.is_published}
                className="h-4 w-4 accent-sakuva-forest"
              />
              <span>Publikasikan modul</span>
            </label>
            <div>
              <Button
                type="submit"
                disabled={updateModPending}
                aria-busy={updateModPending}
              >
                {updateModPending ? "Menyimpan..." : "Simpan Perubahan Modul"}
              </Button>
            </div>
          </form>
        ) : null}

        {modules.length === 0 && !loadError ? (
          <p className="rounded-xl border border-border bg-muted/40 p-5 text-sm text-muted-foreground">
            Belum ada modul panduan. Buat modul pertama di atas untuk mulai
            menambahkan materi panduan kontekstual.
          </p>
        ) : null}

        {modules.length > 0 ? (
          <div className="flex flex-col gap-3">
            {modules.map((mod) => (
              <article
                key={mod.id}
                className="flex flex-col gap-3 rounded-xl border border-border bg-card p-4"
              >
                <div className="flex flex-wrap items-start justify-between gap-2">
                  <div className="flex flex-col gap-1">
                    <div className="flex flex-wrap items-center gap-2">
                      <h3 className="text-base font-semibold text-sakuva-dark">
                        {mod.title}
                      </h3>
                      <Badge variant={mod.is_published ? "default" : "outline"}>
                        {mod.is_published ? "Terpublikasi" : "Draf / Arsip"}
                      </Badge>
                    </div>
                    <p className="text-sm text-muted-foreground">
                      {mod.description ?? "Tanpa deskripsi."}
                    </p>
                    <p className="text-xs text-muted-foreground">
                      Dibuat: {formatAdminTimestamp(mod.created_at)}
                    </p>
                  </div>

                  <div className="flex flex-wrap items-center gap-2">
                    <Button
                      type="button"
                      variant="outline"
                      onClick={() => setEditingModuleId(mod.id)}
                    >
                      <Pencil className="h-4 w-4" aria-hidden="true" />
                      Ubah
                    </Button>

                    <form action={updateModFormAction}>
                      <input type="hidden" name="module_id" value={mod.id} />
                      <input type="hidden" name="title" value={mod.title} />
                      <input
                        type="hidden"
                        name="description"
                        value={mod.description ?? ""}
                      />
                      {!mod.is_published ? (
                        <input type="hidden" name="is_published" value="true" />
                      ) : null}
                      <Button
                        type="submit"
                        variant={mod.is_published ? "outline" : "secondary"}
                        disabled={updateModPending}
                        aria-busy={updateModPending}
                      >
                        {mod.is_published ? (
                          <>
                            <EyeOff className="h-4 w-4" aria-hidden="true" />
                            Tarik Publikasi
                          </>
                        ) : (
                          <>
                            <CheckCircle2
                              className="h-4 w-4"
                              aria-hidden="true"
                            />
                            Publikasikan
                          </>
                        )}
                      </Button>
                    </form>

                    {mod.is_published ? (
                      <form action={archiveModFormAction}>
                        <input type="hidden" name="module_id" value={mod.id} />
                        <Button
                          type="submit"
                          variant="outline"
                          disabled={archiveModPending}
                          aria-busy={archiveModPending}
                        >
                          <Archive className="h-4 w-4" aria-hidden="true" />
                          Arsipkan Modul
                        </Button>
                      </form>
                    ) : null}
                  </div>
                </div>
              </article>
            ))}
          </div>
        ) : null}
      </section>

      {/* Section 2: Guidance Lessons & Context Mappings */}
      <section
        aria-labelledby="admin-lessons-heading"
        className="flex flex-col gap-4 border-t border-border pt-6"
      >
        <div className="flex items-center gap-2">
          <BookOpen
            className="h-5 w-5 text-sakuva-forest"
            aria-hidden="true"
          />
          <h2
            id="admin-lessons-heading"
            className="text-lg font-semibold text-sakuva-dark"
          >
            Materi Panduan &amp; Pemetaan Konteks
          </h2>
          <Badge variant="outline">{lessons.length}</Badge>
        </div>

        {modules.length > 0 ? (
          <form
            action={createLessonFormAction}
            className="flex flex-col gap-4 rounded-xl border border-border bg-card p-5"
          >
            <h3 className="flex items-center gap-1.5 text-sm font-semibold text-sakuva-dark">
              <Plus
                className="h-4 w-4 text-sakuva-forest"
                aria-hidden="true"
              />
              Tambah Materi Panduan Baru
            </h3>

            <div className="grid grid-cols-1 gap-3 md:grid-cols-3">
              <div className="flex flex-col gap-1">
                <Label htmlFor="create-lesson-module">Modul Induk</Label>
                <Select
                  id="create-lesson-module"
                  name="module_id"
                  defaultValue={modules[0]?.id ?? ""}
                  required
                >
                  {modules.map((mod) => (
                    <option key={mod.id} value={mod.id}>
                      {mod.title} ({mod.is_published ? "Terpublikasi" : "Draf"})
                    </option>
                  ))}
                </Select>
              </div>
              <div className="flex flex-col gap-1">
                <Label htmlFor="create-lesson-seq">Nomor Urut</Label>
                <Input
                  id="create-lesson-seq"
                  name="sequence_number"
                  type="number"
                  min={1}
                  defaultValue={lessons.length + 1}
                  required
                />
              </div>
              <div className="flex flex-col gap-1">
                <Label htmlFor="create-lesson-target">
                  Target Tindakan Internal (Allowlist)
                </Label>
                <Select
                  id="create-lesson-target"
                  name="action_target"
                  defaultValue="NONE"
                >
                  {ACTION_TARGET_OPTIONS.map((opt) => (
                    <option key={opt.value} value={opt.value}>
                      {opt.label} ({opt.routeHint})
                    </option>
                  ))}
                </Select>
              </div>
            </div>

            <div className="flex flex-col gap-1">
              <Label htmlFor="create-lesson-title">Judul Materi Panduan</Label>
              <Input
                id="create-lesson-title"
                name="title"
                required
                maxLength={200}
                placeholder="Contoh: Menata Ulang Anggaran Saat Batas Tercapai"
              />
            </div>

            <div className="flex flex-col gap-1">
              <Label htmlFor="create-lesson-content">Isi Materi Edukatif</Label>
              <Textarea
                id="create-lesson-content"
                name="content"
                required
                rows={4}
                maxLength={10000}
                placeholder="Tuliskan panduan suportif dan praktis tanpa bahasa menghakimi..."
              />
            </div>

            <fieldset className="flex flex-col gap-2 rounded-lg border border-border bg-muted/30 p-3.5">
              <legend className="px-1 text-xs font-semibold text-sakuva-dark">
                Pemetaan Konteks Diizinkan (Opsional)
              </legend>
              <div className="grid grid-cols-1 gap-2 sm:grid-cols-2">
                {CONTEXT_MAPPING_OPTIONS.map((opt) => (
                  <label
                    key={opt.value}
                    className="inline-flex min-h-11 cursor-pointer items-center gap-2 rounded-md px-2 text-xs text-foreground hover:bg-muted/60"
                  >
                    <input
                      type="checkbox"
                      name="context_mapping"
                      value={opt.value}
                      className="h-4 w-4 accent-sakuva-forest"
                    />
                    <span>
                      <strong>{opt.sourceLabel}</strong> · {opt.label}
                    </span>
                  </label>
                ))}
              </div>
            </fieldset>

            <div>
              <Button
                type="submit"
                disabled={createLessonPending}
                aria-busy={createLessonPending}
              >
                {createLessonPending ? "Menyimpan..." : "Simpan Materi Panduan"}
              </Button>
            </div>
          </form>
        ) : null}

        {editingLesson ? (
          <form
            key={editingLesson.id}
            action={updateLessonFormAction}
            className="flex flex-col gap-4 rounded-xl border-2 border-sakuva-forest/35 bg-sakuva-mint/5 p-5"
          >
            <div className="flex flex-wrap items-center justify-between gap-2">
              <h3 className="text-sm font-semibold text-sakuva-dark">
                Ubah Materi: {editingLesson.title}
              </h3>
              <Button
                type="button"
                variant="outline"
                onClick={() => setEditingLessonId(null)}
              >
                Batal Ubah
              </Button>
            </div>
            <input type="hidden" name="lesson_id" value={editingLesson.id} />

            <div className="grid grid-cols-1 gap-3 md:grid-cols-3">
              <div className="flex flex-col gap-1">
                <Label htmlFor="edit-lesson-module">Modul Induk</Label>
                <Select
                  id="edit-lesson-module"
                  name="module_id"
                  defaultValue={editingLesson.module_id}
                  required
                >
                  {modules.map((mod) => (
                    <option key={mod.id} value={mod.id}>
                      {mod.title} ({mod.is_published ? "Terpublikasi" : "Draf"})
                    </option>
                  ))}
                </Select>
              </div>
              <div className="flex flex-col gap-1">
                <Label htmlFor="edit-lesson-seq">Nomor Urut</Label>
                <Input
                  id="edit-lesson-seq"
                  name="sequence_number"
                  type="number"
                  min={1}
                  defaultValue={editingLesson.sequence_number}
                  required
                />
              </div>
              <div className="flex flex-col gap-1">
                <Label htmlFor="edit-lesson-target">
                  Target Tindakan Internal
                </Label>
                <Select
                  id="edit-lesson-target"
                  name="action_target"
                  defaultValue={editingLesson.action_target}
                >
                  {ACTION_TARGET_OPTIONS.map((opt) => (
                    <option key={opt.value} value={opt.value}>
                      {opt.label} ({opt.routeHint})
                    </option>
                  ))}
                </Select>
              </div>
            </div>

            <div className="flex flex-col gap-1">
              <Label htmlFor="edit-lesson-title">Judul Materi</Label>
              <Input
                id="edit-lesson-title"
                name="title"
                defaultValue={editingLesson.title}
                required
                maxLength={200}
              />
            </div>

            <div className="flex flex-col gap-1">
              <Label htmlFor="edit-lesson-content">Isi Materi</Label>
              <Textarea
                id="edit-lesson-content"
                name="content"
                defaultValue={editingLesson.content}
                required
                rows={4}
                maxLength={10000}
              />
            </div>

            <fieldset className="flex flex-col gap-2 rounded-lg border border-border bg-card p-3.5">
              <legend className="px-1 text-xs font-semibold text-sakuva-dark">
                Pemetaan Konteks Diizinkan
              </legend>
              <div className="grid grid-cols-1 gap-2 sm:grid-cols-2">
                {CONTEXT_MAPPING_OPTIONS.map((opt) => {
                  const checked = editingLesson.context_mappings.some(
                    (m) =>
                      m.context_type === opt.contextType &&
                      m.context_key === opt.contextKey,
                  );
                  return (
                    <label
                      key={opt.value}
                      className="inline-flex min-h-11 cursor-pointer items-center gap-2 rounded-md px-2 text-xs text-foreground hover:bg-muted/60"
                    >
                      <input
                        type="checkbox"
                        name="context_mapping"
                        value={opt.value}
                        defaultChecked={checked}
                        className="h-4 w-4 accent-sakuva-forest"
                      />
                      <span>
                        <strong>{opt.sourceLabel}</strong> · {opt.label}
                      </span>
                    </label>
                  );
                })}
              </div>
            </fieldset>

            <div>
              <Button
                type="submit"
                disabled={updateLessonPending}
                aria-busy={updateLessonPending}
              >
                {updateLessonPending
                  ? "Menyimpan..."
                  : "Simpan Perubahan Materi"}
              </Button>
            </div>
          </form>
        ) : null}

        {lessons.length === 0 && !loadError ? (
          <p className="rounded-xl border border-border bg-muted/40 p-5 text-sm text-muted-foreground">
            Belum ada materi panduan yang terdaftar.
          </p>
        ) : null}

        {lessons.length > 0 ? (
          <div className="flex flex-col gap-3">
            {lessons.map((lesson) => {
              const parentModule = moduleById.get(lesson.module_id);
              const isPublished = parentModule?.is_published ?? false;

              return (
                <article
                  key={lesson.id}
                  className="flex flex-col gap-3 rounded-xl border border-border bg-card p-4"
                >
                  <div className="flex flex-wrap items-start justify-between gap-2">
                    <div className="flex flex-col gap-1">
                      <div className="flex flex-wrap items-center gap-2">
                        <Badge variant="outline">
                          Urut #{lesson.sequence_number}
                        </Badge>
                        <Badge variant={isPublished ? "default" : "secondary"}>
                          {isPublished
                            ? "Terpublikasi via modul"
                            : "Draf modul"}
                        </Badge>
                        <Badge variant="outline">
                          Target: {lesson.action_target}
                        </Badge>
                      </div>
                      <h3 className="text-base font-semibold text-sakuva-dark">
                        {lesson.title}
                      </h3>
                      {parentModule ? (
                        <p className="text-xs text-muted-foreground">
                          Modul: {parentModule.title}
                        </p>
                      ) : null}
                    </div>

                    <div className="flex flex-wrap items-center gap-2">
                      <Button
                        type="button"
                        variant="outline"
                        onClick={() => setEditingLessonId(lesson.id)}
                      >
                        <Pencil className="h-4 w-4" aria-hidden="true" />
                        Ubah
                      </Button>
                      <form action={archiveLessonFormAction}>
                        <input
                          type="hidden"
                          name="lesson_id"
                          value={lesson.id}
                        />
                        <Button
                          type="submit"
                          variant="outline"
                          disabled={archiveLessonPending}
                          aria-busy={archiveLessonPending}
                        >
                          <Archive className="h-4 w-4" aria-hidden="true" />
                          Arsipkan
                        </Button>
                      </form>
                    </div>
                  </div>

                  <p className="line-clamp-3 text-sm leading-relaxed text-muted-foreground">
                    {lesson.content}
                  </p>

                  <div className="flex flex-wrap items-center gap-1.5">
                    <span className="text-xs font-medium text-muted-foreground">
                      Pemetaan konteks:
                    </span>
                    {lesson.context_mappings.length === 0 ? (
                      <span className="text-xs text-muted-foreground">
                        Belum dipetakan
                      </span>
                    ) : (
                      lesson.context_mappings.map((m) => (
                        <Badge
                          key={`${m.context_type}:${m.context_key}`}
                          variant="secondary"
                        >
                          {m.context_type}:{m.context_key}
                        </Badge>
                      ))
                    )}
                  </div>
                </article>
              );
            })}
          </div>
        ) : null}
      </section>
    </main>
  );
}
