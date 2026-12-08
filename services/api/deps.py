"""
ZanNext API — reusable FastAPI dependencies (auth, admin, etc.)
"""
from fastapi import Header, HTTPException
from jose import JWTError

from db import get_conn
from security import decode_access_token


def get_current_user(authorization: str | None = Header(default=None)) -> dict:
    """
    Extract and verify the JWT from Authorization: Bearer <token>,
    then load the matching user from Postgres.

    Usage in an endpoint:
        @app.post("/something")
        def handler(user: dict = Depends(get_current_user)):
            ...

    Raises 401 on any failure.
    """
    if not authorization or not authorization.startswith("Bearer "):
        raise HTTPException(status_code=401, detail="missing or malformed token")

    token = authorization.split(" ", 1)[1]
    try:
        payload = decode_access_token(token)
    except JWTError as e:
        raise HTTPException(status_code=401, detail=f"invalid token: {e}")

    if payload.get("type") != "access":
        raise HTTPException(status_code=401, detail="wrong token type")

    user_id = payload.get("sub")
    if not user_id:
        raise HTTPException(status_code=401, detail="token missing sub")

    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            "SELECT id, email, display_name, phone_number, photo_url, "
            "is_admin, is_online, city, district, created_at, "
            "COALESCE(is_suspended, FALSE) AS is_suspended "
            "FROM users WHERE id = %s",
            (user_id,),
        )
        user = cur.fetchone()
        if not user:
            raise HTTPException(status_code=401, detail="user not found")
        if user.get("is_suspended"):
            raise HTTPException(status_code=403, detail="account suspended")

    return user


def require_admin(user: dict = None) -> dict:
    """
    Use together with get_current_user:
        @app.delete("/something")
        def handler(user: dict = Depends(get_current_user), _: None = Depends(require_admin)):
    """
    if not user or not user.get("is_admin"):
        raise HTTPException(status_code=403, detail="admin only")
    return user


def get_optional_user(authorization: str | None = Header(default=None)) -> dict | None:
    """Return an authenticated user when a bearer token is supplied; allow anonymous public reads."""
    if not authorization:
        return None
    return get_current_user(authorization)
