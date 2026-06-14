"""KYC intake (mock DigiLocker / API Setu) → issues a KYC token + DID.

In production the raw document is read ON-DEVICE via ML Kit OCR and only the
derived booleans (over18, isVerified) ever reach the issuer. Here we mock that
boundary: we accept the fields, compute the booleans, and discard the raw PII.
"""
from __future__ import annotations

from datetime import date

from fastapi import APIRouter
from jose import jwt

from app.config import settings
from app.schemas import KycTokenOut, KycVerifyIn
from app.util import derive_did

router = APIRouter(prefix="/kyc", tags=["kyc"])


def _is_over_18(dob: str) -> bool:
    try:
        y, m, d = (int(x) for x in dob.split("-"))
        born = date(y, m, d)
        today = date.today()
        age = today.year - born.year - ((today.month, today.day) < (born.month, born.day))
        return age >= 18
    except Exception:
        return False


@router.post("/verify", response_model=KycTokenOut)
def kyc_verify(body: KycVerifyIn):
    over18 = _is_over_18(body.dob)
    did = derive_did(body.full_name + (body.document_last4 or ""))
    # Note: body.dob / full_name are NOT persisted — only the derived claims.
    kyc_token = jwt.encode(
        {"did": did, "over18": over18, "isVerified": True},
        settings.secret_key,
        algorithm=settings.algorithm,
    )
    return KycTokenOut(kyc_token=kyc_token, did=did, over18=over18)
