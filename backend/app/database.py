"""Database engine + session helpers (SQLModel)."""
from __future__ import annotations

from collections.abc import Generator

from sqlmodel import Session, SQLModel, create_engine

from app.config import settings

connect_args = (
    {"check_same_thread": False} if settings.database_url.startswith("sqlite") else {}
)
engine = create_engine(settings.database_url, echo=False, connect_args=connect_args)


def init_db() -> None:
    """Create tables. Import models so SQLModel sees them in its registry."""
    from app import models  # noqa: F401

    SQLModel.metadata.create_all(engine)


def get_session() -> Generator[Session, None, None]:
    # expire_on_commit=False so ORM objects stay readable after a nested
    # commit (e.g. a reward minted mid-request) instead of becoming expired.
    with Session(engine, expire_on_commit=False) as session:
        yield session
