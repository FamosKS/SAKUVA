from app.core.auth import Principal
from app.schemas.identity import Profile, VerifiedIdentity


def compose_identity(principal: Principal, profile: Profile) -> VerifiedIdentity:
    return VerifiedIdentity(id=principal.user_id, role=principal.role, profile=profile)
