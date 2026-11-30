from datetime import datetime
from typing import Literal
from pydantic import BaseModel, Field


class AvailabilitySlotSchema(BaseModel):
    id: int | None = None
    available_date: str | None = None
    day_of_week: str | None = "all"
    start_time: str = Field(default="06:00", pattern=r"^\d{2}:\d{2}$")
    end_time: str = Field(default="23:00", pattern=r"^\d{2}:\d{2}$")
    is_available: bool = True

    model_config = {"from_attributes": True}


class ParkingCreateRequest(BaseModel):
    title: str = Field(..., min_length=3, max_length=180)
    description: str = Field(default="", max_length=2000)
    address: str = Field(..., min_length=4, max_length=255)
    landmark: str = Field(default="", max_length=180)
    city: str = Field(default="Pune", max_length=100)
    latitude: float = Field(default=18.5204, ge=-90, le=90)
    longitude: float = Field(default=73.8567, ge=-180, le=180)
    parking_type: Literal["covered", "open", "apartment", "commercial"] = "covered"
    vehicle_type: Literal["car", "bike", "car_bike", "suv"] = "car_bike"
    hourly_rate: float = Field(..., gt=0, le=5000)
    total_slots: int = Field(default=1, ge=1, le=200)
    image_url: str | None = None
    amenities: list[str] = Field(default_factory=lambda: ["CCTV", "Security Guard"])
    is_active: bool = True
    availability_slots: list[AvailabilitySlotSchema] = Field(default_factory=list)


class ParkingUpdateRequest(BaseModel):
    title: str | None = Field(default=None, min_length=3, max_length=180)
    description: str | None = Field(default=None, max_length=2000)
    address: str | None = Field(default=None, min_length=4, max_length=255)
    landmark: str | None = Field(default=None, max_length=180)
    city: str | None = Field(default=None, max_length=100)
    latitude: float | None = Field(default=None, ge=-90, le=90)
    longitude: float | None = Field(default=None, ge=-180, le=180)
    parking_type: Literal["covered", "open", "apartment", "commercial"] | None = None
    vehicle_type: Literal["car", "bike", "car_bike", "suv"] | None = None
    hourly_rate: float | None = Field(default=None, gt=0, le=5000)
    total_slots: int | None = Field(default=None, ge=1, le=200)
    image_url: str | None = None
    amenities: list[str] | None = None
    is_active: bool | None = None
    availability_slots: list[AvailabilitySlotSchema] | None = None


class ParkingResponse(BaseModel):
    id: int
    owner_id: int | None = None
    owner_name: str = ""
    title: str
    description: str
    address: str
    landmark: str
    city: str
    latitude: float
    longitude: float
    parking_type: str
    vehicle_type: str
    hourly_rate: float
    total_slots: int
    available_slots: int | None = None
    image_url: str | None = None
    amenities: list[str] = Field(default_factory=list)
    is_active: bool
    is_demo: bool
    is_available_now: bool = True
    distance_km: float | None = None
    commission_rate: float = 0.12
    availability_slots: list[AvailabilitySlotSchema] = Field(default_factory=list)
    created_at: datetime
    updated_at: datetime

    model_config = {"from_attributes": True}
