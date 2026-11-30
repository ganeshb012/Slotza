from datetime import datetime, timedelta
from sqlalchemy.orm import Session

from app.config import get_settings
from app.models.booking import Booking, Payment
from app.models.parking import ParkingAvailability, ParkingListing
from app.models.user import User
from app.utils.security import hash_password

settings = get_settings()


def seed_database(db: Session) -> None:
    customer = None
    owner = None
    owner2 = None

    if settings.seed_demo_users and db.query(User).count() == 0:
        customer = User(
            name="Aarav Sharma",
            email="aarav@slotza.demo",
            phone="+919823011223",
            password_hash=hash_password("Demo@123"),
            role="customer",
            preferred_language="en",
            vehicle_number="MH12AB4567",
        )
        owner = User(
            name="Priya Deshmukh",
            email="priya@slotza.demo",
            phone="+919822044556",
            password_hash=hash_password("Demo@123"),
            role="owner",
            preferred_language="en",
        )
        owner2 = User(
            name="Rohan Kulkarni",
            email="rohan@slotza.demo",
            phone="+919765077889",
            password_hash=hash_password("Demo@123"),
            role="owner",
            preferred_language="mr",
        )
        db.add_all([customer, owner, owner2])
        db.flush()

    if not settings.seed_demo_users or db.query(ParkingListing).count() > 0:
        db.commit()
        return

    demo_listings = [
        {
            "owner_id": owner.id if owner else None,
            "title": "Sample: Phoenix Mall Basement Shade",
            "description": "Covered residential-adjacent basement parking just 2 mins walk from Phoenix Marketcity Mall gate. 24x7 CCTV and security guard.",
            "address": "Clover Park, Viman Nagar, Near Phoenix Mall",
            "landmark": "Phoenix Mall",
            "city": "Pune",
            "latitude": 18.5622,
            "longitude": 73.9167,
            "parking_type": "covered",
            "vehicle_type": "car_bike",
            "hourly_rate": 30.0,
            "total_slots": 3,
            "image_url": "/demo/phoenix-mall.svg",
            "amenities": "CCTV,Covered Shade,Security Guard,EV Socket",
        },
        {
            "owner_id": owner.id if owner else None,
            "title": "Sample: Viman Nagar Society Slot",
            "description": "Quiet gated apartment parking space near Viman Nagar commercial hub and IT offices.",
            "address": "Lane 4, Sakore Nagar, Viman Nagar",
            "landmark": "Viman Nagar Commercial",
            "city": "Pune",
            "latitude": 18.5679,
            "longitude": 73.9143,
            "parking_type": "apartment",
            "vehicle_type": "car_bike",
            "hourly_rate": 25.0,
            "total_slots": 2,
            "image_url": "/demo/residential-society.svg",
            "amenities": "Gated Society,Security Guard,Wide Entry",
        },
        {
            "owner_id": owner2.id if owner2 else None,
            "title": "Sample: Ruby Hall Hospital Apartment Bay",
            "description": "Safe residential apartment stilt parking 150m from Ruby Hall Clinic & Jehangir Hospital.",
            "address": "Sassoon Road, Near Ruby Hall Hospital",
            "landmark": "Hospital",
            "city": "Pune",
            "latitude": 18.5335,
            "longitude": 73.8774,
            "parking_type": "apartment",
            "vehicle_type": "car",
            "hourly_rate": 35.0,
            "total_slots": 2,
            "image_url": "/demo/hospital-apt.svg",
            "amenities": "Stilt Covered,CCTV,24/7 Access,Wheelchair Friendly",
        },
        {
            "owner_id": owner2.id if owner2 else None,
            "title": "Sample: Pune Railway Station Express Lot",
            "description": "Quick-exit open & semi-covered parking bay 3 mins walk from Pune Railway Station Platform 1.",
            "address": "Station Road, Agarkar Nagar, Near Railway Station",
            "landmark": "Railway Station",
            "city": "Pune",
            "latitude": 18.5289,
            "longitude": 73.8744,
            "parking_type": "commercial",
            "vehicle_type": "car_bike",
            "hourly_rate": 25.0,
            "total_slots": 5,
            "image_url": "/demo/railway-station.svg",
            "amenities": "24/7 Attendant,CCTV,Fast Exit",
        },
        {
            "owner_id": owner.id if owner else None,
            "title": "Sample: Koregaon Park Lane 6 Courtyard",
            "description": "Shaded open residential driveway parking right off Koregaon Park Lane 6 cafes and boutiques.",
            "address": "Lane 6, Koregaon Park",
            "landmark": "Koregaon Park",
            "city": "Pune",
            "latitude": 18.5362,
            "longitude": 73.8939,
            "parking_type": "open",
            "vehicle_type": "car_bike",
            "hourly_rate": 40.0,
            "total_slots": 2,
            "image_url": "/demo/koregaon-park.svg",
            "amenities": "Tree Shade,Gated,CCTV",
        },
        {
            "owner_id": owner2.id if owner2 else None,
            "title": "Sample: FC Road Student & Shopper Spot",
            "description": "Convenient two-wheeler and compact car bay behind Fergusson College Road shopping street.",
            "address": "Off Fergusson College Road, Shivajinagar",
            "landmark": "FC Road",
            "city": "Pune",
            "latitude": 18.5226,
            "longitude": 73.8415,
            "parking_type": "open",
            "vehicle_type": "car_bike",
            "hourly_rate": 20.0,
            "total_slots": 4,
            "image_url": "/demo/fc-road.svg",
            "amenities": "Budget Friendly,CCTV,Easy Turn",
        },
    ]

    created_listings: list[ParkingListing] = []
    for item in demo_listings:
        listing = ParkingListing(**item, is_active=True, is_demo=True)
        db.add(listing)
        db.flush()
        db.add(
            ParkingAvailability(
                listing_id=listing.id,
                day_of_week="all",
                start_time="06:00",
                end_time="23:30",
                is_available=True,
            )
        )
        created_listings.append(listing)

    # Seed realistic sample bookings & earnings only when demo users exist
    if not customer:
        db.commit()
        return

    today = datetime.now()
    yesterday_str = (today - timedelta(days=1)).strftime("%Y-%m-%d")
    today_str = today.strftime("%Y-%m-%d")
    tomorrow_str = (today + timedelta(days=1)).strftime("%Y-%m-%d")

    rate = settings.platform_commission_rate
    seed_bookings = [
        {
            "listing": created_listings[0],  # ₹30/hr * 3h = ₹90
            "date": yesterday_str,
            "start": "14:00",
            "end": "17:00",
            "hours": 3.0,
            "status": "completed",
            "method": "upi_sim",
            "ref": "SLZ-SIM-DEMO1001",
        },
        {
            "listing": created_listings[1],  # ₹25/hr * 4h = ₹100 (matches prompt ₹100/₹12/₹88 example!)
            "date": today_str,
            "start": "10:00",
            "end": "14:00",
            "hours": 4.0,
            "status": "completed",
            "method": "upi_sim",
            "ref": "SLZ-SIM-DEMO1002",
        },
        {
            "listing": created_listings[0],
            "date": tomorrow_str,
            "start": "16:00",
            "end": "18:00",
            "hours": 2.0,
            "status": "confirmed",
            "method": "card_sim",
            "ref": "SLZ-SIM-DEMO1003",
        },
    ]

    for sb in seed_bookings:
        lst = sb["listing"]
        base_amt = round(lst.hourly_rate * sb["hours"], 2)
        comm_amt = round(base_amt * rate, 2)
        owner_earn = round(base_amt - comm_amt, 2)
        booking = Booking(
            listing_id=lst.id,
            customer_id=customer.id,
            booking_date=sb["date"],
            start_time=sb["start"],
            end_time=sb["end"],
            duration_hours=sb["hours"],
            hourly_rate=lst.hourly_rate,
            base_amount=base_amt,
            commission_rate=rate,
            commission_amount=comm_amt,
            owner_earnings=owner_earn,
            total_amount=base_amt,
            status=sb["status"],
            vehicle_number=customer.vehicle_number,
            notes="Sample seeded demonstration booking",
        )
        db.add(booking)
        db.flush()
        db.add(
            Payment(
                booking_id=booking.id,
                customer_id=customer.id,
                amount=base_amt,
                commission_amount=comm_amt,
                owner_earnings=owner_earn,
                method=sb["method"],
                status="simulated_paid",
                transaction_ref=sb["ref"],
                is_simulated=True,
            )
        )

    db.commit()
