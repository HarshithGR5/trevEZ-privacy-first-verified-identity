# Contract ABIs

Drop your deployed contract ABI JSON files here to enable **live** chain mode:

- `TrustToken.json` — ERC-20 (OpenZeppelin)
- `Rewards.json` — mints TRST on proof-gated actions (`reward(address,string)`)
- `Badges.json` — soulbound ERC-721 (`mint(address,string)`)
- `Verifier.json` — snarkjs-generated Groth16 verifier (`verifyProof(a,b,c,signals)`)

Then set `CHAIN_MODE=live` plus the addresses + RPC in `.env`.
Until these exist, the backend runs in mock mode (deterministic fake tx hashes,
DB-backed token ledger) and every endpoint still works end-to-end.
