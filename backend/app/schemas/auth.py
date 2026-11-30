from datetime import datetime
from typing import Literal
from pydantic import BaseModel, Field


class RegisterRequest(BaseModel):
    name: str = Field(..., min_length=2, max_length=120)
    email: str = Field(..., min_length=5, max_length=255)
    password: str = Field(..., min_length=6, max_length=128)
    phone: str | None = Field(default=None, max_length=30)
    role: Literal["customer", "owner"] = "customer"
    preferred_language: Literal["en", "hi", "mr"] = "en"
    vehicle_number: str | None = Field(default=None, max_length=30)


class LoginRequest(BaseModel):
    email: str
    password: str


class OtpSendRequest(BaseModel):
    phone: str = Field(..., min_length=10, max_length=20)


class OtpSendResponse(BaseModel):
    success: bool = True
    phone: str
    expires_in_seconds: int
    is_existing_user: bool
    delivery_mode: str
    demo_otp: str | None = None
    message: str


class OtpVerifyRequest(BaseModel):
    phone: str = Field(..., min_length=10, max_length=20)
    otp: str = Field(..., pattern=r"^\d{6}$")


class OtpVerifyResponse(BaseModel):
    verified: bool = True
    requires_registration: bool
    phone: str
    verification_token: str | None = None
    access_token: str | None = None
    token_type: str = "bearer"
    user: "UserResponse | None" = None


class OtpCompleteRegistrationRequest(BaseModel):
    verification_token: str
    name: str = Field(..., min_length=2, max_length=120)
    role: Literal["customer", "owner"] = "customer"
    preferred_language: Literal["en", "hi", "mr"] = "en"
    vehicle_number: str | None = Field(default=None, max_length=30)
    email: str | None = Field(default=None, max_length=255)


class GoogleAuthRequest(BaseModel):
    id_token: str | None = None
    access_token: str | None = None
    email: str | None = Field(default=None, max_length=255)
    name: str | None = Field(default=None, max_length=120)


class GoogleAuthResponse(BaseModel):
    verified: bool = True
    requires_registration: bool
    email: str
    name: str
    verification_token: str | None = None
    access_token: str | None = None
    token_type: str = "bearer"
    user: "UserResponse | None" = None


class GoogleCompleteRegistrationRequest(BaseModel):
    verification_token: str
    name: str = Field(..., min_length=2, max_length=120)
    role: Literal["customer", "owner"] = "customer"
    preferred_language: Literal["en", "hi", "mr"] = "en"
    vehicle_number: str | None = Field(default=None, max_length=30)
    phone: str | None = Field(default=None, max_length=30)


class UpdateProfileRequest(BaseModel):
    name: str | None = Field(default=None, min_length=2, max_length=120)
    email: str | None = Field(default=None, max_length=255)
    phone: str | None = Field(default=None, max_length=30)
    preferred_language: Literal["en", "hi", "mr"] | None = None
    vehicle_number: str | None = Field(default=None, max_length=30)
    role: Literal["customer", "owner"] | None = None


class UserResponse(BaseModel):
    id: int
    name: str
    email: str | None = None
    phone: str | None = None
    role: str
    preferred_language: str
    vehicle_number: str | None = None
    created_at: datetime

    model_config = {"from_attributes": True}


class AuthResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
    user: UserResponse


OtpVerifyResponse.model_rebuild()
GoogleAuthResponse.model_rebuild()
