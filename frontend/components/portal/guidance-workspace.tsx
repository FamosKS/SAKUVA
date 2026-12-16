"use client";

import { useActionState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  BookOpen,
  CheckCircle2,
  Compass,
  Eye,
  Layers,
  RefreshCw,
  X,
} from "lucide-react";

import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Label } from "@/components/ui/label";
import { Select } from "@/components/ui/select";
import type { PortalActionResult } from "@/lib/portal/actions-core";
import {
  buildGuidanceHref,
  formatGuidanceTimestamp,
  getCompletionStatusMeta,
  getContextMeta,
  resolveActionTarget,
  summarizeLearningProgress,
} from "@/lib/portal/guidance-view";
import type {
  ContextualGuidanceItem,
  LearningCompletionStatus,
  LearningModule,
  LearningProgress,
  LessonDetail,
  ModuleLesson,
  Period,
} from "@/schemas/financial";

type GuidanceWorkspaceProps = {
  periods: Period[];
  selectedPeriod: Period | null;
  contextualGuidance: ContextualGuidanceItem[];
  modules: LearningModule[];
  moduleLessonsByModuleId?: Record<string, ModuleLesson[]>;
  progress: LearningProgress[];
  selectedLesson: LessonDetail | null;
  lessonNotFound: boolean;
  loadError: string | null;
  recordProgressAction: (
    prevState: PortalActionResult<LearningProgress> | null,
    formData: FormData,
  ) => Promise<PortalActionResult<LearningProgress>>;
};

function mergeProgressWithLatest(
  initialProgress: LearningProgress[],
  latest: LearningProgress | undefined,
): LearningProgress[] {
  if (!latest) {
    return initialProgress;
  }
  const filtered = initialProgress.filter(
    (entry) => entry.lesson_id !== latest.lesson_id,
  );
  return [latest, ...filtered];
}

export function GuidanceWorkspace({
  periods,
  selectedPeriod,
  contextualGuidance,
  modules,
  moduleLessonsByModuleId = {},
  progress,
  selectedLesson,
  lessonNotFound,
  loadError,
  recordProgressAction,
}: GuidanceWorkspaceProps) {
  const [progressState, progressFormAction, progressPending] = useActionState(
    recordProgressAction,
    null,
  );

  const effectiveProgress = mergeProgressWithLatest(
    progress,
    progressState && progressState.ok ? progressState.data : undefined,
  );
  const { completedCount, readCount, statusByLessonId } =
    summarizeLearningProgress(effectiveProgress);

  const moduleTitleById = new Map(modules.map((mod) => [mod.id, mod.title]));
  const reloadHref = buildGuidanceHref({
    periodId: selectedPeriod?.id ?? null,
    lessonId: selectedLesson?.id ?? null,
  });

  function resolveLessonStatus(
    lessonId: string,
    fallback: LearningCompletionStatus | null = null,
  ): LearningCompletionStatus | null {
    return statusByLessonId.get(lessonId) ?? fallback;
  }

  return (
    <main className="flex flex-col gap-6">
      <div className="flex flex-wrap items-start justify-between gap-4 border-b border-border pb-4">
        <div className="flex max-w-2xl flex-col gap-1">
          <div className="flex flex-wrap items-center gap-2">
            <h1 className="text-2xl font-bold tracking-tight text-sakuva-dark">
              Panduan Saku
            </h1>
            <Badge variant="secondary">Panduan Finansial Kontekstual</Badge>
          </div>
          <p className="text-sm leading-relaxed text-muted-foreground">
            Pelajari langkah praktis pengelolaan uang saku yang disesuaikan
            dengan hasil Ritme Saku dan Prediksi Saku milikmu. Konten ini
            bersifat edukatif untuk refleksi mandiri, bukan nasihat keuangan
            profesional.
          </p>
        </div>

        {periods.length > 0 && selectedPeriod ? (
          <form method="get" className="flex flex-wrap items-end gap-2">
            <div className="flex min-w-0 flex-col gap-1">
              <Label htmlFor="guidance-period-select">Periode Acuan</Label>
              <Select
                id="guidance-period-select"
                name="period_id"
                defaultValue={selectedPeriod.id}
                className="min-w-52 max-w-full"
              >
                {periods.map((period) => (
                  <option key={period.id} value={period.id}>
                    {period.name} ({period.status})
                  </option>
                ))}
              </Select>
            </div>
            <Button type="submit" variant="outline">
              Tampilkan
            </Button>
          </form>
        ) : null}
      </div>

      <dl className="grid grid-cols-1 gap-3 rounded-xl border border-border bg-card p-4 sm:grid-cols-3">
        <div className="flex flex-col gap-0.5 rounded-lg bg-muted/40 p-3">
          <dt className="text-xs font-medium text-muted-foreground">
            Panduan Relevan Saat Ini
          </dt>
          <dd className="text-xl font-bold tabular-nums text-sakuva-forest">
            {contextualGuidance.length} panduan
          </dd>
        </div>
        <div className="flex flex-col gap-0.5 rounded-lg bg-muted/40 p-3">
          <dt className="text-xs font-medium text-muted-foreground">
            Sudah Dibaca
          </dt>
          <dd className="text-xl font-bold tabular-nums text-sakuva-dark">
            {readCount} panduan
          </dd>
        </div>
        <div className="flex flex-col gap-0.5 rounded-lg bg-muted/40 p-3">
          <dt className="text-xs font-medium text-muted-foreground">
            Selesai Dipelajari
          </dt>
          <dd className="text-xl font-bold tabular-nums text-sakuva-dark">
            {completedCount} panduan
          </dd>
        </div>
      </dl>

      {progressState ? (
        <Alert variant={progressState.ok ? "info" : "destructive"}>
          <AlertTitle>
            {progressState.ok
              ? "Progres Panduan Tersimpan"
              : "Progres Belum Berhasil Disimpan"}
          </AlertTitle>
          <AlertDescription>
            {progressState.ok ? progressState.message : progressState.error}
          </AlertDescription>
        </Alert>
      ) : null}

      {loadError ? (
        <Alert variant="destructive">
          <AlertTitle>Gagal Memuat Panduan Saku</AlertTitle>
          <AlertDescription className="flex flex-wrap items-center justify-between gap-3">
            <span>{loadError}</span>
            <Link
              href={reloadHref}
              prefetch={false}
              className="inline-flex min-h-11 items-center gap-1.5 rounded-lg border border-destructive/40 bg-card px-3 py-2 text-xs font-semibold text-destructive no-underline hover:bg-destructive/10"
            >
              <RefreshCw className="h-3.5 w-3.5" aria-hidden="true" />
              Muat Ulang
            </Link>
          </AlertDescription>
        </Alert>
      ) : null}

      {lessonNotFound ? (
        <Alert variant="warning">
          <AlertTitle>Panduan Tidak Ditemukan</AlertTitle>
          <AlertDescription>
            Panduan yang kamu buka belum dipublikasikan atau sudah tidak
            tersedia. Kamu tetap dapat memilih panduan aktif lainnya di bawah
            ini.
          </AlertDescription>
        </Alert>
      ) : null}

      {selectedLesson ? (
        <section
          aria-labelledby="selected-lesson-heading"
          className="flex flex-col gap-4 rounded-xl border-2 border-sakuva-forest/30 bg-sakuva-mint/5 p-5"
        >
          {(() => {
            const lessonStatus = resolveLessonStatus(selectedLesson.id);
            const statusMeta = getCompletionStatusMeta(lessonStatus);
            const actionLink = resolveActionTarget(
              selectedLesson.action_target,
              selectedPeriod?.id ?? null,
            );
            const moduleTitle = moduleTitleById.get(selectedLesson.module_id);
            const closeHref = buildGuidanceHref({
              periodId: selectedPeriod?.id ?? null,
            });

            return (
              <>
                <div className="flex flex-wrap items-start justify-between gap-3 border-b border-border pb-3">
                  <div className="flex flex-col gap-1.5">
                    <div className="flex flex-wrap items-center gap-2">
                      <Badge variant="default">Detail Panduan</Badge>
                      <Badge variant={statusMeta.variant}>
                        {statusMeta.label}
                      </Badge>
                      {moduleTitle ? (
                        <Badge variant="outline">{moduleTitle}</Badge>
                      ) : null}
                    </div>
                    <h2
                      id="selected-lesson-heading"
                      className="text-xl font-bold text-sakuva-dark"
                    >
                      {selectedLesson.title}
                    </h2>
                  </div>
                  <Link
                    href={closeHref}
                    prefetch={false}
                    className="inline-flex min-h-11 items-center gap-1.5 rounded-lg border border-border bg-card px-3 py-2 text-xs font-semibold text-sakuva-dark no-underline hover:bg-muted"
                  >
                    <X className="h-4 w-4" aria-hidden="true" />
                    Tutup Detail
                  </Link>
                </div>

                {selectedLesson.context_mappings.length > 0 ? (
                  <div className="flex flex-wrap items-center gap-2">
                    <span className="text-xs font-medium text-muted-foreground">
                      Konteks terkait:
                    </span>
                    {selectedLesson.context_mappings.map((mapping) => {
                      const ctxMeta = getContextMeta(
                        mapping.context_type,
                        mapping.context_key,
                      );
                      return (
                        <Badge
                          key={`${mapping.context_type}:${mapping.context_key}`}
                          variant={ctxMeta.variant}
                        >
                          {ctxMeta.sourceLabel} · {ctxMeta.label}
                        </Badge>
                      );
                    })}
                  </div>
                ) : null}

                <div className="whitespace-pre-line rounded-lg border border-border bg-card p-5 text-sm leading-7 text-foreground">
                  <div className="max-w-prose">{selectedLesson.content}</div>
                </div>

                <div className="flex flex-wrap items-center justify-between gap-3 border-t border-border pt-3">
                  <div className="flex flex-wrap items-center gap-2">
                    {lessonStatus !== "read" && lessonStatus !== "completed" ? (
                      <form action={progressFormAction}>
                        <input
                          type="hidden"
                          name="lesson_id"
                          value={selectedLesson.id}
                        />
                        <input
                          type="hidden"
                          name="completion_status"
                          value="read"
                        />
                        <Button
                          type="submit"
                          variant="outline"
                          disabled={progressPending}
                          aria-busy={progressPending}
                        >
                          <Eye className="h-4 w-4" aria-hidden="true" />
                          {progressPending ? "Menyimpan..." : "Tandai Dibaca"}
                        </Button>
                      </form>
                    ) : null}

                    {lessonStatus !== "completed" ? (
                      <form action={progressFormAction}>
                        <input
                          type="hidden"
                          name="lesson_id"
                          value={selectedLesson.id}
                        />
                        <input
                          type="hidden"
                          name="completion_status"
                          value="completed"
                        />
                        <Button
                          type="submit"
                          disabled={progressPending}
                          aria-busy={progressPending}
                        >
                          <CheckCircle2 className="h-4 w-4" aria-hidden="true" />
                          {progressPending ? "Menyimpan..." : "Tandai Selesai"}
                        </Button>
                      </form>
                    ) : (
                      <span className="inline-flex min-h-11 items-center gap-1.5 rounded-lg bg-sakuva-mint/15 px-3 py-2 text-xs font-semibold text-sakuva-forest">
                        <CheckCircle2 className="h-4 w-4" aria-hidden="true" />
                        Selesai dipelajari
                      </span>
                    )}
                  </div>

                  {actionLink ? (
                    <Link
                      href={actionLink.href}
                      prefetch={false}
                      className="inline-flex min-h-11 items-center gap-1.5 rounded-lg bg-sakuva-forest px-4 py-2 text-sm font-semibold text-white no-underline hover:bg-sakuva-forest/90"
                    >
                      {actionLink.label}
                      <ArrowRight className="h-4 w-4" aria-hidden="true" />
                    </Link>
                  ) : null}
                </div>
              </>
            );
          })()}
        </section>
      ) : null}

      <section
        aria-labelledby="contextual-guidance-heading"
        className="flex flex-col gap-4"
      >
        <div className="flex flex-wrap items-center justify-between gap-2">
          <div className="flex items-center gap-2">
            <Compass
              className="h-5 w-5 text-sakuva-forest"
              aria-hidden="true"
            />
            <h2
              id="contextual-guidance-heading"
              className="text-lg font-semibold text-sakuva-dark"
            >
              Panduan yang Relevan untuk Kondisimu
            </h2>
            <Badge
              variant={contextualGuidance.length > 0 ? "accent" : "secondary"}
            >
              {contextualGuidance.length} cocok
            </Badge>
          </div>
          {selectedPeriod ? (
            <p className="text-xs text-muted-foreground">
              Periode acuan: {selectedPeriod.name}
            </p>
          ) : null}
        </div>

        {contextualGuidance.length === 0 && !loadError ? (
          <div className="rounded-xl border border-border bg-muted/40 p-6">
            <h3 className="text-base font-semibold text-sakuva-dark">
              Belum ada panduan kontekstual yang perlu perhatian khusus
            </h3>
            <p className="mt-1 text-sm leading-relaxed text-muted-foreground">
              Panduan kontekstual muncul otomatis ketika Ritme Saku menemukan
              pola pengeluaran aktif atau Prediksi Saku mendeteksi kualitas data
              yang perlu dilengkapi. Kamu tetap bisa menjalankan analisis di{" "}
              <Link href="/insights" prefetch={false} className="font-semibold underline">
                Ritme Saku
              </Link>{" "}
              atau{" "}
              <Link href="/forecast" prefetch={false} className="font-semibold underline">
                Prediksi Saku
              </Link>
              , serta menjelajahi modul panduan di bawah ini.
            </p>
          </div>
        ) : null}

        {contextualGuidance.length > 0 ? (
          <div className="flex flex-col gap-4">
            {contextualGuidance.map((item) => {
              const ctxMeta = getContextMeta(
                item.matched_context.context_type,
                item.matched_context.context_key,
              );
              const effectiveStatus = resolveLessonStatus(
                item.lesson_id,
                item.completion_status,
              );
              const statusMeta = getCompletionStatusMeta(effectiveStatus);
              const actionLink = resolveActionTarget(
                item.action_target,
                selectedPeriod?.id ?? null,
              );
              const detailHref = buildGuidanceHref({
                periodId: selectedPeriod?.id ?? null,
                lessonId: item.lesson_id,
              });

              return (
                <article
                  key={item.lesson_id}
                  className="flex flex-col gap-3 rounded-xl border border-border bg-card p-5 shadow-xs"
                >
                  <div className="flex flex-wrap items-start justify-between gap-2">
                    <div className="flex flex-wrap items-center gap-2">
                      <Badge variant={ctxMeta.variant}>
                        {ctxMeta.sourceLabel} · {ctxMeta.label}
                      </Badge>
                      <Badge variant={statusMeta.variant}>
                        {statusMeta.label}
                      </Badge>
                    </div>
                  </div>

                  <div className="flex flex-col gap-1">
                    <h3 className="text-lg font-semibold text-sakuva-dark">
                      {item.title}
                    </h3>
                    <p className="text-xs font-medium text-sakuva-forest">
                      Alasan tampil: {item.matched_context.reason}
                    </p>
                    <p className="text-sm leading-relaxed text-muted-foreground">
                      {item.summary}
                    </p>
                  </div>

                  <div className="flex flex-wrap items-center gap-2 border-t border-border pt-3">
                    <Link
                      href={detailHref}
                      prefetch={false}
                      className="inline-flex min-h-11 items-center gap-1.5 rounded-lg border border-sakuva-forest/40 bg-card px-3.5 py-2 text-sm font-semibold text-sakuva-forest no-underline hover:bg-sakuva-mint/10"
                    >
                      <BookOpen className="h-4 w-4" aria-hidden="true" />
                      Baca Panduan
                    </Link>

                    {actionLink ? (
                      <Link
                        href={actionLink.href}
                        prefetch={false}
                        className="inline-flex min-h-11 items-center gap-1.5 rounded-lg border border-border bg-muted/40 px-3.5 py-2 text-sm font-semibold text-sakuva-dark no-underline hover:bg-muted"
                      >
                        {actionLink.label}
                        <ArrowRight className="h-4 w-4" aria-hidden="true" />
                      </Link>
                    ) : null}

                    {effectiveStatus !== "completed" ? (
                      <>
                        {effectiveStatus !== "read" ? (
                          <form action={progressFormAction}>
                            <input
                              type="hidden"
                              name="lesson_id"
                              value={item.lesson_id}
                            />
                            <input
                              type="hidden"
                              name="completion_status"
                              value="read"
                            />
                            <Button
                              type="submit"
                              variant="outline"
                              disabled={progressPending}
                              aria-busy={progressPending}
                            >
                              <Eye className="h-4 w-4" aria-hidden="true" />
                              Tandai Dibaca
                            </Button>
                          </form>
                        ) : null}
                        <form action={progressFormAction}>
                          <input
                            type="hidden"
                            name="lesson_id"
                            value={item.lesson_id}
                          />
                          <input
                            type="hidden"
                            name="completion_status"
                            value="completed"
                          />
                          <Button
                            type="submit"
                            variant="secondary"
                            disabled={progressPending}
                            aria-busy={progressPending}
                          >
                            <CheckCircle2
                              className="h-4 w-4"
                              aria-hidden="true"
                            />
                            Tandai Selesai
                          </Button>
                        </form>
                      </>
                    ) : null}
                  </div>
                </article>
              );
            })}
          </div>
        ) : null}
      </section>

      <section
        aria-labelledby="published-modules-heading"
        className="flex flex-col gap-3 border-t border-border pt-5"
      >
        <div className="flex items-center gap-2">
          <Layers className="h-5 w-5 text-sakuva-forest" aria-hidden="true" />
          <h2
            id="published-modules-heading"
            className="text-base font-semibold text-sakuva-dark"
          >
            Katalog Modul Panduan Terpublikasi
          </h2>
          <Badge variant="outline">{modules.length}</Badge>
        </div>

        {modules.length === 0 && !loadError ? (
          <p className="rounded-xl border border-border bg-muted/40 p-4 text-sm text-muted-foreground">
            Belum ada modul panduan terpublikasi yang tersedia saat ini.
          </p>
        ) : null}

        {modules.length > 0 ? (
          <div className="grid grid-cols-1 gap-3 md:grid-cols-2">
            {modules.map((mod) => {
              const moduleLessons = moduleLessonsByModuleId[mod.id] ?? [];
              return (
                <article
                  key={mod.id}
                  className="flex flex-col gap-3 rounded-xl border border-border bg-card p-4"
                >
                  <div className="flex items-center justify-between gap-2">
                    <h3 className="text-base font-semibold text-sakuva-dark">
                      {mod.title}
                    </h3>
                    <Badge variant="secondary">Terpublikasi</Badge>
                  </div>
                  <p className="text-sm leading-relaxed text-muted-foreground">
                    {mod.description ??
                      "Panduan ringkas pengelolaan keuangan pribadi untuk pelajar."}
                  </p>
                  <p className="text-xs text-muted-foreground">
                    Diperbarui {formatGuidanceTimestamp(mod.created_at)}
                  </p>
                  {moduleLessons.length > 0 ? (
                    <ul className="flex flex-col gap-2 border-t border-border pt-3">
                      {moduleLessons.map((lesson) => {
                        const effectiveStatus = resolveLessonStatus(
                          lesson.id,
                          lesson.completion_status,
                        );
                        const statusMeta =
                          getCompletionStatusMeta(effectiveStatus);
                        const lessonHref = buildGuidanceHref({
                          periodId: selectedPeriod?.id ?? null,
                          lessonId: lesson.id,
                        });
                        return (
                          <li
                            key={lesson.id}
                            className="flex flex-wrap items-center justify-between gap-2 rounded-lg bg-muted/40 px-3 py-2"
                          >
                            <div className="flex min-w-0 flex-wrap items-center gap-2">
                              <span className="text-sm font-medium text-sakuva-dark">
                                {lesson.sequence_number}. {lesson.title}
                              </span>
                              <Badge variant={statusMeta.variant}>
                                {statusMeta.label}
                              </Badge>
                            </div>
                            <Link
                              href={lessonHref}
                              prefetch={false}
                              className="inline-flex min-h-11 items-center gap-1 rounded-lg border border-sakuva-forest/40 bg-card px-3 py-1.5 text-xs font-semibold text-sakuva-forest no-underline hover:bg-sakuva-mint/10"
                            >
                              <BookOpen
                                className="h-3.5 w-3.5"
                                aria-hidden="true"
                              />
                              Baca
                            </Link>
                          </li>
                        );
                      })}
                    </ul>
                  ) : null}
                </article>
              );
            })}
          </div>
        ) : null}
      </section>
    </main>
  );
}
