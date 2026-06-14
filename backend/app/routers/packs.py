"""Signed AI grounding packs — list, fetch (signed), and public key."""
from __future__ import annotations

from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Query
from sqlmodel import Session, select

from app.database import get_session
from app.models import Pack
from app.schemas import PackSummary
from app.services import packs as pack_svc

router = APIRouter(prefix="/packs", tags=["packs"])


@router.get("/pubkey")
def pubkey():
    """Ed25519 public key so the app / offline verifier can check signatures."""
    return {"alg": "Ed25519", "public_key_b64": pack_svc.public_key_b64()}


@router.get("", response_model=list[PackSummary])
def list_packs(
    city: Optional[str] = Query(None),
    session: Session = Depends(get_session),
):
    query = select(Pack)
    if city:
        query = query.where(Pack.city == city)
    return [PackSummary(**p.model_dump()) for p in session.exec(query).all()]


@router.get("/{pack_id}")
def get_pack(pack_id: int, session: Session = Depends(get_session)):
    pack = session.get(Pack, pack_id)
    if not pack:
        raise HTTPException(404, "Pack not found")
    return {
        "id": pack.id,
        "name": pack.name,
        "source": pack.source,
        "version": pack.version,
        "signed_blob": pack.signed_blob,  # base64 {payload, signature, pubkey}
        "verified": pack_svc.verify_bundle(pack.signed_blob),
        "payload": pack_svc.decode_bundle(pack.signed_blob)["payload"],
    }
