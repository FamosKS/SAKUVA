# SAKUVA Lean Product Pivot — December 2026

**Status:** Product direction for the next validation cycle  
**Operating posture:** Functional product / pre-pilot  
**Decision:** Stop expanding the feature catalogue. Make one customer problem and one repeat-use loop work.

## 1. Product thesis

SAKUVA helps university students who manage a recurring allowance understand whether their spending pace is likely to outlast the current period, and test a money decision before committing to it.

The product is not positioned as a bank, wallet, investment adviser, credit score, all-purpose financial education platform, or automatic bank aggregator.

**Core promise:** Record what happened. See the spending pattern. Estimate what may happen next. Test a decision before acting.

## 2. First customer wedge

Start with university students aged **18+** who:
- receive a weekly or monthly allowance or recurring transfer;
- manage most day-to-day spending themselves;
- sometimes run short before the next allowance;
- are willing to enter transactions manually for a short pilot.

This is an initial learning segment, not a claim that the full 17–20 market has been validated. Under-18 participation remains out of the first pilot until consent, institutional, and privacy requirements are reviewed.

## 3. The one repeat-use loop

1. **Record:** manually record income and expenses; maintain a period budget.
2. **Confirm:** use daily tracking to distinguish a confirmed zero-spend day from an unknown or incomplete day.
3. **Understand:** Ritme Saku surfaces explainable behavior signals.
4. **Anticipate:** Prediksi Saku estimates the near-term spending/cash-flow direction only when the data-quality gate permits it.
5. **Decide:** What If? compares a user-defined purchase, saving, or spending-reduction assumption against actual starting data without mutating real transactions or balances.

The central product is the connected loop, not the number of screens.

## 4. Keep, reduce, defer

| Capability | Decision | Reason |
|---|---|---|
| Transactions and period ledger | **KEEP — CORE** | Required source of truth. |
| Budgets | **KEEP — CORE** | Makes spending pace meaningful against user intent. |
| Daily tracking/check-in | **KEEP — SUPPORTING** | Protects data quality; unknown days must never be treated as Rp0. |
| Ritme Saku | **KEEP — FLAGSHIP** | Three understandable behavior rules: budget exceeded, high spending pace, category spending spike. |
| Prediksi Saku | **KEEP — FLAGSHIP** | A qualified 7-day trend estimate with a minimum confirmed-data gate and explicit quality disclosure. |
| What If? | **KEEP — DECISION TOOL** | Tests purchase, savings, and reduction assumptions using a read-only actual-data snapshot. |
| Financial Health Check | **DEFER / REMOVE FROM PRIMARY NAV** | A composite score adds explanation burden and is not yet proven to change user behavior. Keep its code and route for controlled evaluation. |
| Scenario Lab | **DEFER / REMOVE FROM PRIMARY NAV** | Overlaps with What If? as a decision simulation; do not maintain two competing entry points before proving demand. Preserve the route and implementation; legacy Health Check recommendations are redirected to What If?. |
| Learning Companion | **SUPPORTING / CONTEXTUAL ONLY** | Keep short relevant guidance where it helps interpret an insight; do not market it as a standalone learning platform. |
| Connected accounts / bank aggregation | **OUT OF MVP** | Not currently available; no implied integration or automatic access. |
| Safe-to-Spend | **NOT A PROMISED CAPABILITY** | Continue showing the honest not-configured state; do not market it as active automation. |
| Admin analytics and CMS | **OPERATIONS ONLY** | Not a customer-facing differentiator; retain aggregate-only privacy controls. |

These decisions are product-surface decisions. Deferred routes and data structures are not deleted in this iteration. No production data or database migrations are changed.

## 5. Competitive position

Personal finance and budgeting apps already cover transaction logging, budgets, account aggregation, alerts, and increasingly AI-driven assistance. SAKUVA should not claim category-wide novelty.

The testable angle is narrower:
- allowance-period orientation rather than a generic household ledger;
- explicit daily data confirmation before interpreting spending trends;
- transparent behavior signals that expose rule, threshold, and period;
- estimates suppressed or qualified when the input data is weak;
- a read-only scenario tool that labels actuals, assumptions, and estimates separately.

These are product hypotheses to test against alternatives users already use, including spreadsheets, banking apps, and Indonesian personal-finance apps. They are not yet proven competitive advantages.

## 6. Product surface after the pivot

Primary web navigation:
- Beranda
- Transaksi
- Anggaran
- Tracking Harian
- Ritme Saku
- Simulasi Keputusan (What If?)
- Profil

Prediksi Saku is reached from Ritme Saku so analysis appears as one journey. On Android, the five bottom tabs remain unchanged; the Beranda tool strip now points only to Ritme Saku, and Prediksi Saku is a contextual next step inside Insight. Dashboard shortcuts for Health Check and Learning Companion are removed. Those routes remain available for compatibility and evaluation, with Health Check and short guidance kept as secondary actions inside Insight. Scenario Lab is removed from the dashboard, budget shortcuts, and What If? cross-link; its route and implementation remain available for future evaluation but are not part of the first pilot journey.

## 7. Validation plan — 30 to 45 days

### Before the pilot
- Recruit 15–20 students aged 18+ for problem and usability interviews.
- Observe whether users can set up a period, add transactions, confirm days, understand a Ritme Saku signal, and use What If? without coaching.
- Test prediction output against subsequent actual values; report MAE/WAPE only on eligible samples and disclose sample size.
- Verify that no incomplete or unknown date is silently interpreted as zero.

### Pilot
- One campus/community cohort first; add a second only if onboarding and data quality are stable.
- Proposed target: 30–50 participants for the first cohort, not a success claim.
- Run for 4–6 weeks.
- Interview participants at start, midpoint, and end.

### Metrics to record
- Activation: user completes setup, records at least 5 confirmed days, and sees their first usable insight.
- Weekly active users: at least one meaningful finance action in a seven-day period.
- Retention: D7 and D30 by cohort.
- Core-loop completion: percentage who progress from recording to viewing a signal and opening a decision simulation.
- Prediction quality: MAE/WAPE, eligible prediction count, and data-quality distribution.
- Trust: percentage who correctly distinguish actual data from estimates.
- Monetization: willingness-to-pay interviews and a small price test only after repeat use exists.

Do not present targets as results. Do not invent users, retention, revenue, conversion, prediction accuracy, or institutional agreements.

## 8. Stop / continue gates

**Continue product investment only if:**
- users understand the value without a guided explanation;
- users return to record or review their spending;
- Ritme Saku and/or Prediksi Saku changes a real financial decision;
- the data-quality gate prevents misleading outputs;
- at least some users indicate credible willingness to pay or an institution agrees to sponsor a pilot.

**Re-scope if:**
- users only want transaction logging;
- users abandon manual tracking before enough data accumulates;
- insights are ignored or feel like generic warnings;
- prediction error is not useful relative to a simple baseline;
- What If? is rarely opened.

## 9. Business model hypothesis

Do not launch paid subscriptions yet.

Potential sequence:
1. Free individual pilot to learn the core loop.
2. Test a modest individual Plus tier only for demonstrably repeated decision-support value.
3. Explore campus-sponsored cohorts or a small institutional financial-literacy program.

Institutional sales, pricing, and paid conversion are unvalidated. Avoid selling identifiable financial data; institution reporting must remain aggregate, privacy-protective, and subject to consent and legal review.

## 10. Non-negotiable product controls

- Rupiah values remain integer IDR.
- All user-facing time and period interpretation remains Asia/Jakarta.
- Actual, assumption, and estimate stay visually and semantically distinct.
- INCOMPLETE and UNKNOWN are not zero spending.
- Do not add synthetic transactions to production.
- Do not expose individual financial records to admins.
- No bank aggregation, payments, credit scoring, investment advice, or AI-generated financial recommendations are claimed.
- Do not run destructive production migrations as part of this pivot.

## 11. Immediate engineering scope

This first iteration makes only reversible presentation and positioning changes:
- reduce main web navigation to the core loop;
- expose Prediksi Saku from Ritme Saku instead of giving it another global nav slot;
- revise landing-page messaging to lead with the spending-pacing problem;
- rewrite README to describe actual capabilities and pre-pilot limitations;
- retain deferred routes and implementation to avoid destructive dependency churn.

Next implementation waves require real-user evidence. No feature expansion is authorized by this document alone.
