# ZK circuit — `over18` (Path B)

Prove **"I am over 18"** without revealing date of birth. The verifier learns
only the single public signal `over18 ∈ {0,1}`.

## One-command build

```bash
npm install
npm run zk:setup     # needs the circom compiler on PATH (see below)
```

This produces, in `circuits/build/`:
- `over18_js/over18.wasm` — witness generator (ship to the mobile app)
- `over18_final.zkey` — proving key (ship to the mobile app)
- `verification_key.json` — for off-chain verify (Node zk-worker / offline)
- and writes `contracts/Verifier.sol` — the on-chain Groth16 verifier

## Install circom (one time)

snarkjs is already an npm dependency, but the `circom` **compiler** is a
separate Rust binary:

```bash
# https://docs.circom.io/getting-started/installation/
git clone https://github.com/iden3/circom.git
cd circom && cargo build --release
# add target/release to PATH, then `circom --version`
```

Windows: install Rust via https://rustup.rs first.

## Generating a proof (what the phone does on-device)

```bash
# input.json: {"birthYear": 1996, "currentYear": 2026}
npx snarkjs groth16 fullprove input.json \
  circuits/build/over18_js/over18.wasm \
  circuits/build/over18_final.zkey \
  proof.json public.json
```

`proof.json` → `{a,b,c}`, `public.json` → `["1"]` (the `over18` signal). The app
POSTs these to `/verify/callback` as `{a,b,c, publicSignals:{over18:true}}`.

## Until circom is installed

The deploy script ships **MockVerifier** — identical interface and
`over18 == 1` semantics — so the entire live flow (proof → verify → reward)
works on Amoy today. Swap in the real `Verifier.sol` when ready; **no backend
or app code changes**, only the deployed `VERIFIER_ADDRESS`.
