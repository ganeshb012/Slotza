from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session

from app.database import get_db
from app.models.parking import ParkingListing
from app.schemas.parking import ParkingResponse
from app.services.parking_service import search_listings, serialize_listing

router = APIRouter(prefix="/api/parking", tags=["Parking Discovery"])


@router.get("/search", response_model=list[ParkingResponse])
def search_parking(
    q: str | None = Query(default=None),
    location: str | None = Query(default=None),
    max_price: float | None = Query(default=None, gt=0),
    max_budget: float | None = Query(default=None, gt=0),
    duration_hours: float | None = Query(default=None, gt=0),
    parking_type: str | None = Query(default=None),
    booking_date: str | None = Query(default=None),
    start_time: str | None = Query(default=None),
    end_time: str | None = Query(default=None),
    lat: float | None = Query(default=None),
    lng: float | None = Query(default=None),
    max_distance_km: float | None = Query(default=None, gt=0),
    only_available: bool = Query(default=False),
    sort_by: str = Query(default="recommended"),
    db: Session = Depends(get_db),
):
    return search_listings(
        db=db,
        query=q,
        location=location,
        max_price=max_price,
        max_budget=max_budget,
        duration_hours=duration_hours,
        parking_type=parking_type,
        booking_date=booking_date,
        start_time=start_time,
        end_time=end_time,
        user_lat=lat,
        user_lng=lng,
        max_distance_km=max_distance_km,
        only_available=only_available,
        sort_by=sort_by,
    )


@router.get("/{listing_id}", response_model=ParkingResponse)
def get_parking_details(
    listing_id: int,
    lat: float | None = Query(default=None),
    lng: float | None = Query(default=None),
    booking_date: str | None = Query(default=None),
    start_time: str | None = Query(default=None),
    end_time: str | None = Query(default=None),
    db: Session = Depends(get_db),
):
    listing = db.query(ParkingListing).filter(ParkingListing.id == listing_id).first()
    if not listing:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Parking listing not found")
    return serialize_listing(
        db,
        listing,
        user_lat=lat,
        user_lng=lng,
        booking_date=booking_date,
        start_time=start_time,
        end_time=end_time,
    )
