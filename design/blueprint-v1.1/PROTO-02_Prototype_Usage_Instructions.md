# PROTO-02 — Prototype Usage Instructions
**Project:** SAKUVA — Smart Allowance & Personal Finance Intelligence for Young People  
**Isolated Prototype Location:** [`design/blueprint-v1.1/prototype/index.html`](file:///d:/Flutter/sakuva/design/blueprint-v1.1/prototype/index.html)  
**Companion Files:** [`styles.css`](file:///d:/Flutter/sakuva/design/blueprint-v1.1/prototype/styles.css), [`app.js`](file:///d:/Flutter/sakuva/design/blueprint-v1.1/prototype/app.js)  
**Runtime Footprint:** Pure HTML + CSS + vanilla JavaScript (zero build step, zero npm/Flutter dependencies, zero backend calls, zero real persistence)  
**Date:** `2026-12-02`

---

## 1. How to Open and Run Locally

### Option A — Direct Browser Open (Fastest, Zero Server Needed)
1. Open Windows File Explorer to `D:\Flutter\sakuva\design\blueprint-v1.1\prototype\`.
2. Double-click `index.html` (or open `file:///d:/Flutter/sakuva/design/blueprint-v1.1/prototype/index.html` in Chrome, Edge, or Firefox).
3. Everything runs locally in browser RAM with zero external API calls.

### Option B — Local Loopback HTTP Server (Optional)
From `D:\Flutter\sakuva`, run:

```powershell
python -m http.server 8765 --bind 127.0.0.1 --directory design/blueprint-v1.1/prototype
```

Then open `http://127.0.0.1:8765/` in your browser. Press `Ctrl+C` in the terminal when finished.

---

## 2. Top Prototype Review Bar Controls

Above the SAKUVA app shell sits a dark-forest review harness bar (outside the app UI itself):
- **Viewport Switcher:** Flip cleanly between **`Mobile (390px)`** (with 5-tab bottom navigation) and **`Web Desktop (1280px)`** (with `248px` sidebar + `64px` top bar + `12`-column grid).
- **Theme Switcher:** Preview **`Terang`** (Light — MVP default) and **`Gelap`** (Dark token overrides from Design System v1.0).
- **`Welcome`:** Preview the onboarding Welcome screen (`CORE-00`, adapted from Screenshot #1).
- **`Reset Demo`:** Resets all in-memory simulation inputs, checkboxes, reflections, and progress back to their initial Blueprint v1.1 defaults.

---

## 3. Recommended 4–6 Minute Review & Exhibition Walkthrough (`Blueprint v1.1 §12`)

1. **Start on `Beranda` (`CORE-01`) (~30 sec):**
   - Confirm the 5 permanent mobile tabs (`Beranda`, `Transaksi`, `Anggaran`, `Insight`, `Profil`), Deep Forest actual-balance card, and calm non-glass surfaces.
2. **Pillar 01 — Financial Health Check (`FH-01` → `FH-04`) (~1 min):**
   - Tap **`Lihat Financial Health Check`** -> inspect the `Data Ilustrasi · Model Skor Belum Divalidasi` banner.
   - Click **`INSUFFICIENT`** and **`UNKNOWN`** in the Data Readiness Switcher to verify the total score is withheld (never forced, never `Rp0`).
   - Switch back to **`SUFFICIENT`**, inspect **`FH-02`** (7 fairness principles), **`FH-03`** (5 indicators), and check off an item on **`FH-04`**.
3. **Pillar 02 — Scenario Lab (`FP-01` → `SL-01`–`SL-05`) (~1.5 min):**
   - Open **`Financial Playground (FP-01)`** -> **`Scenario Lab`** -> **`Atur Uang Sakumu Selama 7 Hari (Rp500.000)`**.
   - On **`SL-03`**, try `-Rp25.000` on `Makanan` to verify live validation, then restore to exact `Rp500.000` and continue.
   - On **`SL-04`**, review the `Rp75.000` unexpected printing expense and adjust deductions across categories -> proceed to **`SL-05`** Result & Reflection.
   - Click the contextual recommendation **`Pelajari Materi Ini (LC-02)`** to jump directly into Pillar 04!
4. **Pillar 04 — Financial Learning Companion (`LC-02` → `LC-01`) (~45 sec):**
   - Read **"Bagaimana Menentukan Prioritas Pengeluaran?"**, select a non-graded reflection chip, toggle **`Tandai Selesai`**, and go back to **`LC-01`** to filter all **7 Blueprint categories** (confirming zero quiz UI per `FR-19 REMOVED`).
5. **Pillar 03 — What If? (`WF-01` → `WF-04`) (~1 min):**
   - Open **`What If?`** -> verify default Blueprint numbers (`Saldo simulasi: Rp800.000`, `Harga barang: Rp250.000`) -> submit to **`WF-03`** (`Rp550.000` remaining + `Simulasi Hipotetis` banner + budget/savings impact) -> open **`WF-04`** to compare the 3 calm alternatives and select a reflection.
6. **Pillar 05 — Connected Financial Accounts (`CA-01`–`CA-08` — Visual Only) (~1 min):**
   - Open **`Profil`** -> **`Connected Financial Accounts (Konsep — Belum Tersedia)`**.
   - Review the Unified Illustrative Overview (`Rp2.650.000`) + partial-data warning + all **6 account states** (tap `E-Wallet Cepat Ilustrasi` to confirm `Sync Failed` never becomes `Rp0` and see `CA-06` transfer reconciliation + `CA-07` disabled disconnect preview).
   - Visit **`CA-02`** -> **`CA-03`** (read-only consent & `18+` notice) -> **`CA-04`** (confirm zero PIN/OTP fields & disabled connect button) and **`CA-08`** (static CSV preview with duplicate detection & zero file upload).
7. **Switch to `Web Desktop (1280px)` & `Gelap` Theme (~15 sec):**
   - Confirm seamless `248px` sidebar + `64px` top bar translation and dark-mode semantic tokens.

---

## 4. Safety & Isolation Reminders

- **Zero real data:** Nothing entered in this prototype touches SAKUVA's Supabase database, FastAPI backend, Flutter app, Next.js portal, or any bank/e-wallet service.
- **Zero persistence:** Refreshing the browser tab or clicking **`Reset Demo`** clears all in-memory state cleanly.
- **Do not represent mockups as live:** During any exhibition or stakeholder review, always retain the visible `Konsep — Belum Tersedia` and `Data Ilustrasi` banners for Pillar 05 and Pillar 01.
