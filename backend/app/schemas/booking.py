from datetime import datetime
from typing import Literal
from pydantic import BaseModel, Field


class CostPreviewRequest(BaseModel):
    listing_id: int
    booking_date: str = Field(..., pattern=r"^\d{4}-\d{2}-\d{2}$")
    start_time: str = Field(..., pattern=r"^\d{2}:\d{2}$")
    end_time: str = Field(..., pattern=r"^\d{2}:\d{2}$")


class CostPreviewResponse(BaseModel):
    listing_id: int
    listing_title: str
    duration_hours: float
    hourly_rate: float
    base_amount: float
    commission_rate: float
    commission_amount: float
    owner_earnings: float
    processing_fee: float = 10.0
    total_amount: float
    is_available: bool
    remaining_slots: int
    availability_message: str


class BookingCreateRequest(BaseModel):
    listing_id: int
    booking_date: str = Field(..., pattern=r"^\d{4}-\d{2}-\d{2}$")
    start_time: str = Field(..., pattern=r"^\d{2}:\d{2}$")
    end_time: str = Field(..., pattern=r"^\d{2}:\d{2}$")
    vehicle_number: str | None = Field(default=None, max_length=30)
    notes: str | None = Field(default=None, max_length=500)
    payment_method: Literal["upi_sim", "card_sim", "wallet_sim"] = "upi_sim"


class PaymentResponse(BaseModel):
    id: int
    booking_id: int
    amount: float
    commission_amount: float
    owner_earnings: float
    method: str
    status: str
    transaction_ref: str
    is_simulated: bool
    simulation_notice: str = "SIMULATED PAYMENT — Prototype Demo Only (No real money charged)"
    created_at: datetime

    model_config = {"from_attributes": True}


class BookingResponse(BaseModel):
    id: int
    listing_id: int
    listing_title: str
    listing_address: str
    listing_image_url: str | None = None
    customer_id: int
    customer_name: str
    owner_id: int
    booking_date: str
    start_time: str
    end_time: str
    duration_hours: float
    hourly_rate: float
    base_amount: float
    commission_rate: float
    commission_amount: float
    owner_earnings: float
    processing_fee: float = 10.0
    total_amount: float
    status: str
    vehicle_number: str | None = None
    notes: str | None = None
    payment: PaymentResponse | None = None
    created_at: datetime
    updated_at: datetime

    model_config = {"from_attributes": True}


class OwnerEarningsSummary(BaseModel):
    commission_rate: float
    total_gross_revenue: float
    total_platform_commission: float
    total_net_earnings: float
    this_week_earnings: float
    this_month_earnings: float
    completed_bookings_count: int
    confirmed_bookings_count: int
    pending_bookings_count: int
    recent_transactions: list[BookingResponse] = Field(default_factory=list)
