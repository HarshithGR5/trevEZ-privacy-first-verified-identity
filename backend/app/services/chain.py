"""Blockchain abstraction (Polygon Amoy via web3.py).

In MOCK mode every call returns deterministic fake data so the whole API works
without a deployed contract. To go LIVE: set CHAIN_MODE=live, fill the RPC +
contract addresses + backend wallet key in .env, and drop the ABIs into
`app/abi/`. The method signatures below already match the plan's contracts.
"""
from __future__ import annotations

import hashlib
import json
import os
import threading
from pathlib import Path
from typing import Any, Optional

from app.config import settings

ABI_DIR = Path(__file__).resolve().parent.parent / "abi"


def _fake_tx_hash(*parts: Any) -> str:
    raw = "|".join(str(p) for p in parts)
    return "0x" + hashlib.sha256(raw.encode()).hexdigest()


class ChainService:
    """Single entry point for all on-chain reads/writes."""

    def __init__(self) -> None:
        self.live = settings.chain_live
        self.w3 = None
        self.contracts: dict[str, Any] = {}
        self.account = None
        self._nonce_lock = threading.Lock()
        self._next_nonce: Optional[int] = None
        if self.live:
            self._connect_live()

    # ── live wiring ────────────────────────────────────────────────────────
    def _connect_live(self) -> None:
        from web3 import Web3  # imported lazily so mock mode needs no web3

        self.w3 = Web3(Web3.HTTPProvider(settings.rpc_url))
        # Proof-of-Authority chains (Polygon Amoy 80002, BSC 56/97) have longer
        # block extraData than web3 expects → inject the POA middleware for them.
        # Ethereum Sepolia (11155111) is PoS and needs no such shim.
        POA_CHAIN_IDS = {80002, 137, 56, 97}
        if settings.chain_id in POA_CHAIN_IDS:
            try:
                from web3.middleware import ExtraDataToPOAMiddleware

                self.w3.middleware_onion.inject(ExtraDataToPOAMiddleware, layer=0)
            except ImportError:  # older web3 naming
                from web3.middleware import geth_poa_middleware

                self.w3.middleware_onion.inject(geth_poa_middleware, layer=0)
        if settings.backend_wallet_private_key:
            self.account = self.w3.eth.account.from_key(
                settings.backend_wallet_private_key
            )
        self._load("TrustToken", settings.trust_token_address)
        self._load("Rewards", settings.rewards_address)
        self._load("Badges", settings.badges_address)
        self._load("Verifier", settings.verifier_address)

    def _load(self, name: str, address: str) -> None:
        abi_path = ABI_DIR / f"{name}.json"
        if not address or not abi_path.exists():
            return
        abi = json.loads(abi_path.read_text())
        self.contracts[name] = self.w3.eth.contract(
            address=self.w3.to_checksum_address(address), abi=abi
        )

    def _build_and_send(self, fn, nonce: int):
        tx = fn.build_transaction(
            {
                "from": self.account.address,
                "nonce": nonce,
                "chainId": settings.chain_id,
            }
        )
        signed = self.account.sign_transaction(tx)
        return self.w3.eth.send_raw_transaction(signed.raw_transaction)

    def _send(self, fn) -> str:
        """Serialized, nonce-managed send for a single backend wallet.

        Public testnet RPCs report a stale `latest` nonce right after a tx is
        mined, so back-to-back sends collide ("nonce too low"). We track the
        nonce locally (seeded from `pending`), increment per send, and resync +
        retry once on any RPC rejection.
        """
        with self._nonce_lock:
            chain_nonce = self.w3.eth.get_transaction_count(
                self.account.address, "pending"
            )
            if self._next_nonce is None or chain_nonce > self._next_nonce:
                self._next_nonce = chain_nonce
            nonce = self._next_nonce
            try:
                tx_hash = self._build_and_send(fn, nonce)
            except Exception:
                # resync from the chain and retry once
                nonce = self.w3.eth.get_transaction_count(
                    self.account.address, "pending"
                )
                tx_hash = self._build_and_send(fn, nonce)
            self._next_nonce = nonce + 1
        self.w3.eth.wait_for_transaction_receipt(tx_hash)
        return tx_hash.hex()

    # ── public API (identical shape in mock + live) ─────────────────────────
    def verify_groth16(
        self, a: list, b: list, c: list, public_signals: list
    ) -> bool:
        """Calls Verifier.verifyProof (view). Mock: structural sanity check."""
        if self.live and "Verifier" in self.contracts:
            return bool(
                self.contracts["Verifier"].functions.verifyProof(
                    a, b, c, public_signals
                ).call()
            )
        return bool(a and b and c and public_signals)

    def mint_reward(self, address: str, action: str, amount: int) -> str:
        """Rewards.reward(address, action) → mints TRST. Returns tx hash."""
        if self.live and "Rewards" in self.contracts:
            fn = self.contracts["Rewards"].functions.reward(
                self.w3.to_checksum_address(address), action
            )
            return self._send(fn)
        return _fake_tx_hash("reward", address, action, amount)

    def mint_badge(self, address: str, badge_type: str) -> tuple[str, int]:
        """Badges.mint(address, badgeType) → soulbound ERC-721."""
        if self.live and "Badges" in self.contracts:
            fn = self.contracts["Badges"].functions.mint(
                self.w3.to_checksum_address(address), badge_type
            )
            tx = self._send(fn)
            return tx, 0  # token_id read from event in production
        token_id = int(_fake_tx_hash(address, badge_type)[2:10], 16)
        return _fake_tx_hash("badge", address, badge_type), token_id

    def balance_of(self, address: str) -> int:
        if self.live and "TrustToken" in self.contracts:
            raw = self.contracts["TrustToken"].functions.balanceOf(
                self.w3.to_checksum_address(address)
            ).call()
            return int(raw // (10 ** 18))
        return -1  # signal: caller should fall back to the DB ledger


chain = ChainService()
