"""Vendor onboarding + listing.

Two-sided account model:
  1. A person signs up via POST /auth/register (role can be "vendor").
  2. That authenticated user onboards ONE vendor business via /vendors/onboard
     (requires a Bearer token), which links the business to their user account
     (owner_user_id) and flips their role to "vendor".
  3. They fetch it back any time via GET /vendors/me.
"""
from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException
from sqlmodel import Session, select

from app.auth import get_current_user
from app.database import get_session
from app.models import User, Vendor
from app.schemas import VendorOnboardIn, VendorOut
from app.services import rewards as reward_svc
from app.util import derive_did, derive_wallet

router = APIRouter(prefix="/vendors", tags=["vendors"])


@router.post("/onboard", response_model=VendorOut)
def onboard(
    body: VendorOnboardIn,
    session: Session = Depends(get_session),
    user: User = Depends(get_current_user),
):
    # one business per owner
    existing = session.exec(
        select(Vendor).where(Vendor.owner_user_id == user.id)
    ).first()
    if existing:
        raise HTTPException(400, "This account already owns a vendor business")

    vendor = Vendor(
        name=body.name,
        category=body.category,
        city=body.city or user.city,
        did=derive_did("vendor:" + body.name),
        wallet_address=(
            body.wallet_address or user.wallet_address or derive_wallet("vendor:" + body.name)
        ),
        compliance_badge=True,  # earns the GDPR-safe badge on onboarding
        owner_user_id=user.id,
    )
    session.add(vendor)
    # promote the owner's role
    if user.role != "vendor":
        user.role = "vendor"
        session.add(user)
    session.commit()
    session.refresh(vendor)
    try:
        reward_svc.award(
            session, vendor.wallet_address, "vendor_onboard", "vendor", vendor.city
        )
    except reward_svc.RewardError:
        pass
    return VendorOut(**vendor.model_dump())


@router.get("/me", response_model=VendorOut)
def my_vendor(
    session: Session = Depends(get_session),
    user: User = Depends(get_current_user),
):
    vendor = session.exec(
        select(Vendor).where(Vendor.owner_user_id == user.id)
    ).first()
    if not vendor:
        raise HTTPException(404, "No vendor business linked to this account")
    return VendorOut(**vendor.model_dump())


@router.get("", response_model=list[VendorOut])
def list_vendors(session: Session = Depends(get_session)):
    vendors = session.exec(select(Vendor)).all()
    return [VendorOut(**v.model_dump()) for v in vendors]
