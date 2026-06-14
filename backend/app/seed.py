"""Seed demo data: signed packs, a couple of vendors, an issuer state root.

Idempotent — safe to run on every startup.
"""
from __future__ import annotations

from sqlmodel import Session, select

from app.database import engine
from app.models import IssuerState, Pack, Vendor
from app.services import packs as pack_svc
from app.util import derive_did, derive_wallet


def seed() -> None:
    with Session(engine) as session:
        # signed AI packs — REFRESH every startup so new/edited rules load
        # without wiping the rest of the DB (packs are reference data).
        for old in session.exec(select(Pack)).all():
            session.delete(old)
        session.commit()
        for p in pack_svc.SAMPLE_PACKS:
            signed = pack_svc.sign_pack(p)
            session.add(
                Pack(
                    name=p["name"],
                    source=p["source"],
                    city=p.get("city"),
                    country=p.get("country"),
                    signed_blob=signed,
                )
            )

        # demo vendors
        if not session.exec(select(Vendor)).first():
            demo = [
                ("Hotel Lumière", "hotel", "Paris"),
                ("Barcelona Rent-a-Car", "rental", "Barcelona"),
            ]
            for name, cat, city in demo:
                session.add(
                    Vendor(
                        name=name,
                        category=cat,
                        city=city,
                        did=derive_did("vendor:" + name),
                        wallet_address=derive_wallet("vendor:" + name),
                        compliance_badge=True,
                    )
                )

        # an issuer state root for offline snapshots
        if not session.exec(select(IssuerState)).first():
            session.add(IssuerState(root="0x" + "ab" * 32, tx_hash=None))

        session.commit()
