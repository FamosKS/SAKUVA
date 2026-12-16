"use client";

import { useEffect, useRef, useState } from "react";

import { SakuvaLogo } from "@/components/brand/sakuva-logo";

export function HeroFinancialChart() {
  const containerRef = useRef<HTMLDivElement>(null);
  const [phase, setPhase] = useState<"static" | "armed" | "visible">("static");
  const [reducedMotion, setReducedMotion] = useState(false);

  useEffect(() => {
    const prefersReduced =
      typeof window !== "undefined" &&
      typeof window.matchMedia === "function" &&
      window.matchMedia("(prefers-reduced-motion: reduce)").matches;

    if (prefersReduced) {
      // eslint-disable-next-line react-hooks/set-state-in-effect
      setReducedMotion(true);
      setPhase("static");
      return;
    }

    const node = containerRef.current;
    if (!node || typeof IntersectionObserver === "undefined") {
      setPhase("visible");
      return;
    }

    setPhase("armed");

    const observer = new IntersectionObserver(
      (entries) => {
        if (entries.some((entry) => entry.isIntersecting)) {
          observer.disconnect();
          setPhase("visible");
        }
      },
      { threshold: 0.2 },
    );

    observer.observe(node);

    return () => {
      observer.disconnect();
    };
  }, []);

  const motionState = reducedMotion ? "reduced" : phase;

  return (
    <div
      ref={containerRef}
      data-testid="hero-financial-chart"
      data-motion-state={motionState}
      data-reduced-motion={reducedMotion ? "true" : "false"}
      aria-label="Ilustrasi struktur antarmuka SAKUVA"
      className="sakuva-hero-chart overflow-hidden rounded-3xl border border-primary bg-surface-inverse p-6 text-surface-inverse-foreground shadow-[var(--shadow-sakuva-md)] sm:p-7"
    >
      <div className="flex flex-wrap items-center justify-between gap-3 border-b border-white/15 pb-4">
        <SakuvaLogo
          variant="dark"
          size="sm"
          subtitle="Pratinjau Struktur Portal"
        />
        <span className="inline-flex items-center gap-1.5 rounded-full bg-white/10 px-3 py-1 text-xs font-semibold text-sakuva-mint">
          <span
            className="h-1.5 w-1.5 rounded-full bg-sakuva-mint"
            aria-hidden="true"
          />
          Data Aktual Terpisah
        </span>
      </div>

      <div className="mt-5 flex flex-col gap-1">
        <span className="text-xs font-semibold uppercase tracking-wider text-sakuva-mint">
          Ringkasan Periode Aktif
        </span>
        <p className="text-xl font-bold leading-snug text-white sm:text-2xl">
          Saldo, Arus Kas &amp; Estimasi 7 Hari dalam Satu Pandangan
        </p>
        <p className="mt-1 text-sm leading-relaxed text-white/80">
          Garis solid menampilkan pengeluaran aktual terkonfirmasi; garis
          putus-putus menandai estimasi agar keputusanmu selalu jujur pada data.
        </p>
      </div>

      {/* Illustrative actual-vs-estimate linear chart with one-shot draw-in */}
      <div className="mt-5 rounded-2xl border border-white/15 bg-black/15 p-4">
        <div className="flex flex-wrap items-center justify-between gap-2 text-xs text-white/75">
          <span className="font-semibold text-white">
            Ilustrasi Tren Pengeluaran Harian
          </span>
          <div className="flex items-center gap-4">
            <span className="inline-flex items-center gap-1.5">
              <span
                className="inline-block h-0.5 w-4 rounded-full bg-sakuva-mint"
                aria-hidden="true"
              />
              Aktual
            </span>
            <span className="inline-flex items-center gap-1.5">
              <span
                className="inline-block h-0.5 w-4 border-t-2 border-dashed border-sakuva-amber"
                aria-hidden="true"
              />
              Estimasi
            </span>
          </div>
        </div>

        <svg
          viewBox="0 0 360 96"
          role="img"
          aria-label="Ilustrasi perbedaan garis solid data aktual dan garis putus-putus estimasi di SAKUVA"
          className="mt-3 h-24 w-full overflow-visible"
        >
          <defs>
            <linearGradient id="heroActualArea" x1="0" y1="0" x2="0" y2="1">
              <stop offset="0%" stopColor="#64D8A3" stopOpacity="0.28" />
              <stop offset="100%" stopColor="#64D8A3" stopOpacity="0" />
            </linearGradient>
            <clipPath id="heroForecastClip">
              <rect
                x="224"
                y="0"
                width="136"
                height="96"
                className="sakuva-hero-forecast-clip"
              />
            </clipPath>
          </defs>
          <line
            x1="0"
            y1="24"
            x2="360"
            y2="24"
            stroke="rgba(255,255,255,0.1)"
            strokeDasharray="3 4"
          />
          <line
            x1="0"
            y1="56"
            x2="360"
            y2="56"
            stroke="rgba(255,255,255,0.1)"
            strokeDasharray="3 4"
          />
          <line
            x1="0"
            y1="88"
            x2="360"
            y2="88"
            stroke="rgba(255,255,255,0.16)"
          />
          <path
            d="M 12 68 C 52 60, 72 42, 112 48 C 152 54, 178 28, 224 34 L 224 88 L 12 88 Z"
            fill="url(#heroActualArea)"
            className="sakuva-hero-actual-area"
          />
          <path
            d="M 12 68 C 52 60, 72 42, 112 48 C 152 54, 178 28, 224 34"
            fill="none"
            stroke="#64D8A3"
            strokeWidth="2.75"
            strokeLinecap="round"
            pathLength={1}
            className="sakuva-hero-actual-line"
          />
          <g
            clipPath="url(#heroForecastClip)"
            className="sakuva-hero-forecast-group"
          >
            <path
              d="M 224 34 C 266 38, 304 44, 348 39"
              fill="none"
              stroke="#F2B95E"
              strokeWidth="2.5"
              strokeDasharray="6 5"
              strokeLinecap="round"
            />
          </g>
          <circle
            cx="224"
            cy="34"
            r="4.5"
            fill="#143D35"
            stroke="#64D8A3"
            strokeWidth="2.5"
            className="sakuva-hero-marker-actual"
          />
          <circle
            cx="348"
            cy="39"
            r="3.5"
            fill="#143D35"
            stroke="#F2B95E"
            strokeWidth="2"
            className="sakuva-hero-marker-forecast"
          />
        </svg>
      </div>

      <div className="mt-5 grid grid-cols-2 divide-x divide-white/15 border-t border-white/15 pt-4 text-sm">
        <div className="sakuva-hero-summary-item pr-4">
          <p className="text-xs font-semibold uppercase tracking-wider text-white/65">
            Cek Kondisi
          </p>
          <p className="mt-1 font-semibold text-white">5 Indikator Terbuka</p>
        </div>
        <div className="sakuva-hero-summary-item sakuva-hero-summary-item-delayed pl-4">
          <p className="text-xs font-semibold uppercase tracking-wider text-white/65">
            Simulasi Aman
          </p>
          <p className="mt-1 font-semibold text-white">
            What If? &amp; Scenario Lab
          </p>
        </div>
      </div>
    </div>
  );
}
