from __future__ import annotations

from dataclasses import dataclass
from typing import Iterable
from uuid import UUID

from app.schemas.learning import (
    ALLOWED_ACTION_TARGETS,
    ActionTarget,
    ContextualGuidanceItem,
    ContextualGuidanceMatch,
    GuidanceContextType,
    LearningCompletionStatus,
)

# Deterministic server-side priority order for contextual financial guidance.
# Copy is supportive, non-judgmental Indonesian and never exposes personal balances or transactions.
_CONTEXT_PRIORITY: tuple[tuple[GuidanceContextType, str, str], ...] = (
    (
        "BEHAVIOR_RULE",
        "BUDGET_EXCEEDED",
        "Disarankan karena ada anggaran yang sudah mencapai atau melampaui batas pada Ritme Saku.",
    ),
    (
        "FORECAST_QUALITY",
        "OVER_BUDGET_PROJECTION",
        "Disarankan karena proyeksi pengeluaran periode ini diperkirakan melampaui anggaran pada Prediksi Saku.",
    ),
    (
        "BEHAVIOR_RULE",
        "HIGH_SPENDING_PACE",
        "Disarankan karena laju pengeluaran bergerak lebih cepat dari waktu periode pada Ritme Saku.",
    ),
    (
        "BEHAVIOR_RULE",
        "CATEGORY_SPENDING_SPIKE",
        "Disarankan karena ada kategori dengan kenaikan pengeluaran dibanding jendela sebelumnya pada Ritme Saku.",
    ),
    (
        "FORECAST_QUALITY",
        "INSUFFICIENT",
        "Disarankan karena hari pencatatan terkonfirmasi belum mencukupi untuk menghitung estimasi Prediksi Saku.",
    ),
    (
        "FORECAST_QUALITY",
        "LOW",
        "Disarankan karena kualitas data Prediksi Saku masih rendah dan dapat ditingkatkan dengan pencatatan rutin.",
    ),
)


@dataclass(frozen=True)
class PublishedLessonRecord:
    id: UUID
    module_id: UUID
    title: str
    content: str
    sequence_number: int
    action_target: str


@dataclass(frozen=True)
class ContextMappingRecord:
    lesson_id: UUID
    context_type: str
    context_key: str


def build_active_contexts(
    *,
    active_rule_keys: Iterable[str],
    latest_forecast_data_quality: str | None = None,
    latest_projected_budget_variance: int | None = None,
) -> list[tuple[GuidanceContextType, str, str]]:
    """Derive ordered contextual guidance triggers from server-side insights and forecast state."""
    normalized_rules = {key.strip().upper() for key in active_rule_keys if key and key.strip()}
    normalized_quality = (
        latest_forecast_data_quality.strip().upper()
        if latest_forecast_data_quality
        else None
    )

    present: set[tuple[str, str]] = set()
    for rule_key in ("BUDGET_EXCEEDED", "HIGH_SPENDING_PACE", "CATEGORY_SPENDING_SPIKE"):
        if rule_key in normalized_rules:
            present.add(("BEHAVIOR_RULE", rule_key))

    if normalized_quality in ("INSUFFICIENT", "LOW"):
        present.add(("FORECAST_QUALITY", normalized_quality))

    if (
        latest_projected_budget_variance is not None
        and latest_projected_budget_variance > 0
    ):
        present.add(("FORECAST_QUALITY", "OVER_BUDGET_PROJECTION"))

    return [
        entry
        for entry in _CONTEXT_PRIORITY
        if (entry[0], entry[1]) in present
    ]


def summarize_guide_content(content: str, max_length: int = 180) -> str:
    """Create a concise plain-text summary from lesson content."""
    collapsed = " ".join(content.split())
    if len(collapsed) <= max_length:
        return collapsed
    cutoff = collapsed[: max_length - 1].rsplit(" ", 1)[0].rstrip(".,;:")
    return f"{cutoff}…"


def resolve_next_progress_status(
    existing_status: str | None,
    requested_status: LearningCompletionStatus,
) -> LearningCompletionStatus:
    """Apply strict C-05 monotonic read/completed semantics without silent downgrade."""
    if existing_status == "completed":
        return "completed"
    return requested_status


def validate_action_target(raw_target: str) -> ActionTarget:
    normalized = raw_target.strip().upper()
    if normalized not in ALLOWED_ACTION_TARGETS:
        raise ValueError(f"Unsupported action_target: {raw_target}")
    return normalized  # type: ignore[return-value]


def resolve_contextual_guidance(
    *,
    active_contexts: list[tuple[GuidanceContextType, str, str]],
    published_lessons: list[PublishedLessonRecord],
    mappings: list[ContextMappingRecord],
    progress_by_lesson: dict[UUID, LearningCompletionStatus],
) -> list[ContextualGuidanceItem]:
    """Match active server-side contexts against published guides in deterministic priority order."""
    if not active_contexts or not published_lessons or not mappings:
        return []

    lessons_by_id: dict[UUID, PublishedLessonRecord] = {}
    for lesson in published_lessons:
        if lesson.action_target in ALLOWED_ACTION_TARGETS:
            lessons_by_id[lesson.id] = lesson

    mappings_by_context: dict[tuple[str, str], list[UUID]] = {}
    for mapping in mappings:
        if mapping.lesson_id not in lessons_by_id:
            continue
        key = (mapping.context_type, mapping.context_key)
        mappings_by_context.setdefault(key, []).append(mapping.lesson_id)

    matched_items: list[ContextualGuidanceItem] = []
    seen_lesson_ids: set[UUID] = set()

    for context_type, context_key, reason in active_contexts:
        candidate_ids = mappings_by_context.get((context_type, context_key), [])
        candidates = sorted(
            (lessons_by_id[lid] for lid in set(candidate_ids) if lid not in seen_lesson_ids),
            key=lambda item: (item.sequence_number, item.title.lower(), str(item.id)),
        )
        for lesson in candidates:
            seen_lesson_ids.add(lesson.id)
            matched_items.append(
                ContextualGuidanceItem(
                    lesson_id=lesson.id,
                    module_id=lesson.module_id,
                    title=lesson.title,
                    summary=summarize_guide_content(lesson.content),
                    matched_context=ContextualGuidanceMatch(
                        context_type=context_type,
                        context_key=context_key,
                        reason=reason,
                    ),
                    action_target=validate_action_target(lesson.action_target),
                    completion_status=progress_by_lesson.get(lesson.id),
                )
            )

    return matched_items
