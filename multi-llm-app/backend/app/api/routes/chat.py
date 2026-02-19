from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from pydantic import BaseModel
from typing import Optional, List
import json

from app.core.database import get_db
from app.core.security import get_current_user
from app.models.user import User
from app.models.chat import ChatSession, ChatMessage
from app.services.llm_service import llm_service
from app.services.rag_service import rag_service

router = APIRouter()


class ChatRequest(BaseModel):
    prompt: str
    session_id: Optional[int] = None
    use_rag: bool = False
    selected_llms: Optional[List[str]] = None  # filter specific LLMs


class NewSession(BaseModel):
    title: str = "New Chat"


@router.post("/sessions")
async def create_session(
    data: NewSession,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    session = ChatSession(user_id=current_user.id, title=data.title)
    db.add(session)
    await db.commit()
    await db.refresh(session)
    return {"id": session.id, "title": session.title, "created_at": session.created_at}


@router.post("/send")
async def send_message(
    request: ChatRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    # Create or get session
    if request.session_id:
        result = await db.execute(
            select(ChatSession).where(
                ChatSession.id == request.session_id,
                ChatSession.user_id == current_user.id
            )
        )
        session = result.scalar_one_or_none()
        if not session:
            raise HTTPException(status_code=404, detail="Session not found")
    else:
        # Auto-create session with first few words as title
        title = " ".join(request.prompt.split()[:6]) + "..."
        session = ChatSession(user_id=current_user.id, title=title)
        db.add(session)
        await db.commit()
        await db.refresh(session)

    # Update session title if first message
    result_msgs = await db.execute(
        select(ChatMessage).where(ChatMessage.session_id == session.id)
    )
    if not result_msgs.scalars().all():
        session.title = " ".join(request.prompt.split()[:6]) + "..."

    # Get RAG context if enabled
    context = ""
    if request.use_rag:
        context = rag_service.get_context(current_user.id, request.prompt)

    # Save user message
    user_msg = ChatMessage(
        session_id=session.id,
        role="user",
        content=request.prompt,
    )
    db.add(user_msg)

    # Query all LLMs
    result = await llm_service.query_all(request.prompt, context)

    # Save assistant message
    assistant_msg = ChatMessage(
        session_id=session.id,
        role="assistant",
        content=result["judgment"].get("best_llm", ""),
        llm_responses=result["responses"],
        best_llm=result["judgment"].get("best_llm", ""),
    )
    db.add(assistant_msg)
    await db.commit()

    return {
        "session_id": session.id,
        "session_title": session.title,
        "message_id": assistant_msg.id,
        "responses": result["responses"],
        "judgment": result["judgment"],
        "rag_used": bool(context),
    }


@router.get("/sessions/{session_id}/messages")
async def get_messages(
    session_id: int,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(
        select(ChatSession).where(
            ChatSession.id == session_id,
            ChatSession.user_id == current_user.id
        )
    )
    session = result.scalar_one_or_none()
    if not session:
        raise HTTPException(status_code=404, detail="Session not found")

    msgs = await db.execute(
        select(ChatMessage).where(ChatMessage.session_id == session_id).order_by(ChatMessage.created_at)
    )
    messages = msgs.scalars().all()
    return {
        "session": {"id": session.id, "title": session.title},
        "messages": [
            {
                "id": m.id,
                "role": m.role,
                "content": m.content,
                "llm_responses": m.llm_responses,
                "best_llm": m.best_llm,
                "created_at": m.created_at,
            }
            for m in messages
        ],
    }
