import Image from "next/image";

import { cn } from "@/lib/utils";

type SakuvaLogoProps = {
  variant?: "light" | "dark";
  size?: "sm" | "md" | "lg";
  showWordmark?: boolean;
  subtitle?: string;
  className?: string;
};

const ICON_SIZES = {
  sm: "h-9 w-9 rounded-[10px]",
  md: "h-10 w-10 rounded-[11px]",
  lg: "h-12 w-12 rounded-xl",
} as const;

const FULL_LOGO_HEIGHTS = {
  sm: "h-9",
  md: "h-11",
  lg: "h-13",
} as const;

const WORDMARK_SIZES = {
  sm: "text-[1.0625rem]",
  md: "text-lg",
  lg: "text-xl",
} as const;

/**
 * Official SAKUVA square emblem recovered directly from
 * `assets/images/logo/sakuva_icon.png`.
 */
export function SakuvaMark({
  variant = "light",
  size = "md",
  className,
}: Pick<SakuvaLogoProps, "variant" | "size" | "className">) {
  const isDark = variant === "dark";
  return (
    <Image
      src="/brand/sakuva_icon.png"
      alt="Ikon SAKUVA"
      width={410}
      height={410}
      unoptimized
      className={cn(
        "shrink-0 object-contain",
        ICON_SIZES[size],
        isDark && "ring-1 ring-white/20",
        className,
      )}
    />
  );
}

/**
 * Official SAKUVA brand mark & lockup.
 * Uses the unmodified official horizontal lockup (`sakuva_logo.png`) on light
 * surfaces without a custom subtitle, and pairs the official icon
 * (`sakuva_icon.png`) with high-contrast typography on dark surfaces or portal
 * headers with role subtitles.
 */
export function SakuvaLogo({
  variant = "light",
  size = "md",
  showWordmark = true,
  subtitle,
  className,
}: SakuvaLogoProps) {
  const isDark = variant === "dark";

  if (!showWordmark) {
    return <SakuvaMark variant={variant} size={size} className={className} />;
  }

  if (!isDark && !subtitle) {
    return (
      <span className={cn("inline-flex shrink-0 items-center", className)}>
        <Image
          src="/brand/sakuva_logo.png"
          alt="SAKUVA — Uangmu, Lebih Terarah."
          width={1039}
          height={415}
          priority
          unoptimized
          className={cn(
            "w-auto shrink-0 object-contain",
            FULL_LOGO_HEIGHTS[size],
          )}
        />
      </span>
    );
  }

  return (
    <span className={cn("inline-flex shrink-0 items-center gap-3", className)}>
      <SakuvaMark variant={variant} size={size} />
      <span className="flex flex-col leading-tight">
        <span
          className={cn(
            "font-bold tracking-[-0.02em]",
            WORDMARK_SIZES[size],
            isDark ? "text-white" : "text-primary",
          )}
        >
          SAKUVA
        </span>
        {subtitle ? (
          <span
            className={cn(
              "text-xs font-medium",
              isDark ? "text-sakuva-mint" : "text-muted-foreground",
            )}
          >
            {subtitle}
          </span>
        ) : null}
      </span>
    </span>
  );
}
