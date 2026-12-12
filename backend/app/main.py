from contextlib import asynccontextmanager
from datetime import datetime, timezone
import json
import logging
import os
from uuid import UUID, uuid4

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from starlette.exceptions import HTTPException as StarletteHTTPException

from app.api.deps import get_settings
from app.api.v1.admin import router as admin_router
from app.api.v1.behavior import router as behavior_router
from app.api.v1.budgets import router as budgets_router
from app.api.v1.categories import router as categories_router
from app.api.v1.consents import router as consents_router
from app.api.v1.dashboard import router as dashboard_router
from app.api.v1.expenses import router as expenses_router
from app.api.v1.forecast import router as forecast_router
from app.api.v1.health_check import router as health_check_router
from app.api.v1.incomes import router as incomes_router
from app.api.v1.learning import router as learning_router
from app.api.v1.me import router as me_router
from app.api.v1.periods import router as periods_router
from app.api.v1.profile import router as profile_router
from app.api.v1.templates import router as templates_router
from app.api.v1.tracking import router as tracking_router
from app.core.auth import JWTVerifier
from app.core.config import parse_cors_origins
from app.core.errors import DomainError
from app.core.postgrest import create_shared_postgrest_http_client
from app.repositories.profiles import ProfileNotFoundError
from app.schemas.common import ErrorEnvelope

_HTTP_ERROR_MAP: dict[int, tuple[str, str]] = {
    401: ("UNAUTHORIZED", "Unauthorized"),
    403: ("FORBIDDEN", "Forbidden"),
    404: ("NOT_FOUND", "Resource not found"),
    409: ("CONFLICT", "Conflict"),
    429: ("RATE_LIMITED", "Rate limit exceeded. Please wait before retrying."),
}

_ADMIN_ANALYTICS_SECURITY_LOGGER = logging.getLogger(
    "sakuva.security.admin_analytics"
)


def _resolve_correlation_id(request: Request) -> str:
    raw = request.headers.get("X-Correlation-Id", "").strip()
    if raw:
        try:
            return str(UUID(raw))
        except ValueError:
            pass
    return str(uuid4())


def _log_admin_analytics_security_denial(
    request: Request,
    *,
    status_code: int,
    error_code: str,
) -> None:
    """Emit structured FastAPI security log for HTTP 401/403 on analytics routes (G2-D2).

    Never logs Authorization headers, tokens, emails, or personal financial information.
    """
    if status_code not in (401, 403):
        return
    if not request.url.path.startswith("/api/v1/admin/dashboard/"):
        return

    event = {
        "event": "admin_analytics_access_denied",
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "method": request.method,
        "path": request.url.path,
        "http_status": status_code,
        "error_code": error_code,
        "outcome": "DENIED",
        "correlation_id": _resolve_correlation_id(request),
    }
    _ADMIN_ANALYTICS_SECURITY_LOGGER.warning(
        json.dumps(event, sort_keys=True, separators=(",", ":"))
    )

_CORS_ALLOWED_METHODS = ["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"]
_CORS_ALLOWED_HEADERS = ["Authorization", "Content-Type"]


def create_app(
    *,
    cors_allowed_origins: tuple[str, ...] | list[str] | str | None = None,
) -> FastAPI:
    @asynccontextmanager
    async def lifespan(_: FastAPI):
        settings = get_settings()
        application.state.jwt_verifier = JWTVerifier(settings)
        shared_postgrest_client = create_shared_postgrest_http_client(settings)
        application.state.postgrest_http_client = shared_postgrest_client
        try:
            yield
        finally:
            await shared_postgrest_client.aclose()
            application.state.postgrest_http_client = None

    application = FastAPI(
        title="SAKUVA API",
        version="1.0.0",
        lifespan=lifespan,
    )

    resolved_origins = (
        parse_cors_origins(cors_allowed_origins)
        if cors_allowed_origins is not None
        else parse_cors_origins(os.getenv("CORS_ALLOWED_ORIGINS"))
    )
    if resolved_origins:
        application.add_middleware(
            CORSMiddleware,
            allow_origins=list(resolved_origins),
            allow_credentials=False,
            allow_methods=_CORS_ALLOWED_METHODS,
            allow_headers=_CORS_ALLOWED_HEADERS,
        )

    @application.exception_handler(DomainError)
    async def domain_error_handler(
        request: Request, exc: DomainError
    ) -> JSONResponse:
        _log_admin_analytics_security_denial(
            request,
            status_code=exc.status_code,
            error_code=exc.error_code,
        )
        body = ErrorEnvelope(
            message=exc.message,
            error_code=exc.error_code,
        ).model_dump()
        return JSONResponse(
            status_code=exc.status_code,
            content=body,
            headers=exc.headers,
        )

    @application.exception_handler(ProfileNotFoundError)
    async def profile_not_found_handler(
        _: Request, __: ProfileNotFoundError
    ) -> JSONResponse:
        body = ErrorEnvelope(
            message="Profile not found",
            error_code="PROFILE_NOT_FOUND",
        ).model_dump()
        return JSONResponse(status_code=404, content=body)

    @application.exception_handler(StarletteHTTPException)
    async def http_exception_handler(
        request: Request, exc: StarletteHTTPException
    ) -> JSONResponse:
        error_code, message = _HTTP_ERROR_MAP.get(
            exc.status_code,
            ("HTTP_ERROR", "Request could not be completed"),
        )
        _log_admin_analytics_security_denial(
            request,
            status_code=exc.status_code,
            error_code=error_code,
        )
        body = ErrorEnvelope(
            message=message,
            error_code=error_code,
        ).model_dump()
        return JSONResponse(
            status_code=exc.status_code,
            content=body,
            headers=exc.headers,
        )

    @application.exception_handler(RequestValidationError)
    async def validation_exception_handler(
        _: Request, __: RequestValidationError
    ) -> JSONResponse:
        body = ErrorEnvelope(
            message="Validation error",
            error_code="VALIDATION_ERROR",
        ).model_dump()
        return JSONResponse(status_code=422, content=body)

    @application.get("/health", include_in_schema=False)
    async def health_check() -> dict[str, str]:
        return {"status": "ok"}

    application.include_router(me_router, prefix="/api/v1")
    application.include_router(profile_router, prefix="/api/v1")
    application.include_router(consents_router, prefix="/api/v1")
    application.include_router(periods_router, prefix="/api/v1")
    application.include_router(categories_router, prefix="/api/v1")
    application.include_router(incomes_router, prefix="/api/v1")
    application.include_router(expenses_router, prefix="/api/v1")
    application.include_router(templates_router, prefix="/api/v1")
    application.include_router(budgets_router, prefix="/api/v1")
    application.include_router(dashboard_router, prefix="/api/v1")
    application.include_router(tracking_router, prefix="/api/v1")
    application.include_router(behavior_router, prefix="/api/v1")
    application.include_router(health_check_router, prefix="/api/v1")
    application.include_router(forecast_router, prefix="/api/v1")
    application.include_router(learning_router, prefix="/api/v1")
    application.include_router(admin_router, prefix="/api/v1")
    return application


app = create_app()
