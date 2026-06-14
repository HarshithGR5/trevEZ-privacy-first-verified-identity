"""Central configuration. Reads from environment / .env with safe defaults.

The whole backend is designed to run with ZERO external dependencies in `mock`
mode (no blockchain, no Postgres) so it boots instantly for the hackathon demo,
then flips to `live` by filling in a few env vars.
"""
from __future__ import annotations

from functools import lru_cache

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=".env", env_file_encoding="utf-8", extra="ignore"
    )

    # Core
    app_name: str = "ForeignAgent"
    env: str = "dev"
    secret_key: str = "change-me-in-prod-super-secret"
    access_token_expire_minutes: int = 10080  # 7 days
    algorithm: str = "HS256"

    # Database
    database_url: str = "sqlite:///./foreignagent.db"

    # Blockchain (network-agnostic — point rpc_url + chain_id at any EVM chain)
    chain_mode: str = "mock"  # mock | live
    rpc_url: str = ""
    chain_id: int = 11155111  # Ethereum Sepolia
    backend_wallet_private_key: str = ""
    trust_token_address: str = ""
    rewards_address: str = ""
    badges_address: str = ""
    verifier_address: str = ""

    # ZK
    zk_mode: str = "mock"  # mock | live
    zk_worker_url: str = ""

    # Gas control: mint soulbound badge NFTs on-chain (extra tx per milestone).
    # Default off to minimize gas — badges still show in-app from the DB.
    mint_badges_onchain: bool = False

    # AI signed packs
    pack_signing_key_path: str = "./pack_signing_key.pem"

    @property
    def chain_live(self) -> bool:
        return self.chain_mode == "live" and bool(self.rpc_url)


@lru_cache
def get_settings() -> Settings:
    return Settings()


settings = get_settings()
