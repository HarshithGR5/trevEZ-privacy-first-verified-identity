# ForeignAgent — Full Build Plan

> **Working name:** ForeignAgent
> **One-liner:** A decentralized, privacy-preserving identity network where you prove you're a verified guest with a **zero-knowledge proof** — no original ID handed over, nothing stored in a foreign database — and where **both travelers and vendors earn tokens** for using the privacy-safe path. On-device AI handles documents and local rules; verification even works offline.
> **Event:** iQOO Hackathon 2026 · 30-hour sprint · phone-first · on-device AI · "would a real Indian user use it."

---

## 1. Problem Statement

Across the world, hotels, telecoms, car rentals, and border desks are **legally required to verify** travelers — France's *fiche de police*, Germany's *Meldepflicht*, Spain's *ficha de policía*, and similar registration laws. To do it, they routinely take, photocopy, scan, or **hold your original government ID**, creating scattered honeypots of sensitive data across jurisdictions you can't control.

This is not just risky — in many places it's **illegal over-collection**. Spain's data-protection authority ruled in 2025 that requesting an ID/passport copy breaches the GDPR **data-minimization** principle, and hotels have been fined €30,000–€45,000 for storing passport scans. Regulators explicitly recommend **digital verification without taking a copy** — but there's no system that delivers it across borders, and **no incentive for vendors to change**.

India's **DigiYatra** proves frictionless verified travel is possible, but it's **centralized, India-only, and airport-bound** — it can't cross borders without exporting biometrics into foreign central databases, which privacy law forbids.

**The gap:** there is no **privacy-preserving, decentralized, offline-capable, incentive-aligned** identity-verification layer for the global traveler. Proving *one fact* ("I'm a verified, of-age, valid guest") shouldn't require surrendering *every fact* — and the privacy-safe path should be the one both sides are rewarded for choosing.

**ForeignAgent** closes it with three moves: (1) **ZK-KYC** — prove eligibility without revealing data; (2) **a two-sided token economy** that makes privacy-safe verification the rational choice for travelers *and* vendors; (3) **on-device AI** for document reading and trustworthy local-rule guidance, working even with no signal.

---

## 2. Why this wins (novelty)

- **Privacy by construction:** ZK proofs mean the verifier learns *true/false*, not your data. No honeypot, no GDPR liability.
- **Decentralized:** no central database for a foreign government to seize or a hacker to breach — directly answers the cross-jurisdiction problem.
- **Solves adoption (the real blocker):** regulators already recommend digital verification; nobody uses it because there's no incentive. A **token flywheel** aligns both roles — that's the differentiator.
- **Offline-capable:** verify in remote zones / emergencies via cached signed state.
- **On-device AI with receipts:** the assistant grounds local-law/etiquette answers in **signed sources** and refuses to hallucinate.

---

## 3. Roles & gamification design

A two-sided network with an on-chain reward token.

**TrustToken (TRST)** — ERC-20 on Polygon Amoy testnet.
**Rewards contract** — mints TRST on verified, proof-gated actions (only real verifications count). Anti-abuse: per-action cooldowns, on-chain nonces, backend-only minter role.

| Role | Earns tokens for | Redeems for |
|---|---|---|
| **Traveler (user)** | Completing a privacy-safe verification, streaks, completing profile, referrals, opting into data-minimal check-in | Discounts, fast-track check-in, premium features |
| **Vendor** | Onboarding, **accepting ZK verification instead of collecting raw ID**, volume milestones, keeping a compliance badge | Reduced platform fees, featured listing, "GDPR-safe" badge |

**Extras:** soulbound (non-transferable ERC-721) **badges** ("Privacy Pioneer", "100 Verifications", vendor "Data-Minimal Certified"), **levels**, and **city/global leaderboards**.

**Pitch value:** the token economy turns a compliance headache into a rewarded behavior — the missing adoption engine for privacy-preserving KYC.

---

## 4. System architecture

```
 ┌───────────────────────────┐         ┌────────────────────────────┐
 │  USER MOBILE APP (iQOO)    │         │  VENDOR WEB FRONTEND        │
 │  Flutter / native          │         │  React (dashboard)          │
 │  • Holder wallet + ZK proof│         │  • Create proof request     │
 │    (on-device)             │         │  • Show QR + result         │
 │  • Scan QR                 │         │  • Token balance/leaderboard│
 │  • On-device AI:           │         │  • Compliance badge         │
 │    ML Kit OCR/translate/QR │         └─────────────▲──────────────┘
 │    on-device LLM + AI4Bharat│                       │
 │  • Offline verify          │                       │ REST
 │  • TRST balance + badges   │                       │
 └───────────▲────────────────┘                       │
             │ REST / QR / callback                    │
             │                                          │
 ┌───────────┴──────────────────────────────────────────┴───────────┐
 │                 BACKEND — FastAPI (Python)                          │
 │  (runs on laptop via iQOO Office Kit = Green-light work)            │
 │  • Auth, users, vendors        • Issuer orchestration              │
 │  • Verifier orchestration      • Proof verification (web3.py →      │
 │    + QR proof requests           Verifier.sol, or Node zk-worker)  │
 │  • Rewards (mint TRST via web3.py)  • Leaderboard / badges          │
 │  • Pack Builder (signed local-law/advisory packs for AI)           │
 │  • Postgres + background event listener                            │
 └───────────▲───────────────────────────────▲───────────────────────┘
             │ web3.py                         │ httpx (optional)
 ┌───────────┴───────────────┐     ┌───────────┴────────────┐
 │  BLOCKCHAIN (Polygon Amoy) │     │  Node zk-worker (opt.)  │
 │  • iden3 State (identity)  │     │  snarkjs / Privado SDK  │
 │  • Verifier.sol (Groth16)  │     │  off-chain proof verify │
 │  • TrustToken (ERC-20)     │     └─────────────────────────┘
 │  • Rewards + Badges        │
 │  • Revocation registry     │   ← "wall of security": DIDs, roots,
 └────────────────────────────┘      tokens — NO personal data
```

---

## 5. Backend — FastAPI (Python)

**Stack:** FastAPI, Pydantic, SQLAlchemy/SQLModel + PostgreSQL, **web3.py** (chain), httpx (Node zk-worker if used), Celery or FastAPI background tasks (chain tx + event listening), `cryptography` (Ed25519 for signed AI packs).

**Key endpoints**
```
# Identity / KYC
POST  /kyc/verify              # DigiLocker (API Setu) intake → KYC token
POST  /credentials/issue       # issue VC → return credential-offer QR
POST  /credentials/{id}/revoke
GET   /credentials/{id}/status

# Verification (vendor + user)
POST  /verify/request          # build ZK-Query proof request → QR + session_id
POST  /verify/callback         # receive holder proof → verify → trigger reward
GET   /verify/{session_id}     # poll result (vendor UI)

# Gamification
GET   /rewards/balance/{address}
GET   /leaderboard?scope=global|city
GET   /badges/{address}

# Vendors & AI packs
POST  /vendors/onboard
GET   /vendors
GET   /packs/{id}              # signed local-law / advisory pack for on-device AI
```

**How the backend talks to the chain (web3.py):**
- Load contract ABIs + addresses; backend wallet holds the **minter role** on `Rewards`.
- **Verify a proof:** call `Verifier.verifyProof(a,b,c,publicSignals)` (a view function) → bool. On `true`, check issuer state + revocation, then call `Rewards.reward(address, action)` to mint TRST.
- **Read balances/leaderboard:** query `TrustToken.balanceOf` and/or a cached Postgres table updated by an **event listener** (background task subscribing to `Rewarded`/`Transfer` events).

---

## 6. Frontend — Vendor web dashboard (React)

- **Create verification:** pick required claims (e.g., `isVerified`, `over18`, `validUntil`) → generates a **proof-request QR** + live status.
- **Result panel:** ✅/❌ with the satisfied claims only (no raw data) and a "0 bytes of personal data received" indicator.
- **Rewards:** vendor TRST balance, compliance badge, leaderboard position, redemption options.
- **Onboarding:** register vendor identity, get verifier credentials.
- Stack: React + the project's REST API; QR via a standard QR lib.

---

## 7. Mobile app — User (on the iQOO)

**Stack:** Flutter (or native Kotlin) — **not** a PWA (rubric scores native feel).

**Screens**
1. **Wallet** — held credentials + TRST balance + badges/level.
2. **Scan** — camera scans the vendor's QR (ML Kit barcode).
3. **Consent + Prove** — shows exactly what will be shared; **generates the ZK proof on-device**; "✅ Verified — 0 bytes shared" animation; tokens awarded.
4. **Document mode** — camera → **ML Kit OCR** → on-device explanation (used during KYC so the raw ID never leaves the phone).
5. **Local rules assistant** — multilingual "AI with receipts" (on-device LLM + AI4Bharat), grounded in signed packs, refuses ungrounded answers.
6. **Offline verify** — works in airplane mode against cached signed state.
7. **Status chip** — "On-device · 0 network calls."

**On-device hardware used:** camera, mic, speaker, secure storage, GPS — this is the phone-first score.

---

## 8. Blockchain layer

**Chain:** Polygon **Amoy** testnet (current Polygon testnet; Mumbai is deprecated). Fund a deployer wallet from the Amoy faucet.

**Contracts**
- **Identity / state:** use the **iden3 State contract** (Privado ID) for DIDs + issuer state + revocation — you *use* it, you don't rewrite it.
- **`Verifier.sol`:** Groth16 verifier auto-generated by **snarkjs** from your Circom circuit (Path B) — called by FastAPI via web3.py.
- **`TrustToken.sol`:** ERC-20 (OpenZeppelin).
- **`Rewards.sol`:** mints TRST on verified actions; `onlyMinter` (backend wallet); per-action cooldown + nonce; emits `Rewarded`.
- **`Badges.sol`:** soulbound ERC-721 (non-transferable) for achievements.

**ZK path choice (pick by team experience):**
- **Path A — Privado ID issuer node + Verifier SDK** (most complete; JS; use Node zk-worker). Ambitious.
- **Path B — Circom circuit (e.g., prove issuer-signed `over18` without revealing DOB) + snarkjs `Verifier.sol` + web3.py verify** — recommended for a Python backend and 30h.
- **Path C — Semaphore v4** (membership proof) — safe floor.

> **No personal data on-chain — ever.** Only DIDs, Merkle roots, schema hashes, revocation status, token balances.

**Offline verification ("uprock"):** a snapshot job reads the on-chain issuer state + revocation roots, **Ed25519-signs + timestamps** them; the verifier device caches them. Offline, the Groth16 proof is verified locally (verification key + public signals) and revocation checked against the cache → "✅ verified offline as of `<timestamp>`," with a freshness window for high-security zones.

---

## 9. AI layer (on-device)

**Role of AI in this product:**
1. **Document understanding** — ML Kit OCR reads the ID during KYC capture *on the phone*, so the raw document never leaves the device.
2. **Local-rules "AI with receipts"** — on-device LLM answers local law / etiquette / **traffic-for-Indians-abroad** questions, grounded in **signed packs**, citing sources, refusing when unverified.
3. **Multilingual** — AI4Bharat ASR/TTS + IndicTrans2 for vernacular voice; ML Kit translation for menus/signs.

**Models / tools (real, on-device):**
- LLM: **Gemma 3n (2B/4B)** via **MediaPipe LLM Inference / LiteRT**, or **Sarvam-1 (2B Indic)** via MLC LLM.
- Speech: **AI4Bharat IndicConformer** (ASR, Android-deployable) + **Indic-TTS**.
- OCR/translate/QR: **Google ML Kit** (offline).
- Translation: **AI4Bharat IndicTrans2** (22 languages).
- Grounding data: signed packs built by FastAPI from **government travel advisories** + **data.gov.in** + official municipal rules.

---

## 10. Steps to connect the BLOCKCHAIN part

1. **Network:** create an EVM wallet, switch to **Polygon Amoy**, fund it from the Amoy faucet.
2. **Contracts:** scaffold with **Hardhat or Foundry**. Add `TrustToken` (OpenZeppelin ERC-20), `Rewards`, `Badges`. For Path B, write the **Circom** circuit, run `snarkjs` to generate the proving/verification keys and **`Verifier.sol`**.
3. **Deploy** all contracts to Amoy; save **ABIs + addresses** to a shared config.
4. **Backend wiring (web3.py):** in FastAPI, load the RPC + ABIs; set the backend wallet as `Rewards` minter; expose helper functions `verify_proof()`, `mint_reward()`, `get_balance()`.
5. **Identity:** stand up issuance (Privado ID issuer node for Path A, or your EdDSA issuer for Path B); publish issuer state on Amoy; produce **credential-offer QR**.
6. **Verification:** `POST /verify/request` builds the **ZK-Query** proof request → QR; `POST /verify/callback` receives the proof; verify via `Verifier.verifyProof(...)` (web3.py) **or** the Node zk-worker.
7. **Reward:** on a valid proof, call `Rewards.reward(address, action)` → TRST minted to both the user and (on their action) the vendor.
8. **Indexing:** run a background **event listener** to mirror balances/`Rewarded` events into Postgres for fast leaderboards.
9. **Offline:** schedule the **snapshot signer**; ship the cached signed state to the device for offline verify.

## 11. Steps to connect the AI part

1. **Mobile OCR/translate/QR:** add the **ML Kit** SDK; use barcode for scanning, text-recognition for the ID/document, translation for menus/signs — all on-device.
2. **On-device LLM:** integrate **MediaPipe LLM Inference (LiteRT)** with **Gemma 3n** (or **MLC LLM** + **Sarvam-1**); pre-download the model at check-in while online.
3. **Vernacular voice:** add **AI4Bharat IndicConformer** (ASR) + **Indic-TTS**; wire a language selector.
4. **Signed packs (FastAPI):** the **Pack Builder** pulls real **travel advisories + data.gov.in + municipal rules**, normalizes them into fact records, **Ed25519-signs** each, and serves them at `GET /packs/{id}`.
5. **On-device RAG + refusal:** the app downloads packs, retrieves matching **signed** facts, prompts the LLM to answer **only** from them with a **✓ Verified: source** badge, and **refuses** when nothing meets the grounding threshold.
6. **Tie AI → identity:** OCR-extracted ID fields feed the **issuer** flow locally; the assistant explains, in the user's language, exactly what a verification will disclose before they consent.

---

## 12. Data model (Postgres)

- `users(id, did, wallet_address, role, created_at)`
- `vendors(id, did, wallet_address, name, compliance_badge, created_at)`
- `credentials(id, holder_did, schema_id, claim_json, revocation_nonce, issued_at, revoked_at)`
- `issuer_state(root, tx_hash, published_at)`
- `proof_requests(session_id, vendor_id, query_json, status, created_at)`
- `verifications(session_id, result, satisfied_claims, offline, snapshot_ts, verified_at)`
- `rewards(address, action, amount, tx_hash, awarded_at)`
- `badges(address, badge_type, token_id, awarded_at)`
- `packs(id, name, source, signed_blob, version, created_at)`
- `offline_snapshots(state_root, revocation_root, signature, captured_at)`

---

## 13. End-to-end flows

1. **Issuance:** KYC (DigiLocker, on-device OCR) → Issuer signs VC → publishes state on Amoy → credential-offer QR → wallet stores VC.
2. **Verification + reward:** Vendor creates proof request → QR → user scans → **on-device ZK proof** → FastAPI verifies (web3.py) → ✅ "0 bytes shared" → `Rewards` mints TRST to user (+ vendor) → balances/leaderboard update.
3. **Offline:** user presents proof over QR/BLE → verifier checks proof + cached revocation **with no internet** → "verified offline as of `<ts>`."
4. **Local rules:** user asks (voice, vernacular) → on-device LLM answers from a **signed** pack with a source badge, or refuses.

---

## 14. iQOO rubric alignment

| Rubric | Weight | How we win it |
|---|---|---|
| iQOO Office Kit usage (HackTracker) | 25% | FastAPI backend + contracts + Pack Builder built via the Office Kit bridge (Green-light); on-device dev/test phone-only (Red-light, ~60%) |
| Phone-first / native feel | 25% | On-device ZK proof gen, ML Kit, offline verify, native Flutter app, camera/mic/GPS |
| AI-native, on-device LLM | 20% | ML Kit + Gemma 3n/Sarvam-1 + AI4Bharat + signed-pack RAG with refusal |
| Problem fit / real Indian user | 20% | Indian traveler abroad (and domestic); DigiLocker; vernacular voice; real over-collection pain |
| Craft & pitch / trade-offs | 10% | "0 bytes" demo + token flywheel + honest "MVP signs with our key / on-chain verify vs Node sidecar" defense |

---

## 15. 30-hour build order

| Hours | Task |
|---|---|
| 0–2 | Pick ZK path (B recommended); Amoy wallet + faucet; scaffold contracts + FastAPI + Flutter repos; confirm loaner RAM; pre-download LLM |
| 2–6 | Deploy `TrustToken` + `Rewards` (+ `Verifier.sol` for Path B) to Amoy; FastAPI ↔ chain via web3.py; mint test reward |
| 6–10 | Issuer + credential-offer QR; wallet holds a VC; ML Kit OCR/QR in the app |
| 10–15 | Verifier flow end-to-end: proof request QR → on-device proof → verify → **reward minted**; "0 bytes" animation |
| 15–19 | On-device LLM + AI4Bharat + signed local-law pack + refusal grounding |
| 19–22 | Offline verify (snapshot signer + airplane-mode path) |
| 22–26 | Leaderboard + badges (vendor dashboard + mobile); UI polish |
| 26–30 | Demo rehearsal + 5-slide deck; trade-off defense |

---

## 16. Demo script (≈90s, on the iQOO)

Vendor dashboard creates a verification → QR. On the iQOO, user scans → **on-device ZK proof** → "✅ Verified — 0 bytes shared." Both balances tick up; leaderboard updates; a badge unlocks. Then **airplane mode ON**: do an **offline verification**, and ask the **AI assistant** a local-law question in Hindi → it answers with a **✓ Verified: source** badge and **refuses** an unverifiable one. Close: *"Privacy-safe verification both sides are rewarded for — running on the iQOO, even with no signal."*

---

## 17. Trade-offs & risks

- **FastAPI ↔ ZK boundary:** prefer **on-chain proof verification via web3.py** (Path B); keep a Node **zk-worker** only if you need Privado ID off-chain verification (Path A).
- **Loaner RAM:** tier the LLM down (Gemma 3n 2B → Llama 3.2 1B → ML Kit baseline). Pre-download models.
- **DigiLocker approval:** use the sandbox or a mock KYC for the MVP; show the real integration as the production path.
- **Token abuse:** rewards are **proof-gated** (only valid ZK verifications), with cooldowns + nonces.
- **Issuer trust:** MVP issuer is ours; production anchors to a government-backed issuer (W3C VC registry) — state this openly.

---

## 18. References (real sources)

- Privado ID (fmr Polygon ID) — https://docs.privado.id/ ; https://github.com/0xPolygonID
- iden3 + Circom — https://iden3.io/ ; https://docs.circom.io/ ; snarkjs — https://github.com/iden3/snarkjs
- Semaphore (fallback) — https://semaphore.pse.dev/
- Polygon Amoy + faucet — https://docs.polygon.technology/
- web3.py — https://web3py.readthedocs.io/ ; FastAPI — https://fastapi.tiangolo.com/
- OpenZeppelin contracts (ERC-20/721) — https://docs.openzeppelin.com/contracts
- On-device LLM — MediaPipe LLM Inference / LiteRT (ai.google.dev), MLC LLM (mlc.ai), Sarvam-1 (sarvam.ai), Gemma 3n (Hugging Face)
- AI4Bharat (IndicTrans2, IndicConformer, Indic-TTS) — https://models.ai4bharat.org/ ; https://github.com/AI4Bharat
- Bhashini / ULCA — https://github.com/bhashini-dibd/ulca
- Google ML Kit — https://developers.google.com/ml-kit
- DigiLocker / API Setu — https://www.apisetu.gov.in/
- data.gov.in (advisory/rule data) — https://www.data.gov.in/ ; APIs — https://www.data.gov.in/apis
- Context (over-collection / GDPR): Spain AEPD guidance on ID copies; France *fiche de police* requirement
