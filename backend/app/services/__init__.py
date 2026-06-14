"""Service layer — all external-world side effects live here.

Each service is a thin abstraction with a `mock` and a `live` path so the API
surface stays identical whether or not the blockchain / ZK worker is wired up.
"""
