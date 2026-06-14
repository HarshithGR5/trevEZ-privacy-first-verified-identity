"""Credential issuance / revocation / status."""
from __future__ import annotations

import json

from fastapi import APIRouter, Depends, HTTPException
from sqlmodel import Session, select

from app.database import get_session
from app.models import Credential, utcnow
from app.schemas import CredentialOut, IssueCredentialIn
from app.util import make_qr_data_uri

router = APIRouter(prefix="/credentials", tags=["credentials"])


@router.post("/issue", response_model=CredentialOut)
def issue(body: IssueCredentialIn, session: Session = Depends(get_session)):
    cred = Credential(
        holder_did=body.holder_did,
        schema_id=body.schema_id,
        claim_json=json.dumps(body.claims),
    )
    session.add(cred)
    session.commit()
    session.refresh(cred)
    offer = make_qr_data_uri(
        {
            "type": "credential-offer",
            "credential_id": cred.id,
            "schema_id": cred.schema_id,
            "holder_did": cred.holder_did,
        }
    )
    return CredentialOut(
        id=cred.id,
        holder_did=cred.holder_did,
        schema_id=cred.schema_id,
        status=cred.status,
        offer_qr=offer,
    )


@router.post("/{cred_id}/revoke")
def revoke(cred_id: int, session: Session = Depends(get_session)):
    cred = session.get(Credential, cred_id)
    if not cred:
        raise HTTPException(404, "Credential not found")
    cred.status = "revoked"
    cred.revoked_at = utcnow()
    session.add(cred)
    session.commit()
    return {"id": cred_id, "status": "revoked"}


@router.get("/{cred_id}/status")
def status(cred_id: int, session: Session = Depends(get_session)):
    cred = session.get(Credential, cred_id)
    if not cred:
        raise HTTPException(404, "Credential not found")
    return {
        "id": cred.id,
        "status": cred.status,
        "schema_id": cred.schema_id,
        "revocation_nonce": cred.revocation_nonce,
    }
