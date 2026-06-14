# trevEZ — Verified Identity, Your Way

> **Prove you're eligible — or share only what's safe — without surrendering your whole ID.**
> Privacy-first identity with on-device AI, on-chain rewards, and offline verification.
> _Built for the iQOO Hackathon 2026._

trevEZ is a privacy-preserving identity layer for travellers (and the everyday
Indian user). Instead of photocopying your Aadhaar / passport at every desk, you
either **prove a fact with zero-knowledge** ("over 18 · verified guest" → *0 bytes
shared*) or **consent to share only the minimal safe fields** — never the sensitive
numbers. Both the traveller *and* the vendor earn tokens for choosing the
privacy-safe path.

📄 Full pitch: [`PITCH.md`](PITCH.md)

---

## ✨ What it does

- **Two disclosure modes** — Zero-knowledge eligibility (*0 bytes*) **or** consent-based
  selective disclosure (only `name, dob, state, photo, document_status` — never
  Aadhaar/PAN/passport #, address, or device ID).
- **On-device KYC** — document OCR, live face match, and an authenticity heuristic;
  the raw document never leaves the phone.
- **Device binding** — one document ↔ one registered device (anti-fraud), not IMEI.
- **Two-sided token economy** — real **TRST** (ERC-20) + soulbound badges on
  Base Sepolia, minted for privacy-safe verifications.
- **Self-custody wallet** — a real EVM keypair generated on-device, exportable to
  MetaMask.
- **AI with receipts** — an on-device assistant that answers local-law questions
  (52 signed facts, 13 countries) **only** from Ed25519-signed sources, and
  **refuses** rather than hallucinate.
- **Offline verification** — verify against an Ed25519-signed, timestamped state
  snapshot with a freshness window.

---

## 🧱 Monorepo structure

```
trevez/
├── backend/      FastAPI · ZK verify · selective disclosure · rewards · signed AI packs
├── blockchain/   Hardhat · TrustToken / Rewards / Badges / Groth16 Verifier (Base Sepolia)
├── mobile/       Flutter app (trevEZ) · on-device ML Kit OCR + face + wallet
├── web/          Next.js 16 PWA mirror · installable · Tesseract.js OCR + camera
├── PITCH.md      problem / solution / pros-cons / stack
└── README.md     you are here
```

## 🗺️ Architecture

```
   Flutter app  ─┐                       ┌─►  Base Sepolia (L2)
   (iQOO phone)  │                        │     TrustToken (TRST)
                 ├─REST──►  FastAPI  ──web3.py──►  Rewards (proof-gated)
   Next.js PWA  ─┘         backend          │     Badges (soulbound)
  (any phone)              (laptop)         └─►  Groth16 Verifier
                              │
                              └─ Ed25519 signed AI packs + offline snapshots
```
On-device: OCR · face match · ZK proof · the LLM assistant — most of it works offline.

---

## 🔗 Live contracts (Base Sepolia · chainId 84532)

| Contract | Address |
|---|---|
| TrustToken (TRST) | [`0x81B499a4F18D2897F44A83E8018a98c1afBC2f1B`](https://sepolia.basescan.org/address/0x81B499a4F18D2897F44A83E8018a98c1afBC2f1B) |
| Rewards | [`0x76A913d0726fa0701cf72E933a7A37Fd038998b8`](https://sepolia.basescan.org/address/0x76A913d0726fa0701cf72E933a7A37Fd038998b8) |
| Badges | [`0x8331547ec57f73D47030A6481d4Fd7523a5b02F6`](https://sepolia.basescan.org/address/0x8331547ec57f73D47030A6481d4Fd7523a5b02F6) |
| Verifier | [`0x97bC336E542849482A4970c608F6b720A0Ac724c`](https://sepolia.basescan.org/address/0x97bC336E542849482A4970c608F6b720A0Ac724c) |

---

## 🚀 Quick start

Each part has its own README with full steps.

**1 · Backend** ([backend/README.md](backend/README.md)) — runs in mock mode out of the box:
```bash
cd backend
py -3.11 -m venv .venv && .venv\Scripts\activate
pip install -r requirements.txt
copy .env.example .env
python run.py            # http://localhost:8000/docs
```

**2 · Blockchain** ([blockchain/README.md](blockchain/README.md)):
```bash
cd blockchain && npm install && npm test
npm run deploy:baseSepolia   # needs a funded wallet in .env
```

**3 · Mobile (Flutter)** ([mobile/README.md](mobile/README.md)):
```bash
cd mobile
flutter create --platforms=android .
flutter pub get && flutter run
```

**4 · Web (Next.js PWA)** ([web/README.md](web/README.md)) — installable on the phone:
```bash
cd web && npm install && npm run dev
# expose over HTTPS for phone camera + PWA install:
cloudflared tunnel --url http://localhost:3000
```

---

## 🛠️ Tech stack

- **Mobile:** Flutter · Material 3 · web3dart · ML Kit (OCR + face) · mobile_scanner
- **Web:** Next.js 16 (App Router) · React 19 · Tailwind v4 · ethers · Tesseract.js · jsQR
- **Backend:** Python · FastAPI · SQLModel · web3.py · cryptography (Ed25519) · JWT
- **Chain:** Solidity 0.8.28 · Hardhat · OpenZeppelin · Base Sepolia · Circom + snarkjs
- **AI (on-device):** ML Kit OCR/face · Gemma 3n (MediaPipe/LiteRT) for the grounded
  assistant · signed-pack RAG with refusal

---

## 🔒 Security & honesty

- **No secrets in git** — `.env` files (which hold testnet private keys) are
  git-ignored. Use the `.env.example` templates.
- **Testnet only** — TRST lives on Base Sepolia; tokens have no real-money value.
- **What's real vs. simulated** (we pitch this honestly): the ZK circuit, on-chain
  verifier, token economy, on-device OCR, selective-disclosure data-flow, and
  Ed25519 signing are real. The **Groth16 prover** and the **on-device offline
  proof-verify** are mocked for the demo, with a clear one-step swap-in. See
  [`PITCH.md`](PITCH.md).

---

## 📜 License

MIT — see headers. Built for the iQOO Hackathon 2026.
