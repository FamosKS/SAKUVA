from uuid import UUID

from app.core.postgrest import PostgRESTClient
from app.schemas.identity import Profile


class ProfileNotFoundError(Exception):
    """Raised when an authenticated caller has no public.profiles record."""


async def get_profile(client: PostgRESTClient, user_id: UUID) -> Profile:
    response = await client.get(
        "/profiles",
        params={
            "id": f"eq.{user_id}",
            "select": "id,display_name,education_level,age_group,created_at",
        },
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not rows:
        raise ProfileNotFoundError()
    return Profile.model_validate(rows[0])
