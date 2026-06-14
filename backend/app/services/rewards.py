"""Reward engine — the token flywheel.

Proof-gated: only the routers (after a real/mock proof passes) call award().
Anti-abuse: per-(address, action) cooldown enforced from the DB ledger.
Auto-awards soulbound badges on milestones.
"""
from __future__ import annotations

from datetime import timedelta
from typing import Optional

from sqlmodel import Session, select

from app.config import settings
from app.models import Badge, Reward, utcnow
from app.services.chain import chain

# action → (TRST amount, cooldown seconds). Tune freely; extend for new actions.
ACTION_CONFIG: dict[str, tuple[int, int]] = {
    "verification": (10, 30),
    "streak": (5, 60),
    "complete_profile": (20, 0),
    "referral": (15, 0),
    "data_minimal_checkin": (8, 30),
    "vendor_onboard": (50, 0),
    "vendor_accept_zk": (12, 30),
    "vendor_volume_milestone": (40, 0),
}

# badge_type → predicate on the address's reward history
BADGE_RULES: list[tuple[str, str, int]] = [
    ("Privacy Pioneer", "verification", 1),
    ("10 Verifications", "verification", 10),
    ("100 Verifications", "verification", 100),
    ("Data-Minimal Certified", "vendor_accept_zk", 5),
]


class RewardError(Exception):
    pass


def _on_cooldown(session: Session, address: str, action: str, cooldown: int) -> bool:
    if cooldown <= 0:
        return False
    last = session.exec(
        select(Reward)
        .where(Reward.address == address, Reward.action == action)
        .order_by(Reward.awarded_at.desc())
    ).first()
    if not last:
        return False
    return utcnow() - _aware(last.awarded_at) < timedelta(seconds=cooldown)


def _aware(dt):
    return dt if dt.tzinfo else dt.replace(tzinfo=utcnow().tzinfo)


def award(
    session: Session,
    address: str,
    action: str,
    role: str = "traveler",
    city: Optional[str] = None,
) -> Reward:
    if action not in ACTION_CONFIG:
        raise RewardError(f"Unknown action '{action}'")
    amount, cooldown = ACTION_CONFIG[action]
    if _on_cooldown(session, address, action, cooldown):
        raise RewardError(f"Action '{action}' is on cooldown for {address}")

    tx_hash = chain.mint_reward(address, action, amount)
    reward = Reward(
        address=address,
        action=action,
        amount=amount,
        tx_hash=tx_hash,
        role=role,
        city=city,
    )
    session.add(reward)
    session.commit()
    session.refresh(reward)

    _maybe_award_badges(session, address, action)
    return reward


def _maybe_award_badges(session: Session, address: str, action: str) -> None:
    for badge_type, req_action, threshold in BADGE_RULES:
        if req_action != action:
            continue
        count = len(
            session.exec(
                select(Reward).where(
                    Reward.address == address, Reward.action == req_action
                )
            ).all()
        )
        if count < threshold:
            continue
        already = session.exec(
            select(Badge).where(
                Badge.address == address, Badge.badge_type == badge_type
            )
        ).first()
        if already:
            continue
        # Always record the badge (so the app shows it). Only mint the soulbound
        # NFT on-chain when enabled — saves a tx per milestone otherwise.
        tx_hash, token_id = (None, None)
        if settings.mint_badges_onchain:
            tx_hash, token_id = chain.mint_badge(address, badge_type)
        session.add(
            Badge(
                address=address,
                badge_type=badge_type,
                token_id=token_id,
                tx_hash=tx_hash,
            )
        )
        session.commit()


def balance(session: Session, address: str) -> int:
    """Prefer on-chain balance; fall back to the DB ledger (mock mode)."""
    onchain = chain.balance_of(address)
    if onchain >= 0:
        return onchain
    rows = session.exec(select(Reward).where(Reward.address == address)).all()
    return sum(r.amount for r in rows)
