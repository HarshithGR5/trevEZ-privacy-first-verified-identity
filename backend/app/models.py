"""Database models (SQLModel) — mirrors the Postgres data model in the plan.

Designed to be extended: new feature tables drop in here without touching the
rest of the app. JSON-ish blobs are stored as TEXT (sqlite-friendly) and
serialized in the service layer.
"""
from __future__ import annotations

from datetime import datetime, timezone
from typing import Optional

from sqlmodel import Field, SQLModel


def utcnow() -> datetime:
    return datetime.now(timezone.utc)


class User(SQLModel, table=True):
    __tablename__ = "users"
    id: Optional[int] = Field(default=None, primary_key=True)
    email: str = Field(index=True, unique=True)
    hashed_password: str
    did: Optional[str] = Field(default=None, index=True)
    wallet_address: Optional[str] = Field(default=None, index=True)
    role: str = Field(default="traveler")  # traveler | vendor | admin
    display_name: Optional[str] = None
    city: Optional[str] = Field(default=None, index=True)
    level: int = Field(default=1)
    created_at: datetime = Field(default_factory=utcnow)


class Vendor(SQLModel, table=True):
    __tablename__ = "vendors"
    id: Optional[int] = Field(default=None, primary_key=True)
    did: Optional[str] = Field(default=None, index=True)
    wallet_address: Optional[str] = Field(default=None, index=True)
    name: str
    category: Optional[str] = None  # hotel | telecom | rental | border
    city: Optional[str] = Field(default=None, index=True)
    compliance_badge: bool = Field(default=False)
    owner_user_id: Optional[int] = Field(default=None, foreign_key="users.id")
    created_at: datetime = Field(default_factory=utcnow)


class Credential(SQLModel, table=True):
    __tablename__ = "credentials"
    id: Optional[int] = Field(default=None, primary_key=True)
    holder_did: str = Field(index=True)
    schema_id: str
    claim_json: str  # serialized claims (NEVER raw PII in prod)
    revocation_nonce: int = Field(default=0)
    status: str = Field(default="active")  # active | revoked
    issued_at: datetime = Field(default_factory=utcnow)
    revoked_at: Optional[datetime] = None


class IssuerState(SQLModel, table=True):
    __tablename__ = "issuer_state"
    id: Optional[int] = Field(default=None, primary_key=True)
    root: str
    tx_hash: Optional[str] = None
    published_at: datetime = Field(default_factory=utcnow)


class ProofRequest(SQLModel, table=True):
    __tablename__ = "proof_requests"
    id: Optional[int] = Field(default=None, primary_key=True)
    session_id: str = Field(index=True, unique=True)
    vendor_id: Optional[int] = Field(default=None, foreign_key="vendors.id")
    query_json: str  # required claims, e.g. {"isVerified":true,"over18":true}
    status: str = Field(default="pending")  # pending | verified | failed | expired
    created_at: datetime = Field(default_factory=utcnow)


class Verification(SQLModel, table=True):
    __tablename__ = "verifications"
    id: Optional[int] = Field(default=None, primary_key=True)
    session_id: str = Field(index=True)
    holder_address: Optional[str] = None
    result: bool = Field(default=False)
    satisfied_claims: str = Field(default="[]")
    shared_fields: Optional[str] = None  # JSON: only the 5 safe fields (consent)
    offline: bool = Field(default=False)
    snapshot_ts: Optional[datetime] = None
    verified_at: datetime = Field(default_factory=utcnow)


class Device(SQLModel, table=True):
    __tablename__ = "devices"
    id: Optional[int] = Field(default=None, primary_key=True)
    device_id: str = Field(index=True)
    user_id: int = Field(foreign_key="users.id", index=True)
    label: Optional[str] = None
    created_at: datetime = Field(default_factory=utcnow)


class IdentityDocument(SQLModel, table=True):
    """Stores ONLY the safe extracted fields — never Aadhaar/PAN/passport
    numbers or address (those are parsed on-device and discarded)."""
    __tablename__ = "identity_documents"
    id: Optional[int] = Field(default=None, primary_key=True)
    user_id: int = Field(foreign_key="users.id", index=True)
    device_id: str = Field(index=True)
    doc_type: str  # aadhaar | passport | pan | driving_license
    name: Optional[str] = None
    dob: Optional[str] = None
    state: Optional[str] = None
    photo: Optional[str] = None  # base64 face crop
    document_status: str = Field(default="suspicious")  # likely_valid | suspicious
    face_status: Optional[str] = None  # verified | possible_mismatch
    doc_fingerprint: str = Field(index=True)  # hash to detect cross-device reuse
    created_at: datetime = Field(default_factory=utcnow)


class Reward(SQLModel, table=True):
    __tablename__ = "rewards"
    id: Optional[int] = Field(default=None, primary_key=True)
    address: str = Field(index=True)
    action: str
    amount: int = Field(default=0)
    tx_hash: Optional[str] = None
    role: str = Field(default="traveler")
    city: Optional[str] = Field(default=None, index=True)
    awarded_at: datetime = Field(default_factory=utcnow)


class Badge(SQLModel, table=True):
    __tablename__ = "badges"
    id: Optional[int] = Field(default=None, primary_key=True)
    address: str = Field(index=True)
    badge_type: str
    token_id: Optional[int] = None
    tx_hash: Optional[str] = None
    awarded_at: datetime = Field(default_factory=utcnow)


class Pack(SQLModel, table=True):
    __tablename__ = "packs"
    id: Optional[int] = Field(default=None, primary_key=True)
    name: str
    source: str
    city: Optional[str] = Field(default=None, index=True)
    country: Optional[str] = Field(default=None, index=True)
    signed_blob: str  # base64 payload+signature bundle
    version: int = Field(default=1)
    created_at: datetime = Field(default_factory=utcnow)


class OfflineSnapshot(SQLModel, table=True):
    __tablename__ = "offline_snapshots"
    id: Optional[int] = Field(default=None, primary_key=True)
    state_root: str
    revocation_root: str
    signature: str
    captured_at: datetime = Field(default_factory=utcnow)
