from fastapi import APIRouter, Depends, UploadFile, File, HTTPException
import httpx
import os

from app.core.security import get_current_user
from app.core.config import settings
from app.models.user import User

router = APIRouter()


@router.post("/transcribe")
async def transcribe_audio(
    audio: UploadFile = File(...),
    current_user: User = Depends(get_current_user),
):
    """Transcribe audio using Groq Whisper API"""
    try:
        contents = await audio.read()
        async with httpx.AsyncClient(timeout=60) as client:
            resp = await client.post(
                "https://api.groq.com/openai/v1/audio/transcriptions",
                headers={"Authorization": f"Bearer {settings.GROQ_API_KEY}"},
                files={"file": (audio.filename, contents, audio.content_type)},
                data={"model": "whisper-large-v3"},
            )
            data = resp.json()
            return {"text": data.get("text", "")}
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Transcription failed: {str(e)}")
