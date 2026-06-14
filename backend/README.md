# ForeignAgent — Backend (FastAPI)

The hub of the ForeignAgent network: privacy-preserving ZK verification, a
two-sided TRST token economy, signed AI grounding packs, and offline snapshots.

**It boots with zero external dependencies** (SQLite + mock chain/ZK), so you
can demo the full flow immediately, then flip to live blockchain + Groth16 with
a few env vars — no code changes.

## Quick start

```bash
cd backend
python -m venv .venv
# Windows PowerShell:
.venv\Scripts\Activate.ps1
# macOS/Linux:
# source .venv/bin/activate

pip install -r requirements.txt
copy .env.example .env        # (cp on macOS/Linux)
python run.py                 # → http://localhost:8000/docs
```

Open **http://localhost:8000/docs** for interactive Swagger UI, or import
`../ForeignAgent.postman_collection.json` into Postman.

## The demo loop (matches the 90s pitch)

1. `POST /auth/register` a traveler and a vendor (or use seeded vendors).
2. `POST /kyc/verify` → KYC token + DID (raw PII never stored).
3. `POST /credentials/issue` → credential-offer QR.
4. `POST /verify/request` (vendor) → proof-request QR + `session_id`.
5. `POST /verify/callback` (holder posts on-device proof) → **✅ verified,
   0 bytes shared**, TRST minted to user **and** vendor.
6. `GET /rewards/balance/{address}`, `GET /leaderboard`, `GET /badges/{address}`
   → balances tick up, badge unlocks.
7. `POST /offline/snapshot` then `GET /offline/latest` → signed offline state.
8. `GET /packs` / `GET /packs/{id}` → signed "AI with receipts" grounding data.

## Modes

| Concern | Mock (default) | Live |
|---|---|---|
| Chain | deterministic fake tx hashes, DB token ledger | web3.py → Base Sepolia contracts |
| ZK | accepts well-formed proof envelope | on-chain `verifyProof` or Node zk-worker |
| DB | SQLite file | Postgres (`DATABASE_URL=postgresql+...`) |

To go live: deploy contracts (see repo `blockchain/` once added), put ABIs in
`app/abi/`, set `CHAIN_MODE=live` + addresses + `BACKEND_WALLET_PRIVATE_KEY`,
and set `ZK_MODE=live`.

## Project layout

```
app/
  main.py            app wiring + lifespan (init_db + seed)
  config.py          env-driven settings (mock/live switches)
  database.py        SQLModel engine/session
  models.py          tables (mirrors the plan's data model)
  schemas.py         request/response models
  auth.py            JWT + password hashing
  util.py            QR + mock DID/wallet
  seed.py            demo packs/vendors/issuer-state
  services/          chain · zk · rewards · packs · leaderboard
  routers/           auth · kyc · credentials · verify · vendors ·
                     gamification · packs · offline
  abi/               drop contract ABIs here for live mode
```

## Adding features later

The app is intentionally modular — to add a feature:
1. add a table to `models.py` (and a migration if on Postgres),
2. add a service in `services/` (with a mock + live path),
3. add a router in `routers/` and register it in `main.py`'s loop.

Nothing else needs to change.
