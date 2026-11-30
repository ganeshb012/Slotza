from datetime import datetime, timedelta, timezone
from fastapi import HTTPException, status
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.config import get_settings
from app.models.booking import Booking
from app.models.parking import ParkingListing
from app.models.user import User
from app.schemas.booking import (
    BookingCreateRequest,
    BookingResponse,
    CostPreviewResponse,
    OwnerEarningsSummary,
    PaymentResponse,
)
from app.services.parking_service import check_listing_availability, parse_minutes
from app.services.payment_service import create_simulated_payment, mark_simulated_refund

settings = get_settings()


def calculate_pricing(hourly_rate: float, start_time: str, end_time: str) -> dict:
    start_min = parse_minutes(start_time)
    end_min = parse_minutes(end_time)
    if end_min <= start_min:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="End time must be after start time",
        )
    duration_hours = round((end_min - start_min) / 60.0, 2)
    base_amount = round(duration_hours * hourly_rate, 2)
    commission_rate = settings.platform_commission_rate
    commission_amount = round(base_amount * commission_rate, 2)
    owner_earnings = round(base_amount - commission_amount, 2)
    processing_fee = 10.0
    total_amount = round(base_amount + processing_fee, 2)
    return {
        "duration_hours": duration_hours,
        "base_amount": base_amount,
        "commission_rate": commission_rate,
        "commission_amount": commission_amount,
        "owner_earnings": owner_earnings,
        "processing_fee": processing_fee,
        "total_amount": total_amount,
    }


def preview_booking_cost(
    db: Session,
    listing_id: int,
    booking_date: str,
    start_time: str,
    end_time: str,
) -> CostPreviewResponse:
    listing = db.query(ParkingListing).filter(ParkingListing.id == listing_id).first()
    if not listing:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Parking listing not found")

    pricing = calculate_pricing(listing.hourly_rate, start_time, end_time)
    is_avail, remaining, msg = check_listing_availability(
        db, listing, booking_date=booking_date, start_time=start_time, end_time=end_time
    )

    return CostPreviewResponse(
        listing_id=listing.id,
        listing_title=listing.title,
        duration_hours=pricing["duration_hours"],
        hourly_rate=listing.hourly_rate,
        base_amount=pricing["base_amount"],
        commission_rate=pricing["commission_rate"],
        commission_amount=pricing["commission_amount"],
        owner_earnings=pricing["owner_earnings"],
        processing_fee=pricing["processing_fee"],
        total_amount=pricing["total_amount"],
        is_available=is_avail,
        remaining_slots=remaining,
        availability_message=msg,
    )


def serialize_booking(booking: Booking) -> BookingResponse:
    payment_resp = None
    if booking.payment:
        payment_resp = PaymentResponse(
            id=booking.payment.id,
            booking_id=booking.payment.booking_id,
            amount=booking.payment.amount,
            commission_amount=booking.payment.commission_amount,
            owner_earnings=booking.payment.owner_earnings,
            method=booking.payment.method,
            status=booking.payment.status,
            transaction_ref=booking.payment.transaction_ref,
            is_simulated=booking.payment.is_simulated,
            created_at=booking.payment.created_at,
        )

    return BookingResponse(
        id=booking.id,
        listing_id=booking.listing_id,
        listing_title=booking.listing.title if booking.listing else "Parking Space",
        listing_address=booking.listing.address if booking.listing else "",
        listing_image_url=booking.listing.image_url if booking.listing else None,
        customer_id=booking.customer_id,
        customer_name=booking.customer.name if booking.customer else "Customer",
        owner_id=(booking.listing.owner_id or 0) if booking.listing else 0,
        booking_date=booking.booking_date,
        start_time=booking.start_time,
        end_time=booking.end_time,
        duration_hours=booking.duration_hours,
        hourly_rate=booking.hourly_rate,
        base_amount=booking.base_amount,
        commission_rate=booking.commission_rate,
        commission_amount=booking.commission_amount,
        owner_earnings=booking.owner_earnings,
        total_amount=booking.total_amount,
        status=booking.status,
        vehicle_number=booking.vehicle_number,
        notes=booking.notes,
        payment=payment_resp,
        created_at=booking.created_at,
        updated_at=booking.updated_at,
    )


def create_booking_atomic(
    db: Session,
    customer: User,
    payload: BookingCreateRequest,
) -> BookingResponse:
    # Acquire an immediate write lock in SQLite to prevent overlapping race conditions
    bind = db.get_bind()
    if bind and bind.dialect.name == "sqlite":
        db.commit()
        db.execute(text("BEGIN IMMEDIATE"))

    try:
        listing = db.query(ParkingListing).filter(ParkingListing.id == payload.listing_id).first()
        if not listing:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Parking listing not found")

        if listing.owner_id == customer.id:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Owners cannot book their own parking listing",
            )

        pricing = calculate_pricing(listing.hourly_rate, payload.start_time, payload.end_time)
        is_avail, _, msg = check_listing_availability(
            db,
            listing,
            booking_date=payload.booking_date,
            start_time=payload.start_time,
            end_time=payload.end_time,
        )
        if not is_avail:
            raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail=msg)

        booking = Booking(
            listing_id=listing.id,
            customer_id=customer.id,
            booking_date=payload.booking_date,
            start_time=payload.start_time,
            end_time=payload.end_time,
            duration_hours=pricing["duration_hours"],
            hourly_rate=listing.hourly_rate,
            base_amount=pricing["base_amount"],
            commission_rate=pricing["commission_rate"],
            commission_amount=pricing["commission_amount"],
            owner_earnings=pricing["owner_earnings"],
            total_amount=pricing["total_amount"],
            status="confirmed",
            vehicle_number=payload.vehicle_number or customer.vehicle_number,
            notes=payload.notes,
        )
        db.add(booking)
        db.flush()

        create_simulated_payment(db, booking, method=payload.payment_method)
        db.commit()
        db.refresh(booking)
        return serialize_booking(booking)
    except HTTPException:
        db.rollback()
        raise
    except Exception as exc:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Booking creation failed: {str(exc)}",
        ) from exc


def cancel_booking(db: Session, booking: Booking, actor: User) -> BookingResponse:
    if booking.customer_id != actor.id and (booking.listing and booking.listing.owner_id != actor.id):
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Not authorized to cancel this booking")

    if booking.status in ("completed", "cancelled", "rejected"):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Cannot cancel a booking with status '{booking.status}'",
        )

    booking.status = "cancelled"
    mark_simulated_refund(db, booking)
    db.add(booking)
    db.commit()
    db.refresh(booking)
    return serialize_booking(booking)


def get_owner_earnings_summary(db: Session, owner: User) -> OwnerEarningsSummary:
    bookings = (
        db.query(Booking)
        .join(ParkingListing, Booking.listing_id == ParkingListing.id)
        .filter(ParkingListing.owner_id == owner.id)
        .order_by(Booking.created_at.desc())
        .all()
    )

    earning_statuses = {"confirmed", "completed"}
    now = datetime.now(timezone.utc)
    week_ago = (now - timedelta(days=7)).strftime("%Y-%m-%d")
    month_ago = (now - timedelta(days=30)).strftime("%Y-%m-%d")

    total_gross = 0.0
    total_commission = 0.0
    total_net = 0.0
    week_net = 0.0
    month_net = 0.0
    completed_cnt = 0
    confirmed_cnt = 0
    pending_cnt = 0

    for b in bookings:
        if b.status == "completed":
            completed_cnt += 1
        elif b.status == "confirmed":
            confirmed_cnt += 1
        elif b.status == "pending":
            pending_cnt += 1

        if b.status in earning_statuses:
            total_gross += b.base_amount
            total_commission += b.commission_amount
            total_net += b.owner_earnings
            if b.booking_date >= week_ago:
                week_net += b.owner_earnings
            if b.booking_date >= month_ago:
                month_net += b.owner_earnings

    return OwnerEarningsSummary(
        commission_rate=settings.platform_commission_rate,
        total_gross_revenue=round(total_gross, 2),
        total_platform_commission=round(total_commission, 2),
        total_net_earnings=round(total_net, 2),
        this_week_earnings=round(week_net, 2),
        this_month_earnings=round(month_net, 2),
        completed_bookings_count=completed_cnt,
        confirmed_bookings_count=confirmed_cnt,
        pending_bookings_count=pending_cnt,
        recent_transactions=[serialize_booking(b) for b in bookings[:15]],
    )
