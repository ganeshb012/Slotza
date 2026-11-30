from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.database import get_db
from app.models.user import User
from app.schemas.auth import (
    AuthResponse,
    GoogleAuthRequest,
    GoogleAuthResponse,
    GoogleCompleteRegistrationRequest,
    LoginRequest,
    OtpCompleteRegistrationRequest,
    OtpSendRequest,
    OtpSendResponse,
    OtpVerifyRequest,
    OtpVerifyResponse,
    RegisterRequest,
    UpdateProfileRequest,
    UserResponse,
)
from app.services.google_auth_service import authenticate_google_account, complete_google_registration
from app.services.otp_service import complete_otp_registration, normalize_phone, send_otp_code, verify_otp_code
from app.utils.security import create_access_token, get_current_user, hash_password, verify_password

router = APIRouter(prefix="/api/auth", tags=["Authentication"])


@router.post("/google", response_model=GoogleAuthResponse)
def google_signin(payload: GoogleAuthRequest, db: Session = Depends(get_db)):
    return authenticate_google_account(db, payload)


@router.post("/google/complete", response_model=AuthResponse, status_code=status.HTTP_201_CREATED)
def google_complete_signup(payload: GoogleCompleteRegistrationRequest, db: Session = Depends(get_db)):
    return complete_google_registration(db, payload)


@router.post("/otp/send", response_model=OtpSendResponse)
def send_otp(payload: OtpSendRequest, db: Session = Depends(get_db)):
    return send_otp_code(db, payload.phone)


@router.post("/otp/verify", response_model=OtpVerifyResponse)
def verify_otp(payload: OtpVerifyRequest, db: Session = Depends(get_db)):
    return verify_otp_code(db, payload.phone, payload.otp)


@router.post("/otp/complete", response_model=AuthResponse, status_code=status.HTTP_201_CREATED)
def complete_otp_signup(payload: OtpCompleteRegistrationRequest, db: Session = Depends(get_db)):
    return complete_otp_registration(db, payload)


@router.post("/register", response_model=AuthResponse, status_code=status.HTTP_201_CREATED)
def register(payload: RegisterRequest, db: Session = Depends(get_db)):
    email = payload.email.strip().lower()
    existing = db.query(User).filter(User.email == email).first()
    if existing:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="An account with this email already exists",
        )

    clean_phone = normalize_phone(payload.phone) if payload.phone and payload.phone.strip() else None
    user = User(
        name=payload.name.strip(),
        email=email,
        phone=clean_phone,
        password_hash=hash_password(payload.password),
        role=payload.role,
        preferred_language=payload.preferred_language,
        vehicle_number=payload.vehicle_number,
    )
    db.add(user)
    db.commit()
    db.refresh(user)

    token = create_access_token(user.id, user.role, user.email)
    return AuthResponse(access_token=token, user=UserResponse.model_validate(user))


@router.post("/login", response_model=AuthResponse)
def login(payload: LoginRequest, db: Session = Depends(get_db)):
    email = payload.email.strip().lower()
    user = db.query(User).filter(User.email == email).first()
    if not user or not user.password_hash or not verify_password(payload.password, user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid email or password",
        )

    token = create_access_token(user.id, user.role, user.email)
    return AuthResponse(access_token=token, user=UserResponse.model_validate(user))


@router.get("/me", response_model=UserResponse)
def get_me(current_user: User = Depends(get_current_user)):
    return UserResponse.model_validate(current_user)


@router.patch("/me", response_model=AuthResponse)
def update_me(
    payload: UpdateProfileRequest,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    if payload.name is not None:
        current_user.name = payload.name.strip()
    if payload.email is not None:
        email_clean = payload.email.strip().lower()
        if email_clean:
            existing_email = db.query(User).filter(User.email == email_clean, User.id != current_user.id).first()
            if existing_email:
                raise HTTPException(status_code=409, detail="Email is already registered to another account")
            current_user.email = email_clean
        else:
            current_user.email = None
    if payload.phone is not None:
        phone_clean = payload.phone.strip().replace(" ", "")
        if phone_clean:
            existing_phone = db.query(User).filter(User.phone == phone_clean, User.id != current_user.id).first()
            if existing_phone:
                raise HTTPException(status_code=409, detail="Phone number is already registered to another account")
            current_user.phone = phone_clean
        else:
            current_user.phone = None
    if payload.preferred_language is not None:
        current_user.preferred_language = payload.preferred_language
    if payload.vehicle_number is not None:
        vehicle_clean = payload.vehicle_number.strip().upper()
        current_user.vehicle_number = vehicle_clean or None
    if payload.role is not None:
        current_user.role = payload.role

    db.add(current_user)
    db.commit()
    db.refresh(current_user)

    token = create_access_token(current_user.id, current_user.role, current_user.email)
    return AuthResponse(access_token=token, user=UserResponse.model_validate(current_user))
