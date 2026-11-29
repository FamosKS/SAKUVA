# SAKUVA Design System v1.0

**Product:** SAKUVA  
**Tagline:** Uangmu, Lebih Terarah.  
**Descriptor:** Smart Allowance & Personal Finance Intelligence for Young People  
**Audience:** Pelajar SMA/SMK dan mahasiswa awal usia 17–20 tahun  
**Design direction:** Calm financial confidence — modern, clear, friendly, data-literate, and non-judgmental.

> This design system translates BRD, PRD, and TDD SAKUVA v1.1 into implementation-ready visual and interaction rules. It is intentionally opinionated: quiet surfaces, strong typography, restrained color, clear financial data hierarchy, and transparent forecast presentation.

---

## 0. Product design principles

1. **Trust before decoration.** Money, forecasts, and status information must look calm and credible. Do not use excessive gradients, glassmorphism, neon colors, or oversized decorative cards.
2. **Data before decoration.** A number must be accompanied by its label, period, and context. Never show a financial metric without clarifying whether it is actual, budgeted, or projected.
3. **Friendly, never judgmental.** Use language such as “pengeluaran meningkat” rather than “kamu boros”. Avoid shame-based streaks, warnings, or copy.
4. **Low-friction input.** Prioritize large amount entry, visible categories, recent templates, and a short form. A common expense should be recordable in under 10 seconds.
5. **Explainable intelligence.** Every behavior insight must expose the triggering metric and threshold. Every forecast must show its as-of date, data quality, and assumptions.
6. **Progressive disclosure.** Show the essential number first; put formula, rule, and detailed explanation one level deeper.
7. **One visual language across platforms.** Web tokens and Flutter ThemeData must map to the same semantic roles.

## 1. Design tokens

### 1.1 Naming convention

Use semantic names, not names based on visible color values. Component code should use `bg-primary`, `text-foreground`, `border-border`, `bg-success-soft`, or `text-warning-soft-foreground`; it should not use hardcoded values such as `#143D35` inline.

The four brand anchors are retained only as brand primitives:

| Semantic brand primitive | HEX | RGB | Purpose |
|---|---:|---:|---|
| `brand-primary` | `#143D35` | `20, 61, 53` | Primary wordmark tone, primary action in light mode |
| `brand-secondary` | `#64D8A3` | `100, 216, 163` | Mint identity accent, positive movement, dark-mode primary action |
| `brand-accent` | `#F2B95E` | `242, 185, 94` | Small highlights and caution accents |
| `brand-ink` | `#172B27` | `23, 43, 39` | Main text and monochrome identity |

Do not use the brand anchors as a general-purpose palette. Map them through the semantic tokens below.

### 1.2 Light theme — semantic color palette

| Token | HEX | RGB | Usage |
|---|---:|---:|---|
| `background` | `#F7F9F7` | `247, 249, 247` | Main application canvas |
| `foreground` | `#172B27` | `23, 43, 39` | Default text and icons |
| `card` / `surface` | `#FFFFFF` | `255, 255, 255` | Cards, forms, menus |
| `card-foreground` | `#172B27` | `23, 43, 39` | Text on cards |
| `popover` | `#FFFFFF` | `255, 255, 255` | Dropdowns and floating panels |
| `surface-muted` | `#EEF3F0` | `238, 243, 240` | Subtle section backgrounds and skeletons |
| `surface-elevated` | `#FFFFFF` | `255, 255, 255` | Dialog and floating surface |
| `surface-inverse` | `#143D35` | `20, 61, 53` | Dark brand panel |
| `surface-inverse-foreground` | `#FFFFFF` | `255, 255, 255` | Text on inverse surface |
| `primary` | `#143D35` | `20, 61, 53` | Main CTA, selected navigation, emphasis |
| `primary-hover` | `#0F302A` | `15, 48, 42` | Primary hover |
| `primary-active` | `#0B2722` | `11, 39, 34` | Primary pressed |
| `primary-foreground` | `#FFFFFF` | `255, 255, 255` | Text/icon on primary |
| `secondary` | `#E2F6EB` | `226, 246, 235` | Secondary action and selected soft surface |
| `secondary-foreground` | `#143D35` | `20, 61, 53` | Text on secondary |
| `secondary-hover` | `#D2EFDF` | `210, 239, 223` | Secondary hover |
| `accent` | `#FFF2D8` | `255, 242, 216` | Highlight surface; use sparingly |
| `accent-foreground` | `#4A3510` | `74, 53, 16` | Text on accent |
| `muted` | `#EEF3F0` | `238, 243, 240` | Quiet controls and secondary surfaces |
| `muted-foreground` | `#52665F` | `82, 102, 95` | Helper text, labels, secondary copy |
| `border` | `#DFE8E2` | `223, 232, 226` | Card edges and dividers |
| `border-strong` | `#B7C7BD` | `183, 199, 189` | Stronger structural separation |
| `input` | `#71877B` | `113, 135, 123` | Visible input/control outline |
| `ring` | `#237A5D` | `35, 122, 93` | Keyboard focus indicator |
| `success` | `#16794A` | `22, 121, 74` | Success icon/solid indicator |
| `success-foreground` | `#FFFFFF` | `255, 255, 255` | Text on solid success |
| `success-soft` | `#EAF7EF` | `234, 247, 239` | Success badge background |
| `success-soft-foreground` | `#14532D` | `20, 83, 45` | Text on soft success |
| `warning` | `#A16207` | `161, 98, 7` | Warning icon/solid indicator |
| `warning-foreground` | `#FFFFFF` | `255, 255, 255` | Text on solid warning |
| `warning-soft` | `#FFF6E5` | `255, 246, 229` | Warning badge background |
| `warning-soft-foreground` | `#7C3E00` | `124, 62, 0` | Text on soft warning |
| `danger` | `#B42318` | `180, 35, 24` | Error and destructive actions |
| `danger-foreground` | `#FFFFFF` | `255, 255, 255` | Text on solid danger |
| `danger-soft` | `#FEECEB` | `254, 236, 235` | Error badge background |
| `danger-soft-foreground` | `#8A1C13` | `138, 28, 19` | Text on soft danger |
| `info` | `#175CD3` | `23, 92, 211` | Informational state |
| `info-foreground` | `#FFFFFF` | `255, 255, 255` | Text on solid info |
| `info-soft` | `#EFF6FF` | `239, 246, 255` | Informational badge background |
| `info-soft-foreground` | `#1849A9` | `24, 73, 169` | Text on soft info |

**Important:** `border` is intentionally subtle and must not be the only visible boundary for form controls. Use `input` for input outlines because it has stronger contrast. Do not put small white text on the mint or amber brand colors.

### 1.3 Dark theme — semantic overrides

Dark mode is supported by the token system, but **Light mode is the default and the MVP release priority**. Do not spend MVP time adding complex theme settings before core functionality is stable.

| Token | HEX | RGB | Usage |
|---|---:|---:|---|
| `background` | `#0C1915` | `12, 25, 21` | Main dark canvas |
| `foreground` | `#EAF2ED` | `234, 242, 237` | Primary text |
| `card` / `surface` | `#12231D` | `18, 35, 29` | Cards and forms |
| `popover` / `surface-elevated` | `#193129` | `25, 49, 41` | Floating surfaces |
| `surface-muted` / `muted` | `#1A2D25` | `26, 45, 37` | Quiet surfaces |
| `muted-foreground` | `#AFC3B8` | `175, 195, 184` | Secondary text |
| `primary` | `#64D8A3` | `100, 216, 163` | Primary action in dark mode |
| `primary-foreground` | `#0C2A22` | `12, 42, 34` | Text on dark-mode primary |
| `primary-hover` | `#7BE5B7` | `123, 229, 183` | Hover |
| `primary-active` | `#4FC68F` | `79, 198, 143` | Pressed |
| `secondary` | `#23463C` | `35, 70, 60` | Secondary surface |
| `secondary-foreground` | `#EAF2ED` | `234, 242, 237` | Text on secondary |
| `accent` | `#3A2B11` | `58, 43, 17` | Accent surface |
| `accent-foreground` | `#FFE4AD` | `255, 228, 173` | Accent text |
| `border` | `#294238` | `41, 66, 56` | Surface separation |
| `border-strong` | `#425F52` | `66, 95, 82` | Strong structural separation |
| `input` | `#587366` | `88, 115, 102` | Input outline |
| `ring` | `#64D8A3` | `100, 216, 163` | Focus indicator |
| `success` | `#5CCB8B` | `92, 203, 139` | Success |
| `success-foreground` | `#0C2A22` | `12, 42, 34` | Text on solid success |
| `success-soft` | `#123526` | `18, 53, 38` | Success soft background |
| `success-soft-foreground` | `#C8F5D8` | `200, 245, 216` | Success soft text |
| `warning` | `#F2B95E` | `242, 185, 94` | Warning |
| `warning-foreground` | `#34230A` | `52, 35, 10` | Text on solid warning |
| `warning-soft` | `#3A2B11` | `58, 43, 17` | Warning soft background |
| `warning-soft-foreground` | `#FFE4AD` | `255, 228, 173` | Warning soft text |
| `danger` | `#FF857C` | `255, 133, 124` | Error |
| `danger-foreground` | `#2E1212` | `46, 18, 18` | Text on solid danger |
| `danger-soft` | `#3B1D1C` | `59, 29, 28` | Error soft background |
| `danger-soft-foreground` | `#FFD4D1` | `255, 212, 209` | Error soft text |
| `info` | `#78B5F8` | `120, 181, 248` | Information |
| `info-foreground` | `#102842` | `16, 40, 66` | Text on solid info |
| `info-soft` | `#162C42` | `22, 44, 66` | Info soft background |
| `info-soft-foreground` | `#D1E8FF` | `209, 232, 255` | Info soft text |

### 1.4 Data visualization colors

Chart colors are semantic and must not be reused arbitrarily for decoration.

| Token | Light | Dark | Meaning |
|---|---|---|---|
| `chart-actual` | `#143D35` | `#64D8A3` | Actual expenses or actual balance |
| `chart-projection` | `#A16207` | `#F2B95E` | Forecast / projected values; use dashed line |
| `chart-income` | `#2874A6` | `#78B5F8` | Income |
| `chart-expense` | `#B42318` | `#FF857C` | Expenses |
| `chart-savings` | `#654DA8` | `#B9A5FF` | Savings allocation or contribution |
| `chart-budget` | `#71877B` | `#AFC3B8` | Budget threshold |

For every chart, include a visible legend and textual labels. Distinguish actual versus projected values with **color + line style + label**, never color alone. Provide a data table or accessible summary for critical chart content.

### 1.5 Contrast check (representative pairs)

Contrast ratios are calculated using the WCAG relative-luminance method. These representative pairs are designed to meet WCAG AA for normal text (4.5:1) or non-text UI boundaries (3:1) where noted.

| Pair | Approx. contrast | Intended use |
|---|---:|---|
| Light foreground on background | 14.06:1 | Body text |
| Muted foreground on surface | 6.13:1 | Secondary text |
| White on primary | 12.01:1 | Primary button |
| Primary on secondary | 10.65:1 | Secondary button |
| Accent foreground on accent | 10.48:1 | Accent labels |
| Success soft foreground on success soft | 8.26:1 | Status badge |
| Warning soft foreground on warning soft | 7.68:1 | Status badge |
| Danger soft foreground on danger soft | 8.16:1 | Status badge |
| Info soft foreground on info soft | 7.52:1 | Status badge |
| Input border against white | 3.85:1 | Form control boundary |
| Focus ring against white | 5.23:1 | Keyboard focus |
| Dark foreground on dark background | 15.81:1 | Body text |
| Dark muted foreground on card | 8.82:1 | Secondary text |
| Dark primary foreground on primary | 8.68:1 | Dark-mode primary button |
| Dark input border against canvas | 3.48:1 | Form control boundary |

Re-test contrast when changing opacity, placing text on images, or composing tokens with new surfaces. A passing color pair in isolation does not guarantee every component state passes.

### 1.6 Typography

**Primary typeface: Plus Jakarta Sans.** It has a contemporary, friendly geometric character and supports Indonesian UI copy. Use weights 400, 500, 600, and 700. Avoid ultra-light weights for financial values and avoid using 800/900 everywhere.

**Numeric treatment:** use tabular numerals for rupiah, percentages, ratios, and dates so columns do not jitter when values change. Use `font-variant-numeric: tabular-nums lining-nums` on financial figures.

| Style token | Size | Weight | Line height | Typical use |
|---|---:|---:|---:|---|
| Display | 40px / 2.5rem | 700 | 44px / 1.10 | Main landing/dashboard statement; rarely in dense app screens |
| H1 | 32px / 2rem | 700 | 40px / 1.25 | Page title |
| H2 | 24px / 1.5rem | 700 | 32px / 1.33 | Main section title |
| H3 | 20px / 1.25rem | 700 | 28px / 1.40 | Card/section heading |
| H4 | 18px / 1.125rem | 600 | 26px / 1.44 | Dialog title, subheading |
| H5 | 16px / 1rem | 600 | 24px / 1.50 | Component title |
| H6 | 14px / 0.875rem | 600 | 20px / 1.43 | Compact section label |
| Body | 16px / 1rem | 400 | 24px / 1.50 | Default reading text |
| Body small | 14px / 0.875rem | 400 or 500 | 21px / 1.50 | Table, secondary copy |
| Caption | 12px / 0.75rem | 400 or 500 | 18px / 1.50 | Helper text and metadata |
| Small / overline | 11px / 0.6875rem | 600 | 16px / 1.45 | Compact labels; do not use for essential information |

**Rules:**
- Use sentence case for page titles, labels, and buttons. Avoid all-caps labels except short metadata/overlines.
- Do not use more than two font weights in one compact card.
- Rupiah values should be visually prominent but not larger than the page heading hierarchy.
- Use Indonesian locale formatting: `Intl.NumberFormat('id-ID', { style: 'currency', currency: 'IDR', maximumFractionDigits: 0 })`.

### 1.7 Spacing and layout

Use a 4px base grid. Spacing tokens are multiples of 4px.

| Token | Value | Use |
|---|---:|---|
| `space-1` | 4px | Icon/text micro-gap |
| `space-2` | 8px | Compact control gap |
| `space-3` | 12px | Input internals, compact card gap |
| `space-4` | 16px | Standard control gap |
| `space-5` | 20px | Card padding (compact) |
| `space-6` | 24px | Standard section gap |
| `space-8` | 32px | Large section gap |
| `space-10` | 40px | Page section separation |
| `space-12` | 48px | Major section separation |
| `space-16` | 64px | Large page rhythm |
| `space-20` | 80px | Landing-page section spacing |
| `space-24` | 96px | Large marketing layout spacing |

**Grid and containers**

| Viewport | Grid | Gutters | Container |
|---|---|---|---|
| Mobile `<640px` | 4 columns | 16px | 100% minus 32px |
| Tablet `640–1023px` | 8 columns | 24px | 100% minus 48px |
| Desktop `1024–1279px` | 12 columns | 24px | 100% minus 64px |
| Wide `≥1280px` | 12 columns | 24px | max 1280px centered |

Desktop user/admin layout: 248px sidebar, 64px top bar, content area with 24–32px page padding. On small screens, replace the sidebar with a 4–5 item bottom navigation for the user app. Admin tables may scroll horizontally only as a last resort; prefer responsive stacked rows on narrow screens.

Dashboard responsive behavior:
- Mobile: one column; at most two compact KPI cards side-by-side only when labels and values remain readable.
- Tablet: two-column KPI grid.
- Desktop: three or four KPI cards depending on content width.
- Main forecast and behavior insight panels should stack on mobile and may sit side-by-side on wide desktop.

### 1.8 Borders, radius, and elevation

| Token | Value | Usage |
|---|---:|---|
| `radius-control` | 12px | Buttons, inputs, selects |
| `radius-card` | 16px | Standard card |
| `radius-dialog` | 20px | Dialog and bottom sheet top corners |
| `radius-panel` | 24px | Large hero/feature panels only |
| `radius-pill` | 9999px | Badge and chip |

| Elevation token | CSS shadow | Usage |
|---|---|---|
| `shadow-sm` | `0 1px 2px 0 rgb(20 61 53 / 5%)` | Rarely, interactive card hover |
| `shadow-md` | `0 8px 24px -8px rgb(20 61 53 / 12%), 0 2px 6px -2px rgb(20 61 53 / 6%)` | Dropdown, sticky popover |
| `shadow-lg` | `0 22px 55px -18px rgb(20 61 53 / 20%), 0 8px 18px -8px rgb(20 61 53 / 8%)` | Dialog and major overlay |

**Opinionated rule:** standard cards use a 1px border and no permanent shadow. Avoid placing every component inside a card. Reserve shadows for floating layers and deliberate elevation.

---

## 2. Component specifications

### 2.1 Buttons

**Base**
- Height: 44px default, 48px large, 36px small; mobile tap target at least 44×44px.
- Horizontal padding: 16px (default), 20px (large).
- Radius: 12px; font 14px/600; icon 16–18px.
- Label must be a verb and explain the action: “Simpan transaksi”, “Atur anggaran”, not vague “Submit”.

**Variants**

| Variant | Treatment | Use |
|---|---|---|
| Solid / Primary | `primary` background, `primary-foreground` text | One dominant CTA per section |
| Secondary | `secondary` background, `secondary-foreground` text | Helpful secondary action |
| Outline | Surface background, 1px `input` border, foreground text | Alternative action |
| Ghost | Transparent, foreground text; muted hover | Low-priority action in toolbars |
| Link | Text-only, primary color, underline on hover/focus | Inline navigation/action |
| Destructive | Danger background and contrasting text | Delete, revoke, destructive confirmation |

**States**
- Default: clear contrast; do not use gradient.
- Hover: darken primary/secondary semantic state; do not enlarge or glow.
- Active: use the defined active color; optional 1px downward press only if consistent.
- Focus: 2px ring with 2px offset, visible on keyboard navigation.
- Disabled: opacity around 50%, no pointer events, and preserve label readability as far as practical. Do not represent loading as disabled without a progress indicator.
- Loading: keep button width stable; show spinner and retain accessible label such as `aria-busy="true"`.

### 2.2 Input fields

**Base**
- Label above the field; never rely on placeholder as the only label.
- Min height 48px (mobile 48–52px); radius 12px; horizontal padding 14px.
- Border uses `input`, not the subtle `border` token.
- Focus uses `ring` and a 2px visible outline.
- Error text appears directly below the field and is connected through `aria-describedby`.

**Variants**
- Text input: standard control.
- Currency input: prefix “Rp”, right-aligned tabular number, numeric keyboard on Android, no decimals for whole-rupiah MVP.
- Select: same height/border/focus style as text input.
- Search: leading search icon; do not hide the accessible label.
- Textarea: minimum 96px, resize vertical on web.

**States**
- Default: white/surface fill, visible boundary.
- Hover: border changes toward primary without shifting layout.
- Focus: 2px ring; not only a subtle color change.
- Error: danger border plus text/icon and a clear corrective message.
- Disabled: muted surface, clear disabled semantics.
- Read-only: keep text contrast; distinguish from disabled.

### 2.3 Cards

**Base:** 1px semantic border, 16px radius, surface background, 20px padding (24px on desktop when content needs room), no default shadow.

**Variants**
- Summary/KPI card: eyebrow label, large tabular value, period or delta context.
- Behavior insight card: severity badge, concise finding, observed metric, threshold, recommended next action.
- Forecast card: label “Proyeksi”, as-of date, data quality badge, forecast figure, assumption text.
- Learning card: topic, reading time, simple illustration/icon, “Pelajari” action.
- Transaction row/card: title/category, timestamp, amount with income/expense sign and semantic label.

**States**
- Default: quiet border.
- Hover: only interactive cards strengthen border and apply `shadow-sm`.
- Active/selected: use secondary surface and clear selected marker.
- Focus: visible focus ring for keyboard-accessible card links.
- Disabled: reduce emphasis and prevent action; do not hide content opacity excessively.

### 2.4 Modals and bottom sheets

- Desktop dialog width: 440–520px; max height 85vh; radius 20px; elevated surface; clear title and close action.
- Mobile: use bottom sheet for short forms/quick actions; top corners 20px; max height 90dvh; drag handle is decorative only and must not be the only close mechanism.
- Backdrop: dark neutral overlay around 56% opacity; avoid blur-heavy glass effect.
- Focus must be trapped while modal is open; focus returns to the trigger when closed; Escape closes non-destructive dialogs.
- Destructive confirmation must state the specific object/action, not generic “Are you sure?”.

### 2.5 Badges and status chips

- Height 24–28px; pill radius; horizontal padding 8–10px; 12px/600.
- Use soft semantic background + dark/high-contrast foreground.
- Always pair status color with text and, where meaningful, an icon.
- Use concise labels: “Data cukup”, “Data terbatas”, “Perlu perhatian”, “Proyeksi”.
- Do not use brand mint to mean success everywhere; semantic status colors remain distinct.

### 2.6 Navigation

**Web desktop**
- Sidebar width 248px; top bar 64px.
- User navigation: Ringkasan, Transaksi, Anggaran, Insight, Belajar.
- Admin navigation: Overview, Konten, Kuis, Aturan, Analitik.
- Active item: soft secondary background, primary foreground, medium-bold label, and icon. Avoid relying on only a thin color line.

**Mobile Android**
- Bottom navigation with a maximum of five destinations.
- Recommended user destinations: Beranda, Transaksi, Anggaran, Insight, Belajar.
- Minimum touch target 44×44dp; item label remains visible or programmatically accessible.
- Quick-add expense is a clear contextual action, not a sixth permanent nav item.

**States**
- Default: muted foreground.
- Hover: muted surface.
- Active: selected secondary surface and primary foreground.
- Focus: visible ring/outline.
- Disabled: no navigation action and clear disabled semantics.

### 2.7 Financial data patterns

These patterns are specific to SAKUVA and must be implemented consistently.

**Money value**
- Use Indonesian formatting (e.g. `Rp150.000`).
- Align values by decimal/last digit in tables; apply tabular numerals.
- Use clear labels: “Saldo tersedia”, “Pengeluaran aktual”, “Proyeksi saldo”.

**Budget progress**
- Show actual amount, budget amount, and percentage together.
- At 80% usage, a configurable warning can appear; at 100% or above, show over-budget state.
- Do not rely on bar color alone; pair with text and numeric percentage.

**Forecast visualization**
- Actual series: solid line/solid fill, `chart-actual`.
- Forecast series: dashed line and/or dotted continuation, `chart-projection`, label “Proyeksi”.
- Show `as_of_date`, data completeness/quality, and assumptions near the chart.
- If data is insufficient, show an empty state explaining why; do not fabricate a projected line.

**Behavior insight**
- Structure: status → what happened → supporting number/threshold → why it matters → one practical action.
- Do not describe a one-off large transaction as a permanent behavior change.

### 2.8 Empty, loading, and error states

- Empty state must tell the user what is missing and provide one useful next action.
- Loading: skeletons should match final component geometry; avoid full-screen spinners for normal data fetches.
- Error: describe the failed operation in plain Indonesian and provide retry where appropriate.
- Forecast unavailable: state “Belum cukup data untuk membuat proyeksi” and explain the minimum history requirement.

---

## 3. UX and accessibility rules

### 3.1 WCAG target

Target **WCAG 2.2 AA** for web UI and equivalent platform accessibility practices on Android. WCAG 2.2 AA requires 4.5:1 contrast for normal text, 3:1 for large text and non-text visual information/components, and a minimum 24×24 CSS px target size subject to defined exceptions. SAKUVA adopts a stronger internal touch target of 44×44px/dp for primary interactive controls. See the official W3C specification and target-size guidance.

### 3.2 Interaction rules

- Every interactive element must support keyboard focus on web.
- Focus indicators must be visible and must not be removed.
- Provide accessible labels for icon-only buttons; decorative icons use `aria-hidden="true"`.
- Input labels must be programmatically associated with controls.
- Validation errors must explain how to fix the issue.
- Do not communicate income, expense, success, warning, or forecast solely by color; include text, icon, pattern, or line style.
- Maintain logical heading order and landmarks (`header`, `nav`, `main`, `footer`).
- Respect browser zoom/reflow; no content or critical control may be clipped at 200% zoom.
- For charts, supply textual summary or data table.
- For motion, respect `prefers-reduced-motion`; no continuous decorative animation.
- Transition standard: 150ms ease-out for hover/focus state; 180–220ms for modal/sheet; avoid animation on number changes that could impair reading.
- Use focus trap in dialog, restore focus on close, and provide Escape behavior for non-destructive modals.

### 3.3 Content design / brand voice

Voice: intelligent, friendly, guiding, adaptive, and non-judgmental.

Preferred examples:
- “Pengeluaranmu bergerak lebih cepat dari anggaran.”
- “Berdasarkan data yang tercatat, uangmu berpotensi tidak cukup sampai periode berikutnya.”
- “Coba evaluasi anggaran hiburan sebelum menambah pengeluaran.”

Avoid:
- “Kamu boros.”
- “Kamu gagal menabung.”
- “Uangmu pasti habis.”

Always use qualified forecasting language: “perkiraan”, “proyeksi”, “berpotensi”, and “berdasarkan data yang tercatat”. Never state forecast as certainty or professional financial advice.

---

## 4. Web implementation baseline (TDD: Next.js + TypeScript)

The TDD fixes Next.js/TypeScript but does not lock a CSS framework. This design system recommends **Tailwind CSS v4 + shadcn/ui (New York style) + CSS semantic variables** for the web app. Tailwind v4 uses CSS-first theme configuration; a `tailwind.config.js` is not required for this baseline. If the existing repository is already on Tailwind v3, do not paste the v4 CSS unchanged; either keep its current v3 setup or migrate deliberately.

### 4.1 Suggested dependencies

```bash
npm install tailwindcss @tailwindcss/postcss next-themes class-variance-authority clsx tailwind-merge lucide-react
```

If initializing shadcn/ui in the existing Next.js project, use the official CLI and ensure `components.json` points to `app/globals.css`, uses `cssVariables: true`, and uses the project aliases. A matching `components.json` is included in this package.

### 4.2 Required files

- `web/globals.css` → semantic light/dark tokens, Tailwind v4 theme mapping, base and component utility classes.
- `web/theme-provider.tsx` → class-based theme provider, default light.
- `web/layout-font-example.tsx` → Plus Jakarta Sans via `next/font/google`; merge into the actual root layout rather than replacing existing providers.
- `web/components.json` → shadcn/ui configuration.
- `web/button.tsx` → opinionated button variant baseline.
- `web/utils.ts.example` → `cn()` helper example.

### 4.3 Usage examples

```tsx
<div className="min-h-screen bg-background text-foreground">
  <section className="sakuva-card p-6">
    <p className="text-sm text-muted-foreground">Saldo tersedia</p>
    <p className="sakuva-number text-h1 font-bold">Rp550.000</p>
  </section>
</div>
```

Use semantic utilities such as `bg-background`, `text-foreground`, `bg-primary`, `text-primary-foreground`, `border-border`, and `ring-ring`. Do not sprinkle brand HEX literals through JSX.

---

## 5. Flutter implementation baseline (TDD: Flutter / Dart)

The file `flutter/sakuva_theme.dart` provides shared brand/semantic colors and light/dark Material 3 themes. Use it from `MaterialApp`:

```dart
MaterialApp(
  title: 'SAKUVA',
  theme: SakuvaTheme.light,
  darkTheme: SakuvaTheme.dark,
  themeMode: ThemeMode.light, // MVP default; add preference switching later if needed.
  home: const HomePage(),
);
```

Bundle Plus Jakarta Sans font assets in the Flutter project and register the family as `PlusJakartaSans` in `pubspec.yaml`. Do not use a network-fetched font at runtime for the release build. The actual font files must be obtained from the official font distribution and added to the application repository by the project team.

Example `pubspec.yaml` registration (add the corresponding licensed font files to `assets/fonts/`):

```yaml
flutter:
  fonts:
    - family: PlusJakartaSans
      fonts:
        - asset: assets/fonts/PlusJakartaSans-Regular.ttf
          weight: 400
        - asset: assets/fonts/PlusJakartaSans-Medium.ttf
          weight: 500
        - asset: assets/fonts/PlusJakartaSans-SemiBold.ttf
          weight: 600
        - asset: assets/fonts/PlusJakartaSans-Bold.ttf
          weight: 700
```

Use Material 3 components, but override their color, typography, shape, and density using the shared SAKUVA theme. Avoid unmodified default Material color schemes.

---

## 6. Design handoff and implementation governance

1. The semantic tokens in `web/globals.css` and `flutter/sakuva_theme.dart` are the only approved visual color sources. If a token changes, update both platforms in the same pull request.
2. Use the provided brand board as a visual reference only. It is not a production logo asset. Export primary logo SVG, standalone mark SVG, app icon, and favicon separately before release.
3. Do not stretch, recolor arbitrarily, or crop the logo from the brand-board image.
4. Use the S symbol alone for launcher/app icon; use the primary lockup for login/marketing surfaces.
5. Components must be built from semantic tokens, not ad-hoc hex values.
6. New component variants require a documented use case. Avoid creating nearly identical variants.
7. Any change affecting forecast status, behavior insight severity, or financial figures must retain visible labels and accessible contrast.
8. Before merging, verify mobile breakpoints, keyboard operation, hover/focus/disabled states, long Indonesian text, large Rupiah values, and empty/error/loading states.

## 7. Sources and implementation references

- SAKUVA BRD v1.1, PRD v1.1, and TDD v1.1 supplied for this project.
- Tailwind CSS v4 theme variables: https://tailwindcss.com/docs/theme
- Tailwind CSS v4 manual dark mode: https://tailwindcss.com/docs/dark-mode
- shadcn/ui theming with semantic CSS variables: https://ui.shadcn.com/docs/theming
- shadcn/ui Tailwind v4 setup: https://ui.shadcn.com/docs/tailwind-v4
- W3C Web Content Accessibility Guidelines 2.2: https://www.w3.org/TR/WCAG22/
- W3C WCAG 2.2 Target Size Minimum: https://www.w3.org/WAI/WCAG22/Understanding/target-size-minimum

**Version:** 1.0  
**Status:** Implementation baseline for SAKUVA MVP.  
**Scope note:** Design tokens, web theme setup, component contracts, and Flutter theme are included. Full production components for every component family should be implemented incrementally in the application repository.
