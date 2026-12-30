from typing import Literal, Optional

from pydantic import BaseModel, Field, field_validator

RecommendationSource = Literal["gemini", "fallback"]
_MAX_FILTER_ENTRIES = 20
_MAX_EXCLUDED_ENTRIES = 30
_MAX_FILTER_ITEM_LENGTH = 100


def _normalize_string_list(values: list[str]) -> list[str]:
    cleaned: list[str] = []
    seen: set[str] = set()
    for value in values:
        stripped = value.strip()
        if not stripped:
            continue
        if len(stripped) > _MAX_FILTER_ITEM_LENGTH:
            raise ValueError(
                f"Filter entries must be at most {_MAX_FILTER_ITEM_LENGTH} characters."
            )
        key = stripped.lower()
        if key not in seen:
            seen.add(key)
            cleaned.append(stripped)
    return cleaned


class RecommendationRequest(BaseModel):
    preferredCategories: list[str] = Field(
        default_factory=list,
        max_length=_MAX_FILTER_ENTRIES,
    )
    maxPrice: Optional[float] = Field(
        default=None,
        gt=0,
        allow_inf_nan=False,
    )
    excludedIngredients: list[str] = Field(
        default_factory=list,
        max_length=_MAX_EXCLUDED_ENTRIES,
    )

    @field_validator("preferredCategories", "excludedIngredients")
    @classmethod
    def validate_string_entries(cls, values: list[str]) -> list[str]:
        return _normalize_string_list(values)


class RecommendedItem(BaseModel):
    menuItemId: str = Field(min_length=1)
    reason: str = Field(min_length=1, max_length=300)


class RecommendationResponse(BaseModel):
    items: list[RecommendedItem]
    source: RecommendationSource
