import os
from functools import lru_cache
from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    app_name: str = "Slotza API"
    app_version: str = "1.0.0"
    database_url: str = os.getenv("SLOTZA_DATABASE_URL", "sqlite:///./slotza.db")
    secret_key: str = os.getenv("SLOTZA_SECRET_KEY", "slotza-dev-secret-change-in-production-9f4e2a")
    algorithm: str = "HS256"
    access_token_expire_minutes: int = 60 * 24 * 30
    platform_commission_rate: float = float(os.getenv("SLOTZA_COMMISSION_RATE", "0.12"))
    # OTP provider: 'demo' (built-in free prototype OTP), or optional 'fast2sms' / 'smshorizon'
    otp_provider: str = os.getenv("SLOTZA_OTP_PROVIDER", "demo")
    otp_api_key: str = os.getenv("SLOTZA_OTP_API_KEY", "")
    otp_sender_id: str = os.getenv("SLOTZA_OTP_SENDER_ID", "SLOTZA")
    otp_expiry_seconds: int = int(os.getenv("SLOTZA_OTP_EXPIRY_SECONDS", "300"))
    demo_otp_code: str = os.getenv("SLOTZA_DEMO_OTP", "142536")
    seed_demo_users: bool = os.getenv("SLOTZA_SEED_DEMO_USERS", "false").lower() == "true"
    google_client_id: str = os.getenv("SLOTZA_GOOGLE_CLIENT_ID", "")
    # Optional LLM configuration - never mandatory
    llm_provider: str = os.getenv("SLOTZA_LLM_PROVIDER", "none")
    llm_api_key: str = os.getenv("SLOTZA_LLM_API_KEY", "")
    llm_model: str = os.getenv("SLOTZA_LLM_MODEL", "")
    llm_base_url: str = os.getenv("SLOTZA_LLM_BASE_URL", "")
    upload_dir: str = os.path.join(os.path.dirname(os.path.dirname(__file__)), "uploads")


@lru_cache
def get_settings() -> Settings:
    return Settings()
