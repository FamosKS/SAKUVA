"use client";

import { useCallback, useEffect, useId, useRef, useState } from "react";
import { LogOut } from "lucide-react";

import type { LogoutActionResult } from "../app/logout/actions";

export type LogoutConfirmButtonProps = {
  logoutAction: () => Promise<LogoutActionResult | void>;
  variant?: "header" | "sidebar" | "inverse";
  className?: string;
};

function isNextRedirectError(error: unknown): boolean {
  if (typeof error !== "object" || error === null) {
    return false;
  }
  const digest = (error as { digest?: unknown }).digest;
  return typeof digest === "string" && digest.startsWith("NEXT_REDIRECT");
}

export function LogoutConfirmButton({
  logoutAction,
  variant = "header",
  className,
}: LogoutConfirmButtonProps) {
  const [open, setOpen] = useState(false);
  const [isSubmitting, setIsSubmitting] = useState(false);
  const [errorMessage, setErrorMessage] = useState<string | null>(null);
  const submittingRef = useRef(false);
  const triggerRef = useRef<HTMLButtonElement>(null);
  const cancelRef = useRef<HTMLButtonElement>(null);
  const titleId = useId();
  const descriptionId = useId();

  const handleClose = useCallback(() => {
    if (submittingRef.current) {
      return;
    }
    setOpen(false);
    setErrorMessage(null);
    triggerRef.current?.focus();
  }, []);

  useEffect(() => {
    if (!open) {
      return;
    }
    cancelRef.current?.focus();

    function handleKeyDown(event: KeyboardEvent) {
      if (event.key === "Escape") {
        event.preventDefault();
        handleClose();
      }
    }

    window.addEventListener("keydown", handleKeyDown);
    return () => window.removeEventListener("keydown", handleKeyDown);
  }, [open, handleClose]);

  const handleConfirm = useCallback(async () => {
    if (submittingRef.current) {
      return;
    }
    submittingRef.current = true;
    setIsSubmitting(true);
    setErrorMessage(null);

    try {
      const result = await logoutAction();
      if (result && result.ok === false) {
        setErrorMessage(result.error || "Logout gagal. Silakan coba lagi.");
        submittingRef.current = false;
        setIsSubmitting(false);
        return;
      }
      submittingRef.current = false;
      setIsSubmitting(false);
      setOpen(false);
    } catch (caught) {
      if (isNextRedirectError(caught)) {
        throw caught;
      }
      setErrorMessage("Gagal keluar dari akun. Periksa koneksi lalu coba lagi.");
      submittingRef.current = false;
      setIsSubmitting(false);
    }
  }, [logoutAction]);

  const triggerClassName =
    variant === "inverse"
      ? "inline-flex min-h-11 shrink-0 items-center justify-center gap-2 rounded-xl border border-white/25 bg-white/10 px-3.5 py-2 text-[15px] font-semibold text-white transition-colors duration-150 ease-out hover:bg-white/20 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-sakuva-mint focus-visible:ring-offset-2 focus-visible:ring-offset-surface-inverse"
      : variant === "sidebar"
        ? "inline-flex min-h-11 w-full items-center justify-center gap-2 rounded-xl border border-border-strong/80 bg-background px-4 py-2 text-[15px] font-semibold text-foreground transition-colors duration-150 ease-out hover:border-destructive/50 hover:bg-danger-soft hover:text-danger-soft-foreground focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
        : "inline-flex min-h-11 shrink-0 items-center justify-center gap-2 rounded-xl border border-input bg-card px-4 py-2 text-[15px] font-semibold text-foreground transition-colors duration-150 ease-out hover:border-primary hover:bg-muted focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2";

  return (
    <>
      <button
        ref={triggerRef}
        type="button"
        onClick={() => {
          setErrorMessage(null);
          setOpen(true);
        }}
        className={className ? `${triggerClassName} ${className}` : triggerClassName}
      >
        <LogOut className="h-4 w-4 shrink-0" aria-hidden="true" />
        <span>Keluar</span>
      </button>

      {open ? (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-sakuva-dark/50 p-4 backdrop-blur-[2px]"
          onClick={(event) => {
            if (event.target === event.currentTarget) {
              handleClose();
            }
          }}
        >
          <div
            role="dialog"
            aria-modal="true"
            aria-labelledby={titleId}
            aria-describedby={descriptionId}
            className="w-full max-w-md rounded-2xl border border-border-strong/80 bg-card p-6 text-foreground shadow-[var(--shadow-sakuva-md)]"
          >
            <div className="flex items-start gap-3">
              <span
                className="inline-flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-danger-soft text-destructive"
                aria-hidden="true"
              >
                <LogOut className="h-5 w-5" />
              </span>
              <div className="flex flex-col gap-1.5">
                <h2
                  id={titleId}
                  className="text-lg font-bold leading-snug text-foreground"
                >
                  Keluar dari akun?
                </h2>
                <p
                  id={descriptionId}
                  className="text-[15px] leading-relaxed text-muted-foreground"
                >
                  Apakah kamu yakin ingin keluar dari akun SAKUVA? Kamu perlu
                  masuk kembali untuk mengakses fitur akunmu.
                </p>
              </div>
            </div>

            {errorMessage ? (
              <div
                role="alert"
                className="alert-error mt-4 text-sm font-medium"
              >
                {errorMessage}
              </div>
            ) : null}

            <div className="mt-6 flex flex-col-reverse gap-2.5 sm:flex-row sm:justify-end">
              <button
                ref={cancelRef}
                type="button"
                disabled={isSubmitting}
                onClick={handleClose}
                className="inline-flex min-h-11 items-center justify-center rounded-xl border border-input bg-card px-4 py-2 text-[15px] font-semibold text-foreground transition-colors duration-150 ease-out hover:border-primary hover:bg-muted disabled:opacity-60 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
              >
                Batal
              </button>
              <button
                type="button"
                disabled={isSubmitting}
                onClick={() => {
                  void handleConfirm();
                }}
                className="inline-flex min-h-11 items-center justify-center rounded-xl bg-destructive px-5 py-2 text-[15px] font-semibold text-destructive-foreground transition-opacity duration-150 ease-out hover:opacity-95 disabled:opacity-60 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-destructive focus-visible:ring-offset-2"
              >
                {isSubmitting ? "Keluar..." : "Ya, Keluar"}
              </button>
            </div>
          </div>
        </div>
      ) : null}
    </>
  );
}
