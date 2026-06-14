"""Offline verification support — the snapshot signer ('uprock').

A snapshot reads on-chain issuer state + revocation roots, Ed25519-signs and
timestamps them, and the verifier device caches the bundle. Offline, the device
checks the Groth16 proof locally + revocation against this cache.
"""
from __future__ import annotations

import json

from fastapi import APIRouter, Depends
from sqlmodel import Session, select

from app.database import get_session
from app.models import IssuerState, OfflineSnapshot, utcnow
from app.services import packs as pack_svc

router = APIRouter(prefix="/offline", tags=["offline"])


@router.post("/snapshot")
def create_snapshot(session: Session = Depends(get_session)):
    """Produce a fresh signed snapshot of state + revocation roots."""
    latest = session.exec(
        select(IssuerState).order_by(IssuerState.published_at.desc())
    ).first()
    state_root = latest.root if latest else "0x" + "00" * 32
    revocation_root = "0x" + "11" * 32  # mock; production reads the revocation tree
    captured = utcnow()
    payload = {
        "state_root": state_root,
        "revocation_root": revocation_root,
        "captured_at": captured.isoformat(),
    }
    signed = pack_svc.sign_pack(payload)
    snap = OfflineSnapshot(
        state_root=state_root,
        revocation_root=revocation_root,
        signature=signed,
        captured_at=captured,
    )
    session.add(snap)
    session.commit()
    session.refresh(snap)
    return {
        "id": snap.id,
        "signed_snapshot": signed,
        "captured_at": captured.isoformat(),
        "freshness_window_seconds": 86400,
    }


@router.get("/latest")
def latest_snapshot(session: Session = Depends(get_session)):
    snap = session.exec(
        select(OfflineSnapshot).order_by(OfflineSnapshot.captured_at.desc())
    ).first()
    if not snap:
        return {"signed_snapshot": None}
    return {
        "id": snap.id,
        "signed_snapshot": snap.signature,
        "verified": pack_svc.verify_bundle(snap.signature),
        "captured_at": snap.captured_at.isoformat(),
    }
