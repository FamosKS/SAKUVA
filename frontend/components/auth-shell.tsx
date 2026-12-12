import Link from "next/link";
import type { ReactNode } from "react";

import { SakuvaLogo } from "./brand/sakuva-logo";

type AuthShellProps = {
  title: string;
  subtitle?: string;
  children: ReactNode;
};

const DEFAULT_SUBTITLE =
  "Uangmu, Lebih Terarah. Kelola uang saku, pantau anggaran, dan pahami pola pengeluaranmu dengan tenang.";

export function AuthShell({
  title,
  subtitle = DEFAULT_SUBTITLE,
  children,
}: AuthShellProps) {
  return (
    <div className="flex min-h-dvh flex-col items-center justify-center bg-background px-4 py-8 sm:py-12">
      <main className="auth-shell-main my-0 flex flex-col gap-6 overflow-hidden border-border-strong/75 pt-0 shadow-[var(--shadow-sakuva-md)]">
        <div
          className="-mx-6 h-1.5 bg-primary sm:-mx-8"
          aria-hidden="true"
        />
        <div className="flex flex-col gap-4 pt-2">
          <Link
            href="/"
            className="inline-flex min-h-11 w-fit items-center rounded-lg pr-2 no-underline focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
            aria-label="Kembali ke beranda SAKUVA"
          >
            <SakuvaLogo size="md" />
          </Link>
          <div className="flex flex-col gap-1.5">
            <h1 className="text-[1.875rem] font-bold leading-[1.2] tracking-tight text-foreground sm:text-[2.125rem]">
              {title}
            </h1>
            <p className="text-[15px] leading-relaxed text-muted-foreground sm:text-base">
              {subtitle}
            </p>
          </div>
        </div>
        {children}
      </main>
    </div>
  );
}
