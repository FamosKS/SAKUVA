import unittest

from fastapi.testclient import TestClient

from app.core.errors import (
    ConflictError,
    DomainValidationError,
    ForbiddenError,
    NotFoundError,
    UnauthorizedError,
    UpstreamUnavailableError,
    map_postgrest_error,
)
from app.main import create_app


class ErrorMappingTests(unittest.TestCase):
    def test_maps_all_verified_migration_raise_exception_messages(self) -> None:
        cases = [
            ("authentication required", UnauthorizedError, 401, "UNAUTHORIZED"),
            ("trusted admin role required", ForbiddenError, 403, "FORBIDDEN"),
            ("authenticated admin required", ForbiddenError, 403, "FORBIDDEN"),
            ("admin_audit_logs is immutable", ForbiddenError, 403, "FORBIDDEN"),
            ("category not found", NotFoundError, 404, "NOT_FOUND"),
            ("category ownership mismatch", NotFoundError, 404, "NOT_FOUND"),
            ("period ownership mismatch", NotFoundError, 404, "NOT_FOUND"),
            ("daily_summary_and_detail_conflict", ConflictError, 409, "CONFLICT"),
            (
                "detail_to_summary_requires_separate_archival_approval",
                ConflictError,
                409,
                "CONFLICT",
            ),
            ("daily_summary_requires_summary_record", ConflictError, 409, "CONFLICT"),
            ("tracking_status_has_financial_detail", ConflictError, 409, "CONFLICT"),
            ("no_spending_and_detail_conflict", ConflictError, 409, "CONFLICT"),
            ("period_date_overlap", ConflictError, 409, "CONFLICT"),
            ("invalid quiz answer list", DomainValidationError, 422, "VALIDATION_ERROR"),
            ("lesson unavailable", DomainValidationError, 422, "VALIDATION_ERROR"),
            (
                "quiz question does not belong to lesson",
                DomainValidationError,
                422,
                "VALIDATION_ERROR",
            ),
            ("selected_option out of range", DomainValidationError, 422, "VALIDATION_ERROR"),
        ]
        for db_msg, expected_cls, expected_status, expected_code in cases:
            err = map_postgrest_error(400, {"code": "P0001", "message": db_msg})
            self.assertIsInstance(err, expected_cls, msg=db_msg)
            self.assertEqual(err.status_code, expected_status, msg=db_msg)
            self.assertEqual(err.error_code, expected_code, msg=db_msg)
            self.assertNotIn("sql", err.message.lower())

    def test_maps_postgresql_sqlstate_codes(self) -> None:
        sqlstate_cases = [
            ("23505", ConflictError, 409, "CONFLICT"),
            ("23P01", ConflictError, 409, "CONFLICT"),
            ("23514", DomainValidationError, 422, "VALIDATION_ERROR"),
            ("23502", DomainValidationError, 422, "VALIDATION_ERROR"),
            ("23503", DomainValidationError, 422, "VALIDATION_ERROR"),
            ("22P02", DomainValidationError, 422, "VALIDATION_ERROR"),
            ("22003", DomainValidationError, 422, "VALIDATION_ERROR"),
            ("42501", ForbiddenError, 403, "FORBIDDEN"),
            ("PGRST116", NotFoundError, 404, "NOT_FOUND"),
        ]
        for code, expected_cls, expected_status, expected_code in sqlstate_cases:
            err = map_postgrest_error(
                400,
                {
                    "code": code,
                    "message": "RAW SQL SECRET DETAILS SHOULD NOT LEAK",
                    "details": "Key (user_id)=(secret-uuid) already exists.",
                },
            )
            self.assertIsInstance(err, expected_cls, msg=code)
            self.assertEqual(err.status_code, expected_status, msg=code)
            self.assertEqual(err.error_code, expected_code, msg=code)
            self.assertNotIn("RAW SQL", err.message)
            self.assertNotIn("secret-uuid", err.message)

    def test_maps_http_fallback_and_unknown_5xx_safely(self) -> None:
        self.assertIsInstance(map_postgrest_error(401, None), UnauthorizedError)
        self.assertIsInstance(map_postgrest_error(403, None), ForbiddenError)
        self.assertIsInstance(map_postgrest_error(404, None), NotFoundError)
        self.assertIsInstance(map_postgrest_error(409, None), ConflictError)
        self.assertIsInstance(map_postgrest_error(422, None), DomainValidationError)
        upstream = map_postgrest_error(503, {"message": "internal db node down"})
        self.assertIsInstance(upstream, UpstreamUnavailableError)
        self.assertEqual(upstream.status_code, 502)
        self.assertEqual(upstream.error_code, "UPSTREAM_UNAVAILABLE")
        self.assertNotIn("internal db", upstream.message.lower())

    def test_fastapi_domain_error_handler_returns_error_envelope(self) -> None:
        test_app = create_app(cors_allowed_origins=())

        @test_app.get("/api/v1/_domain-conflict-probe")
        async def _conflict_probe() -> None:
            raise ConflictError("Financial period dates overlap an existing period")

        response = TestClient(test_app).get("/api/v1/_domain-conflict-probe")
        self.assertEqual(response.status_code, 409)
        self.assertEqual(
            response.json(),
            {
                "success": False,
                "message": "Financial period dates overlap an existing period",
                "error_code": "CONFLICT",
            },
        )
