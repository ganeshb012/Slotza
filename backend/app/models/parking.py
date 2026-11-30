from datetime import datetime, timezone
from sqlalchemy import Boolean, Column, DateTime, Float, ForeignKey, Integer, String, Text
from sqlalchemy.orm import relationship

from app.database import Base


def utcnow():
    return datetime.now(timezone.utc)


class ParkingListing(Base):
    __tablename__ = "parking_listings"

    id = Column(Integer, primary_key=True, index=True)
    owner_id = Column(Integer, ForeignKey("users.id", ondelete="SET NULL"), nullable=True, index=True)
    title = Column(String(180), nullable=False)
    description = Column(Text, nullable=False, default="")
    address = Column(String(255), nullable=False)
    landmark = Column(String(180), nullable=False, default="")
    city = Column(String(100), nullable=False, default="Pune")
    latitude = Column(Float, nullable=False, default=18.5204)
    longitude = Column(Float, nullable=False, default=73.8567)
    parking_type = Column(String(40), nullable=False, default="covered")  # covered, open, apartment, commercial
    vehicle_type = Column(String(40), nullable=False, default="car_bike")  # car, bike, car_bike, suv
    hourly_rate = Column(Float, nullable=False)
    total_slots = Column(Integer, nullable=False, default=1)
    image_url = Column(Text, nullable=True)
    amenities = Column(Text, nullable=False, default="CCTV,Security Guard")  # comma-separated
    is_active = Column(Boolean, nullable=False, default=True)
    is_demo = Column(Boolean, nullable=False, default=False)
    created_at = Column(DateTime(timezone=True), default=utcnow, nullable=False)
    updated_at = Column(DateTime(timezone=True), default=utcnow, onupdate=utcnow, nullable=False)

    owner = relationship("User", back_populates="listings")
    availability_slots = relationship("ParkingAvailability", back_populates="listing", cascade="all, delete-orphan")
    bookings = relationship("Booking", back_populates="listing", cascade="all, delete-orphan")


class ParkingAvailability(Base):
    __tablename__ = "parking_availability"

    id = Column(Integer, primary_key=True, index=True)
    listing_id = Column(Integer, ForeignKey("parking_listings.id", ondelete="CASCADE"), nullable=False, index=True)
    available_date = Column(String(20), nullable=True)  # YYYY-MM-DD or None for recurring daily
    day_of_week = Column(String(20), nullable=True)  # 'all', 'mon'..'sun'
    start_time = Column(String(10), nullable=False, default="06:00")  # HH:MM (24h)
    end_time = Column(String(10), nullable=False, default="23:00")  # HH:MM (24h)
    is_available = Column(Boolean, nullable=False, default=True)
    created_at = Column(DateTime(timezone=True), default=utcnow, nullable=False)
    updated_at = Column(DateTime(timezone=True), default=utcnow, onupdate=utcnow, nullable=False)

    listing = relationship("ParkingListing", back_populates="availability_slots")
