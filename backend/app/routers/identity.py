"""Device registration + KYC document storage (selective-disclosure model).

Privacy rules enforced here:
  • We store ONLY the safe fields (name, dob, state, photo, status) — the app
    parses Aadhaar/PAN/passport numbers + address on-device and discards them.
  • One document ↔ one registered device: if the same document fingerprint
    appears from a different device, we warn (anti-sharing / anti-fraud).
"""
from __future__ import annotations

from fastapi import APIRouter, Depends
from sqlmodel import Session, select

from app.auth import get_current_user
from app.database import get_session
from app.models import Device, IdentityDocument, User
from app.schemas import DeviceRegisterIn, DocumentIn, DocumentOut

router = APIRouter(tags=["identity"])


@router.post("/device/register")
def register_device(
    body: DeviceRegisterIn,
    session: Session = Depends(get_session),
    user: User = Depends(get_current_user),
):
    existing = session.exec(
        select(Device).where(
            Device.user_id == user.id, Device.device_id == body.device_id
        )
    ).first()
    if not existing:
        session.add(
            Device(device_id=body.device_id, user_id=user.id, label=body.label)
        )
        session.commit()
    return {"registered": True, "device_id": body.device_id}


@router.post("/kyc/document", response_model=DocumentOut)
def submit_document(
    body: DocumentIn,
    session: Session = Depends(get_session),
    user: User = Depends(get_current_user),
):
    warning = None

    # one-doc-per-device rule: same fingerprint already bound to another device?
    clash = session.exec(
        select(IdentityDocument).where(
            IdentityDocument.doc_fingerprint == body.doc_fingerprint,
            IdentityDocument.device_id != body.device_id,
        )
    ).first()
    if clash:
        warning = (
            "This document is already associated with another registered device."
        )

    # ensure the device is registered to this user
    dev = session.exec(
        select(Device).where(
            Device.user_id == user.id, Device.device_id == body.device_id
        )
    ).first()
    if not dev:
        session.add(Device(device_id=body.device_id, user_id=user.id))
        session.commit()

    # upsert this user's identity document
    doc = session.exec(
        select(IdentityDocument).where(IdentityDocument.user_id == user.id)
    ).first()
    if doc is None:
        doc = IdentityDocument(user_id=user.id, device_id=body.device_id,
                               doc_type=body.doc_type, doc_fingerprint=body.doc_fingerprint)
    doc.device_id = body.device_id
    doc.doc_type = body.doc_type
    doc.name = body.name
    doc.dob = body.dob
    doc.state = body.state
    doc.photo = body.photo
    doc.document_status = body.document_status
    doc.face_status = body.face_status
    doc.doc_fingerprint = body.doc_fingerprint
    session.add(doc)
    session.commit()
    session.refresh(doc)

    return DocumentOut(
        id=doc.id,
        doc_type=doc.doc_type,
        name=doc.name,
        dob=doc.dob,
        state=doc.state,
        photo=doc.photo,
        document_status=doc.document_status,
        face_status=doc.face_status,
        device_registered=True,
        warning=warning,
    )


@router.get("/kyc/document/me", response_model=DocumentOut)
def my_document(
    session: Session = Depends(get_session),
    user: User = Depends(get_current_user),
):
    doc = session.exec(
        select(IdentityDocument).where(IdentityDocument.user_id == user.id)
    ).first()
    if not doc:
        # 200 with empty-ish payload keeps the mobile flow simple
        return DocumentOut(
            id=0, doc_type="", document_status="none", device_registered=False
        )
    return DocumentOut(
        id=doc.id,
        doc_type=doc.doc_type,
        name=doc.name,
        dob=doc.dob,
        state=doc.state,
        photo=doc.photo,
        document_status=doc.document_status,
        face_status=doc.face_status,
        device_registered=True,
    )
