from __future__ import annotations

import math
from typing import Generic, Literal, TypeVar

from pydantic import BaseModel, ConfigDict, Field

T = TypeVar("T")


class PaginationParams(BaseModel):
    model_config = ConfigDict(extra="forbid")

    page: int = Field(default=1, ge=1)
    page_size: int = Field(default=20, ge=1, le=100)

    @property
    def offset(self) -> int:
        return (self.page - 1) * self.page_size

    @property
    def limit(self) -> int:
        return self.page_size

    @property
    def range_header(self) -> str:
        end = self.offset + self.limit - 1
        return f"{self.offset}-{end}"


class PaginationMeta(BaseModel):
    model_config = ConfigDict(extra="forbid")

    page: int = Field(ge=1)
    page_size: int = Field(ge=1, le=100)
    total_items: int = Field(ge=0)
    total_pages: int = Field(ge=0)

    @classmethod
    def from_total(cls, params: PaginationParams, total_items: int) -> "PaginationMeta":
        if total_items < 0:
            raise ValueError("total_items cannot be negative")
        total_pages = math.ceil(total_items / params.page_size) if total_items > 0 else 0
        return cls(
            page=params.page,
            page_size=params.page_size,
            total_items=total_items,
            total_pages=total_pages,
        )


class ListEnvelope(BaseModel, Generic[T]):
    model_config = ConfigDict(extra="forbid")

    success: Literal[True] = True
    message: str
    data: list[T]


def parse_content_range_total(header_value: str | None) -> int | None:
    """Parse total item count from a PostgREST Content-Range header (e.g. '0-19/42' or '*/0')."""
    if not header_value or "/" not in header_value:
        return None
    _, total_part = header_value.rsplit("/", 1)
    total_part = total_part.strip()
    if not total_part or total_part == "*" or not total_part.isdigit():
        return None
    return int(total_part)
