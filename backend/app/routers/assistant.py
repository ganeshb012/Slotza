from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.database import get_db
from app.models.assistant import AssistantConversation, AssistantMessage
from app.models.user import User
from app.schemas.assistant import AssistantMessageRequest, AssistantMessageResponse
from app.services.assistant_service import handle_assistant_message
from app.utils.security import get_current_user

router = APIRouter(prefix="/api/assistant", tags=["Slotza AI Assistant"])


@router.post("/chat", response_model=AssistantMessageResponse)
def chat_with_assistant(
    payload: AssistantMessageRequest,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return handle_assistant_message(db=db, user=current_user, req=payload)


@router.get("/conversations")
def list_assistant_conversations(
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    convos = (
        db.query(AssistantConversation)
        .filter(AssistantConversation.user_id == current_user.id)
        .order_by(AssistantConversation.updated_at.desc(), AssistantConversation.id.desc())
        .limit(30)
        .all()
    )
    items = []
    for c in convos:
        first_user = (
            db.query(AssistantMessage)
            .filter(
                AssistantMessage.conversation_id == c.id,
                AssistantMessage.role == "user",
            )
            .order_by(AssistantMessage.created_at.asc(), AssistantMessage.id.asc())
            .first()
        )
        msg_count = (
            db.query(AssistantMessage)
            .filter(AssistantMessage.conversation_id == c.id)
            .count()
        )
        raw_title = (first_user.content if first_user else "Slotza AI Chat").strip()
        title = (raw_title[:46] + "...") if len(raw_title) > 46 else raw_title
        items.append(
            {
                "id": c.id,
                "title": title,
                "language": c.language,
                "message_count": msg_count,
                "updated_at": c.updated_at,
                "created_at": c.created_at,
            }
        )
    return {"conversations": items}


@router.delete("/conversations/{conversation_id}")
def delete_assistant_conversation(
    conversation_id: int,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    convo = (
        db.query(AssistantConversation)
        .filter(
            AssistantConversation.id == conversation_id,
            AssistantConversation.user_id == current_user.id,
        )
        .first()
    )
    if not convo:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Conversation not found")
    db.delete(convo)
    db.commit()
    return {"deleted": True, "id": conversation_id}


@router.get("/history")
def get_assistant_history(
    conversation_id: int | None = None,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    q = db.query(AssistantConversation).filter(AssistantConversation.user_id == current_user.id)
    if conversation_id:
        convo = q.filter(AssistantConversation.id == conversation_id).first()
    else:
        convo = q.order_by(AssistantConversation.updated_at.desc()).first()

    if not convo:
        return {"conversation_id": None, "messages": []}

    msgs = (
        db.query(AssistantMessage)
        .filter(AssistantMessage.conversation_id == convo.id)
        .order_by(AssistantMessage.created_at.asc())
        .limit(40)
        .all()
    )
    return {
        "conversation_id": convo.id,
        "messages": [
            {
                "id": m.id,
                "role": m.role,
                "content": m.content,
                "intent": m.intent,
                "input_mode": m.input_mode,
                "created_at": m.created_at,
            }
            for m in msgs
        ],
    }
