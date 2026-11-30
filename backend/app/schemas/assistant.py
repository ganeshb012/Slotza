from datetime import datetime
from typing import Any, Literal
from pydantic import BaseModel, Field


class AssistantMessageRequest(BaseModel):
    message: str = Field(..., min_length=1, max_length=1000)
    input_mode: Literal["text", "voice"] = "text"
    language: Literal["en", "hi", "mr"] = "en"
    conversation_id: int | None = None
    confirm_action: dict[str, Any] | None = None


class PendingAssistantAction(BaseModel):
    action_type: Literal["CREATE_LISTING", "BOOK_PARKING", "CANCEL_BOOKING", "UPDATE_LISTING"]
    summary: str
    payload: dict[str, Any]


class AssistantMessageResponse(BaseModel):
    conversation_id: int
    reply: str
    language: str
    intent: str
    confidence: float
    entities: dict[str, Any] = Field(default_factory=dict)
    listings: list[dict[str, Any]] = Field(default_factory=list)
    bookings: list[dict[str, Any]] = Field(default_factory=list)
    earnings: dict[str, Any] | None = None
    pending_action: PendingAssistantAction | None = None
    executed_action: dict[str, Any] | None = None
    suggestions: list[str] = Field(default_factory=list)
    created_at: datetime
