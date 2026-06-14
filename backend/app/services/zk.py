"""Zero-knowledge proof verification (Path B: Groth16 via snarkjs Verifier.sol).

MOCK mode accepts a structurally-valid proof envelope and reads the disclosed
claims from `public_signals` — enough to demo the full "0 bytes shared" flow.
LIVE mode hands the proof to ChainService.verify_groth16 (on-chain view call)
or, if ZK_WORKER_URL is set, posts it to the Node zk-worker.
"""
from __future__ import annotations

from typing import Any

import httpx

from app.config import settings
from app.services.chain import chain


class ProofResult:
    def __init__(self, valid: bool, satisfied_claims: list[str]):
        self.valid = valid
        self.satisfied_claims = satisfied_claims


def _claims_from_signals(public_signals: dict | list | None) -> list[str]:
    """Public signals carry the boolean claim outputs (true facts only)."""
    if isinstance(public_signals, dict):
        return [k for k, v in public_signals.items() if v in (True, 1, "1", "true")]
    return []


def _to_int(x) -> int:
    """Coerce a proof element (bool / int / decimal-str / 0x-hex-str) to int."""
    if isinstance(x, bool):
        return 1 if x else 0
    if isinstance(x, int):
        return x
    if isinstance(x, str):
        return int(x, 16) if x.lower().startswith("0x") else int(x)
    return int(x)


def _pair(arr) -> list[int]:
    arr = list(arr or [0, 0])
    return [_to_int(arr[0]), _to_int(arr[1])]


def _pair_of_pairs(arr) -> list[list[int]]:
    arr = list(arr or [[0, 0], [0, 0]])
    return [[_to_int(arr[0][0]), _to_int(arr[0][1])],
            [_to_int(arr[1][0]), _to_int(arr[1][1])]]


def _over18_signal(public_signals) -> int:
    """The over18 circuit exposes ONE public signal. Extract it as 0/1."""
    if isinstance(public_signals, dict):
        return 1 if public_signals.get("over18") in (True, 1, "1", "true") else 0
    if public_signals:
        return _to_int(public_signals[0])
    return 0


def verify_proof(proof: dict[str, Any]) -> ProofResult:
    """proof = {a, b, c, publicSignals: {claim: bool}}"""
    public_signals = proof.get("publicSignals") or proof.get("public_signals") or {}
    satisfied = _claims_from_signals(public_signals)

    if settings.zk_mode == "live" and settings.zk_worker_url:
        try:
            r = httpx.post(
                f"{settings.zk_worker_url.rstrip('/')}/verify",
                json=proof,
                timeout=15,
            )
            r.raise_for_status()
            data = r.json()
            return ProofResult(bool(data.get("valid")), satisfied)
        except Exception:
            return ProofResult(False, [])

    if settings.zk_mode == "live":
        # On-chain Groth16 verify needs integer arrays matching the circuit:
        # verifyProof(uint256[2] a, uint256[2][2] b, uint256[2] c, uint256[1] signals).
        # The over18 circuit exposes a single public signal.
        try:
            ok = chain.verify_groth16(
                _pair(proof.get("a")),
                _pair_of_pairs(proof.get("b")),
                _pair(proof.get("c")),
                [_over18_signal(public_signals)],
            )
        except Exception:
            ok = False
        return ProofResult(ok, satisfied if ok else [])

    # MOCK: a well-formed envelope with at least one disclosed claim passes.
    structurally_ok = all(k in proof for k in ("a", "b", "c")) and bool(satisfied)
    return ProofResult(structurally_ok, satisfied)


def satisfies_request(satisfied_claims: list[str], required: dict) -> bool:
    """Every claim the vendor required must be present & true in the proof."""
    needed = [k for k, v in required.items() if v]
    return all(claim in satisfied_claims for claim in needed)
