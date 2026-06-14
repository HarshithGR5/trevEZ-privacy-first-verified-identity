"""Leaderboard aggregation from the reward ledger (global or per-city)."""
from __future__ import annotations

from collections import defaultdict
from typing import Optional

from sqlmodel import Session, select

from app.models import Reward, User


def leaderboard(
    session: Session, scope: str = "global", city: Optional[str] = None, limit: int = 20
) -> list[dict]:
    query = select(Reward)
    if scope == "city" and city:
        query = query.where(Reward.city == city)
    rows = session.exec(query).all()

    totals: dict[str, int] = defaultdict(int)
    actions: dict[str, int] = defaultdict(int)
    for r in rows:
        totals[r.address] += r.amount
        actions[r.address] += 1

    # attach display names where we know them
    users = session.exec(select(User)).all()
    name_by_addr = {
        u.wallet_address: (u.display_name or u.email)
        for u in users
        if u.wallet_address
    }

    ranked = sorted(totals.items(), key=lambda kv: kv[1], reverse=True)[:limit]
    return [
        {
            "rank": i + 1,
            "address": addr,
            "name": name_by_addr.get(addr),
            "trst": amount,
            "actions": actions[addr],
        }
        for i, (addr, amount) in enumerate(ranked)
    ]
