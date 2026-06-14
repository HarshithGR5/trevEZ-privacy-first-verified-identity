"""Rewards balance, leaderboard, badges."""
from __future__ import annotations

from typing import Optional

from fastapi import APIRouter, Depends, Query
from sqlmodel import Session, select

from app.database import get_session
from app.models import Badge
from app.schemas import BadgeOut, BalanceOut
from app.services import rewards as reward_svc
from app.services.leaderboard import leaderboard

router = APIRouter(tags=["gamification"])


@router.get("/rewards/balance/{address}", response_model=BalanceOut)
def balance(address: str, session: Session = Depends(get_session)):
    return BalanceOut(address=address, trst=reward_svc.balance(session, address))


@router.get("/leaderboard")
def get_leaderboard(
    scope: str = Query("global", pattern="^(global|city)$"),
    city: Optional[str] = None,
    limit: int = 20,
    session: Session = Depends(get_session),
):
    return {
        "scope": scope,
        "city": city,
        "entries": leaderboard(session, scope, city, limit),
    }


@router.get("/badges/{address}", response_model=list[BadgeOut])
def badges(address: str, session: Session = Depends(get_session)):
    rows = session.exec(select(Badge).where(Badge.address == address)).all()
    return [
        BadgeOut(
            badge_type=b.badge_type,
            token_id=b.token_id,
            tx_hash=b.tx_hash,
            awarded_at=b.awarded_at.isoformat(),
        )
        for b in rows
    ]
