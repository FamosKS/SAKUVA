from pydantic import BaseModel, ConfigDict
from app.schemas.identity import VerifiedIdentity


class SuccessEnvelope(BaseModel):
    model_config = ConfigDict(extra="forbid")

    success: bool = True
    message: str
    data: object


class IdentityEnvelope(BaseModel):
    model_config = ConfigDict(extra="forbid")

    success: bool = True
    message: str
    data: VerifiedIdentity


class ErrorEnvelope(BaseModel):
    success: bool = False
    message: str
    error_code: str
