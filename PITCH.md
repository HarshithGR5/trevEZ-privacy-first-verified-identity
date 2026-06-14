# trevEZ — Pitch

> **Verified identity, your way.** Prove you're eligible — or share only what's
> needed — without surrendering your full ID. Both sides earn for choosing the
> privacy-safe path. On-device AI, real on-chain rewards, works offline.

---

## 1. Problem

Identity verification today forces **over-collection**. Hotels, telecoms, car
rentals and border desks are legally required to verify travellers — and to do
it they routinely **photocopy, scan, or store your full ID** (Aadhaar, passport,
PAN, DL). This creates:

- **Honeypots of sensitive data** scattered across vendors you can't control.
- **Legal exposure** — Spain's AEPD ruled storing passport copies breaches GDPR
  data-minimisation; hotels were fined €30k–45k.
- **Fraud surface** — no lightweight way to check a document is genuine or that
  the person presenting it is its owner.
- **No incentive to change** — regulators recommend digital verification, but
  nobody adopts it because there's no upside for the vendor.

For the **Indian traveller** (abroad and domestic) this is daily friction:
hand over Aadhaar/passport, hope it isn't leaked, repeat at every desk.

**The gap:** there's no **privacy-preserving, fraud-resistant, incentive-aligned,
offline-capable** identity layer that proves *one fact* — or shares *only the
safe fields* — instead of exposing everything.

---

## 2. How trevEZ addresses it

trevEZ offers **two disclosure modes** on one rail, both privacy-first:

**A. Zero-knowledge eligibility ("0 bytes shared").**
The phone generates a ZK proof of a *boolean* claim (`over18`, `isVerified`) and
the vendor's on-chain verifier returns true/false. The backend receives **no
name, no DOB, no document number** — the proof payload is only `{a,b,c,
publicSignals}`.

**B. Consent-based selective disclosure.**
When a real field *is* needed, the user approves sharing **only the 5 safe
fields** — `name, date_of_birth, state, photo, document_status`. The backend
**strips and never stores** Aadhaar/PAN/passport numbers, address, or device ID
(enforced server-side, verified by tests).

Supporting pillars:

- **On-device KYC** — OCR + live face match + document authenticity run **on the
  phone via ML Kit**; the raw document image never leaves the device.
- **Device binding** — one document ↔ one registered device (anti-sharing/fraud),
  using a hashed device fingerprint (not IMEI).
- **Two-sided token economy** — both traveller and vendor earn **TRST** (real
  on-chain ERC-20) for using the privacy-safe path. This is the **adoption
  engine** regulators couldn't supply.
- **Self-custody wallet** — a real EVM keypair generated on-device; the user owns
  their TRST and can export it to MetaMask.
- **On-device AI assistant with receipts** — answers local-law questions only
  from cryptographically **signed** sources, and **refuses** rather than
  hallucinate.
- **Offline verification** — works in airplane mode against a cached, signed
  state snapshot.

---

## 3. End-to-end flows (as built)

1. **Verify identity (on-device):** Identity tab → upload doc → ML Kit OCR
   extracts name/DOB/state + crops the photo → authenticity heuristic
   (Likely Valid / Suspicious) → live selfie → ML Kit face match
   (Verified / Possible Mismatch) → device registered → only safe fields stored.
2. **Share with a vendor:** vendor (2nd phone / web) shows a proof-request QR →
   traveller scans → consent screen shows **Identity Verified ✓ · Doc: Valid ·
   Device: Registered** and the exact fields → Approve → vendor receives **only**
   the safe fields → **TRST minted on-chain** to both → badge unlocks.
3. **Offline:** verify against a cached Ed25519-signed snapshot, no internet.
4. **Assistant:** ask a local-law question → grounded answer with a
   ✓ Verified: source chip, or a refusal if no signed source exists.

---

## 4. Pros

- **Privacy by construction** — raw documents stay on the phone; sensitive
  numbers are never stored or shared; ZK mode shares literally 0 bytes of PII.
- **Fraud-resistant** — face match + document authenticity heuristic + one-doc-
  per-device binding, all without a central biometric database.
- **Real, decentralised economy** — TRST + soulbound badges are live on Base
  Sepolia; rewards are proof-gated and verifiable on a public explorer.
- **Solves adoption** — the missing incentive: both sides are *paid* to choose
  the privacy-safe path.
- **Phone-first & on-device** — OCR, face match, ZK proof, and the LLM assistant
  all run on the device; most of it works offline.
- **Self-custody** — users truly own their rewards (exportable to MetaMask).

---

## 5. Cons / risks — and how they're handled

| Limitation | How we handle it |
|---|---|
| **ZK prover is simulated** (on-chain `MockVerifier` checks the public signal, not the full Groth16 proof) | The **circuit is written** (`over18.circom`), the on-chain verify call and proof shape are **real**, and the privacy data-flow is real today. Swap-in = compile circuit + deploy `Verifier.sol`; **no app/backend change**. We pitch this honestly. |
| **Face match is a confidence heuristic**, not lab-grade | Runs **on-device** via ML Kit; returns an honest confidence score (spec-accepted). Drop-in path: a MobileFaceNet/TFLite embedding for true 1:1 matching. |
| **Document authenticity is heuristic**, not government verification | Clearly labelled; flags missing photo/fields/unknown layout as **Suspicious**. Production path: DigiLocker / issuer APIs. |
| **KYC intake is mocked** (no live DigiLocker) | Real fields are parsed on-device; production swaps in DigiLocker/API Setu — the rest is unchanged. |
| **Testnet tokens** (Base Sepolia) aren't real money | Demo only; moving to a mainnet L2 is **config-only** (network-agnostic backend). |
| **Backend holds the minter role / pays gas** (custodial orchestration) | Anti-abuse on-chain: proof-gated mint, per-action **cooldown + nonce**, `BACKEND_ROLE` only. Production path: account abstraction / decentralised issuer. Gas minimised (badges off-chain by default → ~2 txs/verify on a cheap L2). |
| **Central backend** for orchestration | It stores **no sensitive PII** — only the 5 safe fields + a token ledger mirror; the **chain is the source of truth** for tokens/badges. |
| **Device fingerprint can change** (privacy-friendly, not IMEI) | Hashed from stable device characteristics and cached in secure storage; cross-device reuse triggers a warning. |

---

## 6. Tech stack

**Mobile (trevEZ app)** — Flutter / Dart, Material 3 (pastel design system),
`provider` state, `web3dart` (on-device keypair) + `flutter_secure_storage`
(private key never leaves device), `qr_flutter` + `mobile_scanner`, `image_picker`,
`device_info_plus`, `url_launcher`.

**Backend** — Python, FastAPI, Pydantic, SQLModel + SQLite (Postgres-ready),
`web3.py` (chain), `cryptography` (Ed25519 signed packs/snapshots), JWT + bcrypt
auth. REST API, runs on a laptop, reachable by the phone over LAN.

**Blockchain** — Solidity 0.8.28 + Hardhat + OpenZeppelin, deployed to **Base
Sepolia (L2, chainId 84532)**: `TrustToken` (ERC-20), `Rewards` (proof-gated
mint, cooldown+nonce), `Badges` (soulbound ERC-721), Groth16 `Verifier`.
**Circom + snarkjs** for the ZK circuit. Network-agnostic config (one-line switch
to any EVM chain).

---

## 7. AI-first feature stack (all on-device)

| Capability | Tech | In the build |
|---|---|---|
| **Document OCR** (Aadhaar/Passport/PAN/DL → name, DOB, state) | **Google ML Kit Text Recognition** | live (`ocr_service.dart`) |
| **Photo extraction & live face match** | **Google ML Kit Face Detection** (+ confidence heuristic; MobileFaceNet swap-in) | live (`face_service.dart`) |
| **QR scan** | **ML Kit Barcode** (`mobile_scanner`) | live |
| **Local-rules assistant ("AI with receipts")** | **Gemma 3n** via **MediaPipe LLM Inference / LiteRT** — grounded RAG over **Ed25519-signed** packs, with a refusal threshold | RAG + refusal live; Gemma is the phrasing seam (`ai_assistant.dart`). Alt: **Sarvam-1 (2B Indic)** |
| **Translation** | **ML Kit Translation** / **AI4Bharat IndicTrans2** | planned |
| **Vernacular voice** | **AI4Bharat IndicConformer (ASR) + Indic-TTS** | planned |

**Why on-device matters:** the rubric rewards phone-first + AI-native, and it's
the *right* architecture — raw documents and biometrics **never touch a server**,
the assistant works **offline**, and there's **no cloud-AI bill**. The
differentiator judges remember: an assistant that **refuses to hallucinate**
local-law advice, citing signed sources.

---

## 8. One-line close

> **trevEZ turns identity verification from a privacy liability into a rewarded,
> on-device, fraud-resistant interaction — proving what's needed, sharing only
> what's safe, and paying both sides to do the right thing.**
