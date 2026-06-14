"""Request/response schemas (Pydantic v2)."""
from __future__ import annotations

from typing import Any, Optional

from pydantic import BaseModel, EmailStr, Field


# ── Auth ────────────────────────────────────────────────────────────────────
class RegisterIn(BaseModel):
    email: EmailStr
    password: str = Field(min_length=6)
    role: str = "traveler"
    display_name: Optional[str] = None
    city: Optional[str] = None
    wallet_address: Optional[str] = None


class LoginIn(BaseModel):
    email: EmailStr
    password: str


class TokenOut(BaseModel):
    access_token: str
    token_type: str = "bearer"
    role: str
    wallet_address: Optional[str] = None


class UserOut(BaseModel):
    id: int
    email: str
    role: str
    did: Optional[str] = None
    wallet_address: Optional[str] = None
    display_name: Optional[str] = None
    city: Optional[str] = None
    level: int


# ── KYC / credentials ───────────────────────────────────────────────────────
class KycVerifyIn(BaseModel):
    # In production this is a DigiLocker (API Setu) intake; mock for the MVP.
    full_name: str
    dob: str  # YYYY-MM-DD — used on-device only; never stored raw in prod
    document_type: str = "passport"
    document_last4: Optional[str] = None


class KycTokenOut(BaseModel):
    kyc_token: str
    did: str
    over18: bool
    is_verified: bool = True


class IssueCredentialIn(BaseModel):
    holder_did: str
    schema_id: str = "foreignagent:guest-eligibility:v1"
    claims: dict[str, Any] = Field(
        default_factory=lambda: {"isVerified": True, "over18": True}
    )


class CredentialOut(BaseModel):
    id: int
    holder_did: str
    schema_id: str
    status: str
    offer_qr: str  # base64 PNG data URI


# ── Verification ────────────────────────────────────────────────────────────
class VerifyRequestIn(BaseModel):
    vendor_id: Optional[int] = None
    required_claims: dict[str, bool] = Field(
        default_factory=lambda: {"isVerified": True, "over18": True}
    )


class VerifyRequestOut(BaseModel):
    session_id: str
    request_qr: str  # base64 PNG data URI
    query: dict[str, bool]


class VerifyCallbackIn(BaseModel):
    session_id: str
    holder_address: str
    proof: dict[str, Any]  # {a,b,c,publicSignals}
    offline: bool = False
    snapshot_ts: Optional[str] = None
    # consent-based selective disclosure — ONLY the 5 safe fields:
    # {name, date_of_birth, state, photo, document_status}
    shared_fields: Optional[dict[str, Any]] = None


# ── Device registration & KYC documents ─────────────────────────────────────
class DeviceRegisterIn(BaseModel):
    device_id: str
    label: Optional[str] = None


class DocumentIn(BaseModel):
    device_id: str
    doc_type: str  # aadhaar | passport | pan | driving_license
    name: Optional[str] = None
    dob: Optional[str] = None
    state: Optional[str] = None
    photo: Optional[str] = None  # base64 face crop
    document_status: str = "suspicious"
    face_status: Optional[str] = None
    doc_fingerprint: str  # hash of safe fields, to detect cross-device reuse


class DocumentOut(BaseModel):
    id: int
    doc_type: str
    name: Optional[str] = None
    dob: Optional[str] = None
    state: Optional[str] = None
    photo: Optional[str] = None
    document_status: str
    face_status: Optional[str] = None
    device_registered: bool = True
    warning: Optional[str] = None


class VerifyResultOut(BaseModel):
    session_id: str
    result: bool
    satisfied_claims: list[str]
    bytes_of_pii_received: int = 0
    reward_tx: Optional[str] = None
    message: str
    shared_fields: Optional[dict[str, Any]] = None  # the 5 safe fields, if shared


# ── Vendors ─────────────────────────────────────────────────────────────────
class VendorOnboardIn(BaseModel):
    name: str
    category: Optional[str] = None
    city: Optional[str] = None
    wallet_address: Optional[str] = None


class VendorOut(BaseModel):
    id: int
    name: str
    category: Optional[str] = None
    city: Optional[str] = None
    compliance_badge: bool
    wallet_address: Optional[str] = None


# ── Gamification ────────────────────────────────────────────────────────────
class BalanceOut(BaseModel):
    address: str
    trst: int


class BadgeOut(BaseModel):
    badge_type: str
    token_id: Optional[int] = None
    tx_hash: Optional[str] = None
    awarded_at: str


# ── Packs ───────────────────────────────────────────────────────────────────
class PackSummary(BaseModel):
    id: int
    name: str
    source: str
    city: Optional[str] = None
    country: Optional[str] = None
    version: int
