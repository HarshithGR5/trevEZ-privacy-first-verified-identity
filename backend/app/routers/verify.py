"""Verification flow — the core "0 bytes shared" loop.

  POST /verify/request   vendor builds a proof request → QR + session_id
  POST /verify/callback  holder posts the on-device proof → verify → reward
  GET  /verify/{session} vendor UI polls the result
"""
from __future__ import annotations

import json
import uuid

from fastapi import APIRouter, Depends, HTTPException
from sqlmodel import Session, select

from app.database import get_session
from app.models import ProofRequest, Vendor, Verification, utcnow
from app.schemas import (
    VerifyCallbackIn,
    VerifyRequestIn,
    VerifyRequestOut,
    VerifyResultOut,
)
from app.services import rewards as reward_svc
from app.services.zk import satisfies_request, verify_proof
from app.util import make_qr_data_uri

router = APIRouter(prefix="/verify", tags=["verify"])


@router.post("/request", response_model=VerifyRequestOut)
def create_request(body: VerifyRequestIn, session: Session = Depends(get_session)):
    session_id = uuid.uuid4().hex
    pr = ProofRequest(
        session_id=session_id,
        vendor_id=body.vendor_id,
        query_json=json.dumps(body.required_claims),
    )
    session.add(pr)
    session.commit()
    qr = make_qr_data_uri(
        {
            "type": "proof-request",
            "session_id": session_id,
            "required_claims": body.required_claims,
        }
    )
    return VerifyRequestOut(
        session_id=session_id, request_qr=qr, query=body.required_claims
    )


@router.post("/callback", response_model=VerifyResultOut)
def callback(body: VerifyCallbackIn, session: Session = Depends(get_session)):
    pr = session.exec(
        select(ProofRequest).where(ProofRequest.session_id == body.session_id)
    ).first()
    if not pr:
        raise HTTPException(404, "Unknown session_id")

    required = json.loads(pr.query_json)
    proof_result = verify_proof(body.proof)
    ok = proof_result.valid and satisfies_request(
        proof_result.satisfied_claims, required
    )

    snapshot_ts = None
    if body.snapshot_ts:
        try:
            from datetime import datetime

            snapshot_ts = datetime.fromisoformat(body.snapshot_ts)
        except ValueError:
            snapshot_ts = None

    # consent-based selective disclosure: keep ONLY the 5 safe fields, never
    # any sensitive numbers / address even if the client sent extras.
    shared = None
    if ok and body.shared_fields:
        sf = body.shared_fields
        shared = {
            "name": sf.get("name"),
            "date_of_birth": sf.get("date_of_birth") or sf.get("dob"),
            "state": sf.get("state"),
            "photo": sf.get("photo"),
            "document_status": sf.get("document_status"),
        }

    verification = Verification(
        session_id=body.session_id,
        holder_address=body.holder_address,
        result=ok,
        satisfied_claims=json.dumps(proof_result.satisfied_claims),
        shared_fields=json.dumps(shared) if shared else None,
        offline=body.offline,
        snapshot_ts=snapshot_ts,
    )
    session.add(verification)
    pr.status = "verified" if ok else "failed"
    session.add(pr)
    session.commit()

    reward_tx = None
    message = "Verification failed — proof did not satisfy the request."
    if ok:
        city = None
        vendor = session.get(Vendor, pr.vendor_id) if pr.vendor_id else None
        if vendor:
            city = vendor.city
        try:
            r = reward_svc.award(
                session, body.holder_address, "verification", "traveler", city
            )
            reward_tx = r.tx_hash
        except reward_svc.RewardError:
            pass  # cooldown — still a valid verification
        # reward the vendor for accepting ZK instead of raw ID
        if vendor and vendor.wallet_address:
            try:
                reward_svc.award(
                    session,
                    vendor.wallet_address,
                    "vendor_accept_zk",
                    "vendor",
                    vendor.city,
                )
            except reward_svc.RewardError:
                pass
        suffix = " (offline)" if body.offline else ""
        if shared:
            message = f"✅ Identity verified — only the safe fields were shared{suffix}."
        else:
            message = f"✅ Verified — 0 bytes of personal data shared{suffix}."

    return VerifyResultOut(
        session_id=body.session_id,
        result=ok,
        satisfied_claims=proof_result.satisfied_claims,
        reward_tx=reward_tx,
        message=message,
        shared_fields=shared,
    )


@router.get("/{session_id}", response_model=VerifyResultOut)
def poll(session_id: str, session: Session = Depends(get_session)):
    pr = session.exec(
        select(ProofRequest).where(ProofRequest.session_id == session_id)
    ).first()
    if not pr:
        raise HTTPException(404, "Unknown session_id")
    v = session.exec(
        select(Verification)
        .where(Verification.session_id == session_id)
        .order_by(Verification.verified_at.desc())
    ).first()
    if not v:
        return VerifyResultOut(
            session_id=session_id,
            result=False,
            satisfied_claims=[],
            message=f"Pending — status: {pr.status}",
        )
    shared = json.loads(v.shared_fields) if v.shared_fields else None
    return VerifyResultOut(
        session_id=session_id,
        result=v.result,
        satisfied_claims=json.loads(v.satisfied_claims),
        message=("✅ Identity verified." if shared else "✅ Verified — 0 bytes shared.")
        if v.result
        else "Verification failed.",
        shared_fields=shared,
    )
