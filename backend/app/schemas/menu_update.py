from pydantic import BaseModel


class MenuAvailabilityUpdate(BaseModel):
    isAvailable: bool
