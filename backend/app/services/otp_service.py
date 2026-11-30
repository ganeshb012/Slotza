from datetime import datetime, timedelta, timezone
import hashlib
import hmac
import re
import secrets

from fastapi import HTTPException, status
import httpx
from sqlalchemy.orm import Session

from app.config import get_settings
from app.models.user import OtpCode, User
from app.schemas.auth import (
    AuthResponse,
    OtpCompleteRegistrationRequest,
    OtpSendResponse,
    OtpVerifyResponse,
    UserResponse,
)
from app.utils.security import create_access_token, create_otp_verification_token, decode_otp_verification_token

settings = get_settings()

MAX_OTP_ATTEMPTS = 5


def normalize_phone(raw_phone: str) -> str:
    digits = re.sub(r"\D", "", raw_phone or "")
    if len(digits) == 10 and digits[0] in "6789012345":
        return f"+91{digits}"
    if len(digits) == 12 and digits.startswith("91"):
        return f"+{digits}"
    if 10 <= len(digits) <= 15:
        return f"+{digits}"
    raise HTTPException(
        status_code=status.HTTP_400_BAD_REQUEST,
        detail="Please enter a valid 10-digit mobile number",
    )


def _hash_otp(phone: str, otp: str) -> str:
    msg = f"{phone}:{otp}".encode("utf-8")
    return hmac.new(settings.secret_key.encode("utf-8"), msg, hashlib.sha256).hexdigest()


def _dispatch_sms_if_configured(phone: str, otp: str) -> str:
    """Optional server-side SMS dispatch; defaults cleanly to built-in prototype mode."""
    provider = (settings.otp_provider or "demo").lower()
    if provider == "fast2sms" and settings.otp_api_key:
        try:
            resp = httpx.post(
                "https://www.fast2sms.com/dev/bulkV2",
                headers={"authorization": settings.otp_api_key},
                json={
                    "route": "otp",
                    "variables_values": otp,
                    "numbers": phone.replace("+91", ""),
                },
                timeout=6.0,
            )
            if resp.status_code == 200 and resp.json().get("return"):
                return "fast2sms"
        except Exception:
            pass
    return "demo"


def send_otp_code(db: Session, raw_phone: str) -> OtpSendResponse:
    phone = normalize_phone(raw_phone)
    provider = (settings.otp_provider or "demo").lower()
    otp = settings.demo_otp_code if provider == "demo" else f"{secrets.randbelow(900000) + 100000}"
    now = datetime.now(timezone.utc)
    expires_at = now + timedelta(seconds=settings.otp_expiry_seconds)

    # Invalidate older active OTPs for this phone
    db.query(OtpCode).filter(OtpCode.phone == phone, OtpCode.is_used.is_(False)).update({"is_used": True})

    entry = OtpCode(
        phone=phone,
        otp_hash=_hash_otp(phone, otp),
        expires_at=expires_at,
        attempts=0,
        is_used=False,
    )
    db.add(entry)
    db.commit()

    existing_user = db.query(User).filter(User.phone == phone).first()
    delivery_mode = _dispatch_sms_if_configured(phone, otp)

    if delivery_mode == "demo":
        print(f"[SLOTZA DEMO OTP] Phone: {phone} | OTP: {otp}")

    return OtpSendResponse(
        success=True,
        phone=phone,
        expires_in_seconds=settings.otp_expiry_seconds,
        is_existing_user=existing_user is not None,
        delivery_mode=delivery_mode,
        demo_otp=None,
        message=(
            f"OTP sent to {phone}"
            if delivery_mode == "demo"
            else f"OTP sent via SMS to {phone}"
        ),
    )


def verify_otp_code(db: Session, raw_phone: str, otp: str) -> OtpVerifyResponse:
    phone = normalize_phone(raw_phone)
    record = (
        db.query(OtpCode)
        .filter(OtpCode.phone == phone, OtpCode.is_used.is_(False))
        .order_by(OtpCode.created_at.desc())
        .first()
    )
    if not record:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="No active OTP found. Please request a new OTP.",
        )

    now = datetime.now(timezone.utc)
    expires_at = record.expires_at
    if expires_at.tzinfo is None:
        expires_at = expires_at.replace(tzinfo=timezone.utc)

    if now > expires_at:
        record.is_used = True
        db.commit()
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="OTP expired. Please tap Resend OTP.",
        )

    if record.attempts >= MAX_OTP_ATTEMPTS:
        record.is_used = True
        db.commit()
        raise HTTPException(
            status_code=status.HTTP_429_TOO_MANY_REQUESTS,
            detail="Too many wrong attempts. Please request a new OTP.",
        )

    expected_hash = _hash_otp(phone, otp.strip())
    if not hmac.compare_digest(record.otp_hash, expected_hash):
        record.attempts += 1
        db.add(record)
        db.commit()
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Incorrect OTP. Please try again.",
        )

    record.is_used = True
    db.add(record)
    db.commit()

    user = db.query(User).filter(User.phone == phone).first()
    if user:
        token = create_access_token(user.id, user.role, user.email)
        return OtpVerifyResponse(
            verified=True,
            requires_registration=False,
            phone=phone,
            access_token=token,
            user=UserResponse.model_validate(user),
        )

    verification_token = create_otp_verification_token(phone)
    return OtpVerifyResponse(
        verified=True,
        requires_registration=True,
        phone=phone,
        verification_token=verification_token,
    )


def complete_otp_registration(db: Session, payload: OtpCompleteRegistrationRequest) -> AuthResponse:
    phone = decode_otp_verification_token(payload.verification_token)
    existing = db.query(User).filter(User.phone == phone).first()
    if existing:
        token = create_access_token(existing.id, existing.role, existing.email)
        return AuthResponse(access_token=token, user=UserResponse.model_validate(existing))

    clean_email = payload.email.strip().lower() if payload.email and payload.email.strip() else None
    if clean_email and db.query(User).filter(User.email == clean_email).first():
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="This email is already linked to another account",
        )

    user = User(
        name=payload.name.strip(),
        email=clean_email,
        phone=phone,
        password_hash=None,
        role=payload.role,
        preferred_language=payload.preferred_language,
        vehicle_number=payload.vehicle_number.strip().upper() if payload.vehicle_number else None,
    )
    db.add(user)
    db.commit()
    db.refresh(user)

    token = create_access_token(user.id, user.role, user.email)
    return AuthResponse(access_token=token, user=UserResponse.model_validate(user))
