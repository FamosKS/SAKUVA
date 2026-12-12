import type { Metadata } from "next";
import Link from "next/link";
import { ArrowRight } from "lucide-react";

import { SakuvaLogo } from "@/components/brand/sakuva-logo";
import { LandingHeader } from "@/components/landing/landing-header";

export const metadata: Metadata = {
  title: "SAKUVA — Uangmu, Lebih Terarah.",
  description:
    "Platform manajemen uang saku dan kecerdasan keuangan pribadi untuk pelajar dan mahasiswa Indonesia. Catat, pahami kondisi keuangan, uji skenario, dan belajar tanpa kuis.",
};

const CORE_PRINCIPLES = [
  {
    label: "Pencatatan Ringan",
    detail:
      "Manual dan terkendali penuh olehmu, lengkap dengan konfirmasi hari tanpa pengeluaran.",
  },
  {
    label: "Aktual vs Estimasi",
    detail:
      "Angka transaksi nyata selalu dipisahkan tegas dari proyeksi 7 hari dan simulasi hipotetis.",
  },
  {
    label: "Belajar Tanpa Kuis",
    detail:
      "Panduan finansial ringkas yang menyesuaikan pola uang sakumu tanpa bahasa yang menghakimi.",
  },
] as const;

const EDITORIAL_FEATURES = [
  {
    index: "03",
    title: "Simulasi What If?",
    tag: "Simulasi Hipotetis",
    description:
      "Uji rencana pembelian atau target penghematan secara aman untuk melihat estimasi dampaknya terhadap saldo dan anggaran sebelum mengambil keputusan.",
  },
  {
    index: "04",
    title: "Scenario Lab",
    tag: "6 Langkah Terpandu",
    description:
      "Latih keputusan alokasi uang saku menghadapi situasi nyata seperti pengeluaran mendadak dan pilihan prioritas tanpa mengubah transaksi aktual.",
  },
  {
    index: "05",
    title: "Learning Companion (Panduan Saku)",
    tag: "Kontekstual · Tanpa Kuis",
    description:
      "Materi pembelajaran finansial kontekstual yang menyesuaikan pola pengeluaranmu, disajikan ringkas dan langsung bisa dipraktikkan.",
  },
  {
    index: "06",
    title: "Insight & Rekomendasi",
    tag: "Ritme Saku & Prediksi 7 Hari",
    description:
      "Observasi pola pengeluaran berbasis aturan yang terbuka serta estimasi arus kas 7 hari yang menampilkan metrik, ambang batas, dan kualitas data secara transparan.",
  },
] as const;

const HOW_IT_WORKS_STEPS = [
  {
    step: "01",
    title: "Buat akun SAKUVA",
    description:
      "Daftar dengan email, lengkapi profil singkat, lalu tinjau persetujuan privasimu sebelum mulai mencatat.",
  },
  {
    step: "02",
    title: "Pahami kondisi keuanganmu",
    description:
      "Catat pemasukan, pengeluaran, dan konfirmasi tracking harian agar hari tanpa belanja tidak tercampur dengan hari yang belum dicatat.",
  },
  {
    step: "03",
    title: "Jelajahi skenario keuangan",
    description:
      "Coba Simulasi What If? dan Scenario Lab untuk membandingkan dampak keputusan finansial secara aman.",
  },
  {
    step: "04",
    title: "Belajar dan perbaiki keputusan",
    description:
      "Gunakan Cek Kondisi Keuangan, Ritme Saku, dan Panduan Saku untuk membangun kebiasaan uang saku yang tenang dan terarah.",
  },
] as const;

const PRIVACY_PILLARS = [
  {
    title: "Persetujuan Eksplisit Pengguna",
    description:
      "Pencatatan keuangan hanya berjalan setelah kamu membaca dan menyetujui pemberitahuan privasi, termasuk pengakuan pendampingan untuk usia di bawah 18 tahun.",
  },
  {
    title: "Data Terisolasi & Pencatatan Mandiri",
    description:
      "SAKUVA bukan bank atau dompet digital dan tidak mengakses rekening, SMS, atau mutasi perbankanmu secara otomatis. Kamu memegang kendali penuh atas catatanmu.",
  },
  {
    title: "Privasi Terjaga dari Akses Admin",
    description:
      "Portal administrator tidak pernah menampilkan transaksi, deskripsi, atau saldo pribadi pengguna. Analitik hanya bersifat agregat dengan batas minimum kohort n ≥ 5.",
  },
] as const;

export default function LandingPage() {
  return (
    <div className="flex min-h-dvh flex-col bg-background text-foreground">
      <a
        href="#beranda"
        className="sr-only focus:not-sr-only focus:fixed focus:left-4 focus:top-4 focus:z-50 focus:inline-flex focus:min-h-11 focus:items-center focus:rounded-xl focus:bg-primary focus:px-4 focus:py-2 focus:text-[15px] focus:font-semibold focus:text-primary-foreground focus:outline-none focus:ring-2 focus:ring-ring focus:ring-offset-2"
      >
        Lewati ke konten utama
      </a>

      <LandingHeader />

      <main className="flex-1">
        {/* Hero Section — Strong Editorial Hierarchy + Deep Forest Ledger Anchor */}
        <section
          id="beranda"
          className="mx-auto w-full max-w-6xl px-4 pb-16 pt-12 sm:px-6 sm:pb-20 sm:pt-16 lg:px-8 lg:pb-24 lg:pt-20"
        >
          <div className="grid items-center gap-10 lg:grid-cols-[1.08fr_0.92fr] lg:gap-14">
            <div className="flex flex-col gap-6">
              <div className="inline-flex w-fit items-center gap-2 border-l-2 border-primary pl-3 text-sm font-semibold text-primary">
                <span>Untuk Pelajar SMA/SMK &amp; Mahasiswa 17–20 Tahun</span>
              </div>

              <h1 className="text-[2.375rem] font-bold leading-[1.12] tracking-[-0.03em] text-foreground sm:text-[3rem] lg:text-[3.5rem]">
                Uangmu, Lebih Terarah.
              </h1>

              <p className="max-w-xl text-base leading-[1.68] text-foreground/80 sm:text-lg">
                Kenali kondisi keuanganmu, buat keputusan yang lebih bijak, dan
                rencanakan masa depan finansial dengan lebih percaya diri
                bersama SAKUVA.
              </p>

              <div className="flex flex-col gap-3 pt-1 sm:flex-row sm:items-center">
                <Link
                  href="/register"
                  className="inline-flex min-h-12 items-center justify-center gap-2 rounded-xl bg-primary px-6 py-3 text-base font-semibold text-primary-foreground no-underline transition-[background-color,transform] duration-150 ease-out hover:bg-primary-hover active:scale-[0.97] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
                >
                  <span>Mulai Sekarang</span>
                  <ArrowRight className="h-4 w-4" aria-hidden="true" />
                </Link>
                <a
                  href="#fitur"
                  className="inline-flex min-h-12 items-center justify-center rounded-xl border border-input bg-card px-6 py-3 text-base font-semibold text-foreground no-underline transition-colors duration-150 ease-out hover:border-primary hover:bg-muted focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
                >
                  Jelajahi Fitur
                </a>
              </div>

              <p className="text-[15px] text-muted-foreground">
                Sudah punya akun SAKUVA?{" "}
                <Link
                  href="/login"
                  className="font-semibold text-primary underline decoration-primary/40 underline-offset-4 hover:text-primary-hover hover:decoration-primary"
                >
                  Masuk ke portal
                </Link>
              </p>
            </div>

            {/* Deep Forest Authentic Interface Architecture Showcase */}
            <div
              aria-label="Ilustrasi struktur antarmuka SAKUVA"
              className="overflow-hidden rounded-3xl border border-primary bg-surface-inverse p-6 text-surface-inverse-foreground shadow-[var(--shadow-sakuva-md)] sm:p-7"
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
                  putus-putus menandai estimasi agar keputusanmu selalu jujur
                  pada data.
                </p>
              </div>

              {/* Minimal illustrative actual-vs-estimate linear visual */}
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
                  className="mt-3 h-24 w-full"
                >
                  <defs>
                    <linearGradient
                      id="heroActualArea"
                      x1="0"
                      y1="0"
                      x2="0"
                      y2="1"
                    >
                      <stop offset="0%" stopColor="#64D8A3" stopOpacity="0.28" />
                      <stop offset="100%" stopColor="#64D8A3" stopOpacity="0" />
                    </linearGradient>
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
                  />
                  <path
                    d="M 12 68 C 52 60, 72 42, 112 48 C 152 54, 178 28, 224 34"
                    fill="none"
                    stroke="#64D8A3"
                    strokeWidth="2.75"
                    strokeLinecap="round"
                  />
                  <path
                    d="M 224 34 C 266 38, 304 44, 348 39"
                    fill="none"
                    stroke="#F2B95E"
                    strokeWidth="2.5"
                    strokeDasharray="6 5"
                    strokeLinecap="round"
                  />
                  <circle
                    cx="224"
                    cy="34"
                    r="4.5"
                    fill="#143D35"
                    stroke="#64D8A3"
                    strokeWidth="2.5"
                  />
                </svg>
              </div>

              <div className="mt-5 grid grid-cols-2 divide-x divide-white/15 border-t border-white/15 pt-4 text-sm">
                <div className="pr-4">
                  <p className="text-xs font-semibold uppercase tracking-wider text-white/65">
                    Cek Kondisi
                  </p>
                  <p className="mt-1 font-semibold text-white">
                    5 Indikator Terbuka
                  </p>
                </div>
                <div className="pl-4">
                  <p className="text-xs font-semibold uppercase tracking-wider text-white/65">
                    Simulasi Aman
                  </p>
                  <p className="mt-1 font-semibold text-white">
                    What If? &amp; Scenario Lab
                  </p>
                </div>
              </div>
            </div>
          </div>
        </section>

        {/* Product Introduction — Editorial Split + Hairline Principle Ledger */}
        <section
          id="tentang"
          className="border-y border-border-strong/60 bg-card py-16 sm:py-20"
        >
          <div className="mx-auto w-full max-w-6xl px-4 sm:px-6 lg:px-8">
            <div className="grid gap-10 lg:grid-cols-[0.9fr_1.1fr] lg:gap-14">
              <div className="flex flex-col gap-3">
                <p className="text-sm font-bold uppercase tracking-wider text-primary">
                  Tentang SAKUVA
                </p>
                <h2 className="text-[1.75rem] font-bold leading-[1.22] tracking-tight text-foreground sm:text-[2.125rem]">
                  Pendamping uang saku yang tenang, jelas, dan tidak menghakimi.
                </h2>
              </div>

              <div className="flex flex-col gap-4 text-base leading-[1.72] text-foreground/80">
                <p>
                  Banyak pelajar SMA/SMK dan mahasiswa awal berusia 17–20 tahun
                  baru pertama kali mengatur uang saku bulanan atau mingguan
                  secara mandiri. Tanpa gambaran yang rapi, pengeluaran kecil
                  sehari-hari mudah terasa habis sebelum akhir periode.
                </p>
                <p>
                  SAKUVA membantu kamu mencatat pemasukan dan pengeluaran secara
                  manual dengan ringan, membedakan hari tanpa belanja dari hari
                  yang belum sempat dicatat, lalu menerjemahkan pola tersebut
                  menjadi insight, simulasi keputusan, dan panduan belajar yang
                  langsung relevan dengan situasimu.
                </p>
              </div>
            </div>

            <dl className="mt-12 grid gap-8 border-t border-border pt-8 md:grid-cols-3">
              {CORE_PRINCIPLES.map((item) => (
                <div key={item.label} className="flex flex-col gap-1.5">
                  <dt className="text-base font-bold text-primary">
                    {item.label}
                  </dt>
                  <dd className="text-[15px] leading-relaxed text-muted-foreground">
                    {item.detail}
                  </dd>
                </div>
              ))}
            </dl>
          </div>
        </section>

        {/* Feature Showcase — Flagship Editorial Split + Swiss Ruled Index (Zero Icon Cards) */}
        <section
          id="fitur"
          className="mx-auto w-full max-w-6xl px-4 py-16 sm:px-6 sm:py-20 lg:px-8 lg:py-24"
        >
          <div className="max-w-2xl">
            <p className="text-sm font-bold uppercase tracking-wider text-primary">
              Fitur Utama SAKUVA
            </p>
            <h2 className="mt-2 text-[1.75rem] font-bold leading-[1.22] tracking-tight text-foreground sm:text-[2.125rem]">
              Dari pencatatan harian hingga simulasi keputusan finansial.
            </h2>
            <p className="mt-3 text-base leading-relaxed text-foreground/75">
              Setiap modul di SAKUVA saling terhubung dan dirancang agar kamu
              selalu tahu mana angka aktual, mana estimasi, dan langkah apa yang
              bisa diambil berikutnya.
            </p>
          </div>

          {/* Two Flagship Editorial Panels — Deliberate Contrast Pairing */}
          <div className="mt-10 grid gap-6 lg:grid-cols-2">
            <article className="flex flex-col justify-between gap-6 rounded-2xl bg-surface-inverse p-7 text-surface-inverse-foreground sm:p-8">
              <div className="flex flex-col gap-3">
                <span className="sakuva-number text-sm font-bold tracking-wider text-sakuva-mint">
                  01 · RINGKASAN AKTUAL
                </span>
                <h3 className="text-[1.5rem] font-bold leading-snug tracking-tight text-white">
                  Dashboard Keuangan
                </h3>
                <p className="text-base leading-relaxed text-white/85">
                  Lihat ringkasan pemasukan, pengeluaran, saldo tersedia, grafik
                  tren harian, serta progres anggaran tiap kategori dalam satu
                  tampilan yang bersih dan terukur.
                </p>
              </div>
              <div className="border-t border-white/15 pt-4 text-sm font-medium text-sakuva-mint">
                Dilengkapi Tracking Harian untuk membedakan Rp0 terkonfirmasi
                dari hari yang belum sempat dicatat.
              </div>
            </article>

            <article className="flex flex-col justify-between gap-6 rounded-2xl border border-border-strong/75 border-t-[3px] border-t-primary bg-card p-7 sm:p-8">
              <div className="flex flex-col gap-3">
                <span className="sakuva-number text-sm font-bold tracking-wider text-primary">
                  02 · EVALUASI KEBIASAAN
                </span>
                <h3 className="text-[1.5rem] font-bold leading-snug tracking-tight text-foreground">
                  Cek Kondisi Keuangan
                </h3>
                <p className="text-base leading-relaxed text-foreground/80">
                  Evaluasi kondisi kebiasaan uang sakumu secara menyeluruh dan
                  hanya-baca berdasarkan data terkonfirmasi, lengkap dengan
                  penjelasan tiap indikator dan langkah praktis berikutnya.
                </p>
              </div>
              <div className="border-t border-border pt-4 text-sm font-semibold text-primary">
                Transparan pada keterbatasan data dan tidak pernah menggunakan
                skor kredit.
              </div>
            </article>
          </div>

          {/* Ruled Swiss Editorial Directory for Supporting Capabilities */}
          <div className="mt-10 divide-y divide-border-strong/65 border-y border-border-strong/65 bg-card">
            {EDITORIAL_FEATURES.map((feature) => (
              <article
                key={feature.title}
                className="grid gap-3 px-5 py-6 sm:px-7 md:grid-cols-[72px_1fr_1.35fr] md:items-baseline md:gap-6"
              >
                <span className="sakuva-number text-base font-bold text-primary">
                  {feature.index}
                </span>
                <div className="flex flex-col gap-1">
                  <h3 className="text-lg font-bold tracking-tight text-foreground sm:text-[1.1875rem]">
                    {feature.title}
                  </h3>
                  <span className="text-xs font-semibold uppercase tracking-wider text-primary/80">
                    {feature.tag}
                  </span>
                </div>
                <p className="text-[15px] leading-relaxed text-foreground/80 sm:text-base">
                  {feature.description}
                </p>
              </article>
            ))}
          </div>
        </section>

        {/* How It Works — Clean Numbered Ledger Strip (Zero Boxed Cards) */}
        <section
          id="cara-kerja"
          className="border-y border-border-strong/60 bg-card py-16 sm:py-20"
        >
          <div className="mx-auto w-full max-w-6xl px-4 sm:px-6 lg:px-8">
            <div className="max-w-2xl">
              <p className="text-sm font-bold uppercase tracking-wider text-primary">
                Cara Kerja
              </p>
              <h2 className="mt-2 text-[1.75rem] font-bold leading-[1.22] tracking-tight text-foreground sm:text-[2.125rem]">
                Empat langkah sederhana untuk mulai mengelola uang saku.
              </h2>
            </div>

            <ol className="mt-12 grid gap-8 sm:grid-cols-2 lg:grid-cols-4">
              {HOW_IT_WORKS_STEPS.map((item) => (
                <li
                  key={item.step}
                  className="flex flex-col gap-3 border-t-2 border-primary pt-5"
                >
                  <span className="sakuva-number text-2xl font-bold tracking-tight text-primary">
                    {item.step}
                  </span>
                  <h3 className="text-lg font-bold leading-snug text-foreground">
                    {item.title}
                  </h3>
                  <p className="text-[15px] leading-relaxed text-muted-foreground">
                    {item.description}
                  </p>
                </li>
              ))}
            </ol>
          </div>
        </section>

        {/* Privacy and Trust — Two-Zone Editorial Split */}
        <section
          id="privasi"
          className="mx-auto w-full max-w-6xl px-4 py-16 sm:px-6 sm:py-20 lg:px-8"
        >
          <div className="grid gap-10 lg:grid-cols-[0.85fr_1.15fr] lg:gap-14">
            <div className="flex flex-col gap-3 border-l-4 border-primary pl-5">
              <p className="text-sm font-bold uppercase tracking-wider text-primary">
                Privasi &amp; Kepercayaan
              </p>
              <h2 className="text-[1.75rem] font-bold leading-[1.22] tracking-tight text-foreground sm:text-[2.125rem]">
                Dirancang dengan prinsip privasi sejak awal.
              </h2>
              <p className="text-[15px] leading-relaxed text-muted-foreground">
                Catatan keuangan pribadimu tetap menjadi milikmu sepenuhnya —
                terisolasi, transparan, dan tidak pernah digunakan sebagai
                nasihat keuangan otomatis.
              </p>
            </div>

            <div className="divide-y divide-border-strong/65 border-y border-border-strong/65">
              {PRIVACY_PILLARS.map((pillar) => (
                <div key={pillar.title} className="flex flex-col gap-2 py-5">
                  <h3 className="text-lg font-bold text-foreground">
                    {pillar.title}
                  </h3>
                  <p className="text-[15px] leading-relaxed text-foreground/80">
                    {pillar.description}
                  </p>
                </div>
              ))}
            </div>
          </div>
        </section>

        {/* Final CTA */}
        <section className="mx-auto w-full max-w-6xl px-4 pb-16 sm:px-6 sm:pb-20 lg:px-8">
          <div className="rounded-3xl bg-surface-inverse px-6 py-12 text-surface-inverse-foreground sm:px-10 sm:py-14 lg:flex lg:items-center lg:justify-between lg:gap-10">
            <div className="max-w-2xl">
              <p className="text-xs font-bold uppercase tracking-wider text-sakuva-mint">
                Siap Lebih Tenang Mengatur Uang Saku?
              </p>
              <h2 className="mt-2 text-[1.75rem] font-bold leading-[1.2] tracking-tight text-white sm:text-[2.25rem]">
                Mulai Perjalanan Finansialmu Bersama SAKUVA.
              </h2>
              <p className="mt-3 text-base leading-relaxed text-white/85">
                Buat akun dalam hitungan menit, pahami pola uang sakumu, dan
                rencanakan keputusan finansial dengan lebih tenang.
              </p>
            </div>

            <div className="mt-7 flex flex-col gap-3 sm:flex-row lg:mt-0 lg:shrink-0">
              <Link
                href="/register"
                className="inline-flex min-h-12 items-center justify-center rounded-xl bg-sakuva-mint px-6 py-3 text-base font-bold text-sakuva-dark no-underline transition-[opacity,transform] duration-150 ease-out hover:opacity-90 active:scale-[0.97] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-sakuva-mint focus-visible:ring-offset-2 focus-visible:ring-offset-surface-inverse"
              >
                Daftar Sekarang
              </Link>
              <Link
                href="/login"
                className="inline-flex min-h-12 items-center justify-center rounded-xl border border-white/30 bg-white/10 px-6 py-3 text-base font-semibold text-white no-underline transition-colors duration-150 ease-out hover:bg-white/15 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-white focus-visible:ring-offset-2 focus-visible:ring-offset-surface-inverse"
              >
                Masuk
              </Link>
            </div>
          </div>
        </section>
      </main>

      {/* Footer — Deep Forest Bookend with Official Recovered Icon + Crisp White Wordmark */}
      <footer className="border-t border-white/10 bg-surface-inverse text-surface-inverse-foreground">
        <div className="mx-auto w-full max-w-6xl px-4 py-12 sm:px-6 lg:px-8">
          <div className="grid gap-8 md:grid-cols-[1.3fr_1fr_1fr]">
            <div className="flex flex-col gap-3">
              <SakuvaLogo
                variant="dark"
                size="md"
                subtitle="Uangmu, Lebih Terarah."
              />
              <p className="max-w-sm text-[15px] leading-relaxed text-white/75">
                Aplikasi pencatatan uang saku, evaluasi kebiasaan keuangan,
                simulasi skenario, dan panduan finansial kontekstual untuk
                pelajar dan mahasiswa.
              </p>
            </div>

            <div className="flex flex-col gap-2">
              <h3 className="text-xs font-bold uppercase tracking-wider text-sakuva-mint">
                Navigasi
              </h3>
              <ul className="m-0 flex list-none flex-col gap-1 p-0">
                <li>
                  <a
                    href="#beranda"
                    className="inline-flex min-h-11 items-center text-[15px] text-white/80 no-underline hover:text-sakuva-mint"
                  >
                    Beranda
                  </a>
                </li>
                <li>
                  <a
                    href="#fitur"
                    className="inline-flex min-h-11 items-center text-[15px] text-white/80 no-underline hover:text-sakuva-mint"
                  >
                    Fitur
                  </a>
                </li>
                <li>
                  <a
                    href="#tentang"
                    className="inline-flex min-h-11 items-center text-[15px] text-white/80 no-underline hover:text-sakuva-mint"
                  >
                    Tentang SAKUVA
                  </a>
                </li>
                <li>
                  <a
                    href="#cara-kerja"
                    className="inline-flex min-h-11 items-center text-[15px] text-white/80 no-underline hover:text-sakuva-mint"
                  >
                    Cara Kerja
                  </a>
                </li>
              </ul>
            </div>

            <div className="flex flex-col gap-2">
              <h3 className="text-xs font-bold uppercase tracking-wider text-sakuva-mint">
                Akun &amp; Privasi
              </h3>
              <ul className="m-0 flex list-none flex-col gap-1 p-0">
                <li>
                  <Link
                    href="/login"
                    className="inline-flex min-h-11 items-center text-[15px] text-white/80 no-underline hover:text-sakuva-mint"
                  >
                    Masuk ke SAKUVA
                  </Link>
                </li>
                <li>
                  <Link
                    href="/register"
                    className="inline-flex min-h-11 items-center text-[15px] text-white/80 no-underline hover:text-sakuva-mint"
                  >
                    Buat Akun Baru
                  </Link>
                </li>
                <li>
                  <a
                    href="#privasi"
                    className="inline-flex min-h-11 items-center text-[15px] text-white/80 no-underline hover:text-sakuva-mint"
                  >
                    Prinsip Privasi Data
                  </a>
                </li>
              </ul>
            </div>
          </div>

          <div className="mt-10 flex flex-col gap-2 border-t border-white/15 pt-6 text-sm text-white/70 sm:flex-row sm:items-center sm:justify-between">
            <p>© 2026 SAKUVA. Hak cipta dilindungi.</p>
            <p>
              SAKUVA adalah alat edukasi dan pencatatan keuangan pribadi, bukan
              bank atau penasihat keuangan profesional.
            </p>
          </div>
        </div>
      </footer>
    </div>
  );
}
