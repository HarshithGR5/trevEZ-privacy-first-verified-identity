"""Auth + current-user routes."""
from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException
from sqlmodel import Session, select

from app.auth import (
    create_access_token,
    get_current_user,
    hash_password,
    verify_password,
)
from app.database import get_session
from app.models import User
from app.schemas import LoginIn, RegisterIn, TokenOut, UserOut
from app.util import derive_did, derive_wallet

router = APIRouter(prefix="/auth", tags=["auth"])


@router.post("/register", response_model=TokenOut)
def register(body: RegisterIn, session: Session = Depends(get_session)):
    existing = session.exec(select(User).where(User.email == body.email)).first()
    if existing:
        raise HTTPException(400, "Email already registered")
    user = User(
        email=body.email,
        hashed_password=hash_password(body.password),
        role=body.role,
        display_name=body.display_name,
        city=body.city,
        did=derive_did(body.email),
        wallet_address=body.wallet_address or derive_wallet(body.email),
    )
    session.add(user)
    session.commit()
    session.refresh(user)
    token = create_access_token(user.email, {"role": user.role})
    return TokenOut(
        access_token=token, role=user.role, wallet_address=user.wallet_address
    )


@router.post("/login", response_model=TokenOut)
def login(body: LoginIn, session: Session = Depends(get_session)):
    user = session.exec(select(User).where(User.email == body.email)).first()
    if not user or not verify_password(body.password, user.hashed_password):
        raise HTTPException(401, "Invalid credentials")
    token = create_access_token(user.email, {"role": user.role})
    return TokenOut(
        access_token=token, role=user.role, wallet_address=user.wallet_address
    )


@router.get("/me", response_model=UserOut)
def me(user: User = Depends(get_current_user)):
    return UserOut(**user.model_dump())
