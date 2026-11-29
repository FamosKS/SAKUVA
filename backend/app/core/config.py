from urllib.parse import urlsplit

from pydantic import Field, SecretStr, field_validator, model_validator
from pydantic_settings import BaseSettings, SettingsConfigDict

AUTHORIZED_SUPABASE_HOST = "zustwhsvmpxkqkzwmhva.supabase.co"


def parse_cors_origins(value: str | list[str] | tuple[str, ...] | None) -> tuple[str, ...]:
    """Validate an explicit, non-wildcard CORS origin allowlist."""
    if value is None:
        return ()
    if isinstance(value, str):
        stripped = value.strip()
        if not stripped:
            return ()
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
    cors_allowed_origins: tuple[str, ...] = Field(
        default=(), validation_alias="CORS_ALLOWED_ORIGINS"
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
        supabase = urlsplit(self.supabase_url)
        jwks = urlsplit(self.supabase_jwks_url)
        issuer = urlsplit(self.supabase_issuer)
        postgrest = urlsplit(self.resolved_postgrest_url)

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
        if (
            postgrest.scheme not in {"http", "https"}
            or not postgrest.hostname
            or postgrest.username
            or postgrest.password
            or postgrest.query
            or postgrest.fragment
        ):
            raise ValueError("POSTGREST_URL must be a valid URL without credentials")
        if postgrest.path.rstrip("/") != "/rest/v1":
            raise ValueError("POSTGREST_URL must target the /rest/v1 endpoint")

        is_local = postgrest.hostname.lower() in {"localhost", "127.0.0.1", "::1"}
        if postgrest.scheme != "https" and not is_local:
            raise ValueError("POSTGREST_URL must use HTTPS outside local testing")
        if not is_local and postgrest.hostname.lower() != supabase.hostname.lower():
            raise ValueError("POSTGREST_URL must target the SUPABASE_URL project")
        return self

    @property
    def resolved_postgrest_url(self) -> str:
        return self.postgrest_url or f"{self.supabase_url.rstrip('/')}/rest/v1"
