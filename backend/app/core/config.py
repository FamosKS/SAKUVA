import json
from typing import Annotated
from urllib.parse import urlsplit

from pydantic import Field, SecretStr, field_validator, model_validator
from pydantic_settings import BaseSettings, NoDecode, SettingsConfigDict

AUTHORIZED_SUPABASE_HOST = "zustwhsvmpxkqkzwmhva.supabase.co"
APPROVED_LOCAL_LOOPBACK_HOSTS: frozenset[str] = frozenset(
    {"127.0.0.1", "localhost", "::1"}
)
LOCAL_OVERRIDE_ENVIRONMENTS: frozenset[str] = frozenset({"development", "test"})


def _has_forbidden_url_parts(parsed) -> bool:
    return bool(
        not parsed.hostname
        or parsed.username
        or parsed.password
        or parsed.query
        or parsed.fragment
    )


def parse_cors_origins(value: str | list[str] | tuple[str, ...] | None) -> tuple[str, ...]:
    """Validate an explicit, non-wildcard CORS origin allowlist."""
    if value is None:
        return ()
    if isinstance(value, str):
        stripped = value.strip()
        if not stripped:
            return ()
        if stripped.startswith("["):
            try:
                decoded = json.loads(stripped)
            except json.JSONDecodeError as exc:
                raise ValueError("CORS_ALLOWED_ORIGINS must be a valid JSON list or comma-separated string") from exc
            if not isinstance(decoded, list):
                raise ValueError("CORS_ALLOWED_ORIGINS JSON value must be a list")
            raw_items = [str(item).strip() for item in decoded]
        else:
            raw_items = [item.strip() for item in stripped.split(",")]
    elif isinstance(value, (list, tuple)):
        raw_items = [str(item).strip() for item in value]
    else:
        raise ValueError("CORS_ALLOWED_ORIGINS must be a comma-separated string or list")

    validated: list[str] = []
    for origin in raw_items:
        if not origin:
            raise ValueError("CORS_ALLOWED_ORIGINS cannot contain blank entries")
        if origin == "*" or "*" in origin:
            raise ValueError("Wildcard CORS origins are not permitted")
        parsed = urlsplit(origin)
        if (
            parsed.scheme not in {"http", "https"}
            or not parsed.hostname
            or parsed.username
            or parsed.password
            or parsed.query
            or parsed.fragment
            or parsed.path not in {"", "/"}
        ):
            raise ValueError(f"Invalid CORS origin: {origin}")
        normalized = f"{parsed.scheme}://{parsed.netloc}"
        if normalized not in validated:
            validated.append(normalized)
    return tuple(validated)


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    supabase_url: str = Field(..., validation_alias="SUPABASE_URL")
    supabase_publishable_key: SecretStr = Field(
        ..., validation_alias="SUPABASE_PUBLISHABLE_KEY"
    )
    supabase_jwks_url: str = Field(..., validation_alias="SUPABASE_JWKS_URL")
    supabase_issuer: str = Field(..., validation_alias="SUPABASE_ISSUER")
    supabase_audience: str = Field(..., validation_alias="SUPABASE_AUDIENCE")
    postgrest_url: str | None = Field(
        default=None, validation_alias="POSTGREST_URL"
    )
    cors_allowed_origins: Annotated[tuple[str, ...], NoDecode] = Field(
        default=(), validation_alias="CORS_ALLOWED_ORIGINS"
    )
    app_env: str = Field(default="production", validation_alias="APP_ENV")
    allow_local_supabase_http_override: bool = Field(
        default=False,
        validation_alias="ALLOW_LOCAL_SUPABASE_HTTP_OVERRIDE",
    )
    allowed_jwt_algorithms: tuple[str, ...] = ("ES256", "RS256")

    @field_validator("cors_allowed_origins", mode="before")
    @classmethod
    def validate_cors_allowed_origins(
        cls, value: str | list[str] | tuple[str, ...] | None
    ) -> tuple[str, ...]:
        return parse_cors_origins(value)

    @field_validator(
        "supabase_url",
        "supabase_jwks_url",
        "supabase_issuer",
        "postgrest_url",
        mode="before",
    )
    @classmethod
    def reject_blank_urls(cls, value: str | None) -> str | None:
        if value is not None and not value.strip():
            raise ValueError("URL settings cannot be blank")
        return value

    @field_validator("supabase_publishable_key", "supabase_audience")
    @classmethod
    def reject_blank_values(cls, value: SecretStr | str) -> SecretStr | str:
        if isinstance(value, SecretStr):
            if not value.get_secret_value().strip():
                raise ValueError("Required settings cannot be blank")
        elif not value.strip():
            raise ValueError("Required settings cannot be blank")
        return value

    @model_validator(mode="after")
    def validate_postgrest_target(self) -> "Settings":
        env = self.app_env.strip().lower()
        if (
            self.allow_local_supabase_http_override
            and env not in LOCAL_OVERRIDE_ENVIRONMENTS
        ):
            raise ValueError(
                "ALLOW_LOCAL_SUPABASE_HTTP_OVERRIDE may only be enabled in development or test"
            )

        supabase = urlsplit(self.supabase_url)
        jwks = urlsplit(self.supabase_jwks_url)
        issuer = urlsplit(self.supabase_issuer)
        postgrest = urlsplit(self.resolved_postgrest_url)

        if _has_forbidden_url_parts(supabase):
            raise ValueError("SUPABASE_URL must be a valid URL without credentials")
        if _has_forbidden_url_parts(jwks):
            raise ValueError("SUPABASE_JWKS_URL must be a valid URL without credentials")
        if _has_forbidden_url_parts(issuer):
            raise ValueError("SUPABASE_ISSUER must be a valid URL without credentials")
        if (
            postgrest.scheme not in {"http", "https"}
            or _has_forbidden_url_parts(postgrest)
        ):
            raise ValueError("POSTGREST_URL must be a valid URL without credentials")
        if postgrest.path.rstrip("/") != "/rest/v1":
            raise ValueError("POSTGREST_URL must target the /rest/v1 endpoint")

        override_active = (
            self.allow_local_supabase_http_override
            and env in LOCAL_OVERRIDE_ENVIRONMENTS
        )

        if override_active and supabase.scheme == "http":
            supa_host = (supabase.hostname or "").lower()
            if supa_host not in APPROVED_LOCAL_LOOPBACK_HOSTS:
                raise ValueError(
                    "Local HTTP override permits approved loopback hosts only"
                )
            if (
                jwks.scheme != "http"
                or (jwks.hostname or "").lower() != supa_host
                or jwks.port != supabase.port
                or not jwks.path.endswith("/.well-known/jwks.json")
            ):
                raise ValueError(
                    "SUPABASE_JWKS_URL must target the local loopback Supabase JWKS"
                )
            if (
                issuer.scheme != "http"
                or (issuer.hostname or "").lower() != supa_host
                or issuer.port != supabase.port
                or issuer.path.rstrip("/") != "/auth/v1"
            ):
                raise ValueError(
                    "SUPABASE_ISSUER must target the local loopback Supabase Auth issuer"
                )
            if (
                postgrest.scheme != "http"
                or (postgrest.hostname or "").lower() not in APPROVED_LOCAL_LOOPBACK_HOSTS
            ):
                raise ValueError(
                    "POSTGREST_URL must target an approved local loopback endpoint"
                )
            return self

        if (
            supabase.scheme != "https"
            or supabase.hostname != AUTHORIZED_SUPABASE_HOST
        ):
            raise ValueError("SUPABASE_URL must be an HTTPS URL with a hostname")
        if (
            jwks.scheme != "https"
            or jwks.hostname != supabase.hostname
            or not jwks.path.endswith("/.well-known/jwks.json")
        ):
            raise ValueError("SUPABASE_JWKS_URL must target the Supabase project JWKS")
        if (
            issuer.scheme != "https"
            or issuer.hostname != supabase.hostname
            or issuer.path.rstrip("/") != "/auth/v1"
        ):
            raise ValueError("SUPABASE_ISSUER must target the Supabase Auth issuer")

        is_local = (postgrest.hostname or "").lower() in APPROVED_LOCAL_LOOPBACK_HOSTS
        if postgrest.scheme != "https" and not is_local:
            raise ValueError("POSTGREST_URL must use HTTPS outside local testing")
        if not is_local and (postgrest.hostname or "").lower() != (supabase.hostname or "").lower():
            raise ValueError("POSTGREST_URL must target the SUPABASE_URL project")
        return self

    @property
    def resolved_postgrest_url(self) -> str:
        return self.postgrest_url or f"{self.supabase_url.rstrip('/')}/rest/v1"
