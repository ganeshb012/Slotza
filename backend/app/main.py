from contextlib import asynccontextmanager
import os

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from sqlalchemy import text

from app.config import get_settings
from app.database import Base, SessionLocal, engine
from app.routers import assistant, auth, bookings, owners, parking
from app.seed import seed_database

settings = get_settings()


def _migrate_users_table_if_needed() -> None:
    """Allow OTP-only accounts (nullable email & password_hash) on existing SQLite DBs."""
    if not settings.database_url.startswith("sqlite"):
        return
    with engine.begin() as conn:
        cols = conn.execute(text("PRAGMA table_info(users)")).fetchall()
        if not cols:
            return
        col_map = {row[1]: row for row in cols}
        email_notnull = col_map.get("email") and col_map["email"][3] == 1
        pass_notnull = col_map.get("password_hash") and col_map["password_hash"][3] == 1
        if email_notnull or pass_notnull:
            conn.execute(text("PRAGMA foreign_keys=OFF"))
            conn.execute(
                text(
                    """
                    CREATE TABLE users_new (
                        id INTEGER PRIMARY KEY,
                        name VARCHAR(120) NOT NULL,
                        email VARCHAR(255) UNIQUE,
                        phone VARCHAR(30) UNIQUE,
                        password_hash VARCHAR(255),
                        role VARCHAR(20) NOT NULL DEFAULT 'customer',
                        preferred_language VARCHAR(10) NOT NULL DEFAULT 'en',
                        vehicle_number VARCHAR(30),
                        created_at DATETIME NOT NULL,
                        updated_at DATETIME NOT NULL
                    )
                    """
                )
            )
            conn.execute(
                text(
                    """
                    INSERT INTO users_new (id, name, email, phone, password_hash, role, preferred_language, vehicle_number, created_at, updated_at)
                    SELECT id, name, email, REPLACE(phone, ' ', ''), password_hash, role, preferred_language, vehicle_number, created_at, updated_at FROM users
                    """
                )
            )
            conn.execute(text("DROP TABLE users"))
            conn.execute(text("ALTER TABLE users_new RENAME TO users"))
            conn.execute(text("CREATE INDEX IF NOT EXISTS ix_users_id ON users (id)"))
            conn.execute(text("CREATE UNIQUE INDEX IF NOT EXISTS ix_users_email ON users (email)"))
            conn.execute(text("CREATE UNIQUE INDEX IF NOT EXISTS ix_users_phone ON users (phone)"))
            conn.execute(text("PRAGMA foreign_keys=ON"))
        else:
            conn.execute(text("UPDATE users SET phone = REPLACE(phone, ' ', '') WHERE phone LIKE '% %'"))

        pl_cols = conn.execute(text("PRAGMA table_info(parking_listings)")).fetchall()
        pl_map = {row[1]: row for row in pl_cols}
        if pl_map.get("owner_id") and pl_map["owner_id"][3] == 1:
            conn.execute(text("PRAGMA foreign_keys=OFF"))
            conn.execute(
                text(
                    """
                    CREATE TABLE parking_listings_new (
                        id INTEGER PRIMARY KEY,
                        owner_id INTEGER REFERENCES users(id) ON DELETE SET NULL,
                        title VARCHAR(180) NOT NULL,
                        description TEXT NOT NULL DEFAULT '',
                        address VARCHAR(255) NOT NULL,
                        landmark VARCHAR(180) NOT NULL DEFAULT '',
                        city VARCHAR(100) NOT NULL DEFAULT 'Pune',
                        latitude FLOAT NOT NULL DEFAULT 18.5204,
                        longitude FLOAT NOT NULL DEFAULT 73.8567,
                        parking_type VARCHAR(40) NOT NULL DEFAULT 'covered',
                        vehicle_type VARCHAR(40) NOT NULL DEFAULT 'car_bike',
                        hourly_rate FLOAT NOT NULL,
                        total_slots INTEGER NOT NULL DEFAULT 1,
                        image_url TEXT,
                        amenities TEXT NOT NULL DEFAULT 'CCTV,Security Guard',
                        is_active BOOLEAN NOT NULL DEFAULT 1,
                        is_demo BOOLEAN NOT NULL DEFAULT 0,
                        created_at DATETIME NOT NULL,
                        updated_at DATETIME NOT NULL
                    )
                    """
                )
            )
            conn.execute(
                text(
                    """
                    INSERT INTO parking_listings_new
                    SELECT id, owner_id, title, description, address, landmark, city, latitude, longitude,
                           parking_type, vehicle_type, hourly_rate, total_slots, image_url, amenities,
                           is_active, is_demo, created_at, updated_at
                    FROM parking_listings
                    """
                )
            )
            conn.execute(text("DROP TABLE parking_listings"))
            conn.execute(text("ALTER TABLE parking_listings_new RENAME TO parking_listings"))
            conn.execute(text("CREATE INDEX IF NOT EXISTS ix_parking_listings_id ON parking_listings (id)"))
            conn.execute(text("CREATE INDEX IF NOT EXISTS ix_parking_listings_owner_id ON parking_listings (owner_id)"))
            conn.execute(text("PRAGMA foreign_keys=ON"))


@asynccontextmanager
async def lifespan(_app: FastAPI):
    os.makedirs(settings.upload_dir, exist_ok=True)
    Base.metadata.create_all(bind=engine)
    _migrate_users_table_if_needed()
    db = SessionLocal()
    try:
        seed_database(db)
    finally:
        db.close()
    yield


app = FastAPI(
    title=settings.app_name,
    version=settings.app_version,
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

os.makedirs(settings.upload_dir, exist_ok=True)
app.mount("/uploads", StaticFiles(directory=settings.upload_dir), name="uploads")

app.include_router(auth.router)
app.include_router(parking.router)
app.include_router(bookings.router)
app.include_router(owners.router)
app.include_router(assistant.router)


@app.get("/api/health")
def health_check():
    return {
        "status": "ok",
        "app": settings.app_name,
        "commission_rate": settings.platform_commission_rate,
        "otp_provider": settings.otp_provider,
        "llm_provider": settings.llm_provider,
    }
