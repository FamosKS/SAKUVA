# UX-03 — Component and Interaction Specification
**Project:** SAKUVA — Smart Allowance & Personal Finance Intelligence for Young People  
**Authoritative Design Source:** [`docs/SAKUVA_Design_System_v1.0.md`](file:///d:/Flutter/sakuva/docs/SAKUVA_Design_System_v1.0.md) (§1–§3)  
**Date:** `2026-12-02`

---

## 1. Core Design Tokens & Interaction Baseline (`[Design System v1.0]`)

- **Light Tokens (Primary):** `--bg: #F7F9F7`, `--fg: #172B27`, `--surface: #FFFFFF`, `--surface-muted: #EEF3F0`, `--primary: #143D35`, `--primary-hover: #0F302A`, `--secondary: #E2F6EB`, `--accent: #FFF2D8`, `--accent-fg: #4A3510`, `--muted-fg: #52665F`, `--border: #DFE8E2`, `--input: #71877B`, `--ring: #237A5D`, `--success-soft: #EAF7EF / #14532D`, `--warning-soft: #FFF6E5 / #7C3E00`, `--danger-soft: #FEECEB / #8A1C13`, `--info-soft: #EFF6FF / #1849A9`.
- **Dark Tokens (Supported Preview):** `--bg: #0C1915`, `--fg: #EAF2ED`, `--surface: #12231D`, `--primary: #64D8A3`, `--primary-fg: #0C2A22`, `--border: #294238`, `--input: #587366`, `--ring: #64D8A3`.
- **Touch Targets:** Minimum `44×44px/dp` for every interactive button, tab, chip, stepper, and link.
- **Focus Ring:** `2px solid var(--ring)` with `2px` offset on `:focus-visible`; on inverse dark surfaces (`#143D35`), focus ring uses `#64D8A3` for `>7:1` contrast.
- **Motion:** `150ms ease-out` for hover/focus transitions, `180–220ms` for drawers/sheets; zero animation on Rupiah number ticks; full `@media (prefers-reduced-motion: reduce)` disablement.

---

## 2. Reusable Component Catalog (Blueprint v1.1 Innovations)

### 2.1 `DataContextBanner` (Provenance & Simulation Guard)
- **Purpose:** Prevents confusion between Actual, Projected, Simulated, and Conceptual data.
- **Variants:**
  - `actual`: `bg-secondary`, `text-primary`, solid icon (`Data Aktual · Periode Des 2026`).
  - `forecast`: `bg-warning-soft`, `text-warning-soft-foreground`, dashed border (`Proyeksi Estimasi · as_of_date`).
  - `simulation`: `bg-info-soft`, `text-info-soft-foreground`, `1px dashed #175CD3` (`Simulasi Hipotetis · Tidak Mengubah Saldo Aktual`).
  - `concept`: `bg-accent`, `text-accent-foreground`, `1px solid #B7C7BD` (`Konsep — Belum Tersedia · Prototype · Data Ilustrasi`).
- **Accessibility:** `role="status"` when dynamically updating; icon marked `aria-hidden="true"`.

### 2.2 `InnovationEntryCard` (Playground & Beranda Shortcuts)
- **Structure:** Category pill (`P1` / `Simulasi` / `Belajar`), H3 title (`20px/700`), 2-line supportive Indonesian description, metadata chip (e.g., `Modal Rp500.000 · 7 Hari`), and full-width/aligned verb CTA (`Mulai Skenario`, `Coba Simulasi`, `Jelajahi Materi`).
- **States:** Default (`1px solid var(--border)`, no shadow) -> Hover (border strengthens to `var(--border-strong)`, `shadow-sm`) -> Focus (`2px` ring) -> Disabled (`50%` opacity with visible reason label).

### 2.3 `FinancialHealthIndicatorRow` (`FH-03`)
- **Structure:** Indicator name + Indonesian subtitle, qualitative status badge (`Baik`, `Cukup`, `Perlu Perhatian`, `Data Terbatas`, `Belum Terukur` — paired with text + icon), progress bar with explicit `%` or ratio label, and expandable disclosure (`<details>` / button `aria-expanded`) showing **Definisi**, **Data yang Digunakan**, and **Keterbatasan**.
- **Critical Rule:** When readiness is `INSUFFICIENT` or `UNKNOWN`, bar renders neutral muted track (`#EEF3F0`) with text `"Belum dapat dihitung"` — never `0%` red error bar.

### 2.4 `RecommendationPanel` (`FH-04` & `LC-01`)
- **Structure:** Priority/context tag (`Berdasarkan simulasi` / `Langkah minggu ini`), supportive action title, 1-sentence *why it matters*, optional in-memory completion checkbox (`44×44px` hit area), and 1 clear action link (`Buka Anggaran`, `Pelajari Materi`).

### 2.5 `ScenarioAllocationControl` (`SL-03` & `SL-04`)
- **Structure:** Category icon + label + essential/flexible tag (`Kebutuhan Pokok` vs `Fleksibel` vs `Tabungan`), minus stepper (`-Rp25.000`, `44×44px`), labeled integer Rupiah currency input (`Rp` prefix, `tabular-nums`, `inputmode="numeric"`), plus stepper (`+Rp25.000`, `44×44px`), and `%` share of `Rp500.000` modal.
- **Validation States:**
  - `exact`: `success-soft` chip `Pas Rp500.000 — Siap lanjut`.
  - `under`: `warning-soft` chip `Sisa RpX belum dialokasikan`.
  - `over`: `danger-soft` chip `Melebihi modal RpX — kurangi salah satu pos` + `aria-live="polite"`.
- **Keyboard:** Supports Tab, direct numeric typing, and Arrow/Enter on steppers.

### 2.6 `HypotheticalPurchaseInput` (`WF-02`)
- **Structure:** Explicit `<label>` above every input (Simulation balance, Item name, Category `<select>`, Purchase amount with `Rp` prefix and `1px solid var(--input)` border), quick-select amount chips (`44px` height), and inline error text linked via `aria-describedby` for non-positive or empty values.

### 2.7 `ImpactComparisonPanel` (`WF-03` & `WF-04`)
- **Structure:**
  - Dual KPI strip: `Saldo Simulasi Awal` (`Rp800.000`) -> `Saldo Setelah Simulasi` (`Rp550.000`) with delta badge (`-Rp250.000 · 31%`).
  - Accessible visual bar chart (SVG with `<title>`, `<desc>`, visible legend: solid `chart-actual` baseline vs dashed `chart-projection` / `info` simulated remaining + companion screen-reader/visible summary table).
  - Budget & Savings Impact rows with explicit qualification when savings target is optional/not configured.
  - 3-card `AlternativeComparison` strip (`Beli Sekarang`, `Alternatif Hemat`, `Tunda 7 Hari`) with equal visual calmness (no shaming copy).

### 2.8 `LearningCard` & `ReflectionCard` (`LC-01` & `LC-02`)
- **LearningCard:** Blueprint category pill (1 of 7), estimated reading time (`3 menit baca`), read/completed status chip (`Belum dibaca` / `Selesai`), title, 1-sentence takeaway, `Pelajari` CTA.
- **ReflectionCard:** Replaces any quiz mechanic (`FR-19 REMOVED`). Presents a warm open reflection prompt + 3 optional self-check takeaway buttons (no right/wrong grade, no score, no lock).

### 2.9 `ConnectedAccountStatusCard` (`CA-01`–`CA-08` — Visual Only)
- **Structure:** Fictional institution monogram (zero real bank logos), account name, **Data Source Provenance Pill** (`Manual`, `Import CSV (Ilustrasi)`, `Otomatis (Konsep)`), **6-State Status Badge** (color + text + icon), last sync timestamp or manual note, and illustrative balance (for `Sync Failed`, shows `Terakhir diketahui RpX · Gagal sinkronisasi` — **never `Rp0`**).
- **Mandatory Non-Operational Guard:** Every CTA leading into `CA-03`/`CA-04`/`CA-07`/`CA-08` explicitly states `(Konsep)` and displays a non-operational notice; zero password/PIN/OTP inputs and zero `<input type="file">` triggers exist.

### 2.10 Empty, Loading, and Error States (`[Design System v1.0 §2.8]`)
- **Empty State:** Calm icon + clear explanation of what is missing (e.g., `Belum cukup data untuk Financial Health Check` or `Belum ada materi untuk kategori ini`) + single practical CTA (`Lengkapi Tracking Harian` / `Tampilkan Semua Kategori`).
- **Loading State:** Geometry-matched skeleton blocks using `surface-muted` (`#EEF3F0`) without continuous jarring flashes (honors `prefers-reduced-motion`).
- **Error / Limitation State:** `danger-soft` or `warning-soft` container with plain-Indonesian corrective action (`Kurangi alokasi sebesar Rp25.000 agar sesuai modal Rp500.000`, `Koneksi belum diaktifkan — gunakan pencatatan manual`).
