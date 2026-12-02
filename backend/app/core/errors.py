from __future__ import annotations

from typing import Any


class DomainError(Exception):
    def __init__(
        self,
        *,
        status_code: int,
        error_code: str,
        message: str,
        headers: dict[str, str] | None = None,
    ) -> None:
        super().__init__(message)
        self.status_code = status_code
        self.error_code = error_code
        self.message = message
        self.headers = headers


class UnauthorizedError(DomainError):
    def __init__(self, message: str = "Unauthorized") -> None:
        super().__init__(
            status_code=401,
            error_code="UNAUTHORIZED",
            message=message,
            headers={"WWW-Authenticate": "Bearer"},
        )


class ForbiddenError(DomainError):
    def __init__(self, message: str = "Forbidden") -> None:
        super().__init__(
            status_code=403,
            error_code="FORBIDDEN",
            message=message,
        )


class NotFoundError(DomainError):
    def __init__(
        self,
        message: str = "Resource not found",
        error_code: str = "NOT_FOUND",
    ) -> None:
        super().__init__(
            status_code=404,
            error_code=error_code,
            message=message,
        )


class ConflictError(DomainError):
    def __init__(
        self,
        message: str = "Conflict",
        error_code: str = "CONFLICT",
    ) -> None:
        super().__init__(
            status_code=409,
            error_code=error_code,
            message=message,
        )


class DomainValidationError(DomainError):
    def __init__(
        self,
        message: str = "Validation error",
        error_code: str = "VALIDATION_ERROR",
    ) -> None:
        super().__init__(
            status_code=422,
            error_code=error_code,
            message=message,
        )


class TooManyRequestsError(DomainError):
    def __init__(
        self,
        message: str = "Rate limit exceeded. Please wait before retrying.",
        *,
        error_code: str = "RATE_LIMITED",
        headers: dict[str, str] | None = None,
    ) -> None:
        super().__init__(
            status_code=429,
            error_code=error_code,
            message=message,
            headers=headers,
        )


class UpstreamUnavailableError(DomainError):
    def __init__(
        self,
        message: str = "Data service temporarily unavailable",
    ) -> None:
        super().__init__(
            status_code=502,
            error_code="UPSTREAM_UNAVAILABLE",
            message=message,
        )


_DB_MESSAGE_MAP: dict[str, tuple[type[DomainError], str]] = {
    "authentication required": (UnauthorizedError, "Unauthorized"),
    "trusted admin role required": (ForbiddenError, "Forbidden"),
    "authenticated admin required": (ForbiddenError, "Forbidden"),
    "admin_audit_logs is immutable": (ForbiddenError, "Forbidden"),
    "admin_analytics_access_logs is immutable": (ForbiddenError, "Forbidden"),
    "invalid analytics time window": (
        DomainValidationError,
        "Invalid analytics reporting window",
    ),
    "invalid analytics endpoint": (
        DomainValidationError,
        "Invalid analytics endpoint",
    ),
    "category not found": (NotFoundError, "Resource not found"),
    "category ownership mismatch": (NotFoundError, "Resource not found"),
    "period ownership mismatch": (NotFoundError, "Resource not found"),
    "daily_summary_and_detail_conflict": (
        ConflictError,
        "Daily summary and detailed expenses cannot exist on the same date",
    ),
    "detail_to_summary_requires_separate_archival_approval": (
        ConflictError,
        "Cannot replace detailed expenses with a daily summary",
    ),
    "daily_summary_requires_summary_record": (
        ConflictError,
        "Daily summary status requires a daily summary record",
    ),
    "tracking_status_has_financial_detail": (
        ConflictError,
        "Tracking status conflicts with existing financial records for this date",
    ),
    "no_spending_and_detail_conflict": (
        ConflictError,
        "Cannot record an expense on a date marked as no spending",
    ),
    "period_date_overlap": (
        ConflictError,
        "Financial period dates overlap an existing period",
    ),
    "invalid quiz answer list": (DomainValidationError, "Validation error"),
    "lesson unavailable": (DomainValidationError, "Validation error"),
    "quiz question does not belong to lesson": (
        DomainValidationError,
        "Validation error",
    ),
    "selected_option out of range": (DomainValidationError, "Validation error"),
    "invalid behavior insights payload": (DomainValidationError, "Validation error"),
    "behavior_rule_version_conflict": (
        ConflictError,
        "Behavior rule was modified by another administrator; refresh and retry with the latest version",
    ),
    "behavior rule not found": (NotFoundError, "Behavior rule not found"),
    "budget_exceeded cannot be deactivated": (
        DomainValidationError,
        "BUDGET_EXCEEDED cannot be deactivated",
    ),
    "severity cannot be modified": (
        DomainValidationError,
        "Rule severity is immutable and cannot be modified",
    ),
}

_SQLSTATE_MAP: dict[str, tuple[type[DomainError], str]] = {
    "23505": (ConflictError, "Resource already exists"),
    "23P01": (ConflictError, "Financial period dates overlap an existing period"),
    "40001": (
        ConflictError,
        "Behavior rule was modified by another administrator; refresh and retry with the latest version",
    ),
    "23514": (DomainValidationError, "Validation error"),
    "23502": (DomainValidationError, "Validation error"),
    "23503": (DomainValidationError, "Referenced resource is invalid"),
    "22P02": (DomainValidationError, "Validation error"),
    "22003": (DomainValidationError, "Validation error"),
    "22023": (DomainValidationError, "Validation error"),
    "42501": (ForbiddenError, "Forbidden"),
    "P0002": (NotFoundError, "Resource not found"),
    "PGRST116": (NotFoundError, "Resource not found"),
}


def map_postgrest_error(status_code: int, payload: Any) -> DomainError:
    """Translate PostgREST/PostgreSQL error payloads into safe DomainError values.

    Never copies raw SQL, PostgREST details, or hints into user-facing messages.
    """
    code: str | None = None
    raw_message: str | None = None
    if isinstance(payload, dict):
        if isinstance(payload.get("code"), str):
            code = payload["code"].strip()
        if isinstance(payload.get("message"), str):
            raw_message = payload["message"].strip()

    if raw_message:
        normalized = raw_message.lower()
        if normalized in _DB_MESSAGE_MAP:
            err_cls, safe_message = _DB_MESSAGE_MAP[normalized]
            return err_cls(safe_message)

    if code and code in _SQLSTATE_MAP:
        err_cls, safe_message = _SQLSTATE_MAP[code]
        return err_cls(safe_message)

    if status_code == 401:
        return UnauthorizedError()
    if status_code == 403:
        return ForbiddenError()
    if status_code == 404:
        return NotFoundError()
    if status_code == 409:
        return ConflictError()
    if status_code in (400, 422):
        return DomainValidationError()
    if status_code == 429:
        return TooManyRequestsError()
    return UpstreamUnavailableError()
