import type { ComponentProps } from "react";

import { cn } from "@/lib/utils";

export type InputProps = ComponentProps<"input">;

export function Input({ className, type = "text", ...props }: InputProps) {
  return (
    <input
      type={type}
      className={cn(
        "flex min-h-12 w-full rounded-xl border border-input bg-card px-3.5 py-2.5 text-base text-foreground transition-colors duration-150 ease-out placeholder:text-muted-foreground hover:border-primary focus-visible:border-ring focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2 aria-invalid:border-destructive aria-invalid:focus-visible:ring-destructive read-only:bg-surface-muted read-only:text-foreground disabled:cursor-not-allowed disabled:border-border disabled:bg-muted disabled:opacity-60",
        className,
      )}
      {...props}
    />
  );
}
