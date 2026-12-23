from datetime import datetime
from typing import Literal, Optional

from pydantic import BaseModel, Field

PaymentMethod = Literal["counter", "telebirr", "cbeBirr"]
OrderStatus = Literal[
    "pending",
    "accepted",
    "preparing",
    "ready",
    "completed",
    "cancelled",
]


class OrderItemRequest(BaseModel):
    menuItemId: str
    quantity: int = Field(gt=0)


class CreateOrderRequest(BaseModel):
    items: list[OrderItemRequest] = Field(min_length=1)
    customerName: Optional[str] = None
    phoneNumber: Optional[str] = None
    pickupNote: Optional[str] = None
    paymentMethod: Optional[PaymentMethod] = None


class OrderStatusUpdateRequest(BaseModel):
    status: OrderStatus


class OrderItemResponse(BaseModel):
    menuItemId: str
    name: str
    unitPrice: float
    quantity: int
    subtotal: float


class OrderResponse(BaseModel):
    id: str
    userId: str
    customerName: Optional[str] = None
    phoneNumber: Optional[str] = None
    pickupNote: Optional[str] = None
    paymentMethod: Optional[PaymentMethod] = None
    items: list[OrderItemResponse]
    totalAmount: float = Field(ge=0)
    status: OrderStatus
    estimatedWaitMinutes: int = Field(ge=0)
    pickupToken: str
    createdAt: datetime
    updatedAt: datetime


class OrderListResponse(BaseModel):
    items: list[OrderResponse]
