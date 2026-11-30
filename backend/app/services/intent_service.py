from datetime import datetime, timedelta
import json
import re
from typing import Any

import httpx

from app.config import get_settings

settings = get_settings()

INTENTS = (
    "SEARCH_PARKING",
    "FILTER_PARKING",
    "GET_PARKING_DETAILS",
    "CREATE_LISTING",
    "UPDATE_LISTING",
    "CHECK_BOOKINGS",
    "CHECK_EARNINGS",
    "BOOK_PARKING",
    "CANCEL_BOOKING",
    "GENERAL_QUERY",
)

KNOWN_LOCATIONS = [
    "phoenix mall",
    "phoenix marketcity",
    "viman nagar",
    "railway station",
    "pune station",
    "ruby hall",
    "jehangir hospital",
    "hospital",
    "koregaon park",
    "fc road",
    "shivajinagar",
    "hinjewadi",
    "baner",
    "kothrud",
    "camp",
    "mg road",
    "swargate",
    "hadapsar",
    "wakad",
    "mall",
    "station",
]

NUMBER_WORDS = {
    "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6,
    "seven": 7, "eight": 8, "nine": 9, "ten": 10, "twelve": 12,
    "ek": 1, "do": 2, "teen": 3, "char": 4, "paanch": 5, "che": 6,
    "एक": 1, "दोन": 2, "दो": 2, "तीन": 3, "चार": 4, "पाच": 5, "पाँच": 5, "सहा": 6,
}


def _to_24h(hour: int, minute: int, meridiem: str | None) -> str:
    if meridiem:
        m = meridiem.lower().strip()
        if m in ("pm", "p.m.", "शाम", "दुपारी", "संध्याकाळी", "रात्री") and hour < 12:
            hour += 12
        elif m in ("am", "a.m.", "सकाळी", "सुबह") and hour == 12:
            hour = 0
    hour = max(0, min(23, hour))
    minute = max(0, min(59, minute))
    return f"{hour:02d}:{minute:02d}"


def _extract_entities(text: str, user_role: str) -> dict[str, Any]:
    lower = text.lower().strip()
    entities: dict[str, Any] = {
        "location": None,
        "date": None,
        "start_time": None,
        "end_time": None,
        "duration": None,
        "budget": None,
        "hourly_price": None,
        "parking_id": None,
        "booking_id": None,
        "parking_type": None,
        "slots_needed": None,
        "user_role": user_role,
    }

    # Date extraction
    today = datetime.now()
    if any(w in lower for w in ("tomorrow", "tmrw", "kal", "उद्या", "कल")):
        entities["date"] = (today + timedelta(days=1)).strftime("%Y-%m-%d")
    elif any(w in lower for w in ("today", "aaj", "आज")):
        entities["date"] = today.strftime("%Y-%m-%d")
    else:
        iso_match = re.search(r"\b(20\d{2}-\d{2}-\d{2})\b", lower)
        if iso_match:
            entities["date"] = iso_match.group(1)

    # Time range: "from 2 PM to 6 PM" or "14:00 to 18:00" or "2pm - 5pm"
    range_match = re.search(
        r"(?:from\s+|से\s+|पासून\s+)?(\d{1,2})(?::(\d{2}))?\s*(am|pm|a\.m\.|p\.m\.)?\s*(?:to|-|till|से|ते|पर्यंत)\s*(\d{1,2})(?::(\d{2}))?\s*(am|pm|a\.m\.|p\.m\.)?",
        lower,
    )
    if range_match:
        h1, m1, mer1, h2, m2, mer2 = range_match.groups()
        # Inherit meridiem if only end has AM/PM and start looks plausible
        if not mer1 and mer2:
            mer1 = mer2
        start_str = _to_24h(int(h1), int(m1 or 0), mer1)
        end_str = _to_24h(int(h2), int(m2 or 0), mer2)
        entities["start_time"] = start_str
        entities["end_time"] = end_str
        s_min = int(start_str[:2]) * 60 + int(start_str[3:])
        e_min = int(end_str[:2]) * 60 + int(end_str[3:])
        if e_min > s_min:
            entities["duration"] = round((e_min - s_min) / 60.0, 2)

    # Duration: "for 3 hours", "three hours", "2 hrs", "3 तास", "3 घंटे"
    if entities["duration"] is None:
        dur_match = re.search(
            r"(?:for\s+)?(\d+(?:\.\d+)?|one|two|three|four|five|six|seven|eight|nine|ten|ek|do|teen|char|paanch|एक|दो|दोन|तीन|चार|पाच|पाँच)\s*(?:hours?|hrs?|hr|तास|घंटे|घंटा)\b",
            lower,
        )
        if dur_match:
            raw_val = dur_match.group(1)
            entities["duration"] = float(NUMBER_WORDS.get(raw_val, raw_val))

    # Hourly price: "₹25 per hour", "25 rs/hr", "30 rupees hourly", "25 प्रति तास"
    hourly_match = re.search(
        r"(?:₹|rs\.?|inr)?\s*(\d+(?:\.\d+)?)\s*(?:₹|rs\.?|rupees|रुपये)?\s*(?:per\s*hour|/\s*hr|/\s*hour|an\s*hour|hourly|प्रति\s*घंटा|प्रति\s*तास|तासाला)",
        lower,
    )
    if hourly_match:
        entities["hourly_price"] = float(hourly_match.group(1))

    # Budget: "under ₹100", "below 80", "max 150", "100 रुपये के अंदर", "100 रुपयांपेक्षा कमी"
    budget_match = re.search(
        r"(?:under|below|within|max|maximum|budget(?:\s+of)?|less\s+than|के\s*अंदर|पेक्षा\s*कमी|पर्यंत)\s*(?:₹|rs\.?|inr)?\s*(\d+(?:\.\d+)?)",
        lower,
    )
    if budget_match:
        entities["budget"] = float(budget_match.group(1))
    elif not entities["hourly_price"]:
        # Fallback if ₹ amount mentioned alongside search/filter
        rs_match = re.search(r"(?:₹|rs\.?)\s*(\d+(?:\.\d+)?)", lower)
        if rs_match and any(w in lower for w in ("find", "search", "under", "cheap", "budget", "parking")):
            entities["budget"] = float(rs_match.group(1))

    # Parking ID / Booking ID
    pid_match = re.search(r"(?:parking|listing|space|spot)\s*#?\s*(\d+)", lower)
    if pid_match:
        entities["parking_id"] = int(pid_match.group(1))
    bid_match = re.search(r"(?:booking)\s*#?\s*(\d+)", lower)
    if bid_match:
        entities["booking_id"] = int(bid_match.group(1))

    # Parking type
    for ptype in ("covered", "open", "apartment", "commercial"):
        if ptype in lower:
            entities["parking_type"] = ptype
            break
    if not entities["parking_type"]:
        if "residential" in lower or "society" in lower or "सोसायटी" in lower:
            entities["parking_type"] = "apartment"

    # Slots / cars count: "5 cars", "five four wheeler cars"
    slots_match = re.search(
        r"\b(\d+|one|two|three|four|five|six|seven|eight|nine|ten|एक|दो|दोन|तीन|चार|पाच|पाँच)\s+(?:four\s+wheeler\s+)?(?:cars?|vehicles?|slots?|spaces?|bikes?)\b",
        lower,
    )
    if slots_match:
        raw_cnt = slots_match.group(1)
        entities["slots_needed"] = int(NUMBER_WORDS.get(raw_cnt, raw_cnt))

    # Location extraction: check known landmarks first, then "near <place>" with word boundaries
    for loc in KNOWN_LOCATIONS:
        if re.search(rf"\b{re.escape(loc)}\b", lower):
            entities["location"] = loc.title()
            break

    if not entities["location"]:
        near_match = re.search(
            r"(?:\b(?:near|at|in|around|close\s+to)\b|जवळ|के\s*पास|मध्ये|में)\s+([a-zA-Z0-9\u0900-\u097F\s]{2,35}?)(?=\s+(?:for|under|below|from|today|tomorrow|on|with|के|साठी|ला|₹|\d)|[.,?!]|$)",
            text,
            re.IGNORECASE,
        )
        if near_match:
            candidate = near_match.group(1).strip()
            stop_words = {"me", "my", "here", "the", "a", "find", "parking", "slot", "spot", "space", "car", "cars"}
            if candidate.lower() not in stop_words:
                entities["location"] = candidate

    return entities


def _classify_rule_based(text: str, user_role: str) -> dict[str, Any]:
    lower = text.lower().strip()
    entities = _extract_entities(text, user_role)

    # Check owner / earnings / listing intents
    if any(k in lower for k in ("earn", "earnings", "income", "revenue", "payout", "कमाई", "मिळाले", "उत्पन्न")):
        return {"intent": "CHECK_EARNINGS", "confidence": 0.92, "entities": entities}

    if any(k in lower for k in ("cancel", "रद्द", "कॅन्सल")):
        return {"intent": "CANCEL_BOOKING", "confidence": 0.90, "entities": entities}

    if any(k in lower for k in (
        "my booking", "my bookings", "upcoming booking", "check booking", "booking status",
        "बुकिंग दाखव", "माझ्या बुकिंग", "मेरी बुकिंग", "bookings", "reservations"
    )) and not any(k in lower for k in ("book a", "book parking", "reserve", "बुक करा", "बुक कर")):
        return {"intent": "CHECK_BOOKINGS", "confidence": 0.90, "entities": entities}

    if any(k in lower for k in (
        "rent my parking", "list my parking", "add parking", "add my parking",
        "create listing", "create a listing", "make a listing", "add a listing",
        "make listing", "host my space", "host my parking", "share my parking",
        "post parking", "publish parking", "publish my parking",
        "give on rent", "give it on rent", "give that on rent", "give that on the rent",
        "put on rent", "on rent", "for rent", "unused parking", "extra parking",
        "earn from my parking", "monetize", "my parking rate", "parking rate",
        "माझी पार्किंग भाड्याने", "भाड्याने द्या", "पार्किंग लिस्ट", "मेरी पार्किंग किराए", "किराए पर"
    )) or (entities.get("hourly_price") and any(k in lower for k in ("rent", "list", "add", "publish", "rate", "my parking", "available", "भाड्याने", "किराए"))):
        return {"intent": "CREATE_LISTING", "confidence": 0.91, "entities": entities}

    if any(k in lower for k in ("update listing", "edit listing", "change price", "deactivate", "activate listing", "अपडेट")):
        return {"intent": "UPDATE_LISTING", "confidence": 0.86, "entities": entities}

    if any(k in lower for k in ("book parking", "book space", "book slot", "book #", "reserve", "confirm booking", "बुक करा", "बुक करना")):
        return {"intent": "BOOK_PARKING", "confidence": 0.89, "entities": entities}

    if any(k in lower for k in ("details of", "tell me about parking", "more info", "detail", "माहिती", "डिटेल्स")) and entities.get("parking_id"):
        return {"intent": "GET_PARKING_DETAILS", "confidence": 0.88, "entities": entities}

    if any(k in lower for k in (
        "how to", "how do i", "how does", "what is slotza", "who are you", "help",
        "hello", "hi ", "hey", "thank", "refund", "payment method", "upi", "gst", "processing fee"
    )) and not any(k in lower for k in ("find ", "search ", "show ", "near ")):
        return {"intent": "GENERAL_QUERY", "confidence": 0.86, "entities": entities}

    if any(k in lower for k in ("filter", "cheapest", "lowest price", "only covered", "under ₹", "below ₹", "फिल्टर", "सस्ता", "स्वस्त")):
        if entities.get("location") or any(k in lower for k in ("find", "search", "show", "parking", "पार्किंग")):
            intent = "FILTER_PARKING" if "filter" in lower or (entities.get("budget") and not entities.get("location")) else "SEARCH_PARKING"
            return {"intent": intent, "confidence": 0.88, "entities": entities}

    if any(k in lower for k in (
        "find", "search", "parking", "park", "spot", "space", "available", "nearby", "near",
        "पार्किंग", "शोध", "खोज", "ढूंढ", "जागा"
    )):
        return {"intent": "SEARCH_PARKING", "confidence": 0.90, "entities": entities}

    return {"intent": "GENERAL_QUERY", "confidence": 0.72, "entities": entities}


def _try_llm_intent(text: str, user_role: str) -> dict[str, Any] | None:
    """Optional LLM classifier adapter. Never required; returns None if not configured or unreachable."""
    if settings.llm_provider == "none" or not settings.llm_api_key:
        return None
    try:
        system_prompt = (
            "You are Slotza NLU. Return ONLY valid JSON with keys: "
            "intent (one of SEARCH_PARKING, FILTER_PARKING, GET_PARKING_DETAILS, CREATE_LISTING, "
            "UPDATE_LISTING, CHECK_BOOKINGS, CHECK_EARNINGS, BOOK_PARKING, CANCEL_BOOKING, GENERAL_QUERY), "
            "confidence (0-1), and entities (location, date, start_time, end_time, duration, budget, hourly_price, parking_id, booking_id, parking_type)."
        )
        if settings.llm_provider == "openai_compatible":
            base_url = settings.llm_base_url or "https://api.openai.com/v1"
            resp = httpx.post(
                f"{base_url.rstrip('/')}/chat/completions",
                headers={"Authorization": f"Bearer {settings.llm_api_key}"},
                json={
                    "model": settings.llm_model or "gpt-4o-mini",
                    "messages": [
                        {"role": "system", "content": system_prompt},
                        {"role": "user", "content": f"role={user_role}; query={text}"},
                    ],
                    "response_format": {"type": "json_object"},
                },
                timeout=6.0,
            )
            if resp.status_code == 200:
                content = resp.json()["choices"][0]["message"]["content"]
                parsed = json.loads(content)
                if parsed.get("intent") in INTENTS:
                    return parsed
    except Exception:
        return None
    return None


def parse_user_intent(text: str, user_role: str = "customer") -> dict[str, Any]:
    llm_result = _try_llm_intent(text, user_role)
    if llm_result:
        entities = _extract_entities(text, user_role)
        for k, v in (llm_result.get("entities") or {}).items():
            if v is not None:
                entities[k] = v
        return {
            "intent": llm_result["intent"],
            "confidence": float(llm_result.get("confidence", 0.9)),
            "entities": entities,
            "provider": settings.llm_provider,
        }

    rule_result = _classify_rule_based(text, user_role)
    rule_result["provider"] = "rule_based_nlu"
    return rule_result
