"""ForeignAgent backend — FastAPI app entrypoint.

Run:  uvicorn app.main:app --reload   (or:  python run.py)
Docs: http://localhost:8000/docs
"""
from __future__ import annotations

from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.config import settings
from app.database import init_db
from app.routers import (
    auth,
    credentials,
    gamification,
    identity,
    kyc,
    offline,
    packs,
    vendors,
    verify,
)
from app.seed import seed


@asynccontextmanager
async def lifespan(app: FastAPI):
    init_db()
    seed()
    yield


app = FastAPI(
    title="ForeignAgent API",
    version="0.1.0",
    description=(
        "Privacy-preserving, decentralized, offline-capable identity "
        "verification with a two-sided token economy. Runs in MOCK mode "
        "out-of-the-box; flip CHAIN_MODE/ZK_MODE to 'live' to wire the chain."
    ),
    lifespan=lifespan,
)

# Open CORS for the hackathon (vendor dashboard + mobile app dev servers).
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

for r in (auth, kyc, credentials, verify, vendors, gamification, packs, offline, identity):
    app.include_router(r.router)


@app.get("/", tags=["meta"])
def root():
    return {
        "name": settings.app_name,
        "status": "ok",
        "chain_mode": settings.chain_mode,
        "zk_mode": settings.zk_mode,
        "docs": "/docs",
    }


@app.get("/health", tags=["meta"])
def health():
    return {"status": "healthy"}
