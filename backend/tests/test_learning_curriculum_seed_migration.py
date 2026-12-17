from __future__ import annotations

import re
from pathlib import Path

from app.schemas.learning import (
    ALLOWED_ACTION_TARGETS,
    ALLOWED_BEHAVIOR_RULE_CONTEXT_KEYS,
    ALLOWED_FORECAST_QUALITY_CONTEXT_KEYS,
)

REPO_ROOT = Path(__file__).resolve().parents[2]
MIGRATION_PATH = (
    REPO_ROOT
    / "supabase"
    / "migrations"
    / "202612170001_seed_learning_companion_v1_modules.sql"
)


def _read_sql() -> str:
    assert MIGRATION_PATH.exists(), f"Missing migration file: {MIGRATION_PATH}"
    return MIGRATION_PATH.read_text(encoding="utf-8")


def test_curriculum_seed_migration_is_idempotent_quiz_free_and_re_enables_audit_triggers() -> None:
    sql = _read_sql()
    lower = sql.lower()

    # Transaction-wrapped and idempotent
    assert "begin;" in lower
    assert "commit;" in lower
    assert lower.count("on conflict") >= 3

    # M-06 quiz freeze strictly respected
    assert "quiz_questions" not in lower
    assert "quiz_attempts" not in lower
    assert "submit_quiz_lesson" not in lower

    # Every temporarily disabled admin audit trigger is re-enabled in the same transaction
    for table, trigger in (
        ("public.learning_modules", "learning_modules_admin_audit"),
        ("public.lessons", "lessons_admin_audit"),
        ("public.guidance_context_mappings", "guidance_context_mappings_admin_audit"),
    ):
        disable_stmt = f"alter table {table} disable trigger {trigger};"
        enable_stmt = f"alter table {table} enable trigger {trigger};"
        assert disable_stmt in lower
        assert enable_stmt in lower
        assert lower.index(disable_stmt) < lower.index(enable_stmt)


def test_curriculum_seed_migration_contains_all_eight_modules_lessons_and_plain_text_content() -> None:
    sql = _read_sql()

    expected_titles = [
        "Modul 01 — Memahami Kebutuhan dan Keinginan",
        "Modul 02 — Mengenal dan Menyusun Anggaran",
        "Modul 03 — Memahami Arus Kas Pribadi",
        "Modul 04 — Membangun Kebiasaan Menabung",
        "Modul 05 — Mengenal Dana Darurat",
        "Modul 06 — Mengambil Keputusan Pembelian dengan Bijak",
        "Modul 07 — Memahami Risiko Utang dan Bunga",
        "Modul 08 — Mengevaluasi Kesehatan Keuangan Pribadi",
    ]
    for idx, title in enumerate(expected_titles, start=1):
        mod_id = f"91000000-0000-4000-8000-00000000000{idx}"
        lesson_id = f"a1000000-0000-4000-8000-00000000000{idx}"
        assert mod_id in sql
        assert lesson_id in sql
        assert title in sql

    # Extract all 8 dollar-quoted lesson bodies and confirm clean plain text (no raw Markdown)
    bodies = re.findall(r"\$lesson0\d\$(.*?)\$lesson0\d\$", sql, flags=re.DOTALL)
    assert len(bodies) == 8
    for body in bodies:
        assert "TUJUAN PEMBELAJARAN" in body
        assert "MATERI" in body
        assert "STUDI KASUS" in body
        assert "REFLEKSI" in body
        assert "PRAKTIK DI SAKUVA" in body
        assert "**" not in body, "Lesson body must not contain raw Markdown bold markers"
        assert "###" not in body, "Lesson body must not contain raw Markdown heading markers"
        assert "|---" not in body, "Lesson body must not contain raw Markdown table borders"


def test_curriculum_seed_migration_uses_only_allowlisted_action_targets_and_context_mappings() -> None:
    sql = _read_sql()

    # Check every action_target in lessons insert
    action_targets = re.findall(
        r"\$lesson0\d\$,\s*1,\s*'([A-Z_]+)'",
        sql,
    )
    assert len(action_targets) == 8
    for target in action_targets:
        assert target in ALLOWED_ACTION_TARGETS, f"Disallowed action_target: {target}"

    # Check every context_type + context_key pair
    mappings = re.findall(
        r"'d1000000-0000-4000-8000-00000000000\d',\s*'a1000000-0000-4000-8000-00000000000\d',\s*'([A-Z_]+)',\s*'([A-Z_]+)'",
        sql,
    )
    assert len(mappings) == 8
    for ctx_type, ctx_key in mappings:
        if ctx_type == "BEHAVIOR_RULE":
            assert ctx_key in ALLOWED_BEHAVIOR_RULE_CONTEXT_KEYS
        elif ctx_type == "FORECAST_QUALITY":
            assert ctx_key in ALLOWED_FORECAST_QUALITY_CONTEXT_KEYS
        else:
            raise AssertionError(f"Unsupported context_type: {ctx_type}")
