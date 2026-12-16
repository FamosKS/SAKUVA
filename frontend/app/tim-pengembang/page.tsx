import type { Metadata } from "next";
import Link from "next/link";
import { GraduationCap } from "lucide-react";

import { SakuvaLogo } from "@/components/brand/sakuva-logo";
import { TeamBackButton } from "@/components/team/team-back-button";
import { SAKUVA_TEAM_MEMBERS, SAKUVA_TEAM_PAGE } from "@/lib/team";

export const metadata: Metadata = {
  title: "Tim Pengembang — SAKUVA",
  description: SAKUVA_TEAM_PAGE.description,
};

type SearchParams = Promise<Record<string, string | string[] | undefined>>;

export default async function TimPengembangPage({
  searchParams,
}: {
  searchParams?: SearchParams;
}) {
  const resolvedParams = searchParams ? await searchParams : {};
  const fromParam =
    typeof resolvedParams.from === "string" ? resolvedParams.from : undefined;
  const isFromSettings = fromParam === "settings";
  const fallbackHref = isFromSettings ? "/settings" : "/";
  const backLabel = isFromSettings
    ? "Kembali ke Pengaturan"
    : "Kembali";

  return (
    <div className="flex min-h-dvh flex-col bg-background text-foreground">
      <a
        href="#tim-pengembang-utama"
        className="sr-only focus:not-sr-only focus:fixed focus:left-4 focus:top-4 focus:z-50 focus:inline-flex focus:min-h-11 focus:items-center focus:rounded-xl focus:bg-primary focus:px-4 focus:py-2 focus:text-[15px] focus:font-semibold focus:text-primary-foreground focus:outline-none focus:ring-2 focus:ring-ring focus:ring-offset-2"
      >
        Lewati ke konten utama
      </a>

      <header className="sticky top-0 z-40 border-b border-border-strong/70 bg-card/95 backdrop-blur-xs">
        <div className="mx-auto flex min-h-18 w-full max-w-5xl items-center justify-between gap-4 px-4 py-2.5 sm:px-6 lg:px-8">
          <Link
            href="/"
            className="inline-flex min-h-11 shrink-0 items-center rounded-lg pr-2 no-underline focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
            aria-label="SAKUVA Beranda"
          >
            <SakuvaLogo size="md" />
          </Link>

          <div className="flex items-center gap-2.5">
            <TeamBackButton fallbackHref={fallbackHref} label={backLabel} />
            <Link
              href={isFromSettings ? "/dashboard" : "/login"}
              className="hidden min-h-11 items-center justify-center rounded-xl bg-primary px-4 py-2 text-[15px] font-semibold text-primary-foreground no-underline transition-colors duration-150 ease-out hover:bg-primary-hover focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2 sm:inline-flex"
            >
              {isFromSettings ? "Ke Dashboard" : "Masuk"}
            </Link>
          </div>
        </div>
      </header>

      <main
        id="tim-pengembang-utama"
        className="mx-auto flex w-full max-w-5xl flex-1 flex-col gap-8 px-4 py-10 sm:px-6 sm:py-14 lg:px-8"
      >
        {/* Page Header Banner — SAKUVA Deep Forest Identity */}
        <section
          aria-labelledby="tim-pengembang-heading"
          className="rounded-3xl border border-primary bg-surface-inverse p-7 text-surface-inverse-foreground shadow-[var(--shadow-sakuva-md)] sm:p-9"
        >
          <p className="text-xs font-bold uppercase tracking-wider text-sakuva-mint">
            {SAKUVA_TEAM_PAGE.eyebrow}
          </p>
          <h1
            id="tim-pengembang-heading"
            className="mt-2 text-[2rem] font-bold leading-[1.16] tracking-tight text-white sm:text-[2.5rem]"
          >
            {SAKUVA_TEAM_PAGE.title}
          </h1>
          <p className="mt-3 max-w-2xl text-base leading-relaxed text-white/85 sm:text-lg">
            {SAKUVA_TEAM_PAGE.description}
          </p>
          <div className="mt-6 flex flex-wrap items-center gap-3 border-t border-white/15 pt-4 text-sm text-white/80">
            <span className="inline-flex items-center gap-2 rounded-full bg-white/10 px-3.5 py-1 font-semibold text-sakuva-mint">
              <GraduationCap className="h-4 w-4" aria-hidden="true" />
              Program Studi Informatika
            </span>
            <span className="sakuva-number text-white/75">
              {SAKUVA_TEAM_MEMBERS.length} Anggota Tim
            </span>
          </div>
        </section>

        {/* Responsive Team Member Profile Cards */}
        <section aria-label="Daftar anggota tim pengembang SAKUVA">
          <div className="grid gap-6 md:grid-cols-2">
            {SAKUVA_TEAM_MEMBERS.map((member) => (
              <article
                key={member.nim}
                data-testid={`team-member-card-${member.nim}`}
                className="flex flex-col justify-between gap-5 rounded-2xl border border-border-strong/75 border-t-[3px] border-t-primary bg-card p-6 shadow-[var(--shadow-sakuva-sm)] sm:p-7"
              >
                <div className="flex flex-col gap-5">
                  <div className="flex items-start gap-4">
                    <div
                      className="flex h-14 w-14 shrink-0 items-center justify-center rounded-2xl bg-surface-inverse text-sakuva-mint"
                      aria-hidden="true"
                    >
                      <GraduationCap className="h-7 w-7" />
                    </div>
                    <div className="min-w-0 flex-1">
                      <span className="inline-flex items-center rounded-full bg-secondary px-2.5 py-0.5 text-xs font-semibold text-secondary-foreground">
                        {member.role}
                      </span>
                      <h2 className="mt-1.5 text-xl font-bold leading-snug tracking-tight text-foreground">
                        {member.fullName}
                      </h2>
                      <div className="mt-1.5 flex flex-wrap items-center gap-x-3 gap-y-1 text-sm text-muted-foreground">
                        <span className="sakuva-number font-semibold text-primary">
                          NIM {member.nim}
                        </span>
                        <span aria-hidden="true">•</span>
                        <span>Program Studi {member.studyProgram}</span>
                      </div>
                    </div>
                  </div>

                  <div className="border-t border-border pt-4">
                    <h3 className="text-xs font-bold uppercase tracking-wider text-primary">
                      Kontribusi Pengembangan
                    </h3>
                    <p className="mt-2 text-[15px] leading-relaxed text-foreground/85">
                      {member.contribution}
                    </p>
                  </div>
                </div>
              </article>
            ))}
          </div>
        </section>

        <div className="flex flex-wrap items-center justify-between gap-3 border-t border-border pt-6 text-sm text-muted-foreground">
          <p>
            SAKUVA — &ldquo;Uangmu, Lebih Terarah.&rdquo; Alat edukasi dan
            pencatatan keuangan pribadi untuk pelajar dan mahasiswa.
          </p>
          <Link
            href={fallbackHref}
            className="inline-flex min-h-11 items-center font-semibold text-primary underline decoration-primary/40 underline-offset-4 hover:text-primary-hover hover:decoration-primary"
          >
            {isFromSettings ? "Kembali ke Pengaturan" : "Kembali ke Beranda"}
          </Link>
        </div>
      </main>
    </div>
  );
}
