"""
ZanNext API — password hashing and JWT helpers.
Uses argon2 for passwords, python-jose for JWT.
"""
import secrets
from datetime import datetime, timedelta, timezone

from jose import jwt
from argon2 import PasswordHasher
from argon2.exceptions import VerifyMismatchError

from config import settings

ph = PasswordHasher()


# ---------- Passwords ----------
def hash_password(plain: str) -> str:
    """Hash a password with argon2id."""
    return ph.hash(plain)


def verify_password(plain: str, hashed: str) -> bool:
    """Verify a password against an argon2 hash. Returns True/False."""
    try:
        return ph.verify(hashed, plain)
    except VerifyMismatchError:
        return False
    except Exception:
        return False


# ---------- JWT ----------
def create_access_token(user_id: str) -> str:
    """Create a short-lived access token."""
    now = datetime.now(timezone.utc)
    payload = {
        "sub": user_id,
        "iat": int(now.timestamp()),
        "exp": int((now + timedelta(minutes=settings.ACCESS_TOKEN_MINUTES)).timestamp()),
        "type": "access",
    }
    return jwt.encode(payload, settings.JWT_SECRET, algorithm=settings.JWT_ALGORITHM)


def create_refresh_token() -> str:
    """Create a random opaque refresh token (returned to client raw)."""
    return secrets.token_urlsafe(48)


def decode_access_token(token: str) -> dict:
    """Decode + validate an access token. Raises jose exceptions on failure."""
    return jwt.decode(token, settings.JWT_SECRET, algorithms=[settings.JWT_ALGORITHM])
