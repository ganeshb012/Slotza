import os
import uuid

from fastapi import APIRouter, Depends, File, HTTPException, UploadFile, status
from sqlalchemy.orm import Session

from app.config import get_settings
from app.database import get_db
from app.models.booking import Booking
from app.models.parking import ParkingAvailability, ParkingListing
from app.models.user import User
from app.schemas.booking import BookingResponse, OwnerEarningsSummary
from app.schemas.parking import ParkingCreateRequest, ParkingResponse, ParkingUpdateRequest
from app.services.booking_service import get_owner_earnings_summary, serialize_booking
from app.services.parking_service import serialize_listing
from app.services.payment_service import mark_simulated_refund
from app.utils.security import get_current_user

router = APIRouter(prefix="/api/owners", tags=["Parking Hosts"])
settings = get_settings()


@router.get("/listings", response_model=list[ParkingResponse])
def get_owner_listings(
    owner: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    listings = (
        db.query(ParkingListing)
        .filter(ParkingListing.owner_id == owner.id)
        .order_by(ParkingListing.created_at.desc())
        .all()
    )
    return [serialize_listing(db, l) for l in listings]


@router.post("/listings", response_model=ParkingResponse, status_code=status.HTTP_201_CREATED)
def create_owner_listing(
    payload: ParkingCreateRequest,
    owner: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    listing = ParkingListing(
        owner_id=owner.id,
        title=payload.title.strip(),
        description=payload.description.strip(),
        address=payload.address.strip(),
        landmark=payload.landmark.strip(),
        city=payload.city.strip(),
        latitude=payload.latitude,
        longitude=payload.longitude,
        parking_type=payload.parking_type,
        vehicle_type=payload.vehicle_type,
        hourly_rate=payload.hourly_rate,
        total_slots=payload.total_slots,
        image_url=payload.image_url,
        amenities=",".join(payload.amenities),
        is_active=payload.is_active,
        is_demo=False,
    )
    db.add(listing)
    db.flush()

    slots = payload.availability_slots or []
    if not slots:
        db.add(
            ParkingAvailability(
                listing_id=listing.id,
                day_of_week="all",
                start_time="06:00",
                end_time="23:00",
                is_available=True,
            )
        )
    else:
        for slot in slots:
            db.add(
                ParkingAvailability(
                    listing_id=listing.id,
                    available_date=slot.available_date,
                    day_of_week=slot.day_of_week,
                    start_time=slot.start_time,
                    end_time=slot.end_time,
                    is_available=slot.is_available,
                )
            )

    db.commit()
    db.refresh(listing)
    return serialize_listing(db, listing)


@router.put("/listings/{listing_id}", response_model=ParkingResponse)
def update_owner_listing(
    listing_id: int,
    payload: ParkingUpdateRequest,
    owner: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    listing = db.query(ParkingListing).filter(ParkingListing.id == listing_id).first()
    if not listing:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Listing not found")
    if listing.owner_id != owner.id:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="You do not own this listing")

    data = payload.model_dump(exclude_unset=True)
    slots = data.pop("availability_slots", None)
    amenities = data.pop("amenities", None)

    for key, val in data.items():
        setattr(listing, key, val)

    if amenities is not None:
        listing.amenities = ",".join(amenities)

    if slots is not None:
        db.query(ParkingAvailability).filter(ParkingAvailability.listing_id == listing.id).delete()
        for slot in slots:
            db.add(
                ParkingAvailability(
                    listing_id=listing.id,
                    available_date=slot.get("available_date"),
                    day_of_week=slot.get("day_of_week", "all"),
                    start_time=slot.get("start_time", "06:00"),
                    end_time=slot.get("end_time", "23:00"),
                    is_available=slot.get("is_available", True),
                )
            )

    db.add(listing)
    db.commit()
    db.refresh(listing)
    return serialize_listing(db, listing)


@router.delete("/listings/{listing_id}")
def delete_owner_listing(
    listing_id: int,
    owner: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    listing = db.query(ParkingListing).filter(ParkingListing.id == listing_id).first()
    if not listing:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Parking listing not found")
    if listing.owner_id != owner.id:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="You can only delete your own listings")

    active_bookings = (
        db.query(Booking)
        .filter(
            Booking.listing_id == listing.id,
            Booking.status.in_(["pending", "confirmed"]),
        )
        .count()
    )
    if active_bookings > 0:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Cannot delete a parking space with active bookings. Cancel or complete them first.",
        )

    booking_ids = [b.id for b in db.query(Booking.id).filter(Booking.listing_id == listing.id).all()]
    if booking_ids:
        from app.models.booking import Payment
        db.query(Payment).filter(Payment.booking_id.in_(booking_ids)).delete(synchronize_session=False)
        db.query(Booking).filter(Booking.id.in_(booking_ids)).delete(synchronize_session=False)

    db.query(ParkingAvailability).filter(ParkingAvailability.listing_id == listing.id).delete(synchronize_session=False)
    db.delete(listing)
    db.commit()
    return {"success": True, "deleted_id": listing_id}


@router.post("/upload-photo")
async def upload_parking_photo(
    file: UploadFile = File(...),
    _owner: User = Depends(get_current_user),
):
    os.makedirs(settings.upload_dir, exist_ok=True)
    ext = os.path.splitext(file.filename or "photo.jpg")[1].lower() or ".jpg"
    if ext not in {".jpg", ".jpeg", ".png", ".webp", ".svg"}:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Unsupported image format")
    filename = f"{uuid.uuid4().hex}{ext}"
    filepath = os.path.join(settings.upload_dir, filename)
    content = await file.read()
    if len(content) > 5 * 1024 * 1024:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Image must be under 5MB")
    with open(filepath, "wb") as f:
        f.write(content)
    return {"image_url": f"/uploads/{filename}"}


@router.get("/bookings", response_model=list[BookingResponse])
def get_owner_bookings(
    owner: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    rows = (
        db.query(Booking)
        .join(ParkingListing, Booking.listing_id == ParkingListing.id)
        .filter(ParkingListing.owner_id == owner.id)
        .order_by(Booking.booking_date.desc(), Booking.created_at.desc())
        .all()
    )
    return [serialize_booking(b) for b in rows]


@router.post("/bookings/{booking_id}/action", response_model=BookingResponse)
def handle_owner_booking_action(
    booking_id: int,
    action: str,
    owner: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    booking = db.query(Booking).filter(Booking.id == booking_id).first()
    if not booking or not booking.listing or booking.listing.owner_id != owner.id:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Booking not found for your listings")

    if action == "accept":
        booking.status = "confirmed"
    elif action == "reject":
        booking.status = "rejected"
        mark_simulated_refund(db, booking)
    elif action == "complete":
        booking.status = "completed"
    else:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Action must be accept, reject, or complete")

    db.add(booking)
    db.commit()
    db.refresh(booking)
    return serialize_booking(booking)


@router.get("/earnings", response_model=OwnerEarningsSummary)
def owner_earnings(
    owner: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return get_owner_earnings_summary(db, owner)
