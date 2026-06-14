"""In-process smoke test of the full demo loop (no server/port needed)."""
from fastapi.testclient import TestClient

from app.main import app

# enter the context so the lifespan (init_db + seed) actually runs
c = TestClient(app).__enter__()


def step(name, resp, *checks):
    ok = resp.status_code < 400 and all(checks)
    print(f"[{'PASS' if ok else 'FAIL'}] {name}  ({resp.status_code})")
    if not ok:
        print("   ->", resp.text[:300])
    return resp


# meta
step("root", c.get("/"))
step("health", c.get("/health"))

# auth
r = step("register traveler", c.post("/auth/register", json={
    "email": "arjun@example.com", "password": "secret123",
    "role": "traveler", "display_name": "Arjun", "city": "Paris"}))
token = r.json()["access_token"]
user_addr = r.json()["wallet_address"]

step("me", c.get("/auth/me", headers={"Authorization": f"Bearer {token}"}))

# kyc + credential
r = step("kyc verify", c.post("/kyc/verify", json={
    "full_name": "Arjun Mehta", "dob": "1996-04-12",
    "document_type": "passport", "document_last4": "4821"}))
did = r.json()["did"]
assert r.json()["over18"] is True

r = step("issue credential", c.post("/credentials/issue", json={
    "holder_did": did, "claims": {"isVerified": True, "over18": True}}))
cred_id = r.json()["id"]
assert r.json()["offer_qr"].startswith("data:image")

step("credential status", c.get(f"/credentials/{cred_id}/status"))

# vendor — register a dedicated vendor account, then onboard the business
rv = step("register vendor account", c.post("/auth/register", json={
    "email": "lumiere@example.com", "password": "secret123",
    "role": "vendor", "display_name": "Hotel Lumiere", "city": "Paris"}))
vendor_token = rv.json()["access_token"]
vendor_hdr = {"Authorization": f"Bearer {vendor_token}"}

r = step("onboard vendor", c.post("/vendors/onboard", headers=vendor_hdr, json={
    "name": "Hotel Lumiere Demo", "category": "hotel", "city": "Paris"}))
vendor_id = r.json()["id"]
step("get my vendor", c.get("/vendors/me", headers=vendor_hdr))
step("list vendors", c.get("/vendors"))

# verification core loop
r = step("verify request", c.post("/verify/request", json={
    "vendor_id": vendor_id, "required_claims": {"isVerified": True, "over18": True}}))
session_id = r.json()["session_id"]

r = step("verify callback", c.post("/verify/callback", json={
    "session_id": session_id, "holder_address": user_addr, "offline": False,
    "proof": {"a": ["0x1", "0x2"], "b": [["0x3", "0x4"], ["0x5", "0x6"]],
              "c": ["0x7", "0x8"],
              "publicSignals": {"isVerified": True, "over18": True}}}),
    )
res = r.json()
assert res["result"] is True, res
assert res["bytes_of_pii_received"] == 0
print("   reward_tx:", res["reward_tx"])

step("poll result", c.get(f"/verify/{session_id}"))

# gamification
r = step("balance", c.get(f"/rewards/balance/{user_addr}"))
print("   user TRST:", r.json()["trst"])
step("leaderboard global", c.get("/leaderboard?scope=global"))
r = step("badges", c.get(f"/badges/{user_addr}"))
print("   badges:", [b["badge_type"] for b in r.json()])

# packs
step("packs pubkey", c.get("/packs/pubkey"))
r = step("list packs", c.get("/packs"))
if r.json():
    rp = step("get pack 1", c.get(f"/packs/{r.json()[0]['id']}"))
    assert rp.json()["verified"] is True, "pack signature must verify"
    print("   pack verified:", rp.json()["verified"])

# offline
step("offline snapshot", c.post("/offline/snapshot"))
r = step("offline latest", c.get("/offline/latest"))
assert r.json()["verified"] is True

print("\nALL SMOKE STEPS DONE.")
