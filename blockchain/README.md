# ForeignAgent — Blockchain layer (Hardhat + Base Sepolia)

> **Live deployment (Base Sepolia, chainId 84532):**
> TrustToken `0x81B499a4F18D2897F44A83E8018a98c1afBC2f1B` ·
> Rewards `0x76A913d0726fa0701cf72E933a7A37Fd038998b8` ·
> Badges `0x8331547ec57f73D47030A6481d4Fd7523a5b02F6` ·
> Verifier `0x97bC336E542849482A4970c608F6b720A0Ac724c` —
> explore on [sepolia.basescan.org](https://sepolia.basescan.org).

The on-chain "wall of security": **no personal data ever** — only token balances,
soulbound badges, and a ZK proof verifier.

| Contract | Purpose |
|---|---|
| `TrustToken.sol` | ERC-20 **TRST**. Mintable only via `MINTER_ROLE` (held by `Rewards`). |
| `Rewards.sol` | Mints TRST on proof-gated actions. `BACKEND_ROLE`-only `reward()`, per-(user,action) cooldown + nonce, emits `Rewarded`. |
| `Badges.sol` | Soulbound (non-transferable) ERC-721 achievements. Backend-only mint. |
| `MockVerifier.sol` | Deployable Groth16 stand-in (same interface, checks `over18==1`). |
| `Verifier.sol` | The **real** snarkjs verifier — generated from `circuits/over18.circom`. |

Backend method ↔ contract mapping (already wired in `backend/app/services/chain.py`):
`mint_reward → Rewards.reward(address,string)` · `mint_badge → Badges.mint(address,string)`
· `verify_groth16 → Verifier.verifyProof(a,b,c,signals)` · `balance_of → TrustToken.balanceOf`.

## Verified working
- `npm test` → 7/7 contract tests pass (reward, cooldown, role-gating, soulbound, verify).
- Backend live path tested against a local node (`backend/live_chain_test.py`):
  real on-chain TRST mint (0→10) + badge mint + proof verify. ✅

## Quick start

```bash
cd blockchain
npm install
cp .env.example .env          # (copy on Windows)
npm run compile
npm test
```

## Dry-run on a local node (no testnet needed)

```bash
npx hardhat node                                   # terminal 1
npm run deploy:local                               # terminal 2  (or: --network localhost)
```
This exports ABIs to `../backend/app/abi/` and prints the `.env` block.

## Deploy to Base Sepolia

1. **Fund a wallet** — create an EVM wallet, get Base Sepolia ETH from a faucet:
   [Alchemy](https://www.alchemy.com/faucets/base-sepolia) ·
   [Coinbase / thirdweb](https://thirdweb.com/base-sepolia-testnet) ·
   bridge Sepolia ETH at [superbridge.app](https://superbridge.app/base-sepolia).
2. Put its key in `blockchain/.env` as `DEPLOYER_PRIVATE_KEY` (and a
   `BASE_SEPOLIA_RPC_URL` — the public `https://sepolia.base.org` works).
3. Deploy:
   ```bash
   npm run deploy:baseSepolia
   ```
4. Copy the printed block into `backend/.env` (set `BACKEND_WALLET_PRIVATE_KEY`
   to the **same deployer key** — it holds `BACKEND_ROLE`), then restart the
   backend. It's now live: `/verify/callback` verifies on-chain and mints real TRST.
5. Sanity-check: `npm run mint-test:baseSepolia`.

> Switching to a different EVM testnet is config-only: edit the `baseSepolia`
> network in `hardhat.config.js` + the backend's `RPC_URL`/`CHAIN_ID`. No code.

## Real ZK (swap out MockVerifier)

```bash
npm run zk:setup              # needs the circom compiler — see circuits/README.md
npm run deploy:baseSepolia    # now deploys the real Groth16 Verifier.sol
```
The backend and mobile app **do not change** — only `VERIFIER_ADDRESS`. The
generated `over18.wasm` + `over18_final.zkey` ship to the phone for on-device
proof generation.

## Go-live checklist for the backend
```
CHAIN_MODE=live
ZK_MODE=live
RPC_URL=https://sepolia.base.org   BACKEND_WALLET_PRIVATE_KEY=...
CHAIN_ID=84532
TRUST_TOKEN_ADDRESS=...     REWARDS_ADDRESS=...
BADGES_ADDRESS=...          VERIFIER_ADDRESS=...
```
