import uuid
from sqlalchemy.orm import Session

from app.models.booking import Booking, Payment


def create_simulated_payment(
    db: Session,
    booking: Booking,
    method: str = "upi_sim",
) -> Payment:
    tx_ref = f"SLZ-SIM-{uuid.uuid4().hex[:10].upper()}"
    payment = Payment(
        booking_id=booking.id,
        customer_id=booking.customer_id,
        amount=booking.total_amount,
        commission_amount=booking.commission_amount,
        owner_earnings=booking.owner_earnings,
        method=method,
        status="simulated_paid",
        transaction_ref=tx_ref,
        is_simulated=True,
    )
    db.add(payment)
    db.flush()
    return payment


def mark_simulated_refund(db: Session, booking: Booking) -> None:
    if booking.payment:
        booking.payment.status = "refunded_sim"
        db.add(booking.payment)
