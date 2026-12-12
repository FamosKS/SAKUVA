from fastapi import APIRouter, Depends

from app.api.deps import get_postgrest_client, require_student_principal
from app.core.auth import Principal
from app.core.postgrest import PostgRESTClient
from app.schemas.profile import ProfileEnvelope, ProfileUpdate
from app.services.profile import get_caller_profile, upsert_caller_profile

router = APIRouter(
    tags=["Profile and consent"],
    dependencies=[Depends(require_student_principal)],
)


@router.get("/profile", response_model=ProfileEnvelope)
async def get_profile(
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> ProfileEnvelope:
    profile = await get_caller_profile(client, principal.user_id)
    return ProfileEnvelope(
        message="Profile retrieved",
        data=profile,
    )


@router.put("/profile", response_model=ProfileEnvelope)
async def put_profile(
    payload: ProfileUpdate,
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> ProfileEnvelope:
    profile = await upsert_caller_profile(client, principal.user_id, payload)
    return ProfileEnvelope(
        message="Profile saved",
        data=profile,
    )
