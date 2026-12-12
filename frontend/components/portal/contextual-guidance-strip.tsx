"use client";

import Link from "next/link";
import { ArrowRight, BookOpen } from "lucide-react";

import { Badge } from "@/components/ui/badge";
import {
  buildGuidanceHref,
  getContextMeta,
} from "@/lib/portal/guidance-view";
import type { ContextualGuidanceItem } from "@/schemas/financial";

type ContextualGuidanceStripProps = {
  items: ContextualGuidanceItem[];
  periodId: string | null;
  heading: string;
  emptyPrompt: string;
};

export function ContextualGuidanceStrip({
  items,
  periodId,
  heading,
  emptyPrompt,
}: ContextualGuidanceStripProps) {
  const hubHref = buildGuidanceHref({ periodId });
  const visibleItems = items.slice(0, 2);

  return (
    <section
      aria-label={heading}
      className="flex flex-col gap-3 rounded-xl border border-sakuva-forest/20 bg-sakuva-mint/5 p-4"
    >
      <div className="flex flex-wrap items-center justify-between gap-2">
        <div className="flex min-w-0 flex-wrap items-center gap-2">
          <BookOpen
            className="h-4 w-4 shrink-0 text-sakuva-forest"
            aria-hidden="true"
          />
          <h2 className="text-sm font-semibold text-sakuva-dark">{heading}</h2>
          {items.length > 0 ? (
            <Badge variant="secondary" className="shrink-0">
              {items.length} relevan
            </Badge>
          ) : null}
        </div>
        <Link
          href={hubHref}
          prefetch={false}
          className="inline-flex min-h-11 shrink-0 items-center gap-1.5 rounded-lg border border-sakuva-forest/30 bg-card px-3 py-2 text-xs font-semibold text-sakuva-forest no-underline transition-colors hover:bg-sakuva-mint/15"
        >
          Buka Panduan Saku
          <ArrowRight className="h-3.5 w-3.5" aria-hidden="true" />
        </Link>
      </div>

      {visibleItems.length > 0 ? (
        <div className="grid grid-cols-1 gap-3 md:grid-cols-2">
          {visibleItems.map((item) => {
            const ctxMeta = getContextMeta(
              item.matched_context.context_type,
              item.matched_context.context_key,
            );
            const lessonHref = buildGuidanceHref({
              periodId,
              lessonId: item.lesson_id,
            });
            return (
              <div
                key={item.lesson_id}
                className="flex min-w-0 flex-col justify-between gap-2 rounded-lg border border-border/80 bg-card p-3.5"
              >
                <div className="flex min-w-0 flex-col gap-1.5">
                  <div className="flex flex-wrap items-center gap-1.5">
                    <Badge variant={ctxMeta.variant} className="shrink-0">
                      {ctxMeta.label}
                    </Badge>
                  </div>
                  <p className="text-sm font-semibold leading-snug text-sakuva-dark">
                    {item.title}
                  </p>
                  <p className="text-xs leading-relaxed text-muted-foreground">
                    {item.matched_context.reason}
                  </p>
                </div>
                <Link
                  href={lessonHref}
                  prefetch={false}
                  className="inline-flex min-h-11 items-center gap-1 text-xs font-semibold text-sakuva-forest underline underline-offset-4 hover:text-sakuva-dark"
                >
                  Baca panduan ini
                  <ArrowRight className="h-3.5 w-3.5" aria-hidden="true" />
                </Link>
              </div>
            );
          })}
        </div>
      ) : (
        <p className="text-xs leading-relaxed text-muted-foreground">
          {emptyPrompt}
        </p>
      )}
    </section>
  );
}
