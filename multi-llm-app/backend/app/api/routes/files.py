from fastapi import APIRouter, Depends, UploadFile, File, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, delete
from typing import List
import aiofiles
import uuid
import os

from app.core.database import get_db
from app.core.security import get_current_user
from app.core.config import settings
from app.models.user import User
from app.models.file_upload import FileUpload
from app.services.rag_service import rag_service

router = APIRouter()

ALLOWED_TYPES = {
    "application/pdf": "pdf",
    "text/plain": "text",
    "image/jpeg": "image",
    "image/png": "image",
    "image/gif": "image",
    "image/webp": "image",
}


@router.post("/upload")
async def upload_file(
    file: UploadFile = File(...),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    if file.content_type not in ALLOWED_TYPES:
        raise HTTPException(status_code=400, detail=f"File type not allowed. Use: PDF, images, or text files.")

    contents = await file.read()
    size = len(contents)

    if size > settings.MAX_FILE_SIZE_MB * 1024 * 1024:
        raise HTTPException(status_code=400, detail=f"File too large. Max {settings.MAX_FILE_SIZE_MB}MB")

    ext = file.filename.split(".")[-1]
    filename = f"{uuid.uuid4().hex}.{ext}"
    user_dir = os.path.join(settings.UPLOAD_DIR, str(current_user.id))
    os.makedirs(user_dir, exist_ok=True)
    file_path = os.path.join(user_dir, filename)

    async with aiofiles.open(file_path, "wb") as f:
        await f.write(contents)

    file_type = ALLOWED_TYPES[file.content_type]

    # Extract text for RAG
    extracted_text = ""
    if file_type == "pdf":
        try:
            import PyPDF2
            import io
            reader = PyPDF2.PdfReader(io.BytesIO(contents))
            extracted_text = " ".join([p.extract_text() or "" for p in reader.pages])
        except Exception:
            pass
    elif file_type == "text":
        extracted_text = contents.decode("utf-8", errors="ignore")

    file_record = FileUpload(
        user_id=current_user.id,
        filename=filename,
        original_name=file.filename,
        file_type=file_type,
        file_size=size,
        file_path=file_path,
    )
    db.add(file_record)
    await db.commit()
    await db.refresh(file_record)

    # Index in RAG
    if extracted_text:
        rag_service.add_document(current_user.id, file_record.id, extracted_text, file.filename)

    return {
        "id": file_record.id,
        "filename": file.filename,
        "file_type": file_type,
        "size": size,
        "url": f"/uploads/{current_user.id}/{filename}",
        "rag_indexed": bool(extracted_text),
    }


@router.get("/")
async def list_files(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(
        select(FileUpload).where(FileUpload.user_id == current_user.id).order_by(FileUpload.created_at.desc())
    )
    files = result.scalars().all()
    return [
        {
            "id": f.id,
            "original_name": f.original_name,
            "file_type": f.file_type,
            "file_size": f.file_size,
            "url": f"/uploads/{current_user.id}/{f.filename}",
            "created_at": f.created_at,
        }
        for f in files
    ]


@router.delete("/{file_id}")
async def delete_file(
    file_id: int,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(
        select(FileUpload).where(FileUpload.id == file_id, FileUpload.user_id == current_user.id)
    )
    file_record = result.scalar_one_or_none()
    if not file_record:
        raise HTTPException(status_code=404, detail="File not found")

    if os.path.exists(file_record.file_path):
        os.remove(file_record.file_path)

    await db.delete(file_record)
    await db.commit()
    return {"message": "File deleted"}
