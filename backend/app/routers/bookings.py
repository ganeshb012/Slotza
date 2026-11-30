from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.database import get_db
from app.models.booking import Booking
from app.models.user import User
from app.schemas.booking import BookingCreateRequest, BookingResponse, CostPreviewRequest, CostPreviewResponse
from app.services.booking_service import (
    cancel_booking,
    create_booking_atomic,
    preview_booking_cost,
    serialize_booking,
)
from app.utils.security import get_current_user

router = APIRouter(prefix="/api/bookings", tags=["Bookings & Simulated Payments"])


@router.post("/preview", response_model=CostPreviewResponse)
def preview_cost(payload: CostPreviewRequest, db: Session = Depends(get_db)):
    return preview_booking_cost(
        db=db,
        listing_id=payload.listing_id,
        booking_date=payload.booking_date,
        start_time=payload.start_time,
        end_time=payload.end_time,
    )


@router.post("", response_model=BookingResponse, status_code=status.HTTP_201_CREATED)
def create_booking(
    payload: BookingCreateRequest,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return create_booking_atomic(db=db, customer=current_user, payload=payload)


@router.get("/my", response_model=list[BookingResponse])
def my_bookings(
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    rows = (
        db.query(Booking)
        .filter(Booking.customer_id == current_user.id)
        .order_by(Booking.booking_date.desc(), Booking.created_at.desc())
        .all()
    )
    return [serialize_booking(b) for b in rows]


@router.get("/{booking_id}", response_model=BookingResponse)
def get_booking(
    booking_id: int,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    booking = db.query(Booking).filter(Booking.id == booking_id).first()
    if not booking:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Booking not found")
    is_owner = booking.listing and booking.listing.owner_id == current_user.id
    if booking.customer_id != current_user.id and not is_owner:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Not authorized to view this booking")
    return serialize_booking(booking)


@router.post("/{booking_id}/cancel", response_model=BookingResponse)
def cancel_customer_booking(
    booking_id: int,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    booking = db.query(Booking).filter(Booking.id == booking_id).first()
    if not booking:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Booking not found")
    return cancel_booking(db=db, booking=booking, actor=current_user)
