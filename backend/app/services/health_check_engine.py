from __future__ import annotations

from datetime import date
from fractions import Fraction

from app.schemas.budgets import ConfiguredBudgetStatus
from app.schemas.health_check import (
    HealthCheckIndicator,
    HealthCheckIndicatorStatus,
    HealthCheckReadinessStatus,
    HealthCheckRecommendation,
    HealthCheckResult,
    HealthCheckScoreBand,
)
from app.services.behavior_engine import compute_elapsed_days
from app.services.financial_aggregator import (
    PeriodLedgerInput,
    _index_and_validate_ledger,
    compute_budget_statuses,
    compute_daily_trend_points,
    compute_dashboard_summary,
    jakarta_today,
)

ALGORITHM_VERSION = "HEALTH_CHECK_V1"

_MIN_CONFIRMED_DAYS_LIMITED = 5
_MIN_COVERAGE_LIMITED = Fraction(2, 5)
_MIN_CONFIRMED_DAYS_SUFFICIENT = 7
_MIN_COVERAGE_SUFFICIENT = Fraction(7, 10)
_MIN_EVALUABLE_INDICATORS_SUFFICIENT = 3
_MAX_SUMMARY_SHARE_SUFFICIENT = Fraction(1, 2)
_SUMMARY_AWARENESS_WEIGHT = Fraction(3, 5)
_SAVING_TARGET_RATIO = Fraction(1, 5)
_SAVING_DEFICIT_FLOOR_RATIO = Fraction(1, 4)
_EMERGENCY_TARGET_DAYS = Fraction(14)


def _format_rupiah(amount: int) -> str:
    sign = "-" if amount < 0 else ""
    return f"{sign}Rp{abs(amount):,}".replace(",", ".")


def _format_percent(ratio: Fraction) -> str:
    pct = round(float(ratio * 100))
    return f"{pct}%"


def _score_band_for(score: int) -> HealthCheckScoreBand:
    if score >= 80:
        return "Kebiasaan Terjaga Baik"
    if score >= 60:
        return "Cukup Terarah"
    if score >= 40:
        return "Perlu Penyesuaian Ringan"
    return "Fokus Membangun Dasar"


def _unavailable_indicator(
    key: str,
    title: str,
    status: HealthCheckIndicatorStatus,
    *,
    metric_unit: str,
    metric_label: str,
    explanation: str,
    formula_basis: str,
    limitations: list[str] | None = None,
) -> HealthCheckIndicator:
    return HealthCheckIndicator(
        key=key,  # type: ignore[arg-type]
        title=title,
        status=status,
        score=None,
        effective_weight=None,
        metric_value=None,
        metric_unit=metric_unit,
        metric_label=metric_label,
        explanation=explanation,
        formula_basis=formula_basis,
        limitations=limitations or [],
    )


def _build_unknown_indicators() -> list[HealthCheckIndicator]:
    return [
        _unavailable_indicator(
            "FINANCIAL_CONSISTENCY",
            "Konsistensi Pencatatan",
            "UNAVAILABLE",
            metric_unit="%",
            metric_label="Belum ada hari terkonfirmasi",
            explanation=(
                "Belum ada catatan harian terkonfirmasi pada periode ini. "
                "Hari tanpa catatan tidak dianggap sebagai pengeluaran Rp0."
            ),
            formula_basis="confirmed_days / elapsed_days * 100 (minimal 1 hari terkonfirmasi).",
        ),
        _unavailable_indicator(
            "SPENDING_AWARENESS",
            "Kesadaran Pengeluaran",
            "UNAVAILABLE",
            metric_unit="%",
            metric_label="Belum tersedia",
            explanation=(
                "Menunggu catatan harian terkonfirmasi (rinci, Tanpa Pengeluaran, atau Ringkasan Harian)."
            ),
            formula_basis="(detail_days + 0.60 * summary_days) / confirmed_days * 100.",
        ),
        _unavailable_indicator(
            "BUDGET_DISCIPLINE",
            "Kedisiplinan Anggaran",
            "UNAVAILABLE",
            metric_unit="%",
            metric_label="Belum tersedia",
            explanation=(
                "Memerlukan data terkonfirmasi minimal 5 hari dan anggaran aktif yang dikonfigurasi."
            ),
            formula_basis="Rata-rata skor batas anggaran per pos anggaran terkonfigurasi.",
        ),
        _unavailable_indicator(
            "SAVING_HABIT",
            "Kebiasaan Menyisihkan Dana",
            "UNAVAILABLE",
            metric_unit="%",
            metric_label="Belum tersedia",
            explanation=(
                "Memerlukan minimal 5 hari terkonfirmasi serta pemasukan tercatat dalam periode."
            ),
            formula_basis="Proporsi selisih positif (pemasukan - pengeluaran terkonfirmasi) / pemasukan.",
        ),
        _unavailable_indicator(
            "EMERGENCY_READINESS",
            "Kesiapan Dana Cadangan",
            "UNAVAILABLE",
            metric_unit="hari",
            metric_label="Belum tersedia",
            explanation=(
                "Memerlukan minimal 5 hari terkonfirmasi serta rata-rata pengeluaran terkonfirmasi harian."
            ),
            formula_basis="available_balance / rata-rata pengeluaran harian terkonfirmasi (target 14 hari).",
        ),
    ]


def _evaluate_consistency(
    confirmed_days: int,
    elapsed_days: int,
) -> HealthCheckIndicator:
    coverage_ratio = Fraction(confirmed_days, elapsed_days)
    score = round(coverage_ratio * 100)
    pct_display = round(float(coverage_ratio * 100), 1)
    return HealthCheckIndicator(
        key="FINANCIAL_CONSISTENCY",
        title="Konsistensi Pencatatan",
        status="EVALUATED",
        score=score,
        effective_weight=None,
        metric_value=pct_display,
        metric_unit="%",
        metric_label=f"{confirmed_days} dari {elapsed_days} hari terkonfirmasi ({_format_percent(coverage_ratio)})",
        explanation=(
            f"Kamu mengonfirmasi catatan pada {confirmed_days} dari {elapsed_days} hari berjalan "
            f"({_format_percent(coverage_ratio)}). Konsistensi ini membantu gambaran keuanganmu tetap akurat."
        ),
        formula_basis=(
            "Rasio hari terkonfirmasi (COMPLETE, NO_SPENDING, atau DAILY_SUMMARY) terhadap total hari "
            f"berjalan dalam jendela evaluasi ({confirmed_days}/{elapsed_days})."
        ),
        limitations=[
            "Mengukur keteraturan check-in harian saja; hari tanpa catatan tidak dihitung sebagai Rp0."
        ],
    )


def _evaluate_spending_awareness(
    detail_days: int,
    summary_days: int,
    confirmed_days: int,
) -> HealthCheckIndicator:
    awareness_ratio = (
        Fraction(detail_days) + Fraction(summary_days) * _SUMMARY_AWARENESS_WEIGHT
    ) / Fraction(confirmed_days)
    score = round(awareness_ratio * 100)
    pct_display = round(float(awareness_ratio * 100), 1)
    limitations: list[str] = []
    if summary_days > 0:
        limitations.append(
            f"{summary_days} hari dicatat melalui Ringkasan Harian (bobot kesadaran 0,60 karena tanpa rincian kategori)."
        )
    else:
        limitations.append(
            "Seluruh hari terkonfirmasi tercatat rinci atau sebagai Tanpa Pengeluaran terkonfirmasi."
        )
    return HealthCheckIndicator(
        key="SPENDING_AWARENESS",
        title="Kesadaran Pengeluaran",
        status="EVALUATED",
        score=score,
        effective_weight=None,
        metric_value=pct_display,
        metric_unit="%",
        metric_label=f"{detail_days} rinci/tanpa pengeluaran, {summary_days} ringkasan dari {confirmed_days} hari",
        explanation=(
            f"{detail_days} dari {confirmed_days} hari terkonfirmasi dicatat secara rinci atau Tanpa Pengeluaran"
            + (
                f" dan {summary_days} hari melalui Ringkasan Harian."
                if summary_days > 0
                else ", sehingga pola kategori pengeluaranmu terlihat jelas."
            )
        ),
        formula_basis=(
            f"((detail_dan_tanpa_pengeluaran ({detail_days}) + 0,60 × ringkasan_harian ({summary_days})) "
            f"/ {confirmed_days}) × 100."
        ),
        limitations=limitations,
    )


def _score_single_budget(budget: ConfiguredBudgetStatus) -> Fraction:
    utilization = Fraction(budget.actual_expense, budget.budget_amount)
    if utilization <= 1:
        return Fraction(100)
    if utilization <= Fraction(3, 2):
        return Fraction(100) - ((utilization - 1) / Fraction(1, 2)) * 60
    return Fraction(20)


def _evaluate_budget_discipline(
    configured_budgets: list[ConfiguredBudgetStatus],
    *,
    summary_days: int,
) -> HealthCheckIndicator:
    if not configured_budgets:
        return _unavailable_indicator(
            "BUDGET_DISCIPLINE",
            "Kedisiplinan Anggaran",
            "NOT_CONFIGURED",
            metric_unit="%",
            metric_label="Belum ada anggaran terkonfigurasi",
            explanation=(
                "Kamu belum mengatur anggaran untuk periode ini, sehingga indikator Kedisiplinan Anggaran "
                "dikeluarkan dari rata-rata tanpa penalti skor."
            ),
            formula_basis="Rata-rata skor batas anggaran terkonfigurasi (budget_amount > 0).",
            limitations=[
                "Indikator opsional yang belum dikonfigurasi tidak menurunkan bobot skor akhir."
            ],
        )

    sub_scores = [_score_single_budget(b) for b in configured_budgets]
    mean_score = sum(sub_scores, Fraction(0)) / len(sub_scores)
    score = round(mean_score)

    within_limit = sum(
        1 for b in configured_budgets if Fraction(b.actual_expense, b.budget_amount) <= 1
    )
    over_limit = len(configured_budgets) - within_limit
    utilizations = [Fraction(b.actual_expense, b.budget_amount) for b in configured_budgets]
    avg_util = sum(utilizations, Fraction(0)) / len(utilizations)
    avg_util_pct = round(float(avg_util * 100), 1)

    limitations = [
        "Aturan kesehatan memberi skor penuh pada pemakaian ≤100% batas anggaran; peringatan Ritme Saku "
        "(BUDGET_EXCEEDED) tetap aktif mulai tepat ≥100%."
    ]
    if summary_days > 0:
        limitations.append(
            "Total dari Ringkasan Harian tidak dipecah per kategori, sehingga hanya memengaruhi anggaran total periode."
        )

    return HealthCheckIndicator(
        key="BUDGET_DISCIPLINE",
        title="Kedisiplinan Anggaran",
        status="EVALUATED",
        score=score,
        effective_weight=None,
        metric_value=avg_util_pct,
        metric_unit="%",
        metric_label=f"{within_limit} dari {len(configured_budgets)} pos anggaran ≤100%",
        explanation=(
            f"{within_limit} dari {len(configured_budgets)} pos anggaran berjalan dalam batas (≤100%)"
            + (
                f" dan {over_limit} pos melampaui batas."
                if over_limit > 0
                else "."
            )
            + " Catatan: peringatan Ritme Saku aktif mulai tepat 100%."
        ),
        formula_basis=(
            "Per pos: ≤100% = 100; 100%–150% turun linear ke 40; >150% = batas bawah 20; dirata-ratakan merata."
        ),
        limitations=limitations,
    )


def _evaluate_saving_habit(
    *,
    total_income: int,
    total_confirmed_expense: int,
) -> HealthCheckIndicator:
    if total_income <= 0:
        return _unavailable_indicator(
            "SAVING_HABIT",
            "Kebiasaan Menyisihkan Dana",
            "UNAVAILABLE_NO_INCOME_BASELINE",
            metric_unit="%",
            metric_label="Belum ada pemasukan tercatat",
            explanation=(
                "Belum ada pemasukan tercatat pada periode ini, sehingga rasio penyisihan dana "
                "dikeluarkan sementara dari perhitungan skor tanpa penalti."
            ),
            formula_basis="(total_pemasukan - pengeluaran_terkonfirmasi) / total_pemasukan.",
            limitations=[
                "Proksi surplus periode SAKUVA; belum mencatat tabungan di luar aplikasi."
            ],
        )

    net_surplus = total_income - total_confirmed_expense
    retention = Fraction(net_surplus, total_income)
    if retention >= _SAVING_TARGET_RATIO:
        score = 100
    elif retention >= 0:
        score = 50 + round((retention / _SAVING_TARGET_RATIO) * 50)
    elif retention >= -_SAVING_DEFICIT_FLOOR_RATIO:
        score = 25 + round(
            ((retention + _SAVING_DEFICIT_FLOOR_RATIO) / _SAVING_DEFICIT_FLOOR_RATIO) * 25
        )
    else:
        score = 20

    retention_pct = round(float(retention * 100), 1)
    return HealthCheckIndicator(
        key="SAVING_HABIT",
        title="Kebiasaan Menyisihkan Dana",
        status="EVALUATED",
        score=score,
        effective_weight=None,
        metric_value=retention_pct,
        metric_unit="%",
        metric_label=f"Rasio sisa dana {retention_pct:.1f}% dari pemasukan tercatat",
        explanation=(
            f"Dari pemasukan tercatat {_format_rupiah(total_income)}, selisih terhadap pengeluaran terkonfirmasi "
            f"({_format_rupiah(total_confirmed_expense)}) adalah {_format_rupiah(net_surplus)} "
            f"({retention_pct:.1f}%). Rasio ini dihitung proporsional terhadap uang sakumu, bukan dari besar kecilnya nominal."
        ),
        formula_basis=(
            "Target rasio sisa ≥20% = 100; 0%–20% = 50–100; defisit s.d. -25% = 25–50; di bawah -25% = batas bawah 20."
        ),
        limitations=[
            "Merupakan indikator proksi dari arus kas tercatat di periode SAKUVA (belum membaca tabungan atau aset di luar aplikasi)."
        ],
    )


def _evaluate_emergency_readiness(
    *,
    available_balance: int,
    total_confirmed_expense: int,
    confirmed_days: int,
) -> HealthCheckIndicator:
    if confirmed_days <= 0 or total_confirmed_expense <= 0:
        return _unavailable_indicator(
            "EMERGENCY_READINESS",
            "Kesiapan Dana Cadangan",
            "NO_EXPENSE_BASELINE",
            metric_unit="hari",
            metric_label="Belum ada pembanding pengeluaran harian",
            explanation=(
                "Pengeluaran terkonfirmasi pada hari yang sudah dikonfirmasi bernilai Rp0, sehingga daya tahan "
                "harian tidak dapat dihitung dan dikeluarkan sementara dari skor akhir."
            ),
            formula_basis="available_balance / rata-rata pengeluaran harian terkonfirmasi (target 14 hari).",
            limitations=[
                "Tidak menganggap nol pengeluaran sebagai cadangan tak terbatas; hanya mengevaluasi saldo periode tercatat."
            ],
        )

    avg_daily_expense = Fraction(total_confirmed_expense, confirmed_days)
    if available_balance <= 0:
        buffer_days = Fraction(0)
        score = 20
    else:
        buffer_days = Fraction(available_balance, avg_daily_expense)
        if buffer_days >= _EMERGENCY_TARGET_DAYS:
            score = 100
        else:
            score = 20 + round((buffer_days / _EMERGENCY_TARGET_DAYS) * 80)

    buffer_days_display = round(float(buffer_days), 1)
    avg_daily_int = round(avg_daily_expense)
    return HealthCheckIndicator(
        key="EMERGENCY_READINESS",
        title="Kesiapan Dana Cadangan",
        status="EVALUATED",
        score=score,
        effective_weight=None,
        metric_value=buffer_days_display,
        metric_unit="hari",
        metric_label=f"Estimasi daya tahan {buffer_days_display:.1f} hari (target 14 hari)",
        explanation=(
            f"Saldo tercatat {_format_rupiah(available_balance)} setara sekitar {buffer_days_display:.1f} hari "
            f"rata-rata pengeluaran terkonfirmasimu ({_format_rupiah(avg_daily_int)}/hari)."
        ),
        formula_basis=(
            "saldo_periode / rata-rata_pengeluaran_harian_terkonfirmasi: ≥14 hari = 100; 0–14 hari diskalakan 20–100; ≤Rp0 = 20."
        ),
        limitations=[
            "Indikator proksi dari saldo periode aktif di SAKUVA saja; tidak menggantikan dana darurat di rekening terpisah."
        ],
    )


def _build_recommendations(
    *,
    readiness_status: HealthCheckReadinessStatus,
    confirmed_days: int,
    unconfirmed_days: int,
    summary_days: int,
    indicators: list[HealthCheckIndicator],
    overall_score: int | None,
) -> list[HealthCheckRecommendation]:
    by_key = {ind.key: ind for ind in indicators}
    recs: list[HealthCheckRecommendation] = []

    if readiness_status == "UNKNOWN":
        recs.append(
            HealthCheckRecommendation(
                key="START_DAILY_CHECKIN",
                title="Mulai check-in harian",
                description=(
                    "Catat pengeluaran hari ini, tandai 'Tidak Ada Pengeluaran' jika memang Rp0, "
                    "atau gunakan Ringkasan Harian agar evaluasi mulai terbentuk."
                ),
                action_target="TRACKING",
                priority="HIGH",
            )
        )
        return recs

    if readiness_status == "INSUFFICIENT":
        recs.append(
            HealthCheckRecommendation(
                key="COMPLETE_MIN_TRACKING",
                title="Lengkapi minimal 5 hari terkonfirmasi",
                description=(
                    f"Saat ini ada {confirmed_days} hari terkonfirmasi. Konfirmasi beberapa hari lagi "
                    "hingga minimal 5 hari (≥40% periode berjalan) untuk membuka skor ringkas."
                ),
                action_target="TRACKING",
                priority="HIGH",
            )
        )
        return recs

    if unconfirmed_days > 0:
        recs.append(
            HealthCheckRecommendation(
                key="FILL_UNCONFIRMED_DAYS",
                title="Konfirmasi hari yang masih kosong",
                description=(
                    f"Masih ada {unconfirmed_days} hari berjalan yang belum terkonfirmasi. "
                    "Menandai hari tanpa pengeluaran membantu membedakan Rp0 dari data kosong."
                ),
                action_target="TRACKING",
                priority="HIGH" if readiness_status == "LIMITED" else "MEDIUM",
            )
        )

    budget_ind = by_key["BUDGET_DISCIPLINE"]
    if budget_ind.status == "NOT_CONFIGURED":
        recs.append(
            HealthCheckRecommendation(
                key="CONFIGURE_BUDGETS",
                title="Atur batas anggaran sederhana",
                description=(
                    "Menambahkan anggaran total atau per kategori membantu mengevaluasi kecocokan pengeluaran dengan rencanamu."
                ),
                action_target="BUDGETS",
                priority="MEDIUM",
            )
        )
    elif budget_ind.status == "EVALUATED" and budget_ind.score is not None and budget_ind.score < 80:
        recs.append(
            HealthCheckRecommendation(
                key="REVIEW_BUDGET_PRIORITIES",
                title="Tinjau pos anggaran yang mendekati batas",
                description=(
                    "Gunakan halaman Anggaran atau uji penyesuaian di What If? untuk menjaga pengeluaran tetap nyaman hingga akhir periode."
                ),
                action_target="BUDGETS",
                priority="HIGH" if budget_ind.score < 60 else "MEDIUM",
            )
        )

    awareness_ind = by_key["SPENDING_AWARENESS"]
    if summary_days > 0 and awareness_ind.score is not None and awareness_ind.score < 85:
        recs.append(
            HealthCheckRecommendation(
                key="ADD_ITEMIZED_DETAILS",
                title="Tambahkan catatan rinci pada pos utama",
                description=(
                    "Ringkasan Harian tetap membantu menjaga rekor check-in, dan pencatatan rinci pada hari-hari utama "
                    "memperjelas pola kategori."
                ),
                action_target="TRANSACTIONS",
                priority="MEDIUM",
            )
        )

    saving_ind = by_key["SAVING_HABIT"]
    emergency_ind = by_key["EMERGENCY_READINESS"]
    if saving_ind.status == "UNAVAILABLE_NO_INCOME_BASELINE":
        recs.append(
            HealthCheckRecommendation(
                key="RECORD_PERIOD_INCOME",
                title="Catat pemasukan uang saku periode ini",
                description=(
                    "Mencatat uang saku atau pemasukan membuka evaluasi rasio penyisihan dana yang proporsional."
                ),
                action_target="TRANSACTIONS",
                priority="LOW",
            )
        )
    elif (
        (saving_ind.score is not None and saving_ind.score < 70)
        or (emergency_ind.score is not None and emergency_ind.score < 60)
    ):
        recs.append(
            HealthCheckRecommendation(
                key="EXPLORE_FORECAST_AND_SCENARIO",
                title="Tinjau proyeksi dan uji keputusan",
                description=(
                    "Bandingkan daya tahan saldo di Prediksi Saku atau uji penyesuaian rencana pembelian dan anggaran di What If?."
                ),
                action_target="FORECAST",
                priority="MEDIUM",
            )
        )

    if not recs and overall_score is not None:
        recs.append(
            HealthCheckRecommendation(
                key="KEEP_STEADY_HABITS",
                title="Pertahankan ritme pencatatan harian",
                description=(
                    "Kebiasaan pencatatan dan penyisihan danamu sudah terjaga baik. Cek Prediksi Saku secara berkala untuk memantau sisa periode."
                ),
                action_target="FORECAST",
                priority="LOW",
            )
        )

    return recs[:4]


def compute_financial_health_check(
    ledger: PeriodLedgerInput | None,
    *,
    as_of_date: date | None = None,
) -> HealthCheckResult:
    """Compute a stateless, deterministic, explainable Financial Health Check result.

    Enforces fail-closed detail-vs-summary validation via _index_and_validate_ledger()
    and an exhaustive, mutually exclusive four-state readiness model (P22-D01/P22-D02).
    """
    target_date = as_of_date or jakarta_today()

    if ledger is None:
        indicators = _build_unknown_indicators()
        return HealthCheckResult(
            algorithm_version=ALGORITHM_VERSION,
            as_of_date=target_date,
            period_id=None,
            period_name=None,
            evaluation_start_date=None,
            evaluation_end_date=None,
            readiness_status="UNKNOWN",
            confirmed_days=0,
            elapsed_days=0,
            detail_confirmed_days=0,
            summary_confirmed_days=0,
            unconfirmed_days=0,
            overall_score=None,
            score_band=None,
            score_suppressed=True,
            has_limitation_banner=False,
            suppression_reason=(
                "Belum ada periode keuangan aktif atau catatan harian terkonfirmasi untuk dievaluasi."
            ),
            summary_explanation=(
                "Belum ada catatan harian terkonfirmasi pada periode ini. Hari tanpa catatan tidak dianggap Rp0—"
                "mulai check-in harian agar SAKUVA bisa menyusun gambaran kebiasaanmu."
            ),
            indicators=indicators,
            limitations=[
                "Belum ditemukan periode keuangan aktif dengan hari terkonfirmasi pada tanggal evaluasi.",
                "Hari tanpa catatan tidak pernah dianggap sebagai Rp0.",
            ],
            recommendations=_build_recommendations(
                readiness_status="UNKNOWN",
                confirmed_days=0,
                unconfirmed_days=0,
                summary_days=0,
                indicators=indicators,
                overall_score=None,
            ),
        )

    # Pre-gate: Fail closed with HTTP 409 CONFLICT on detail vs DAILY_SUMMARY conflict.
    _, _, tracking_by_date = _index_and_validate_ledger(ledger)

    elapsed_days, _ = compute_elapsed_days(
        ledger.period.start_date,
        ledger.period.end_date,
        target_date,
    )

    if elapsed_days == 0:
        indicators = _build_unknown_indicators()
        return HealthCheckResult(
            algorithm_version=ALGORITHM_VERSION,
            as_of_date=target_date,
            period_id=ledger.period.id,
            period_name=ledger.period.name,
            evaluation_start_date=None,
            evaluation_end_date=None,
            readiness_status="UNKNOWN",
            confirmed_days=0,
            elapsed_days=0,
            detail_confirmed_days=0,
            summary_confirmed_days=0,
            unconfirmed_days=0,
            overall_score=None,
            score_band=None,
            score_suppressed=True,
            has_limitation_banner=False,
            suppression_reason=(
                "Periode belum mulai berjalan pada tanggal evaluasi yang dipilih."
            ),
            summary_explanation=(
                "Belum ada catatan harian terkonfirmasi pada periode ini. Hari tanpa catatan tidak dianggap Rp0—"
                "mulai check-in harian agar SAKUVA bisa menyusun gambaran kebiasaanmu."
            ),
            indicators=indicators,
            limitations=[
                "Tanggal evaluasi berada sebelum tanggal mulai periode.",
            ],
            recommendations=_build_recommendations(
                readiness_status="UNKNOWN",
                confirmed_days=0,
                unconfirmed_days=0,
                summary_days=0,
                indicators=indicators,
                overall_score=None,
            ),
        )

    eval_start = ledger.period.start_date
    eval_end = min(target_date, ledger.period.end_date)

    detail_confirmed_days = 0
    summary_confirmed_days = 0
    for tracking_date, record in tracking_by_date.items():
        if tracking_date < eval_start or tracking_date > eval_end:
            continue
        if record.status in ("COMPLETE", "NO_SPENDING"):
            detail_confirmed_days += 1
        elif record.status == "DAILY_SUMMARY":
            summary_confirmed_days += 1

    confirmed_days = detail_confirmed_days + summary_confirmed_days
    unconfirmed_days = elapsed_days - confirmed_days

    # Step 1 -> UNKNOWN
    if confirmed_days == 0:
        indicators = _build_unknown_indicators()
        return HealthCheckResult(
            algorithm_version=ALGORITHM_VERSION,
            as_of_date=target_date,
            period_id=ledger.period.id,
            period_name=ledger.period.name,
            evaluation_start_date=eval_start,
            evaluation_end_date=eval_end,
            readiness_status="UNKNOWN",
            confirmed_days=0,
            elapsed_days=elapsed_days,
            detail_confirmed_days=0,
            summary_confirmed_days=0,
            unconfirmed_days=unconfirmed_days,
            overall_score=None,
            score_band=None,
            score_suppressed=True,
            has_limitation_banner=False,
            suppression_reason=(
                "Belum ada hari terkonfirmasi (COMPLETE, NO_SPENDING, atau DAILY_SUMMARY) pada periode berjalan."
            ),
            summary_explanation=(
                "Belum ada catatan harian terkonfirmasi pada periode ini. Hari tanpa catatan tidak dianggap Rp0—"
                "mulai check-in harian agar SAKUVA bisa menyusun gambaran kebiasaanmu."
            ),
            indicators=indicators,
            limitations=[
                f"Dari {elapsed_days} hari berjalan, belum ada hari yang terkonfirmasi.",
                "Hari tanpa catatan atau status INCOMPLETE/UNKNOWN tidak pernah dianggap Rp0.",
            ],
            recommendations=_build_recommendations(
                readiness_status="UNKNOWN",
                confirmed_days=0,
                unconfirmed_days=unconfirmed_days,
                summary_days=0,
                indicators=indicators,
                overall_score=None,
            ),
        )

    coverage_ratio = Fraction(confirmed_days, elapsed_days)
    consistency_ind = _evaluate_consistency(confirmed_days, elapsed_days)

    # Step 2 -> INSUFFICIENT
    if confirmed_days < _MIN_CONFIRMED_DAYS_LIMITED or coverage_ratio < _MIN_COVERAGE_LIMITED:
        insufficient_indicators = [
            consistency_ind,
            _unavailable_indicator(
                "SPENDING_AWARENESS",
                "Kesadaran Pengeluaran",
                "INSUFFICIENT_DATA",
                metric_unit="%",
                metric_label="Menunggu minimal 5 hari terkonfirmasi (≥40%)",
                explanation=(
                    "Belum dievaluasi agar hasil tidak bias oleh terlalu sedikit hari terkonfirmasi."
                ),
                formula_basis="(detail_days + 0.60 * summary_days) / confirmed_days * 100.",
            ),
            _unavailable_indicator(
                "BUDGET_DISCIPLINE",
                "Kedisiplinan Anggaran",
                "INSUFFICIENT_DATA",
                metric_unit="%",
                metric_label="Menunggu minimal 5 hari terkonfirmasi (≥40%)",
                explanation=(
                    "Belum dievaluasi sampai cakupan hari terkonfirmasi mencapai batas minimum."
                ),
                formula_basis="Rata-rata skor batas anggaran terkonfigurasi.",
            ),
            _unavailable_indicator(
                "SAVING_HABIT",
                "Kebiasaan Menyisihkan Dana",
                "INSUFFICIENT_DATA",
                metric_unit="%",
                metric_label="Menunggu minimal 5 hari terkonfirmasi (≥40%)",
                explanation=(
                    "Belum dievaluasi sampai cakupan hari terkonfirmasi mencapai batas minimum."
                ),
                formula_basis="(total_pemasukan - pengeluaran_terkonfirmasi) / total_pemasukan.",
            ),
            _unavailable_indicator(
                "EMERGENCY_READINESS",
                "Kesiapan Dana Cadangan",
                "INSUFFICIENT_DATA",
                metric_unit="hari",
                metric_label="Menunggu minimal 5 hari terkonfirmasi (≥40%)",
                explanation=(
                    "Belum dievaluasi sampai cakupan hari terkonfirmasi mencapai batas minimum."
                ),
                formula_basis="available_balance / rata-rata pengeluaran harian terkonfirmasi.",
            ),
        ]
        return HealthCheckResult(
            algorithm_version=ALGORITHM_VERSION,
            as_of_date=target_date,
            period_id=ledger.period.id,
            period_name=ledger.period.name,
            evaluation_start_date=eval_start,
            evaluation_end_date=eval_end,
            readiness_status="INSUFFICIENT",
            confirmed_days=confirmed_days,
            elapsed_days=elapsed_days,
            detail_confirmed_days=detail_confirmed_days,
            summary_confirmed_days=summary_confirmed_days,
            unconfirmed_days=unconfirmed_days,
            overall_score=None,
            score_band=None,
            score_suppressed=True,
            has_limitation_banner=False,
            suppression_reason=(
                f"Data terkonfirmasi baru {confirmed_days} dari {elapsed_days} hari berjalan "
                f"({_format_percent(coverage_ratio)}). Minimal 5 hari terkonfirmasi dan ≥40% cakupan periode."
            ),
            summary_explanation=(
                f"Data terkonfirmasi baru {confirmed_days} dari {elapsed_days} hari berjalan. "
                "Untuk menjaga keakuratan, skor ringkas belum ditampilkan sampai minimal 5 hari "
                "terkonfirmasi (≥40% periode berjalan)."
            ),
            indicators=insufficient_indicators,
            limitations=[
                "Skor gabungan belum ditampilkan untuk mencegah penilaian yang menyesatkan dari data terlalu sedikit.",
                "Konsistensi Pencatatan tetap ditampilkan sebagai informasi cakupan data faktual.",
            ],
            recommendations=_build_recommendations(
                readiness_status="INSUFFICIENT",
                confirmed_days=confirmed_days,
                unconfirmed_days=unconfirmed_days,
                summary_days=summary_confirmed_days,
                indicators=insufficient_indicators,
                overall_score=None,
            ),
        )

    # Candidate evaluation for LIMITED or SUFFICIENT (confirmed_days >= 5 and coverage >= 40%)
    window_ledger = PeriodLedgerInput(
        period=ledger.period,
        incomes=[
            inc
            for inc in ledger.incomes
            if eval_start <= inc.transaction_date <= eval_end
        ],
        expenses=[
            exp
            for exp in ledger.expenses
            if eval_start <= exp.transaction_date <= eval_end
        ],
        daily_summaries=[
            s
            for s in ledger.daily_summaries
            if eval_start <= s.tracking_date <= eval_end
        ],
        daily_tracking=[
            rec
            for rec in ledger.daily_tracking
            if eval_start <= rec.tracking_date <= eval_end
        ],
        budgets=ledger.budgets,
        categories_by_id=ledger.categories_by_id,
    )
    dashboard = compute_dashboard_summary(window_ledger, as_of_date=target_date)
    confirmed_points = compute_daily_trend_points(
        window_ledger,
        start_date=eval_start,
        end_date=eval_end,
    )
    total_confirmed_expense = sum(point.total_expense for point in confirmed_points)

    configured_budgets = [
        item for item in compute_budget_statuses(window_ledger) if item.configured
    ]

    awareness_ind = _evaluate_spending_awareness(
        detail_confirmed_days,
        summary_confirmed_days,
        confirmed_days,
    )
    budget_ind = _evaluate_budget_discipline(
        configured_budgets,
        summary_days=summary_confirmed_days,
    )
    saving_ind = _evaluate_saving_habit(
        total_income=dashboard.total_income,
        total_confirmed_expense=total_confirmed_expense,
    )
    emergency_ind = _evaluate_emergency_readiness(
        available_balance=dashboard.available_balance,
        total_confirmed_expense=total_confirmed_expense,
        confirmed_days=confirmed_days,
    )

    raw_indicators = [
        consistency_ind,
        awareness_ind,
        budget_ind,
        saving_ind,
        emergency_ind,
    ]
    evaluated_indicators = [ind for ind in raw_indicators if ind.status == "EVALUATED"]
    evaluable_count = len(evaluated_indicators)
    summary_share = Fraction(summary_confirmed_days, confirmed_days)

    # Step 3 -> SUFFICIENT vs Step 4 -> LIMITED (exhaustive fallback)
    is_sufficient = (
        confirmed_days >= _MIN_CONFIRMED_DAYS_SUFFICIENT
        and coverage_ratio >= _MIN_COVERAGE_SUFFICIENT
        and evaluable_count >= _MIN_EVALUABLE_INDICATORS_SUFFICIENT
        and consistency_ind.status == "EVALUATED"
        and awareness_ind.status == "EVALUATED"
        and summary_share <= _MAX_SUMMARY_SHARE_SUFFICIENT
    )

    readiness_status: HealthCheckReadinessStatus = (
        "SUFFICIENT" if is_sufficient else "LIMITED"
    )
    has_limitation_banner = not is_sufficient

    weight_float = round(float(Fraction(1, evaluable_count)), 6)
    weighted_indicators = [
        ind.model_copy(
            update={
                "effective_weight": weight_float if ind.status == "EVALUATED" else None
            }
        )
        for ind in raw_indicators
    ]

    overall_score = round(
        sum(Fraction(ind.score or 0) for ind in evaluated_indicators)
        / evaluable_count
    )
    score_band = _score_band_for(overall_score)

    limitations: list[str] = []
    if unconfirmed_days > 0:
        limitations.append(
            f"Terdapat {unconfirmed_days} hari berjalan yang belum terkonfirmasi dan tidak dianggap Rp0."
        )
    if confirmed_days < _MIN_CONFIRMED_DAYS_SUFFICIENT:
        limitations.append(
            f"Baru {confirmed_days} hari terkonfirmasi (target kesiapan penuh minimal 7 hari)."
        )
    if coverage_ratio < _MIN_COVERAGE_SUFFICIENT:
        limitations.append(
            f"Cakupan periode saat ini {_format_percent(coverage_ratio)} (di bawah 70% untuk kesiapan penuh)."
        )
    if summary_share > _MAX_SUMMARY_SHARE_SUFFICIENT:
        limitations.append(
            "Lebih dari separuh hari terkonfirmasi menggunakan Ringkasan Harian tanpa rincian kategori."
        )
    if evaluable_count < _MIN_EVALUABLE_INDICATORS_SUFFICIENT:
        limitations.append(
            f"Hanya {evaluable_count} dari 5 indikator yang memiliki data dasar; indikator lain dikecualikan tanpa penalti."
        )
    if not configured_budgets:
        limitations.append(
            "Kedisiplinan Anggaran tidak dihitung karena belum ada anggaran terkonfigurasi."
        )
    limitations.append(
        "Evaluasi ini bersifat informasional berbasis data SAKUVA periode aktif, bukan skor kredit atau nasihat keuangan profesional."
    )

    if readiness_status == "SUFFICIENT":
        summary_explanation = (
            f"Data periode ini cukup lengkap ({confirmed_days} dari {elapsed_days} hari terkonfirmasi) "
            f"untuk menampilkan gambaran kebiasaan pengelolaan uang sakumu secara transparan "
            f"({evaluable_count} indikator dievaluasi merata)."
        )
    else:
        summary_explanation = (
            f"Gambaran kebiasaan sudah dapat dihitung dengan keterbatasan ({confirmed_days} dari {elapsed_days} "
            f"hari terkonfirmasi; {evaluable_count} indikator aktif). Jadikan hasil ini panduan awal, bukan penilaian mutlak."
        )

    return HealthCheckResult(
        algorithm_version=ALGORITHM_VERSION,
        as_of_date=target_date,
        period_id=ledger.period.id,
        period_name=ledger.period.name,
        evaluation_start_date=eval_start,
        evaluation_end_date=eval_end,
        readiness_status=readiness_status,
        confirmed_days=confirmed_days,
        elapsed_days=elapsed_days,
        detail_confirmed_days=detail_confirmed_days,
        summary_confirmed_days=summary_confirmed_days,
        unconfirmed_days=unconfirmed_days,
        overall_score=overall_score,
        score_band=score_band,
        score_suppressed=False,
        has_limitation_banner=has_limitation_banner,
        suppression_reason=None,
        summary_explanation=summary_explanation,
        indicators=weighted_indicators,
        limitations=limitations,
        recommendations=_build_recommendations(
            readiness_status=readiness_status,
            confirmed_days=confirmed_days,
            unconfirmed_days=unconfirmed_days,
            summary_days=summary_confirmed_days,
            indicators=weighted_indicators,
            overall_score=overall_score,
        ),
    )
