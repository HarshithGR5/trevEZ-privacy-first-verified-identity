"""Small helpers: QR generation + deterministic mock DID / wallet derivation."""
from __future__ import annotations

import base64
import hashlib
import io
import json

import qrcode


def make_qr_data_uri(payload: dict | str) -> str:
    """Render a QR code as a base64 PNG data URI (renders anywhere)."""
    data = payload if isinstance(payload, str) else json.dumps(payload)
    img = qrcode.make(data)
    buf = io.BytesIO()
    img.save(buf, format="PNG")
    b64 = base64.b64encode(buf.getvalue()).decode()
    return f"data:image/png;base64,{b64}"


def derive_did(seed: str) -> str:
    """Mock DID from a seed (email/name). Production: iden3 / Privado ID."""
    h = hashlib.sha256(seed.encode()).hexdigest()[:40]
    return f"did:foreignagent:amoy:{h}"


def derive_wallet(seed: str) -> str:
    """Mock 0x address. Production: real EVM keypair in secure storage."""
    h = hashlib.sha256(("wallet:" + seed).encode()).hexdigest()[:40]
    return "0x" + h
