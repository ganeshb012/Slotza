import re

from fastapi import HTTPException, status
import httpx
from sqlalchemy.orm import Session

from app.config import get_settings
from app.models.user import User
from app.schemas.auth import (
    AuthResponse,
    GoogleAuthRequest,
    GoogleAuthResponse,
    GoogleCompleteRegistrationRequest,
    UserResponse,
)
from app.services.otp_service import normalize_phone
from app.utils.security import (
    create_access_token,
    create_google_verification_token,
    decode_google_verification_token,
)

settings = get_settings()

EMAIL_REGEX = re.compile(r"^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$")


def authenticate_google_account(db: Session, payload: GoogleAuthRequest) -> GoogleAuthResponse:
    email = None
    name = None

    if payload.id_token:
        if not settings.google_client_id:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Google Client ID is not configured on server",
            )
        try:
            resp = httpx.get(
                "https://oauth2.googleapis.com/tokeninfo",
                params={"id_token": payload.id_token},
                timeout=6.0,
            )
        except Exception as exc:
            raise HTTPException(
                status_code=status.HTTP_502_BAD_GATEWAY,
                detail="Unable to reach Google token verification service",
            ) from exc
        if resp.status_code != 200:
            raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid Google ID token")
        info = resp.json()
        if info.get("aud") != settings.google_client_id or info.get("email_verified") != "true":
            raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Unverified Google account")
        email = str(info.get("email", "")).strip().lower()
        name = str(info.get("name") or email.split("@")[0]).strip()
    elif payload.access_token:
        if not settings.google_client_id:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Google Client ID is not configured on server",
            )
        try:
            token_info = httpx.get(
                "https://oauth2.googleapis.com/tokeninfo",
                params={"access_token": payload.access_token},
                timeout=6.0,
            )
            user_info = httpx.get(
                "https://www.googleapis.com/oauth2/v3/userinfo",
                headers={"Authorization": f"Bearer {payload.access_token}"},
                timeout=6.0,
            )
        except Exception as exc:
            raise HTTPException(
                status_code=status.HTTP_502_BAD_GATEWAY,
                detail="Unable to reach Google authentication service",
            ) from exc
        if token_info.status_code != 200 or user_info.status_code != 200:
            raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid Google access token")
        t_data = token_info.json()
        u_data = user_info.json()
        if t_data.get("aud") != settings.google_client_id and t_data.get("azp") != settings.google_client_id:
            raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Google token client mismatch")
        if not u_data.get("email_verified"):
            raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Unverified Google account")
        email = str(u_data.get("email", "")).strip().lower()
        name = str(u_data.get("name") or email.split("@")[0]).strip()
    else:
        raw_email = (payload.email or "").strip().lower()
        if not EMAIL_REGEX.match(raw_email):
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Please enter a valid Gmail address",
            )
        email = raw_email
        name = (payload.name or email.split("@")[0].replace(".", " ").title()).strip()

    existing = db.query(User).filter(User.email == email).first()
    if existing:
        token = create_access_token(existing.id, existing.role, existing.email)
        return GoogleAuthResponse(
            verified=True,
            requires_registration=False,
            email=email,
            name=existing.name,
            access_token=token,
            user=UserResponse.model_validate(existing),
        )

    ver_token = create_google_verification_token(email, name)
    return GoogleAuthResponse(
        verified=True,
        requires_registration=True,
        email=email,
        name=name,
        verification_token=ver_token,
    )


def complete_google_registration(db: Session, payload: GoogleCompleteRegistrationRequest) -> AuthResponse:
    email, token_name = decode_google_verification_token(payload.verification_token)
    existing = db.query(User).filter(User.email == email).first()
    if existing:
        token = create_access_token(existing.id, existing.role, existing.email)
        return AuthResponse(access_token=token, user=UserResponse.model_validate(existing))

    clean_phone = None
    if payload.phone and payload.phone.strip():
        clean_phone = normalize_phone(payload.phone)
        if db.query(User).filter(User.phone == clean_phone).first():
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="This mobile number is already linked to another account",
            )

    user = User(
        name=(payload.name or token_name).strip(),
        email=email,
        phone=clean_phone,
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
