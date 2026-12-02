from __future__ import annotations

import unittest
from uuid import UUID

from app.services.guidance_matcher import (
    ContextMappingRecord,
    PublishedLessonRecord,
    build_active_contexts,
    resolve_contextual_guidance,
    resolve_next_progress_status,
    summarize_guide_content,
    validate_action_target,
)


class GuidanceMatcherUnitTest(unittest.TestCase):
    def test_build_active_contexts_orders_deterministically(self) -> None:
        contexts = build_active_contexts(
            active_rule_keys=["CATEGORY_SPENDING_SPIKE", "BUDGET_EXCEEDED", "HIGH_SPENDING_PACE"],
            latest_forecast_data_quality="LOW",
            latest_projected_budget_variance=50000,
        )
        keys = [(ct, ck) for ct, ck, _ in contexts]
        self.assertEqual(
            keys,
            [
                ("BEHAVIOR_RULE", "BUDGET_EXCEEDED"),
                ("FORECAST_QUALITY", "OVER_BUDGET_PROJECTION"),
                ("BEHAVIOR_RULE", "HIGH_SPENDING_PACE"),
                ("BEHAVIOR_RULE", "CATEGORY_SPENDING_SPIKE"),
                ("FORECAST_QUALITY", "LOW"),
            ],
        )

    def test_build_active_contexts_ignores_high_and_medium_quality_when_under_budget(self) -> None:
        contexts = build_active_contexts(
            active_rule_keys=[],
            latest_forecast_data_quality="HIGH",
            latest_projected_budget_variance=-25000,
        )
        self.assertEqual(contexts, [])

    def test_build_active_contexts_matches_insufficient_quality(self) -> None:
        contexts = build_active_contexts(
            active_rule_keys=[],
            latest_forecast_data_quality="INSUFFICIENT",
            latest_projected_budget_variance=None,
        )
        self.assertEqual([(ct, ck) for ct, ck, _ in contexts], [("FORECAST_QUALITY", "INSUFFICIENT")])

    def test_resolve_contextual_guidance_deduplicates_and_filters_invalid_action_target(self) -> None:
        mod_id = UUID("90000000-0000-4000-8000-000000000001")
        l1 = UUID("a0000000-0000-4000-8000-000000000001")
        l2 = UUID("a0000000-0000-4000-8000-000000000002")
        l_bad = UUID("a0000000-0000-4000-8000-000000000099")

        lessons = [
            PublishedLessonRecord(l1, mod_id, "Atur Ulang Anggaran", "Langkah praktis mengevaluasi anggaran.", 1, "BUDGETS"),
            PublishedLessonRecord(l2, mod_id, "Lengkapi Catatan Harian", "Tips check-in harian agar data akurat.", 2, "TRACKING"),
            PublishedLessonRecord(l_bad, mod_id, "Invalid Link", "Should be filtered", 3, "https://evil.invalid"),
        ]
        mappings = [
            ContextMappingRecord(l1, "BEHAVIOR_RULE", "BUDGET_EXCEEDED"),
            ContextMappingRecord(l1, "BEHAVIOR_RULE", "HIGH_SPENDING_PACE"),
            ContextMappingRecord(l2, "FORECAST_QUALITY", "INSUFFICIENT"),
            ContextMappingRecord(l_bad, "BEHAVIOR_RULE", "BUDGET_EXCEEDED"),
        ]
        contexts = build_active_contexts(
            active_rule_keys=["BUDGET_EXCEEDED", "HIGH_SPENDING_PACE"],
            latest_forecast_data_quality="INSUFFICIENT",
        )
        items = resolve_contextual_guidance(
            active_contexts=contexts,
            published_lessons=lessons,
            mappings=mappings,
            progress_by_lesson={l1: "read"},
        )

        self.assertEqual([item.lesson_id for item in items], [l1, l2])
        self.assertEqual(items[0].matched_context.context_key, "BUDGET_EXCEEDED")
        self.assertEqual(items[0].action_target, "BUDGETS")
        self.assertEqual(items[0].completion_status, "read")
        self.assertEqual(items[1].matched_context.context_key, "INSUFFICIENT")
        self.assertEqual(items[1].action_target, "TRACKING")
        self.assertIsNone(items[1].completion_status)

    def test_progress_transition_is_monotonic_read_to_completed(self) -> None:
        self.assertEqual(resolve_next_progress_status(None, "read"), "read")
        self.assertEqual(resolve_next_progress_status("read", "completed"), "completed")
        self.assertEqual(resolve_next_progress_status("completed", "read"), "completed")
        self.assertEqual(resolve_next_progress_status("completed", "completed"), "completed")

    def test_validate_action_target_rejects_unlisted_target(self) -> None:
        self.assertEqual(validate_action_target("budgets"), "BUDGETS")
        with self.assertRaises(ValueError):
            validate_action_target("https://external.example")

    def test_summarize_guide_content_truncates_cleanly(self) -> None:
        short = summarize_guide_content("  Satu   dua tiga  ")
        self.assertEqual(short, "Satu dua tiga")
        long_text = "word " * 60
        summarized = summarize_guide_content(long_text, max_length=40)
        self.assertLessEqual(len(summarized), 40)
        self.assertTrue(summarized.endswith("…"))


if __name__ == "__main__":
    unittest.main()
