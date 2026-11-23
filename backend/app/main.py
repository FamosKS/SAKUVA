from contextlib import asynccontextmanager

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from starlette.exceptions import HTTPException as StarletteHTTPException

from app.api.v1.me import get_settings, router as me_router
from app.core.auth import JWTVerifier
from app.repositories.profiles import ProfileNotFoundError
from app.schemas.common import ErrorEnvelope

_HTTP_ERROR_MAP: dict[int, tuple[str, str]] = {
    401: ("UNAUTHORIZED", "Unauthorized"),
    403: ("FORBIDDEN", "Forbidden"),
    404: ("NOT_FOUND", "Resource not found"),
    409: ("CONFLICT", "Conflict"),
}


def create_app() -> FastAPI:
    @asynccontextmanager
    async def lifespan(_: FastAPI):
        settings = get_settings()
        application.state.jwt_verifier = JWTVerifier(settings)
        yield

    application = FastAPI(
        title="SAKUVA API",
        version="1.0.0",
        lifespan=lifespan,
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
        _: Request, exc: StarletteHTTPException
    ) -> JSONResponse:
        error_code, message = _HTTP_ERROR_MAP.get(
            exc.status_code,
            ("HTTP_ERROR", "Request could not be completed"),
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

    application.include_router(me_router, prefix="/api/v1")
    return application


app = create_app()
