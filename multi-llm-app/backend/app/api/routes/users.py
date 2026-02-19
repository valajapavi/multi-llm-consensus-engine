from fastapi import APIRouter, Depends, HTTPException, UploadFile, File
from sqlalchemy.ext.asyncio import AsyncSession
from pydantic import BaseModel, EmailStr
from typing import Optional
import aiofiles
import uuid
import os

from app.core.database import get_db
from app.core.security import get_current_user, get_password_hash, verify_password
from app.core.config import settings
from app.models.user import User

router = APIRouter()


class UpdateUser(BaseModel):
    email: Optional[EmailStr] = None
    username: Optional[str] = None


class ChangePassword(BaseModel):
    old_password: str
    new_password: str


@router.get("/me")
async def get_me(current_user: User = Depends(get_current_user)):
    return {
        "id": current_user.id,
        "email": current_user.email,
        "username": current_user.username,
        "avatar_url": current_user.avatar_url,
        "created_at": current_user.created_at,
    }


@router.put("/me")
async def update_me(
    data: UpdateUser,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    if data.email:
        current_user.email = data.email
    if data.username:
        current_user.username = data.username
    await db.commit()
    await db.refresh(current_user)
    return {"message": "Updated successfully", "user": {"email": current_user.email, "username": current_user.username}}


@router.post("/me/change-password")
async def change_password(
    data: ChangePassword,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    if not verify_password(data.old_password, current_user.hashed_password):
        raise HTTPException(status_code=400, detail="Old password is incorrect")
    current_user.hashed_password = get_password_hash(data.new_password)
    await db.commit()
    return {"message": "Password changed successfully"}


@router.post("/me/avatar")
async def upload_avatar(
    file: UploadFile = File(...),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    ext = file.filename.split(".")[-1]
    filename = f"avatar_{current_user.id}_{uuid.uuid4().hex}.{ext}"
    path = os.path.join(settings.UPLOAD_DIR, "avatars", filename)
    os.makedirs(os.path.dirname(path), exist_ok=True)

    async with aiofiles.open(path, "wb") as f:
        await f.write(await file.read())

    current_user.avatar_url = f"/uploads/avatars/{filename}"
    await db.commit()
    return {"avatar_url": current_user.avatar_url}
