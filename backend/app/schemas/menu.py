from typing import Optional

from pydantic import BaseModel, Field, StrictBool


class MenuAvailabilityUpdateRequest(BaseModel):
    isAvailable: StrictBool


class MenuItemResponse(BaseModel):
    id: str
    name: str
    description: str
    price: float = Field(ge=0)
    imageUrl: Optional[str] = None
    category: str
    isAvailable: bool
    preparationTime: int = Field(ge=0)


class MenuListResponse(BaseModel):
    items: list[MenuItemResponse]
