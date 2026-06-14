"""Exercise the backend's ChainService in LIVE mode against a local Hardhat node.

Run the node + deploy first (see blockchain/), then:
  .venv\\Scripts\\python.exe live_chain_test.py
Sets env BEFORE importing app config so the chain singleton boots live.
"""
import json
import os
from pathlib import Path

dep = json.loads(
    (Path(__file__).resolve().parent.parent / "blockchain" / "deployments" / "localhost.json").read_text()
)
c = dep["contracts"]

os.environ.update(
    CHAIN_MODE="live",
    ZK_MODE="live",
    RPC_URL="http://127.0.0.1:8545",
    CHAIN_ID=str(dep["chainId"]),
    # well-known Hardhat account #0 (deployer = backend minter)
    BACKEND_WALLET_PRIVATE_KEY="0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80",
    TRUST_TOKEN_ADDRESS=c["TrustToken"],
    REWARDS_ADDRESS=c["Rewards"],
    BADGES_ADDRESS=c["Badges"],
    VERIFIER_ADDRESS=c["Verifier"],
)

from app.services.chain import chain  # noqa: E402

USER = "0x70997970C51812dc3A010C7d01b50e0d17dc79C8"  # Hardhat account #1

print("chain.live =", chain.live)
assert chain.live, "ChainService did not boot in live mode"

ok = chain.verify_groth16([1, 2], [[3, 4], [5, 6]], [7, 8], [1])
print("verify_groth16 (over18=1) ->", ok)
assert ok is True
bad = chain.verify_groth16([1, 2], [[3, 4], [5, 6]], [7, 8], [0])
print("verify_groth16 (over18=0) ->", bad)
assert bad is False

before = chain.balance_of(USER)
tx = chain.mint_reward(USER, "verification", 10)
after = chain.balance_of(USER)
print(f"mint_reward tx = {tx}")
print(f"TRST balance {before} -> {after}")
assert after == before + 10

txb, token_id = chain.mint_badge(USER, "Privacy Pioneer")
print(f"mint_badge tx = {txb}  token_id = {token_id}")

print("\nLIVE CHAIN TEST PASSED — backend minted real on-chain TRST + badge.")
