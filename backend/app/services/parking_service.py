from datetime import datetime
import math
from typing import Iterable

from sqlalchemy.orm import Session

from app.config import get_settings
from app.models.booking import Booking
from app.models.parking import ParkingAvailability, ParkingListing
from app.schemas.parking import AvailabilitySlotSchema, ParkingResponse

settings = get_settings()

DAY_MAP = ["mon", "tue", "wed", "thu", "fri", "sat", "sun"]


def parse_minutes(time_str: str) -> int:
    hours, minutes = map(int, time_str.split(":"))
    if hours < 0 or hours > 23 or minutes < 0 or minutes > 59:
        raise ValueError("Invalid time format")
    return hours * 60 + minutes


def haversine_km(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    r = 6371.0
    d_lat = math.radians(lat2 - lat1)
    d_lon = math.radians(lon2 - lon1)
    a = (
        math.sin(d_lat / 2) ** 2
        + math.cos(math.radians(lat1)) * math.cos(math.radians(lat2)) * math.sin(d_lon / 2) ** 2
    )
    c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a))
    return round(r * c, 2)


def get_day_code(date_str: str) -> str:
    dt = datetime.strptime(date_str, "%Y-%m-%d")
    return DAY_MAP[dt.weekday()]


def check_listing_availability(
    db: Session,
    listing: ParkingListing,
    booking_date: str | None = None,
    start_time: str | None = None,
    end_time: str | None = None,
) -> tuple[bool, int, str]:
    if not listing.is_active:
        return False, 0, "Listing is currently inactive"

    if not booking_date:
        booking_date = datetime.now().strftime("%Y-%m-%d")
    if not start_time:
        start_time = "09:00"
    if not end_time:
        end_time = "11:00"

    start_min = parse_minutes(start_time)
    end_min = parse_minutes(end_time)
    if end_min <= start_min:
        return False, 0, "End time must be after start time"

    # Check owner-configured availability windows if defined
    slots = listing.availability_slots
    if slots:
        day_code = get_day_code(booking_date)
        slot_match = False
        for slot in slots:
            if not slot.is_available:
                continue
            date_ok = (slot.available_date == booking_date) or (
                not slot.available_date and (slot.day_of_week in (None, "", "all", day_code))
            )
            if date_ok and parse_minutes(slot.start_time) <= start_min and parse_minutes(slot.end_time) >= end_min:
                slot_match = True
                break
        if not slot_match:
            return False, 0, "Selected time falls outside owner's available hours"

    # Check overlapping confirmed/pending bookings
    overlapping = (
        db.query(Booking)
        .filter(
            Booking.listing_id == listing.id,
            Booking.booking_date == booking_date,
            Booking.status.in_(["pending", "confirmed"]),
            Booking.start_time < end_time,
            Booking.end_time > start_time,
        )
        .count()
    )

    remaining = max(0, listing.total_slots - overlapping)
    if remaining <= 0:
        return False, 0, "All parking slots are booked for the selected time window"

    return True, remaining, f"{remaining} slot(s) available"


def serialize_listing(
    db: Session,
    listing: ParkingListing,
    user_lat: float | None = None,
    user_lng: float | None = None,
    booking_date: str | None = None,
    start_time: str | None = None,
    end_time: str | None = None,
) -> ParkingResponse:
    dist = None
    if user_lat is not None and user_lng is not None:
        dist = haversine_km(user_lat, user_lng, listing.latitude, listing.longitude)

    if booking_date is None and start_time is None and end_time is None:
        is_avail = bool(listing.is_active) and (
            not listing.availability_slots or any(s.is_available for s in listing.availability_slots)
        )
        remaining = listing.total_slots if is_avail else 0
    else:
        is_avail, remaining, _ = check_listing_availability(
            db, listing, booking_date=booking_date, start_time=start_time, end_time=end_time
        )

    amenities_list = [a.strip() for a in (listing.amenities or "").split(",") if a.strip()]
    slots = [AvailabilitySlotSchema.model_validate(s) for s in listing.availability_slots]

    return ParkingResponse(
        id=listing.id,
        owner_id=listing.owner_id,
        owner_name=listing.owner.name if listing.owner else "Slotza Host",
        title=listing.title,
        description=listing.description,
        address=listing.address,
        landmark=listing.landmark,
        city=listing.city,
        latitude=listing.latitude,
        longitude=listing.longitude,
        parking_type=listing.parking_type,
        vehicle_type=listing.vehicle_type,
        hourly_rate=listing.hourly_rate,
        total_slots=listing.total_slots,
        available_slots=remaining,
        image_url=listing.image_url,
        amenities=amenities_list,
        is_active=listing.is_active,
        is_demo=listing.is_demo,
        is_available_now=is_avail,
        distance_km=dist,
        commission_rate=settings.platform_commission_rate,
        availability_slots=slots,
        created_at=listing.created_at,
        updated_at=listing.updated_at,
    )


def search_listings(
    db: Session,
    query: str | None = None,
    location: str | None = None,
    max_price: float | None = None,
    max_budget: float | None = None,
    duration_hours: float | None = None,
    parking_type: str | None = None,
    booking_date: str | None = None,
    start_time: str | None = None,
    end_time: str | None = None,
    user_lat: float | None = None,
    user_lng: float | None = None,
    max_distance_km: float | None = None,
    only_available: bool = False,
    sort_by: str = "recommended",
) -> list[ParkingResponse]:
    q = db.query(ParkingListing).filter(ParkingListing.is_active.is_(True))

    if parking_type and parking_type != "all":
        q = q.filter(ParkingListing.parking_type == parking_type)

    if max_price is not None:
        q = q.filter(ParkingListing.hourly_rate <= max_price)

    if max_budget is not None:
        hours = duration_hours if duration_hours and duration_hours > 0 else 1.0
        q = q.filter(ParkingListing.hourly_rate * hours <= max_budget)

    listings = q.all()

    search_term = (location or query or "").strip().lower()
    if search_term:
        tokens = [t for t in search_term.replace(",", " ").split() if len(t) > 1 and t not in {"near", "at", "in", "by", "parking"}]
        if not tokens:
            tokens = [search_term]
        filtered = []
        for item in listings:
            haystack = " ".join([item.title, item.address, item.landmark, item.city, item.description]).lower()
            if any(tok in haystack for tok in tokens):
                filtered.append(item)
        listings = filtered

    results: list[ParkingResponse] = []
    for item in listings:
        serialized = serialize_listing(
            db,
            item,
            user_lat=user_lat,
            user_lng=user_lng,
            booking_date=booking_date,
            start_time=start_time,
            end_time=end_time,
        )
        if only_available and not serialized.is_available_now:
            continue
        if max_distance_km is not None and serialized.distance_km is not None:
            if serialized.distance_km > max_distance_km:
                continue
        results.append(serialized)

    if sort_by == "price_asc":
        results.sort(key=lambda x: x.hourly_rate)
    elif sort_by == "price_desc":
        results.sort(key=lambda x: x.hourly_rate, reverse=True)
    elif sort_by == "distance" and user_lat is not None and user_lng is not None:
        results.sort(key=lambda x: x.distance_km if x.distance_km is not None else 9999)
    else:
        results.sort(key=lambda x: (not x.is_available_now, x.distance_km if x.distance_km is not None else 999, x.hourly_rate))

    return results
