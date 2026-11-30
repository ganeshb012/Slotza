from datetime import datetime, timedelta
import json
from typing import Any

from sqlalchemy.orm import Session

from app.config import get_settings
from app.models.assistant import AssistantConversation, AssistantMessage
from app.models.booking import Booking
from app.models.parking import ParkingAvailability, ParkingListing
from app.models.user import User
from app.schemas.assistant import AssistantMessageRequest, AssistantMessageResponse, PendingAssistantAction
from app.schemas.booking import BookingCreateRequest
from app.services.booking_service import (
    calculate_pricing,
    cancel_booking,
    create_booking_atomic,
    get_owner_earnings_summary,
    serialize_booking,
)
from app.services.intent_service import parse_user_intent
from app.services.parking_service import search_listings, serialize_listing

settings = get_settings()

TEXTS = {
    "en": {
        "search_found": "I found {count} parking option(s){loc_part}.",
        "search_empty": "I couldn't find any matching parking spaces{loc_part} right now. Try adjusting your location or budget.",
        "bookings_found": "You have {count} booking(s) on your account.",
        "bookings_empty": "You don't have any bookings yet.",
        "earnings": "Your total net owner earnings are ₹{total} (after {pct}% Slotza commission). This week you earned ₹{week} across {completed} completed and {confirmed} confirmed booking(s).",
        "earnings_customer": "Earnings tracking is available for Parking Owners. You can switch to Owner role in your Profile or register as an Owner.",
        "create_preview": "I prepared a new listing preview: '{title}' at ₹{rate}/hr ({start}–{end} on {date}). Please tap Confirm to publish it.",
        "create_need_owner": "To list a parking space, please switch to or sign in with a Parking Owner account.",
        "create_need_price": "I'd love to help publish your unused parking space! Tell me your hourly rate and time (e.g. '₹30 per hour tomorrow from 2 PM to 6 PM'), or tap the Publish tab below to add photos and address directly.",
        "create_done": "Your parking listing '{title}' at ₹{rate}/hr is now live!",
        "book_preview": "Ready to book '{title}' on {date} from {start} to {end} ({hours} hr). Total payable: ₹{total} (Simulated payment). Tap Confirm to complete.",
        "book_need_match": "Please tell me which parking space you want to book (or search first, then tap Book).",
        "book_done": "Booking #{bid} confirmed for '{title}'! Total ₹{total} (Simulated payment completed).",
        "cancel_preview": "Confirm cancelling booking #{bid} for '{title}' on {date} ({start}–{end})?",
        "cancel_none": "You have no active bookings to cancel.",
        "cancel_done": "Booking #{bid} has been cancelled and your simulated payment was marked refunded.",
        "details_found": "Here are the details for '{title}' at {address} — ₹{rate}/hr ({slots} slots available).",
        "details_missing": "I couldn't find that parking listing. Try searching by location first.",
        "general": "I'm Slotza AI! Ask me to find parking near a landmark, check your bookings, book a slot, or (for owners) create a listing and check earnings.",
    },
    "hi": {
        "search_found": "मुझे {count} पार्किंग विकल्प मिले{loc_part}।",
        "search_empty": "अभी कोई मैचिंग पार्किंग नहीं मिली{loc_part}। कृपया स्थान या बजट बदलकर देखें।",
        "bookings_found": "आपके खाते में {count} बुकिंग हैं।",
        "bookings_empty": "अभी आपकी कोई बुकिंग नहीं है।",
        "earnings": "आपकी कुल शुद्ध कमाई ₹{total} है ({pct}% स्लॉट्ज़ा कमीशन के बाद)। इस सप्ताह आपने ₹{week} कमाए।",
        "earnings_customer": "कमाई की जानकारी केवल पार्किंग मालिकों के लिए उपलब्ध है।",
        "create_preview": "मैंने आपकी लिस्टिंग का प्रीव्यू तैयार किया है: '{title}' ₹{rate}/घंटा ({date}, {start}–{end})। पब्लिश करने के लिए Confirm दबाएं।",
        "create_need_owner": "पार्किंग लिस्ट करने के लिए कृपया पार्किंग ओनर अकाउंट से लॉग इन करें।",
        "create_need_price": "कृपया प्रति घंटा कीमत बताएं (जैसे: 'कल दोपहर 2 से 6 बजे तक ₹25 प्रति घंटा')।",
        "create_done": "आपकी पार्किंग लिस्टिंग '{title}' ₹{rate}/घंटा पर लाइव हो गई है!",
        "book_preview": "'{title}' के लिए {date} को {start} से {end} ({hours} घंटे) की बुकिंग तैयार है। कुल राशि: ₹{total} (सिम्युलेटेड पेमेंट)। Confirm दबाएं।",
        "book_need_match": "कृपया बताएं आप कौन-सी पार्किंग बुक करना चाहते हैं।",
        "book_done": "बुकिंग #{bid} कन्फर्म हो गई! '{title}' के लिए ₹{total} (सिम्युलेटेड पेमेंट सफल)।",
        "cancel_preview": "क्या आप '{title}' की बुकिंग #{bid} ({date}, {start}–{end}) रद्द करना चाहते हैं?",
        "cancel_none": "रद्द करने के लिए कोई सक्रिय बुकिंग नहीं मिली।",
        "cancel_done": "बुकिंग #{bid} रद्द कर दी गई है।",
        "details_found": "'{title}' ({address}) — ₹{rate}/घंटा, {slots} स्लॉट उपलब्ध हैं।",
        "details_missing": "यह पार्किंग लिस्टिंग नहीं मिली।",
        "general": "मैं स्लॉट्ज़ा AI हूँ! आप मुझसे पार्किंग खोजने, बुकिंग देखने, पार्किंग लिस्ट करने या कमाई जानने के लिए कह सकते हैं।",
    },
    "mr": {
        "search_found": "मला {count} पार्किंग पर्याय सापडले{loc_part}.",
        "search_empty": "सध्या कोणतीही जुळणारी पार्किंग सापडली नाही{loc_part}. कृपया ठिकाण किंवा बजेट बदलून पहा.",
        "bookings_found": "तुमच्या खात्यावर {count} बुकिंग आहेत.",
        "bookings_empty": "तुमची अद्याप कोणतीही बुकिंग नाही.",
        "earnings": "तुमची एकूण निव्वळ कमाई ₹{total} आहे ({pct}% स्लॉट्झा कमिशननंतर). या आठवड्यात तुम्ही ₹{week} कमावले.",
        "earnings_customer": "कमाईची माहिती फक्त पार्किंग मालकांसाठी उपलब्ध आहे.",
        "create_preview": "मी नवीन लिस्टिंगचा प्रिव्ह्यू तयार केला आहे: '{title}' ₹{rate}/तास ({date}, {start}–{end}). पब्लिश करण्यासाठी Confirm दाबा.",
        "create_need_owner": "पार्किंग लिस्ट करण्यासाठी कृपया पार्किंग ओनर खात्याने लॉग इन करा.",
        "create_need_price": "कृपया प्रति तास दर सांगा (उदा. 'उद्या दुपारी 2 ते 6, ₹25 प्रति तास').",
        "create_done": "तुमची पार्किंग लिस्टिंग '{title}' ₹{rate}/तास दराने लाइव्ह झाली आहे!",
        "book_preview": "'{title}' साठी {date} रोजी {start} ते {end} ({hours} तास) बुकिंग तयार आहे. एकूण रक्कम: ₹{total} (सिम्युलेटेड पेमेंट). Confirm दाबा.",
        "book_need_match": "कृपया कोणती पार्किंग बुक करायची ते सांगा.",
        "book_done": "बुकिंग #{bid} कन्फर्म झाली! '{title}' साठी ₹{total} (सिम्युलेटेड पेमेंट पूर्ण).",
        "cancel_preview": "'{title}' ची बुकिंग #{bid} ({date}, {start}–{end}) रद्द करायची का?",
        "cancel_none": "रद्द करण्यासाठी कोणतीही सक्रिय बुकिंग नाही.",
        "cancel_done": "बुकिंग #{bid} रद्द करण्यात आली आहे.",
        "details_found": "'{title}' ({address}) — ₹{rate}/तास, {slots} स्लॉट उपलब्ध आहेत.",
        "details_missing": "ही पार्किंग लिस्टिंग सापडली नाही.",
        "general": "मी स्लॉट्झा AI आहे! पार्किंग शोधणे, बुकिंग तपासणे, पार्किंग भाड्याने देणे किंवा कमाई पाहणे यासाठी मला विचारा.",
    },
}


def _suggestions_for(role: str, lang: str) -> list[str]:
    if role == "owner":
        if lang == "hi":
            return ["इस हफ्ते मैंने कितना कमाया?", "कल 2 PM से 6 PM ₹25/घंटा पर पार्किंग लिस्ट करें", "मेरी बुकिंग दिखाएं"]
        if lang == "mr":
            return ["या आठवड्यात माझी कमाई किती झाली?", "उद्या 2 PM ते 6 PM ₹25/तास पार्किंग लिस्ट करा", "माझ्या बुकिंग दाखवा"]
        return [
            "How much did I earn this week?",
            "I want to rent my parking space tomorrow from 2 PM to 6 PM for ₹25 per hour.",
            "Show my incoming bookings",
        ]
    if lang == "hi":
        return ["फीनिक्स मॉल के पास 3 घंटे के लिए ₹100 के अंदर पार्किंग खोजें", "अस्पताल के पास पार्किंग दिखाएं", "मेरी बुकिंग दिखाएं"]
    if lang == "mr":
        return ["फिनिक्स मॉल जवळ 3 तासांसाठी ₹100 च्या आत पार्किंग शोधा", "हॉस्पिटल जवळ पार्किंग दाखवा", "माझ्या बुकिंग दाखवा"]
    return [
        "Find parking near Phoenix Mall for three hours under ₹100.",
        "Show apartment parking near hospital",
        "Check my bookings",
    ]


def _answer_general_query(
    db: Session,
    user: User,
    message: str,
    lang: str,
) -> str:
    lower = message.lower().strip()
    first_name = (user.name or "there").split()[0]

    # Greetings & conversational small talk
    if any(w in lower for w in ("hello", "hi ", "hi!", "hey", "namaste", "good morning", "good evening", "good afternoon")) or lower in ("hi", "hello", "hey"):
        return f"Hi {first_name}! I'm Slotza AI. I can help you find nearby parking, book a slot, publish your unused parking space, or answer any questions about Slotza. What would you like to do?"

    if any(w in lower for w in ("how are you", "how r u", "whats up", "what's up")):
        return f"Doing great, {first_name}! Ready to help you find or host parking whenever you need."

    if any(w in lower for w in ("thank", "thanks", "thx", "dhanyawad", "धन्यवाद")):
        return f"You're welcome, {first_name}! Let me know if you need help finding a spot, booking, or listing your space."

    # Live DB stats questions ("how many parkings", "cheapest parking", "available spots")
    if any(w in lower for w in ("how many", "cheapest", "lowest", "total parking", "available spaces", "which city", "which area")):
        active = db.query(ParkingListing).filter(ParkingListing.is_active.is_(True)).all()
        if not active:
            return "There are currently no active parking listings nearby. You can be the first to publish an unused space from the Publish tab!"
        min_rate = min(l.hourly_rate for l in active)
        cities = sorted({l.city for l in active if l.city})
        city_str = ", ".join(cities[:4]) if cities else "your area"
        return f"Right now there are {len(active)} active parking space(s) on Slotza (in {city_str}), starting from ₹{int(min_rate)}/hr. Want me to show them?"

    # Pricing, processing fee & GST questions
    if any(w in lower for w in ("gst", "processing fee", "convenience fee", "extra charge", "fee", "charges", "pricing", "cost")):
        return "Slotza charges the host's hourly parking rate plus a flat ₹10 Convenience & Processing Fee per booking. We do not charge GST right now, so the Net Payable Amount shown in your Fare Summary is the final total."

    # Payments & refunds
    if any(w in lower for w in ("payment", "pay ", "upi", "gpay", "phonepe", "card", "wallet", "refund")):
        return "You can pay using UPI, Debit/Credit Card, or Wallet during checkout. If you cancel an active booking before it starts, your payment is automatically marked for refund."

    # How to publish / list a space
    if any(w in lower for w in ("publish", "how to list", "how do i list", "host", "rent out", "unused")):
        return "Publishing your unused parking space is easy! Tap the 'Publish' tab at the bottom to add photos, GPS location, and hourly rate — or just tell me your rate and time right here (for example: '₹40 per hour tomorrow from 2 PM to 6 PM')."

    # How to book
    if any(w in lower for w in ("how to book", "how do i book", "how does booking", "how it works", "how does slotza work")):
        return "To book a spot: 1) Search by landmark or open the Map tab, 2) Pick your date and start/end time on Booking Details to see live availability & Fare Summary, and 3) Confirm checkout. You can also ask me directly, like 'Find parking near Phoenix Mall'."

    # Profile / vehicle / account
    if any(w in lower for w in ("profile", "vehicle", "email", "phone", "account", "otp", "login")):
        return "You can update your name, phone number, email, and vehicle number anytime in Profile → About you. Adding your vehicle plate helps parking hosts verify your entry smoothly."

    # Who are you / capabilities
    if any(w in lower for w in ("who are you", "what are you", "what is slotza", "what can you do", "help")):
        return TEXTS.get(lang, TEXTS["en"])["general"]

    # Smart fallback acknowledging their question
    return (
        f"I can help with anything related to Slotza parking! For \"{message.strip()}\", you can ask me to:\n"
        "• Find parking near a landmark (e.g. 'Find parking near Phoenix Mall under ₹100')\n"
        "• Publish your unused space (e.g. 'List my parking at ₹50/hr from 3 PM to 9 PM')\n"
        "• Check your bookings, earnings, or fees & refunds."
    )


def _execute_confirmed_action(db: Session, user: User, confirm_action: dict[str, Any], lang: str) -> dict[str, Any]:
    t = TEXTS[lang]
    action_type = confirm_action.get("action_type")
    payload = confirm_action.get("payload") or {}

    if action_type == "CREATE_LISTING":
        listing = ParkingListing(
            owner_id=user.id,
            title=payload.get("title") or f"{user.name}'s Parking Space",
            description=payload.get("description") or "Listed via Slotza AI Assistant",
            address=payload.get("address") or "Viman Nagar, Pune",
            landmark=payload.get("landmark") or "Viman Nagar",
            city=payload.get("city") or "Pune",
            latitude=float(payload.get("latitude") or 18.5679),
            longitude=float(payload.get("longitude") or 73.9143),
            parking_type=payload.get("parking_type") or "apartment",
            vehicle_type="car_bike",
            hourly_rate=float(payload["hourly_price"]),
            total_slots=int(payload.get("total_slots") or 1),
            image_url=payload.get("image_url"),
            amenities="CCTV,Gated Access",
            is_active=True,
            is_demo=False,
        )
        db.add(listing)
        db.flush()
        slot = ParkingAvailability(
            listing_id=listing.id,
            available_date=payload.get("date"),
            day_of_week="all" if not payload.get("date") else None,
            start_time=payload.get("start_time") or "08:00",
            end_time=payload.get("end_time") or "22:00",
            is_available=True,
        )
        db.add(slot)
        db.commit()
        db.refresh(listing)
        serialized = serialize_listing(db, listing).model_dump(mode="json")
        return {
            "reply": t["create_done"].format(title=listing.title, rate=int(listing.hourly_rate)),
            "listings": [serialized],
            "executed_action": {"action_type": "CREATE_LISTING", "listing_id": listing.id, "status": "created"},
        }

    if action_type == "BOOK_PARKING":
        method = payload.get("payment_method") or "upi_sim"
        method_label = {"upi_sim": "UPI", "card_sim": "Card", "wallet_sim": "Wallet"}.get(method, "UPI")
        vehicle_num = payload.get("vehicle_number") or user.vehicle_number
        req = BookingCreateRequest(
            listing_id=int(payload["listing_id"]),
            booking_date=payload["booking_date"],
            start_time=payload["start_time"],
            end_time=payload["end_time"],
            vehicle_number=vehicle_num,
            payment_method=method,
            notes="Booked via Slotza AI Assistant",
        )
        booking = create_booking_atomic(db, user, req)
        txn_ref = booking.payment.transaction_ref if booking.payment else f"SLOTZA-{booking.id}"
        receipt_reply = (
            f"Payment successful via {method_label}!\n\n"
            f"Booking Receipt #{booking.id}\n"
            f"• Parking: {booking.listing_title}\n"
            f"• Date & Time: {booking.booking_date}, {booking.start_time}–{booking.end_time}\n"
            f"• Vehicle: {booking.vehicle_number or 'Not specified'}\n"
            f"• Total Paid: ₹{booking.total_amount}\n"
            f"• Txn Ref: {txn_ref}\n\n"
            f"Your booking is saved in 'Your slots → My Bookings'."
        )
        return {
            "reply": receipt_reply,
            "bookings": [booking.model_dump(mode="json")],
            "executed_action": {"action_type": "BOOK_PARKING", "booking_id": booking.id, "status": "confirmed"},
        }

    if action_type == "CANCEL_BOOKING":
        booking = db.query(Booking).filter(Booking.id == int(payload["booking_id"])).first()
        if not booking:
            return {"reply": t["cancel_none"], "executed_action": {"status": "not_found"}}
        updated = cancel_booking(db, booking, user)
        return {
            "reply": t["cancel_done"].format(bid=updated.id),
            "bookings": [updated.model_dump(mode="json")],
            "executed_action": {"action_type": "CANCEL_BOOKING", "booking_id": updated.id, "status": "cancelled"},
        }

    return {"reply": t["general"]}


def handle_assistant_message(
    db: Session,
    user: User,
    req: AssistantMessageRequest,
) -> AssistantMessageResponse:
    lang = req.language or user.preferred_language or "en"
    if lang not in TEXTS:
        lang = "en"
    t = TEXTS[lang]

    # Get or create conversation
    convo = None
    if req.conversation_id:
        convo = (
            db.query(AssistantConversation)
            .filter(AssistantConversation.id == req.conversation_id, AssistantConversation.user_id == user.id)
            .first()
        )
    if not convo:
        convo = AssistantConversation(user_id=user.id, language=lang)
        db.add(convo)
        db.flush()

    user_msg = AssistantMessage(
        conversation_id=convo.id,
        role="user",
        content=req.message,
        input_mode=req.input_mode,
    )
    db.add(user_msg)
    db.flush()

    listings_out: list[dict[str, Any]] = []
    bookings_out: list[dict[str, Any]] = []
    earnings_out: dict[str, Any] | None = None
    pending_action: PendingAssistantAction | None = None
    executed_action: dict[str, Any] | None = None
    intent = "GENERAL_QUERY"
    confidence = 1.0
    entities: dict[str, Any] = {}
    reply = t["general"]

    if req.confirm_action:
        intent = req.confirm_action.get("action_type", "GENERAL_QUERY")
        res = _execute_confirmed_action(db, user, req.confirm_action, lang)
        reply = res.get("reply", t["general"])
        listings_out = res.get("listings", [])
        bookings_out = res.get("bookings", [])
        executed_action = res.get("executed_action")
    else:
        parsed = parse_user_intent(req.message, user.role)
        intent = parsed["intent"]
        confidence = parsed["confidence"]
        entities = parsed["entities"]

        # Carry over multi-turn context if the previous turn asked for missing details
        prev_msgs = (
            db.query(AssistantMessage)
            .filter(
                AssistantMessage.conversation_id == convo.id,
                AssistantMessage.id != user_msg.id,
            )
            .order_by(AssistantMessage.id.desc())
            .limit(4)
            .all()
        )
        prev_user = next((m for m in prev_msgs if m.role == "user"), None)
        prev_bot = next((m for m in prev_msgs if m.role == "assistant"), None)
        prev_bot_ent = {}
        prev_bot_res = {}
        if prev_bot and prev_bot.entities_json:
            try:
                prev_bot_ent = json.loads(prev_bot.entities_json)
            except Exception:
                prev_bot_ent = {}
        if prev_bot and prev_bot.action_result_json:
            try:
                prev_bot_res = json.loads(prev_bot.action_result_json)
            except Exception:
                prev_bot_res = {}

        lower_msg = req.message.lower().strip()
        is_affirmative = lower_msg in ("yes", "yeah", "yep", "sure", "ok", "okay", "confirm", "book it", "book", "publish", "pay", "ha", "haan", "ho")
        prev_pending = prev_bot_res.get("pending_action")

        # 1) Execute pending payment or listing confirmation when user replies in chat
        if prev_pending and (
            is_affirmative
            or any(k in lower_msg for k in ("upi", "gpay", "phonepe", "paytm", "card", "wallet", "confirm", "publish"))
        ):
            action_to_run = dict(prev_pending)
            payload_copy = dict(action_to_run.get("payload") or {})
            if action_to_run.get("action_type") == "BOOK_PARKING":
                if "card" in lower_msg:
                    payload_copy["payment_method"] = "card_sim"
                elif "wallet" in lower_msg:
                    payload_copy["payment_method"] = "wallet_sim"
                else:
                    payload_copy["payment_method"] = "upi_sim"
            action_to_run["payload"] = payload_copy
            intent = action_to_run.get("action_type", "GENERAL_QUERY")
            res = _execute_confirmed_action(db, user, action_to_run, lang)
            reply = res.get("reply", t["general"])
            listings_out = res.get("listings", [])
            bookings_out = res.get("bookings", [])
            executed_action = res.get("executed_action")
            user_msg.intent = intent
            user_msg.entities_json = json.dumps(entities)
            bot_msg = AssistantMessage(
                conversation_id=convo.id,
                role="assistant",
                content=reply,
                intent=intent,
                entities_json=json.dumps(entities),
                action_result_json=json.dumps({
                    "listings_count": len(listings_out),
                    "bookings_count": len(bookings_out),
                    "has_earnings": False,
                    "pending_action": None,
                    "executed_action": executed_action,
                }),
                input_mode=req.input_mode,
            )
            db.add(bot_msg)
            db.commit()
            db.refresh(bot_msg)
            return AssistantMessageResponse(
                conversation_id=convo.id,
                reply=reply,
                language=lang,
                intent=intent,
                confidence=1.0,
                entities=entities,
                listings=listings_out,
                bookings=bookings_out,
                earnings=None,
                pending_action=None,
                executed_action=executed_action,
                suggestions=_suggestions_for(user.role, lang),
                created_at=bot_msg.created_at,
            )

        # 2) User replied "Yes" after bot asked "Would you like me to book...?"
        if prev_bot_ent.get("suggested_listing_id") and is_affirmative:
            intent = "BOOK_PARKING"
            entities["parking_id"] = prev_bot_ent["suggested_listing_id"]
            entities["ask_booking_details"] = True

        # 3) User replied with booking date/time/vehicle after bot asked for booking details
        elif prev_bot_ent.get("awaiting_booking_details") and prev_bot_ent.get("parking_id"):
            intent = "BOOK_PARKING"
            entities["parking_id"] = prev_bot_ent["parking_id"]
            import re
            veh_m = re.search(r"\b([A-Za-z]{2}\s*\d{1,2}\s*[A-Za-z]{1,3}\s*\d{3,4})\b", req.message)
            if veh_m:
                entities["vehicle_number"] = veh_m.group(1).replace(" ", "").upper()

        # 3b) User replied with address/landmark after bot asked for listing address
        elif prev_bot_ent.get("awaiting_listing_address"):
            intent = "CREATE_LISTING"
            for key in ("hourly_price", "date", "start_time", "end_time", "parking_type"):
                if not entities.get(key) and prev_bot_ent.get(key) is not None:
                    entities[key] = prev_bot_ent[key]
            addr_text = req.message.strip()
            if addr_text:
                entities["address"] = addr_text
                if not entities.get("location"):
                    entities["location"] = addr_text.split(",")[0].strip()[:60]

        # 4) User replied with rate/time after bot asked for listing details
        elif prev_user and prev_user.intent == "CREATE_LISTING" and prev_bot and (
            "hourly rate" in prev_bot.content.lower() or "hourly price" in prev_bot.content.lower() or "प्रति घंटा" in prev_bot.content or "प्रति तास" in prev_bot.content
        ):
            if intent in ("SEARCH_PARKING", "GENERAL_QUERY") or entities.get("hourly_price") or entities.get("budget"):
                intent = "CREATE_LISTING"
                if not entities.get("hourly_price"):
                    if entities.get("budget"):
                        entities["hourly_price"] = entities["budget"]
                    else:
                        import re
                        num_m = re.search(r"\b(\d+(?:\.\d+)?)\b", req.message)
                        if num_m:
                            entities["hourly_price"] = float(num_m.group(1))
                if prev_user.entities_json:
                    try:
                        prev_ent = json.loads(prev_user.entities_json)
                        for key in ("location", "parking_type", "date", "start_time", "end_time"):
                            if not entities.get(key) and prev_ent.get(key):
                                entities[key] = prev_ent[key]
                    except Exception:
                        pass

        user_msg.intent = intent
        user_msg.entities_json = json.dumps(entities)

        if intent in ("SEARCH_PARKING", "FILTER_PARKING"):
            duration = entities.get("duration") or 1.0
            found = search_listings(
                db,
                location=entities.get("location"),
                max_budget=entities.get("budget"),
                duration_hours=duration,
                parking_type=entities.get("parking_type"),
                booking_date=entities.get("date"),
                start_time=entities.get("start_time"),
                end_time=entities.get("end_time"),
                only_available=True,
            )
            slots_needed = entities.get("slots_needed")
            if slots_needed and slots_needed > 1:
                found = [item for item in found if (item.available_slots or item.total_slots) >= slots_needed]
            listings_out = [item.model_dump(mode="json") for item in found[:6]]
            loc_str = f" near {entities['location']}" if entities.get("location") else ""
            if listings_out:
                entities["suggested_listing_id"] = listings_out[0]["id"]
                entities["suggested_listing_title"] = listings_out[0]["title"]
                reply = t["search_found"].format(count=len(listings_out), loc_part=loc_str)
                if lang == "en":
                    reply += f"\n\nWould you like me to book '{listings_out[0]['title']}' (₹{int(listings_out[0]['hourly_rate'])}/hr)? Reply 'Yes' to book."
            else:
                reply = t["search_empty"].format(loc_part=loc_str)

        elif intent == "GET_PARKING_DETAILS":
            pid = entities.get("parking_id")
            listing = db.query(ParkingListing).filter(ParkingListing.id == pid, ParkingListing.is_active.is_(True)).first() if pid else None
            if listing:
                ser = serialize_listing(db, listing)
                listings_out = [ser.model_dump(mode="json")]
                reply = t["details_found"].format(
                    title=ser.title,
                    address=ser.address,
                    rate=int(ser.hourly_rate),
                    slots=ser.available_slots,
                )
            else:
                reply = t["details_missing"]

        elif intent == "CHECK_BOOKINGS":
            if user.role == "owner":
                rows = (
                    db.query(Booking)
                    .join(ParkingListing, Booking.listing_id == ParkingListing.id)
                    .filter(ParkingListing.owner_id == user.id)
                    .order_by(Booking.created_at.desc())
                    .limit(6)
                    .all()
                )
            else:
                rows = (
                    db.query(Booking)
                    .filter(Booking.customer_id == user.id)
                    .order_by(Booking.created_at.desc())
                    .limit(6)
                    .all()
                )
            bookings_out = [serialize_booking(b).model_dump(mode="json") for b in rows]
            reply = t["bookings_found"].format(count=len(bookings_out)) if bookings_out else t["bookings_empty"]

        elif intent == "CHECK_EARNINGS":
            summary = get_owner_earnings_summary(db, user)
            earnings_out = summary.model_dump(mode="json")
            reply = t["earnings"].format(
                total=summary.total_net_earnings,
                pct=int(round(summary.commission_rate * 100)),
                week=summary.this_week_earnings,
                completed=summary.completed_bookings_count,
                confirmed=summary.confirmed_bookings_count,
            )

        elif intent == "CREATE_LISTING":
            if not entities.get("hourly_price"):
                reply = t["create_need_price"]
            else:
                loc = entities.get("location")
                addr = entities.get("address") or (f"{loc}, Pune" if loc else "")
                date_val = entities.get("date") or (datetime.now() + timedelta(days=1)).strftime("%Y-%m-%d")
                start_val = entities.get("start_time") or "09:00"
                end_val = entities.get("end_time") or "18:00"
                rate_val = float(entities["hourly_price"])
                title = f"{loc} Private Parking" if loc else f"{user.name.split()[0]}'s Parking Space"
                pending_action = PendingAssistantAction(
                    action_type="CREATE_LISTING",
                    summary=f"{title} • ₹{int(rate_val)}/hr • {date_val} ({start_val}–{end_val})",
                    payload={
                        "title": title,
                        "address": addr,
                        "landmark": loc or "",
                        "city": "Pune",
                        "hourly_price": rate_val,
                        "date": date_val,
                        "start_time": start_val,
                        "end_time": end_val,
                        "parking_type": entities.get("parking_type") or "apartment",
                    },
                )
                if not addr:
                    entities["awaiting_listing_address"] = True
                    entities["hourly_price"] = rate_val
                    entities["date"] = date_val
                    entities["start_time"] = start_val
                    entities["end_time"] = end_val
                    reply = (
                        f"Got it — ₹{int(rate_val)}/hr on {date_val} ({start_val}–{end_val})!\n\n"
                        "Please enter your Society/Wing, Full Address, and any Additional Details below, capture your Current GPS Location, and optionally Upload a Photo."
                    )
                else:
                    reply = t["create_preview"].format(
                        title=title, rate=int(rate_val), start=start_val, end=end_val, date=date_val
                    )

        elif intent == "BOOK_PARKING":
            pid = entities.get("parking_id")
            listing = None
            if pid:
                listing = db.query(ParkingListing).filter(ParkingListing.id == pid, ParkingListing.is_active.is_(True)).first()
            elif entities.get("location"):
                matches = search_listings(db, location=entities["location"], only_available=True)
                if matches:
                    listing = db.query(ParkingListing).filter(ParkingListing.id == matches[0].id).first()

            if not listing:
                reply = t["book_need_match"]
            elif entities.get("ask_booking_details"):
                entities["awaiting_booking_details"] = True
                entities["parking_id"] = listing.id
                veh_hint = user.vehicle_number or "MH12AB1234"
                listings_out = [serialize_listing(db, listing).model_dump(mode="json")]
                reply = (
                    f"Great! To book '{listing.title}' (₹{int(listing.hourly_rate)}/hr), please tell me:\n"
                    f"• Date & Time (e.g. 'Today 2 PM to 5 PM')\n"
                    f"• Vehicle Number (e.g. '{veh_hint}')"
                )
            else:
                date_val = entities.get("date") or datetime.now().strftime("%Y-%m-%d")
                start_val = entities.get("start_time") or "10:00"
                if entities.get("end_time"):
                    end_val = entities["end_time"]
                else:
                    dur = float(entities.get("duration") or 2.0)
                    s_h, s_m = map(int, start_val.split(":"))
                    e_total = min(23 * 60 + 45, s_h * 60 + s_m + int(round(dur * 60)))
                    end_val = f"{e_total // 60:02d}:{e_total % 60:02d}"
                pricing = calculate_pricing(listing.hourly_rate, start_val, end_val)
                veh_val = entities.get("vehicle_number") or user.vehicle_number or "Not provided"
                listings_out = [serialize_listing(db, listing).model_dump(mode="json")]
                pending_action = PendingAssistantAction(
                    action_type="BOOK_PARKING",
                    summary=f"{listing.title} • {date_val} {start_val}–{end_val} • ₹{pricing['total_amount']}",
                    payload={
                        "listing_id": listing.id,
                        "booking_date": date_val,
                        "start_time": start_val,
                        "end_time": end_val,
                        "vehicle_number": entities.get("vehicle_number") or user.vehicle_number,
                        "total_amount": pricing["total_amount"],
                    },
                )
                reply = (
                    f"Slot available for '{listing.title}'!\n"
                    f"• Date & Time: {date_val}, {start_val}–{end_val} ({pricing['duration_hours']} hrs)\n"
                    f"• Vehicle: {veh_val}\n"
                    f"• Base Fare: ₹{pricing['base_amount']}\n"
                    f"• Processing Fee: ₹{int(pricing['processing_fee'])}\n"
                    f"• Net Payable: ₹{pricing['total_amount']}\n\n"
                    f"Choose a payment method to confirm: reply 'UPI', 'Card', or 'Wallet' (or tap a button below)."
                )

        elif intent == "CANCEL_BOOKING":
            bid = entities.get("booking_id")
            query = db.query(Booking).filter(Booking.customer_id == user.id, Booking.status.in_(["pending", "confirmed"]))
            if bid:
                query = query.filter(Booking.id == bid)
            booking = query.order_by(Booking.created_at.desc()).first()
            if not booking:
                reply = t["cancel_none"]
            else:
                title = booking.listing.title if booking.listing else "Parking"
                pending_action = PendingAssistantAction(
                    action_type="CANCEL_BOOKING",
                    summary=f"Cancel Booking #{booking.id} • {title} ({booking.booking_date})",
                    payload={"booking_id": booking.id},
                )
                reply = t["cancel_preview"].format(
                    bid=booking.id, title=title, date=booking.booking_date, start=booking.start_time, end=booking.end_time
                )

        else:
            reply = _answer_general_query(db, user, req.message, lang)

    bot_msg = AssistantMessage(
        conversation_id=convo.id,
        role="assistant",
        content=reply,
        intent=intent,
        entities_json=json.dumps(entities),
        action_result_json=json.dumps(
            {
                "listings_count": len(listings_out),
                "bookings_count": len(bookings_out),
                "has_earnings": earnings_out is not None,
                "pending_action": pending_action.model_dump() if pending_action else None,
                "executed_action": executed_action,
            }
        ),
        input_mode=req.input_mode,
    )
    db.add(bot_msg)
    db.commit()
    db.refresh(bot_msg)

    return AssistantMessageResponse(
        conversation_id=convo.id,
        reply=reply,
        language=lang,
        intent=intent,
        confidence=confidence,
        entities=entities,
        listings=listings_out,
        bookings=bookings_out,
        earnings=earnings_out,
        pending_action=pending_action,
        executed_action=executed_action,
        suggestions=_suggestions_for(user.role, lang),
        created_at=bot_msg.created_at,
    )
