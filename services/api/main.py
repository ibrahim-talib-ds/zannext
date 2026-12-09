"""
ZanNext API — FastAPI application entry point.
Routes, authorization policies, and application workflows for the marketplace.
"""
import hashlib
import asyncio
import ipaddress
import socket
from urllib.parse import urlsplit

import httpx
from fastapi import Header, FastAPI, Depends, Request, Response
from config import settings
from fastapi.middleware.cors import CORSMiddleware

app = FastAPI(
    title="ZanNext API",
    version="0.1.0",
    description="REST API for the ZanNext marketplace and e-commerce platform.",
)

# CORS is restricted to local development origins and explicitly configured
# production origins. Set CORS_ALLOWED_ORIGINS before deploying the web client.
import re as _re

# Allow any localhost or 127.0.0.1 port (Flutter web uses random ports in dev)
_LOCALHOST_RE = _re.compile(r"^https?://(localhost|127\.0\.0\.1)(:\d+)?$")

CORS_ORIGINS = [
    "http://localhost",
    "http://localhost:8000",
    "http://127.0.0.1:8000",
    "http://10.0.2.2:8000",     # Android emulator → host machine
] + [
    origin.strip().rstrip("/")
    for origin in settings.CORS_ALLOWED_ORIGINS.split(",")
    if origin.strip()
]

app.add_middleware(
    CORSMiddleware,
    allow_origins=CORS_ORIGINS,
    allow_origin_regex=r"^https?://(localhost|127\.0\.0\.1)(:\d+)?$",
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# Apply the configured global request limit to every API route.
from slowapi import Limiter
from slowapi.errors import RateLimitExceeded
from slowapi.middleware import SlowAPIMiddleware
from slowapi.util import get_remote_address
from starlette.responses import JSONResponse

limiter = Limiter(key_func=get_remote_address, default_limits=["300/minute"])
app.state.limiter = limiter
app.add_middleware(SlowAPIMiddleware)


@app.exception_handler(RateLimitExceeded)
async def _rate_limit_handler(request, exc):
    return JSONResponse(status_code=429, content={"detail": "rate limit exceeded"})


@app.get("/health")
def health():
    """Health check — confirms the server is running."""
    return {
        "status": "ok",
        "service": "zannext-api",
        "version": "0.1.0",
    }


_ALLOWED_IMAGE_HOSTS = {
    "res.cloudinary.com", "i.ibb.co", "ibb.co", "storage.googleapis.com",
    "static.vecteezy.com", "png.pngtree.com", "mir-s3-cdn-cf.behance.net",
    "encrypted-tbn0.gstatic.com", "static.thenounproject.com",
    "cdn-icons-png.flaticon.com", "pngimg.com", "img.freepik.com",
    "www.pngplay.com", "thumbs.dreamstime.com", "img.vitkac.com",
    "www.pngall.com", "www.nixon.com", "freepngimg.com", "rosepng.com",
    "picsum.photos", "media.istockphoto.com", "images.rawpixel.com",
    "i.ebayimg.com",
}


@app.get("/images/proxy", tags=["images"])
@limiter.limit("60/minute")
async def proxy_product_image(request: Request, url: str):
    """CORS-safe image proxy for a strict allowlist of public image CDNs."""
    try:
        parsed = urlsplit(url)
        host = (parsed.hostname or "").lower().rstrip(".")
        port = parsed.port
    except ValueError:
        raise HTTPException(status_code=400, detail="image URL is not allowed")
    if (parsed.scheme != "https" or not host or host not in _ALLOWED_IMAGE_HOSTS
            or parsed.username or parsed.password or port):
        raise HTTPException(status_code=400, detail="image URL is not allowed")

    try:
        resolved = await asyncio.to_thread(
            socket.getaddrinfo, host, 443, type=socket.SOCK_STREAM
        )
        addresses = {entry[4][0] for entry in resolved}
        if not addresses or any(not ipaddress.ip_address(ip).is_global for ip in addresses):
            raise HTTPException(status_code=400, detail="image host is not public")

        async with httpx.AsyncClient(
            timeout=httpx.Timeout(10.0), follow_redirects=False
        ) as client:
            async with client.stream("GET", url, headers={"Accept": "image/*"}) as upstream:
                if upstream.status_code != 200:
                    raise HTTPException(status_code=502, detail="image source unavailable")
                content_type = upstream.headers.get("content-type", "").split(";", 1)[0].lower()
                if not content_type.startswith("image/"):
                    raise HTTPException(status_code=415, detail="source is not an image")
                chunks = []
                size = 0
                async for chunk in upstream.aiter_bytes():
                    size += len(chunk)
                    if size > 5 * 1024 * 1024:
                        raise HTTPException(status_code=413, detail="image is too large")
                    chunks.append(chunk)
        return Response(
            content=b"".join(chunks),
            media_type=content_type,
            headers={"Cache-Control": "public, max-age=86400"},
        )
    except HTTPException:
        raise
    except (ValueError, socket.gaierror, httpx.HTTPError):
        raise HTTPException(status_code=502, detail="could not retrieve image")


@app.get("/ready")
def readiness():
    """Readiness probe: confirm the API can acquire a DB connection and execute a query."""
    try:
        with get_conn(timeout=2) as conn, conn.cursor() as cur:
            cur.execute("SELECT 1")
            cur.fetchone()
    except Exception:
        raise HTTPException(status_code=503, detail="database unavailable")
    return {"status": "ready", "service": "zannext-api", "database": "ok"}


# =====================================================================
# Users
# =====================================================================
from fastapi import HTTPException
from psycopg.types.json import Jsonb
from db import get_conn
from deps import get_current_user, get_optional_user


def _require_self_or_admin(user_id: str, user: dict) -> None:
    if user_id != user.get("id") and not user.get("is_admin"):
        raise HTTPException(status_code=403, detail="not allowed to access this user data")


@app.get("/users", tags=["users"])
def list_users(include_placeholders: bool = False, user: dict = Depends(get_current_user)):
    """
    List all users. Placeholders (deleted-user tombstones) are hidden
    by default. Pass ?include_placeholders=true to include them.
    """
    if not user.get("is_admin"):
        raise HTTPException(status_code=403, detail="admin only")
    sql = (
        "SELECT id, email, display_name, phone_number, photo_url, "
        "is_admin, is_online, city, district, created_at FROM users"
    )
    if not include_placeholders:
        sql += " WHERE email NOT LIKE 'deleted_%@placeholder.local'"
    sql += " ORDER BY created_at"

    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(sql)
        return cur.fetchall()


@app.get("/users/{user_id}", tags=["users"])
def get_user(user_id: str, user: dict = Depends(get_current_user)):
    """Get a user's public profile; private fields are visible only to self/admin."""
    with get_conn() as conn, conn.cursor() as cur:
        if user_id == user.get("id") or user.get("is_admin"):
            cur.execute(
                "SELECT id, email, display_name, phone_number, photo_url, "
                "is_admin, is_online, city, district, last_active, created_at "
                "FROM users WHERE id = %s",
                (user_id,),
            )
        else:
            cur.execute(
                "SELECT id, display_name, photo_url, is_online, city, district, created_at "
                "FROM users WHERE id = %s",
                (user_id,),
            )
        row = cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="user not found")
        return row


# =====================================================================
# Products
# =====================================================================
from fastapi import Query


@app.get("/products", tags=["products"])
def list_products(
    category: str | None = None,
    main_category: str | None = None,
    seller_id: str | None = None,
    brand: str | None = None,
    boosted: bool | None = None,
    new_in: bool | None = None,
    top_selling: bool | None = None,
    min_price: float | None = None,
    max_price: float | None = None,
    limit: int = Query(50, ge=1, le=200),
    offset: int = Query(0, ge=0),
    user: dict | None = Depends(get_optional_user),
):
    """
    List products with optional filters.
    Placeholders are hidden by default.
    """
    where = []
    params: list = []

    can_view_unpublished = bool(
        user and (user.get("is_admin") or (seller_id and seller_id == user.get("id")))
    )
    if not can_view_unpublished:
        where.append("status = 'active'")
    where.append("name <> '[deleted product]'")
    if category:
        where.append("category = %s"); params.append(category)
    if main_category:
        where.append("main_category = %s"); params.append(main_category)
    if seller_id:
        where.append("seller_id = %s"); params.append(seller_id)
    if brand:
        where.append("brand = %s"); params.append(brand)
    if boosted is not None:
        where.append("boosted = %s"); params.append(boosted)
    if new_in is not None:
        where.append("new_in = %s"); params.append(new_in)
    if top_selling is not None:
        where.append("top_selling = %s"); params.append(top_selling)
    if min_price is not None:
        where.append("price >= %s"); params.append(min_price)
    if max_price is not None:
        where.append("price <= %s"); params.append(max_price)

    sql = (
        "SELECT id, seller_id, seller_name, seller_number, seller_whatsapp, "
        "name, description, price, category, main_category, brand, condition, gender, "
        "materials, available_colors, available_alphasize, stock, shipping_days, "
        "images, location, rating, reviews_count, view_count, all_products, "
        "boosted, new_in, top_selling, is_online, status, created_at, last_active "
        "FROM products"
    )
    if where:
        sql += " WHERE " + " AND ".join(where)
    sql += " ORDER BY created_at DESC NULLS LAST LIMIT %s OFFSET %s"
    params.extend([limit, offset])

    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(sql, params)
        return cur.fetchall()


@app.get("/products/{product_id}", tags=["products"])
def get_product(product_id: str, user: dict | None = Depends(get_optional_user)):
    """Get an active product publicly, or an unpublished product for its owner/admin."""
    viewer_id = user.get("id") if user else None
    is_admin = bool(user and user.get("is_admin"))
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            "SELECT id, seller_id, seller_name, seller_number, seller_whatsapp, "
            "name, description, price, category, main_category, brand, condition, gender, "
            "materials, available_colors, available_alphasize, stock, shipping_days, "
            "images, location, rating, reviews_count, view_count, all_products, "
            "boosted, new_in, top_selling, is_online, status, created_at, last_active "
            "FROM products WHERE id = %s AND name <> '[deleted product]' "
            "AND (status = 'active' OR seller_id = %s OR %s = TRUE)",
            (product_id, viewer_id, is_admin),
        )
        row = cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="product not found")
        return row


# =====================================================================
# Categories
# =====================================================================
@app.get("/categories", tags=["categories"])
def list_categories():
    """List all category_config rows."""
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            "SELECT category_key, label, image_url, route_name, updated_at "
            "FROM category_config ORDER BY category_key"
        )
        return cur.fetchall()


# =====================================================================
# Orders
# =====================================================================
@app.get("/orders", tags=["orders"])
def list_orders(
    user_id: str,
    limit: int = Query(50, ge=1, le=200),
    offset: int = Query(0, ge=0),
    user: dict = Depends(get_current_user),
):
    """
    List orders where the given user is either buyer or seller.
    Orders are returned newest first.
    """
    _require_self_or_admin(user_id, user)
    sql = (
        "SELECT id, buyer_id, seller_id, product_id, buyer_name, buyer_phone, "
        "seller_name, product_name, item_images, price, address, status, "
        "delivery_partner_id, delivery_status, delivery_fee, delivery_fee_currency, "
        "delivery_partner_notes, delivery_requested_at, delivery_accepted_at, "
        "delivery_picked_up_at, delivery_completed_at, "
        "hidden_for_buyer, hidden_for_seller, created_at "
        "FROM orders WHERE (buyer_id = %s OR seller_id = %s) "
        "ORDER BY created_at DESC NULLS LAST LIMIT %s OFFSET %s"
    )
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(sql, (user_id, user_id, limit, offset))
        return cur.fetchall()


@app.get("/orders/{order_id}", tags=["orders"])
def get_order(order_id: str, user: dict = Depends(get_current_user)):
    """Get an order only when the caller is a buyer, seller or admin."""
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute("SELECT * FROM orders WHERE id = %s", (order_id,))
        row = cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="order not found")
        if not user.get("is_admin") and user.get("id") not in (row["buyer_id"], row["seller_id"]):
            raise HTTPException(status_code=403, detail="not allowed to access this order")
        # The six-digit handover code is visible only to the buyer, never seller/admin.
        if user.get("id") != row["buyer_id"]:
            row.pop("handover_code_hash", None)
        return row


# =====================================================================
# Chats
# =====================================================================
@app.get("/chats", tags=["chats"])
def list_chats(
    user_id: str,
    limit: int = Query(50, ge=1, le=200),
    offset: int = Query(0, ge=0),
    user: dict = Depends(get_current_user),
):
    """
    List chats where the given user is either buyer or seller.
    Ordered by most-recent activity.
    """
    _require_self_or_admin(user_id, user)
    sql = (
        "SELECT c.id, c.buyer_id, c.seller_id, c.product_id, c.product_name, "
        "c.price, c.item_images, c.last_message, c.last_message_time, c.created_at, "
        "b.display_name AS buyer_name, s.display_name AS seller_name "
        "FROM chats c "
        "LEFT JOIN users b ON b.id = c.buyer_id "
        "LEFT JOIN users s ON s.id = c.seller_id "
        "WHERE (c.buyer_id = %s OR c.seller_id = %s) "
        "ORDER BY c.last_message_time DESC NULLS LAST LIMIT %s OFFSET %s"
    )
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(sql, (user_id, user_id, limit, offset))
        return cur.fetchall()


@app.get("/chats/{chat_id}", tags=["chats"])
def get_chat(chat_id: str, user: dict = Depends(get_current_user)):
    """Get a chat only when the caller is a participant or admin."""
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            "SELECT c.*, b.display_name AS buyer_name, s.display_name AS seller_name "
            "FROM chats c "
            "LEFT JOIN users b ON b.id = c.buyer_id "
            "LEFT JOIN users s ON s.id = c.seller_id "
            "WHERE c.id = %s",
            (chat_id,),
        )
        row = cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="chat not found")
        if not user.get("is_admin") and user.get("id") not in (row["buyer_id"], row["seller_id"]):
            raise HTTPException(status_code=403, detail="not allowed to access this chat")
        return row


@app.get("/chats/{chat_id}/messages", tags=["chats"])
def list_chat_messages(
    chat_id: str,
    limit: int = Query(200, ge=1, le=500),
    offset: int = Query(0, ge=0),
    user: dict = Depends(get_current_user),
):
    """
    List messages in a chat, oldest first (chat-scroll friendly).
    """
    with get_conn() as conn, conn.cursor() as cur:
        # Verify chat exists and the caller is a participant.
        cur.execute("SELECT buyer_id, seller_id FROM chats WHERE id = %s", (chat_id,))
        chat = cur.fetchone()
        if not chat:
            raise HTTPException(status_code=404, detail="chat not found")
        if not user.get("is_admin") and user.get("id") not in (chat["buyer_id"], chat["seller_id"]):
            raise HTTPException(status_code=403, detail="not allowed to access this chat")

        cur.execute(
            "SELECT id, chat_id, sender_id, sender_name, text, image_url, created_at "
            "FROM chat_messages WHERE chat_id = %s "
            "ORDER BY created_at ASC LIMIT %s OFFSET %s",
            (chat_id, limit, offset),
        )
        return cur.fetchall()


# =====================================================================
# Notifications
# =====================================================================
@app.get("/notifications", tags=["notifications"])
def list_notifications(
    user_id: str,
    unread_only: bool = False,
    limit: int = Query(100, ge=1, le=500),
    offset: int = Query(0, ge=0),
    user: dict = Depends(get_current_user),
):
    """
    List a user's notifications, newest first.
    Pass ?unread_only=true to get only unread ones.
    """
    _require_self_or_admin(user_id, user)
    sql = (
        "SELECT id, user_id, title, body, image_url, product_id, type, "
        "is_read, created_at FROM notifications WHERE user_id = %s"
    )
    params: list = [user_id]
    if unread_only:
        sql += " AND is_read = FALSE"
    sql += " ORDER BY created_at DESC NULLS LAST LIMIT %s OFFSET %s"
    params.extend([limit, offset])

    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(sql, params)
        return cur.fetchall()


@app.get("/notifications/{notification_id}", tags=["notifications"])
def get_notification(notification_id: str, user: dict = Depends(get_current_user)):
    """Get a notification only when it belongs to the caller or caller is admin."""
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute("SELECT * FROM notifications WHERE id = %s", (notification_id,))
        row = cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="notification not found")
        if not user.get("is_admin") and row["user_id"] != user.get("id"):
            raise HTTPException(status_code=403, detail="not allowed to access this notification")
        return row


# =====================================================================
# Wishlist
# =====================================================================
@app.get("/wishlist", tags=["wishlist"])
def list_wishlist(
    user_id: str,
    limit: int = Query(100, ge=1, le=500),
    offset: int = Query(0, ge=0),
    user: dict = Depends(get_current_user),
):
    """
    List a user's wishlist, newest first, joined with product details
    so the app gets images + name + price in one call.
    """
    _require_self_or_admin(user_id, user)
    sql = (
        "SELECT w.id, w.user_id, w.product_id, w.created_at, "
        "       p.name AS product_name, p.price AS product_price, "
        "       p.images AS product_images, p.category, p.status AS product_status "
        "FROM wishlist w "
        "LEFT JOIN products p ON p.id = w.product_id "
        "WHERE w.user_id = %s "
        "ORDER BY w.created_at DESC LIMIT %s OFFSET %s"
    )
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(sql, (user_id, limit, offset))
        return cur.fetchall()


# =====================================================================
# Addresses
# =====================================================================
@app.get("/addresses", tags=["addresses"])
def list_addresses(
    user_id: str,
    limit: int = Query(100, ge=1, le=500),
    offset: int = Query(0, ge=0),
    user: dict = Depends(get_current_user),
):
    """List a user's delivery addresses, newest first."""
    _require_self_or_admin(user_id, user)
    sql = (
        "SELECT id, user_id, label, city, district, street_address, house_no, "
        "landmark, phone, notes, created_at "
        "FROM addresses WHERE user_id = %s "
        "ORDER BY created_at DESC NULLS LAST LIMIT %s OFFSET %s"
    )
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(sql, (user_id, limit, offset))
        return cur.fetchall()


# =====================================================================
# Support
# =====================================================================
@app.get("/support", tags=["support"])
def list_support_threads(
    user_id: str,
    limit: int = Query(50, ge=1, le=200),
    offset: int = Query(0, ge=0),
    user: dict = Depends(get_current_user),
):
    """List a user's support threads."""
    _require_self_or_admin(user_id, user)
    sql = (
        "SELECT id, user_id, is_active, last_message, last_chat_time, "
        "unread_for_admin, unread_for_user, created_at "
        "FROM support_chats WHERE user_id = %s "
        "ORDER BY last_chat_time DESC NULLS LAST LIMIT %s OFFSET %s"
    )
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(sql, (user_id, limit, offset))
        return cur.fetchall()


@app.get("/support/{thread_id}/messages", tags=["support"])
def list_support_messages(
    thread_id: str,
    limit: int = Query(200, ge=1, le=500),
    offset: int = Query(0, ge=0),
    user: dict = Depends(get_current_user),
):
    """List messages in a support thread, oldest first."""
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute("SELECT user_id FROM support_chats WHERE id = %s", (thread_id,))
        thread = cur.fetchone()
        if not thread:
            raise HTTPException(status_code=404, detail="support thread not found")
        if not user.get("is_admin") and thread["user_id"] != user.get("id"):
            raise HTTPException(status_code=403, detail="not allowed to access this support thread")

        cur.execute(
            "SELECT id, thread_id, sender_type, sender_id, sender_name, text, created_at "
            "FROM support_messages WHERE thread_id = %s "
            "ORDER BY created_at ASC LIMIT %s OFFSET %s",
            (thread_id, limit, offset),
        )
        return cur.fetchall()


# =====================================================================
# Search
# =====================================================================
@app.get("/search", tags=["search"])
def search_products(
    q: str,
    limit: int = Query(50, ge=1, le=200),
    offset: int = Query(0, ge=0),
):
    """
    Search products by name/description/brand (case-insensitive).
    Placeholders hidden by default.
    """
    pattern = f"%{q}%"
    sql = (
        "SELECT id, seller_id, seller_name, name, price, category, brand, "
        "condition, stock, images, location, rating, boosted, new_in, top_selling "
        "FROM products "
        "WHERE status = 'active' AND name <> '[deleted product]' "
        "AND (name ILIKE %s OR description ILIKE %s OR brand ILIKE %s) "
        "ORDER BY boosted DESC, rating DESC, created_at DESC "
        "LIMIT %s OFFSET %s"
    )
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(sql, (pattern, pattern, pattern, limit, offset))
        return cur.fetchall()


@app.get("/search/history", tags=["search"])
def get_search_history(
    user_id: str,
    limit: int = Query(50, ge=1, le=200),
    offset: int = Query(0, ge=0),
    user: dict = Depends(get_current_user),
):
    """List a user's search history, newest first."""
    _require_self_or_admin(user_id, user)
    sql = (
        "SELECT id, user_id, search_term, created_at FROM search_history "
        "WHERE user_id = %s ORDER BY created_at DESC NULLS LAST LIMIT %s OFFSET %s"
    )
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(sql, (user_id, limit, offset))
        return cur.fetchall()


# =====================================================================
# Reviews
# =====================================================================
@app.get("/reviews", tags=["reviews"])
def list_all_reviews(
    seller_id: str | None = None,
    product_id: str | None = None,
    limit: int = Query(100, ge=1, le=500),
    offset: int = Query(0, ge=0),
):
    """List reviews, optionally filtered by seller or product. Newest first."""
    where = []
    params: list = []
    if seller_id:
        where.append("seller_id = %s")
        params.append(seller_id)
    if product_id:
        where.append("product_id = %s")
        params.append(product_id)
    where_sql = ("WHERE " + " AND ".join(where)) if where else ""
    params.extend([limit, offset])
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            f"SELECT id, product_id, seller_id, reviewer_id, reviewers_name, "
            f"reviewers_image, rating, message, seller_reply, seller_reply_date, created_at "
            f"FROM reviews {where_sql} "
            f"ORDER BY created_at DESC LIMIT %s OFFSET %s",
            params,
        )
        return cur.fetchall()


@app.get("/products/{product_id}/reviews", tags=["reviews"])
def list_product_reviews(
    product_id: str,
    limit: int = Query(100, ge=1, le=500),
    offset: int = Query(0, ge=0),
):
    """List reviews for a product, newest first."""
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute("SELECT 1 FROM products WHERE id = %s", (product_id,))
        if not cur.fetchone():
            raise HTTPException(status_code=404, detail="product not found")

        cur.execute(
            "SELECT id, product_id, seller_id, reviewer_id, reviewers_name, "
            "reviewers_image, rating, message, created_at "
            "FROM reviews WHERE product_id = %s "
            "ORDER BY created_at DESC LIMIT %s OFFSET %s",
            (product_id, limit, offset),
        )
        return cur.fetchall()


# =====================================================================
# Auth
# =====================================================================
import uuid
from datetime import datetime, timedelta, timezone
from pydantic import BaseModel, EmailStr, Field
from security import hash_password, create_access_token, create_refresh_token


class SignupRequest(BaseModel):
    email: EmailStr
    password: str
    display_name: str
    phone_number: str | None = None


def _token_lookup(raw_token: str) -> str:
    """Fast selector for a high-entropy opaque token; Argon2 remains the verifier."""
    return hashlib.sha256(raw_token.encode("utf-8")).hexdigest()


def _store_refresh_token(cur, user_id: str, raw_token: str) -> None:
    """Store a refresh-token selector and Argon2 hash; prune expired old records."""
    cur.execute(
        "DELETE FROM auth_tokens WHERE expires_at < now() "
        "AND (revoked_at IS NULL OR revoked_at < now() - interval '90 days')"
    )
    token_hash = hash_password(raw_token)
    token_lookup = _token_lookup(raw_token)
    expires = datetime.now(timezone.utc) + timedelta(days=settings.REFRESH_TOKEN_DAYS)
    cur.execute(
        "INSERT INTO auth_tokens (id, user_id, token_hash, token_lookup, kind, expires_at) "
        "VALUES (%s, %s, %s, %s, 'refresh', %s)",
        (uuid.uuid4().hex, user_id, token_hash, token_lookup, expires),
    )


@app.post("/auth/signup", tags=["auth"], status_code=201)
@limiter.limit("5/minute")
def signup(request: Request, body: SignupRequest):
    """
    Create a new user account.
    Returns: { access_token, refresh_token, token_type, user }.
    """
    if len(body.password) < 8:
        raise HTTPException(status_code=400, detail="password must be at least 8 characters")

    normalized_email = str(body.email).strip().lower()
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute("SELECT id FROM users WHERE lower(email) = %s", (normalized_email,))
        if cur.fetchone():
            raise HTTPException(status_code=409, detail="email already registered")

        user_id = uuid.uuid4().hex
        password_hash = hash_password(body.password)

        cur.execute(
            "INSERT INTO users (id, email, display_name, phone_number, password_hash, is_admin, is_online, created_at) "
            "VALUES (%s, %s, %s, %s, %s, FALSE, TRUE, now()) "
            "RETURNING id, email, display_name, phone_number, is_admin, created_at",
            (user_id, normalized_email, body.display_name, body.phone_number, password_hash),
        )
        user_row = cur.fetchone()

        access = create_access_token(user_id)
        refresh = create_refresh_token()
        _store_refresh_token(cur, user_id, refresh)

        conn.commit()

    return {
        "access_token": access,
        "refresh_token": refresh,
        "token_type": "bearer",
        "user": user_row,
    }


# ---------- Login / Refresh / Logout / Me ----------
from fastapi import Header
from security import verify_password, decode_access_token
from jose import JWTError


class LoginRequest(BaseModel):
    email: EmailStr
    password: str


class RefreshRequest(BaseModel):
    refresh_token: str


def _revoke_refresh_token(cur, raw_token: str) -> bool:
    """Locate one active refresh token by selector, then verify its Argon2 hash."""
    cur.execute(
        "SELECT id, token_hash FROM auth_tokens "
        "WHERE token_lookup = %s AND kind = 'refresh' "
        "AND revoked_at IS NULL AND expires_at > now() LIMIT 1",
        (_token_lookup(raw_token),),
    )
    row = cur.fetchone()
    if not row or not verify_password(raw_token, row["token_hash"]):
        return False
    cur.execute(
        "UPDATE auth_tokens SET revoked_at = now() WHERE id = %s",
        (row["id"],),
    )
    return True


@app.post("/auth/login", tags=["auth"])
@limiter.limit("5/minute")
def login(request: Request, body: LoginRequest):
    """
    Verify email + password, issue fresh access + refresh tokens.
    """
    normalized_email = str(body.email).strip().lower()
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            "SELECT id, email, display_name, is_admin, password_hash, created_at, "
            "COALESCE(is_suspended, FALSE) AS is_suspended "
            "FROM users WHERE lower(email) = %s",
            (normalized_email,),
        )
        user = cur.fetchone()
        if not user or not user["password_hash"]:
            raise HTTPException(status_code=401, detail="invalid credentials")

        if not verify_password(body.password, user["password_hash"]):
            raise HTTPException(status_code=401, detail="invalid credentials")
        if user.get("is_suspended"):
            raise HTTPException(status_code=403, detail="account suspended")

        user.pop("password_hash", None)
        user.pop("is_suspended", None)

        access = create_access_token(user["id"])
        refresh = create_refresh_token()
        _store_refresh_token(cur, user["id"], refresh)

        conn.commit()

    return {
        "access_token": access,
        "refresh_token": refresh,
        "token_type": "bearer",
        "user": user,
    }


@app.post("/auth/refresh", tags=["auth"])
def refresh(body: RefreshRequest):
    """
    Exchange a valid refresh token for a new access + refresh pair.
    The old refresh token is revoked (rotation).
    """
    with get_conn() as conn, conn.cursor() as cur:
        # Select one candidate by SHA-256 selector, then verify the Argon2 hash.
        cur.execute(
            "SELECT id, user_id, token_hash FROM auth_tokens "
            "WHERE token_lookup = %s AND kind = 'refresh' "
            "AND revoked_at IS NULL AND expires_at > now() LIMIT 1",
            (_token_lookup(body.refresh_token),),
        )
        match = cur.fetchone()
        if not match or not verify_password(body.refresh_token, match["token_hash"]):
            raise HTTPException(status_code=401, detail="invalid refresh token")

        # Revoke old token
        cur.execute(
            "UPDATE auth_tokens SET revoked_at = now() WHERE id = %s",
            (match["id"],),
        )

        # Issue new tokens
        access = create_access_token(match["user_id"])
        new_refresh = create_refresh_token()
        _store_refresh_token(cur, match["user_id"], new_refresh)

        conn.commit()

    return {
        "access_token": access,
        "refresh_token": new_refresh,
        "token_type": "bearer",
    }


@app.post("/auth/logout", tags=["auth"])
def logout(body: RefreshRequest):
    """Revoke a refresh token. Idempotent — returns ok even if it was already gone."""
    with get_conn() as conn, conn.cursor() as cur:
        _revoke_refresh_token(cur, body.refresh_token)
        conn.commit()
    return {"status": "ok"}




@app.get("/auth/me", tags=["auth"])
def me(user: dict = Depends(get_current_user)):
    """Return the current user's profile. Requires: Authorization: Bearer <access_token>."""
    return user


# ---------- Password reset ----------
import os as _os
import httpx as _httpx

async def send_reset_email(to_email: str, reset_url: str) -> bool:
    """Send a password reset email via Resend. Returns True on success."""
    from config import settings as _settings
    api_key = (_settings.RESEND_API_KEY or "").strip()
    if not api_key:
        print("[EMAIL] RESEND_API_KEY not set — skipping send", flush=True)
        return False

    html = f"""
    <div style="font-family:Inter,Arial,sans-serif;max-width:520px;margin:auto;padding:24px">
      <h2 style="color:#1B7A4E;margin:0 0 12px">Reset your ZanNext password</h2>
      <p style="color:#374151;font-size:15px;line-height:1.5">
        We received a request to reset your password. Tap the button below to choose a new one.
        This link expires in 30 minutes.
      </p>
      <p style="margin:24px 0">
        <a href="{reset_url}"
           style="background:#1B7A4E;color:#fff;text-decoration:none;
                  padding:14px 24px;border-radius:10px;font-weight:600;display:inline-block">
          Reset password
        </a>
      </p>
      <p style="color:#6B7280;font-size:13px">
        If you didn't request this, ignore this email — your password stays the same.
      </p>
      <p style="color:#9CA3AF;font-size:12px;margin-top:24px">— ZanNext</p>
    </div>
    """

    try:
        async with _httpx.AsyncClient(timeout=15) as client:
            r = await client.post(
                "https://api.resend.com/emails",
                headers={
                    "Authorization": f"Bearer {api_key}",
                    "Content-Type": "application/json",
                },
                json={
                    "from": "ZanNext <onboarding@resend.dev>",
                    "to": [to_email],
                    "subject": "Reset your ZanNext password",
                    "html": html,
                },
            )
            if r.status_code in (200, 201):
                print(f"[EMAIL] sent reset email to {to_email}", flush=True)
                return True
            print(f"[EMAIL] Resend error {r.status_code}: {r.text[:200]}", flush=True)
            return False
    except Exception as e:
        print(f"[EMAIL] send failed: {e}", flush=True)
        return False


class ForgotPasswordRequest(BaseModel):
    email: EmailStr


class ResetPasswordRequest(BaseModel):
    token: str
    new_password: str


@app.post("/auth/forgot-password", tags=["auth"])
@limiter.limit("5/minute")
async def forgot_password(request: Request, body: ForgotPasswordRequest):
    """
    Generate a password reset token for the given email.
    For local dev, the reset link is printed to the server log.
    In production, replace the print with real SMTP.
    """
    import secrets as _secrets
    import os as _os

    # Always return 200 — do not leak whether the email exists.
    debug_token = None
    debug_url = None
    debug_mode = _os.getenv("DEBUG", "0") == "1"
    normalized_email = str(body.email).strip().lower()

    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            "SELECT id FROM users WHERE lower(email) = %s",
            (normalized_email,),
        )
        row = cur.fetchone()

        if row:
            user_id = row["id"]
            raw_token = _secrets.token_urlsafe(48)
            token_hash = hash_password(raw_token)
            expires = datetime.now(timezone.utc) + timedelta(minutes=30)

            cur.execute(
                "INSERT INTO auth_tokens (id, user_id, token_hash, token_lookup, kind, expires_at) "
                "VALUES (%s, %s, %s, %s, 'reset', %s)",
                (uuid.uuid4().hex, user_id, token_hash, _token_lookup(raw_token), expires),
            )
            conn.commit()

            reset_url = (
                f"{settings.PUBLIC_WEB_URL.rstrip('/')}/"
                f"?mode=resetPassword&oobCode={raw_token}"
            )

            # 📧 Send the email (works even in prod)
            await send_reset_email(normalized_email, reset_url)

            if debug_mode:
                # DEV MODE — print the reset link so you can test the flow
                print("=" * 70, flush=True)
                print("[AUTH-DEBUG] password reset link:", flush=True)
                print(f"  {reset_url}", flush=True)
                print(f"  token: {raw_token}", flush=True)
                print("=" * 70, flush=True)
                debug_token = raw_token
                debug_url = reset_url
            else:
                print(f"[AUTH] password reset requested for {body.email}", flush=True)
                # TODO production: send reset_url via SMTP

    resp = {"status": "ok", "message": "if the email exists, a reset link has been sent"}
    if debug_mode and debug_token:
        resp["debug_token"] = debug_token
        resp["reset_url"] = debug_url
    return resp


@app.get("/auth/verify-reset-token", tags=["auth"])
@limiter.limit("10/minute")
def verify_reset_token(request: Request, token: str):
    """
    Verify a reset token and return the user's email (for display).
    Mirrors Firebase verifyPasswordResetCode.
    """
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            "SELECT user_id, token_hash FROM auth_tokens "
            "WHERE token_lookup = %s AND kind = 'reset' "
            "AND revoked_at IS NULL AND expires_at > now() LIMIT 1",
            (_token_lookup(token),),
        )
        row = cur.fetchone()
        if not row or not verify_password(token, row["token_hash"]):
            raise HTTPException(status_code=400, detail="invalid or expired token")
        matched = row["user_id"]
        cur.execute("SELECT email FROM users WHERE id = %s", (matched,))
        u = cur.fetchone()
        if not u:
            raise HTTPException(status_code=404, detail="user not found")
        return {"email": u["email"]}


@app.post("/auth/reset-password", tags=["auth"])
@limiter.limit("5/minute")
def reset_password(request: Request, body: ResetPasswordRequest):
    """
    Verify a reset token, update the user's password, and revoke all refresh tokens.
    """
    if len(body.new_password) < 8:
        raise HTTPException(status_code=400, detail="password must be at least 8 characters")

    with get_conn() as conn, conn.cursor() as cur:
        # Select one candidate by SHA-256 selector, then verify the Argon2 hash.
        cur.execute(
            "SELECT id, user_id, token_hash FROM auth_tokens "
            "WHERE token_lookup = %s AND kind = 'reset' "
            "AND revoked_at IS NULL AND expires_at > now() LIMIT 1",
            (_token_lookup(body.token),),
        )
        match = cur.fetchone()
        if not match or not verify_password(body.token, match["token_hash"]):
            raise HTTPException(status_code=400, detail="invalid or expired reset token")

        new_hash = hash_password(body.new_password)

        # Update user's password
        cur.execute(
            "UPDATE users SET password_hash = %s WHERE id = %s",
            (new_hash, match["user_id"]),
        )

        # Revoke the reset token (single use)
        cur.execute(
            "UPDATE auth_tokens SET revoked_at = now() WHERE id = %s",
            (match["id"],),
        )

        # Revoke ALL refresh tokens for this user (forces re-login everywhere)
        cur.execute(
            "UPDATE auth_tokens SET revoked_at = now() "
            "WHERE user_id = %s AND kind = 'refresh' AND revoked_at IS NULL",
            (match["user_id"],),
        )

        conn.commit()

    return {"status": "ok", "message": "password updated; please log in again"}


# =====================================================================
# Products — write
# =====================================================================
class ProductCreate(BaseModel):
    name: str
    price: float
    description: str | None = None
    category: str | None = None
    main_category: str | None = None
    brand: str | None = None
    condition: str | None = None
    gender: str | None = None
    materials: list[str] | None = None
    available_colors: list[str] | None = None
    available_alphasize: list[str] | None = None
    stock: int = 0
    shipping_days: str | None = None
    images: list[str] | None = None
    seller_whatsapp: str | None = None
    seller_number: str | None = None
    location: str | None = None


class ProductUpdate(BaseModel):
    name: str | None = None
    price: float | None = None
    all_products: bool | None = None
    description: str | None = None
    category: str | None = None
    main_category: str | None = None
    brand: str | None = None
    condition: str | None = None
    gender: str | None = None
    materials: list[str] | None = None
    available_colors: list[str] | None = None
    available_alphasize: list[str] | None = None
    stock: int | None = None
    shipping_days: str | None = None
    images: list[str] | None = None
    location: str | None = None
    is_online: bool | None = None
    boosted: bool | None = None
    new_in: bool | None = None
    top_selling: bool | None = None
    status: str | None = None


@app.post("/products", tags=["products"], status_code=201)
def create_product(body: ProductCreate, user: dict = Depends(get_current_user)):
    """Create a new product. The seller is the authenticated user."""
    if not body.name or len(body.name.strip()) < 2:
        raise HTTPException(status_code=400, detail="name required")
    if body.price < 0:
        raise HTTPException(status_code=400, detail="price must be >= 0")

    product_id = uuid.uuid4().hex

    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            """INSERT INTO products (
                id, seller_id, seller_name, name, description, price,
                category, main_category, brand, condition, gender,
                materials, available_colors, available_alphasize,
                stock, shipping_days, images, location,
                all_products, is_online, status, created_at
            ) VALUES (
                %s, %s, %s, %s, %s, %s,
                %s, %s, %s, %s, %s,
                %s, %s, %s,
                %s, %s, %s, %s,
                TRUE, TRUE, 'active', now()
            ) RETURNING *""",
            (
                product_id,
                user["id"],
                user["display_name"],
                body.name.strip(),
                body.description,
                body.price,
                body.category,
                body.main_category,
                body.brand,
                body.condition,
                body.gender,
                body.materials,
                body.available_colors,
                body.available_alphasize,
                body.stock,
                body.shipping_days,
                body.images,
                body.location,
            ),
        )
        row = cur.fetchone()
        conn.commit()

    return row


@app.patch("/products/{product_id}", tags=["products"])
def update_product(
    product_id: str,
    body: ProductUpdate,
    user: dict = Depends(get_current_user),
):
    """Update a product. Only the seller or an admin can update."""
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute("SELECT seller_id FROM products WHERE id = %s", (product_id,))
        row = cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="product not found")

        if row["seller_id"] != user["id"] and not user["is_admin"]:
            raise HTTPException(status_code=403, detail="not your product")

        # Sellers may edit product content, but cannot approve, boost or rank listings.
        fields = body.model_dump(exclude_unset=True)
        admin_only_fields = {"all_products", "boosted", "new_in", "top_selling", "status"}
        if not user.get("is_admin") and admin_only_fields.intersection(fields):
            raise HTTPException(status_code=403, detail="moderation fields are admin-only")
        if not fields:
            raise HTTPException(status_code=400, detail="no fields to update")

        set_parts = []
        params: list = []
        for col, val in fields.items():
            set_parts.append(f"{col} = %s")
            params.append(val)
        set_parts.append("last_active = now()")
        params.append(product_id)

        sql = f"UPDATE products SET {', '.join(set_parts)} WHERE id = %s RETURNING *"
        cur.execute(sql, params)
        updated = cur.fetchone()
        conn.commit()

    return updated


@app.delete("/products/{product_id}", tags=["products"])
def delete_product(product_id: str, user: dict = Depends(get_current_user)):
    """Soft-delete a product (status -> 'deleted'). Owner or admin only."""
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute("SELECT seller_id FROM products WHERE id = %s", (product_id,))
        row = cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="product not found")

        if row["seller_id"] != user["id"] and not user["is_admin"]:
            raise HTTPException(status_code=403, detail="not your product")

        cur.execute(
            "UPDATE products SET status = 'deleted', is_online = FALSE "
            "WHERE id = %s RETURNING id, status, is_online",
            (product_id,),
        )
        result = cur.fetchone()
        conn.commit()

    return {"status": "ok", "product": result}


@app.post("/products/{product_id}/view", tags=["products"])
def record_product_view(product_id: str, user: dict = Depends(get_current_user)):
    """Record a product view. Deduped by (product_id, user_id)."""
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute("SELECT id FROM products WHERE id = %s", (product_id,))
        if not cur.fetchone():
            raise HTTPException(status_code=404, detail="product not found")

        # Insert view (dedup via UNIQUE constraint), then increment counter
        cur.execute(
            "INSERT INTO product_views (id, product_id, user_id, viewed_at) "
            "VALUES (%s, %s, %s, now()) "
            "ON CONFLICT (product_id, user_id) DO NOTHING",
            (uuid.uuid4().hex, product_id, user["id"]),
        )
        inserted = cur.rowcount > 0

        if inserted:
            cur.execute(
                "UPDATE products SET view_count = COALESCE(view_count, 0) + 1 WHERE id = %s",
                (product_id,),
            )

        conn.commit()

        cur.execute("SELECT view_count FROM products WHERE id = %s", (product_id,))
        vc = cur.fetchone()["view_count"]

    return {"status": "ok", "inserted": inserted, "view_count": vc}


# =====================================================================
# Orders — write
# =====================================================================
class OrderCreate(BaseModel):
    product_id: str
    buyer_phone: str
    address: str
    buyer_notes: str | None = None


class OrderStatusUpdate(BaseModel):
    status: str
    note: str | None = None


class CartItemCreate(BaseModel):
    product_id: str
    quantity: int = Field(default=1, ge=1, le=99)


class CartItemUpdate(BaseModel):
    quantity: int = Field(ge=1, le=99)


class CartCheckoutRequest(BaseModel):
    buyer_phone: str
    address: str
    buyer_notes: str | None = None


def _lock_user_cart(cur, user_id: str) -> None:
    """Serialize cart mutations for one buyer without blocking other buyers."""
    cur.execute("SELECT pg_advisory_xact_lock(hashtextextended(%s, 0))", (user_id,))


@app.get("/cart", tags=["cart"])
def list_cart(user: dict = Depends(get_current_user)):
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            """SELECT ci.id, ci.product_id, ci.quantity, ci.created_at, ci.updated_at,
                      p.name AS product_name, p.price, p.images, p.stock, p.status,
                      p.seller_id, p.seller_name
               FROM cart_items ci
               LEFT JOIN products p ON p.id = ci.product_id
               WHERE ci.user_id = %s
               ORDER BY ci.updated_at DESC""",
            (user["id"],),
        )
        return cur.fetchall()


@app.post("/cart/items", tags=["cart"], status_code=201)
def add_cart_item(body: CartItemCreate, user: dict = Depends(get_current_user)):
    with get_conn() as conn, conn.cursor() as cur:
        _lock_user_cart(cur, user["id"])
        cur.execute(
            "SELECT id, seller_id, name, stock, status FROM products WHERE id = %s FOR UPDATE",
            (body.product_id,),
        )
        product = cur.fetchone()
        if not product or product["status"] != "active":
            raise HTTPException(status_code=404, detail="product is not available")
        if product["seller_id"] == user["id"]:
            raise HTTPException(status_code=400, detail="you cannot add your own product")
        stock = int(product["stock"] or 0)
        if stock < 1:
            raise HTTPException(status_code=409, detail="product is out of stock")

        cur.execute(
            "SELECT id, quantity FROM cart_items WHERE user_id = %s AND product_id = %s FOR UPDATE",
            (user["id"], body.product_id),
        )
        existing = cur.fetchone()
        quantity = int(existing["quantity"] if existing else 0) + body.quantity
        if quantity > stock:
            raise HTTPException(status_code=409, detail=f"only {stock} unit(s) are available")
        if existing:
            cur.execute(
                "UPDATE cart_items SET quantity = %s, updated_at = now() "
                "WHERE id = %s RETURNING *",
                (quantity, existing["id"]),
            )
        else:
            cur.execute(
                "INSERT INTO cart_items (id, user_id, product_id, quantity) "
                "VALUES (%s, %s, %s, %s) RETURNING *",
                (uuid.uuid4().hex, user["id"], body.product_id, quantity),
            )
        row = cur.fetchone()
        conn.commit()
    return row


@app.patch("/cart/items/{item_id}", tags=["cart"])
def update_cart_item(item_id: str, body: CartItemUpdate, user: dict = Depends(get_current_user)):
    with get_conn() as conn, conn.cursor() as cur:
        _lock_user_cart(cur, user["id"])
        cur.execute(
            """SELECT ci.product_id FROM cart_items ci
               WHERE ci.id = %s AND ci.user_id = %s""",
            (item_id, user["id"]),
        )
        item = cur.fetchone()
        if not item:
            raise HTTPException(status_code=404, detail="cart item not found")
        cur.execute(
            "SELECT stock, status FROM products WHERE id = %s FOR UPDATE",
            (item["product_id"],),
        )
        product = cur.fetchone()
        if not product or product["status"] != "active":
            raise HTTPException(status_code=409, detail="product is no longer available")
        if body.quantity > int(product["stock"] or 0):
            raise HTTPException(status_code=409, detail="requested quantity exceeds available stock")
        cur.execute(
            "UPDATE cart_items SET quantity = %s, updated_at = now() "
            "WHERE id = %s AND user_id = %s RETURNING *",
            (body.quantity, item_id, user["id"]),
        )
        row = cur.fetchone()
        conn.commit()
    return row


@app.delete("/cart/items/{item_id}", tags=["cart"])
def remove_cart_item(item_id: str, user: dict = Depends(get_current_user)):
    with get_conn() as conn, conn.cursor() as cur:
        _lock_user_cart(cur, user["id"])
        cur.execute(
            "DELETE FROM cart_items WHERE id = %s AND user_id = %s RETURNING id",
            (item_id, user["id"]),
        )
        if not cur.fetchone():
            raise HTTPException(status_code=404, detail="cart item not found")
        conn.commit()
    return {"deleted": True}


@app.delete("/cart", tags=["cart"])
def clear_cart(user: dict = Depends(get_current_user)):
    with get_conn() as conn, conn.cursor() as cur:
        _lock_user_cart(cur, user["id"])
        cur.execute("DELETE FROM cart_items WHERE user_id = %s", (user["id"],))
        deleted = cur.rowcount
        conn.commit()
    return {"deleted_count": deleted}


@app.post("/cart/checkout", tags=["cart"], status_code=201)
def checkout_cart(body: CartCheckoutRequest, user: dict = Depends(get_current_user)):
    """Atomically create one authoritative order per cart line and clear the cart."""
    phone = body.buyer_phone.strip()
    address = body.address.strip()
    if len(phone) < 7 or len(phone) > 32:
        raise HTTPException(status_code=400, detail="valid buyer_phone required")
    if not address:
        raise HTTPException(status_code=400, detail="delivery address required")

    created_orders = []
    total_amount = 0
    with get_conn() as conn, conn.cursor() as cur:
        _lock_user_cart(cur, user["id"])
        cur.execute(
            "SELECT id, product_id, quantity FROM cart_items "
            "WHERE user_id = %s ORDER BY product_id FOR UPDATE",
            (user["id"],),
        )
        items = cur.fetchall()
        if not items:
            raise HTTPException(status_code=400, detail="your cart is empty")

        for item in items:
            quantity = int(item["quantity"])
            cur.execute(
                """SELECT id, seller_id, seller_name, name, price, images, stock, status
                   FROM products WHERE id = %s FOR UPDATE""",
                (item["product_id"],),
            )
            product = cur.fetchone()
            if not product or product["status"] != "active":
                raise HTTPException(status_code=409, detail="a cart product is no longer available")
            if product["seller_id"] == user["id"]:
                raise HTTPException(status_code=400, detail="your cart contains your own product")
            if int(product["stock"] or 0) < quantity:
                raise HTTPException(status_code=409, detail=f"insufficient stock for {product['name']}")

            cur.execute(
                "UPDATE products SET stock = stock - %s "
                "WHERE id = %s AND stock >= %s RETURNING stock",
                (quantity, product["id"], quantity),
            )
            if not cur.fetchone():
                raise HTTPException(status_code=409, detail=f"insufficient stock for {product['name']}")

            order_id = uuid.uuid4().hex
            line_total = product["price"] * quantity
            total_amount += line_total
            history = [{
                "status": "pending",
                "note": "Order placed from cart",
                "timestamp": datetime.now(timezone.utc).isoformat(),
            }]
            cur.execute(
                """INSERT INTO orders (
                    id, buyer_id, seller_id, product_id, buyer_name, buyer_phone,
                    buyer_notes, seller_name, product_name, item_images, price,
                    address, status, status_history, created_at, total_items
                ) VALUES (
                    %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s,
                    %s, 'pending', %s, now(), %s
                ) RETURNING *""",
                (
                    order_id, user["id"], product["seller_id"], product["id"],
                    user.get("display_name") or "Customer", phone, body.buyer_notes,
                    product["seller_name"], product["name"], product["images"] or [],
                    line_total, address, Jsonb(history), quantity,
                ),
            )
            created_orders.append(cur.fetchone())

        cur.execute("DELETE FROM cart_items WHERE user_id = %s", (user["id"],))
        conn.commit()

    return {"orders": created_orders, "order_count": len(created_orders), "total_amount": total_amount}


def _allowed_next_order_statuses(current: str, user: dict, order: dict) -> set[str]:
    """Return the state transitions permitted for this order participant."""
    if user.get("is_admin"):
        return set()
    # Shipping and delivery completion are exclusively courier workflow transitions.
    seller_transitions = {
        "pending": {"confirmed", "cancelled"},
        "confirmed": {"cancelled"},
    }
    buyer_transitions = {
        "pending": {"cancelled"},
    }
    if user.get("id") == order.get("seller_id"):
        return seller_transitions.get(current, set())
    if user.get("id") == order.get("buyer_id"):
        return buyer_transitions.get(current, set())
    raise HTTPException(status_code=403, detail="not your order")


@app.post("/orders", tags=["orders"], status_code=201)
def create_order(body: OrderCreate, user: dict = Depends(get_current_user)):
    """Create a one-item order using authoritative product data from PostgreSQL."""
    phone = body.buyer_phone.strip()
    address = body.address.strip()
    if len(phone) < 7 or len(phone) > 32:
        raise HTTPException(status_code=400, detail="valid buyer_phone required")
    if not address:
        raise HTTPException(status_code=400, detail="delivery address required")

    with get_conn() as conn, conn.cursor() as cur:
        # Lock the product row so concurrent orders cannot oversell the last unit.
        cur.execute(
            "SELECT id, seller_id, seller_name, name, price, images, stock, status "
            "FROM products WHERE id = %s FOR UPDATE",
            (body.product_id,),
        )
        product = cur.fetchone()
        if not product or product["status"] != "active" or product["name"] == "[deleted product]":
            raise HTTPException(status_code=404, detail="product is not available")
        if product["seller_id"] == user["id"]:
            raise HTTPException(status_code=400, detail="you cannot order your own product")
        if int(product["stock"] or 0) < 1:
            raise HTTPException(status_code=409, detail="product is out of stock")

        cur.execute(
            "UPDATE products SET stock = stock - 1 WHERE id = %s AND stock > 0 RETURNING stock",
            (body.product_id,),
        )
        if not cur.fetchone():
            raise HTTPException(status_code=409, detail="product is out of stock")

        order_id = uuid.uuid4().hex
        initial_history = [{
            "status": "pending",
            "note": "Order placed",
            "timestamp": datetime.now(timezone.utc).isoformat(),
        }]
        cur.execute(
            """INSERT INTO orders (
                id, buyer_id, seller_id, product_id, buyer_name, buyer_phone,
                buyer_notes, seller_name, product_name, item_images, price,
                address, status, status_history, created_at
            ) VALUES (
                %s, %s, %s, %s, %s, %s,
                %s, %s, %s, %s, %s,
                %s, 'pending', %s, now()
            ) RETURNING *""",
            (
                order_id, user["id"], product["seller_id"], body.product_id,
                user.get("display_name") or "Customer", phone,
                body.buyer_notes, product["seller_name"], product["name"],
                product["images"] or [], product["price"], address,
                Jsonb(initial_history),
            ),
        )
        row = cur.fetchone()
        conn.commit()

    return row

@app.patch("/orders/{order_id}/status", tags=["orders"])
def update_order_status(
    order_id: str,
    body: OrderStatusUpdate,
    user: dict = Depends(get_current_user),
):
    """Apply a role-aware order transition; participants cannot impersonate each other."""
    requested = body.status.strip().lower()
    allowed_statuses = {"pending", "confirmed", "shipped", "delivered", "cancelled"}
    if requested not in allowed_statuses:
        raise HTTPException(status_code=400, detail="invalid order status")

    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            "SELECT buyer_id, seller_id, product_id, status, status_history, total_items, delivery_status "
            "FROM orders WHERE id = %s FOR UPDATE",
            (order_id,),
        )
        row = cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="order not found")

        current = str(row["status"] or "pending").strip().lower()
        allowed_next = _allowed_next_order_statuses(current, user, row)
        if requested not in allowed_next:
            raise HTTPException(status_code=409, detail=f"invalid transition: {current} -> {requested}")
        if requested == "cancelled" and row.get("delivery_status") in ("accepted", "picked_up", "out_for_delivery"):
            raise HTTPException(status_code=409, detail="contact the assigned courier or support before cancelling an active delivery")

        history = list(row["status_history"] or [])
        history.append({
            "status": requested,
            "note": body.note or f"Status changed to {requested}",
            "timestamp": datetime.now(timezone.utc).isoformat(),
        })

        cur.execute(
            "UPDATE orders SET status = %s, status_history = %s, "
            "delivery_status = CASE WHEN %s = 'cancelled' AND delivery_status IN ('requested', 'assigned') "
            "THEN 'cancelled' ELSE delivery_status END, "
            "delivery_partner_id = CASE WHEN %s = 'cancelled' AND delivery_status IN ('requested', 'assigned') "
            "THEN NULL ELSE delivery_partner_id END WHERE id = %s RETURNING *",
            (requested, Jsonb(history), requested, requested, order_id),
        )
        updated = cur.fetchone()

        # A cancelled order releases its reserved unit exactly once.
        if requested == "cancelled" and row["product_id"]:
            cur.execute(
                "UPDATE products SET stock = COALESCE(stock, 0) + %s WHERE id = %s",
                (max(1, int(row.get("total_items") or 1)), row["product_id"]),
            )
        conn.commit()

    return updated

@app.delete("/orders/{order_id}", tags=["orders"])
def hide_order(order_id: str, user: dict = Depends(get_current_user)):
    """Soft-hide an order for the current user (buyer or seller)."""
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            "SELECT buyer_id, seller_id FROM orders WHERE id = %s", (order_id,)
        )
        row = cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="order not found")

        if user["id"] == row["buyer_id"]:
            cur.execute(
                "UPDATE orders SET hidden_for_buyer = TRUE WHERE id = %s RETURNING id, hidden_for_buyer",
                (order_id,),
            )
        elif user["id"] == row["seller_id"]:
            cur.execute(
                "UPDATE orders SET hidden_for_seller = TRUE WHERE id = %s RETURNING id, hidden_for_seller",
                (order_id,),
            )
        elif user["is_admin"]:
            cur.execute(
                "UPDATE orders SET hidden_for_buyer = TRUE, hidden_for_seller = TRUE "
                "WHERE id = %s RETURNING id, hidden_for_buyer, hidden_for_seller",
                (order_id,),
            )
        else:
            raise HTTPException(status_code=403, detail="not your order")

        result = cur.fetchone()
        conn.commit()

    return {"status": "ok", "order": result}


# =====================================================================
# Wishlist — write
# =====================================================================
@app.post("/wishlist/{product_id}", tags=["wishlist"], status_code=201)
def add_to_wishlist(product_id: str, user: dict = Depends(get_current_user)):
    """Add a product to the current user's wishlist. Deduped."""
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute("SELECT id FROM products WHERE id = %s", (product_id,))
        if not cur.fetchone():
            raise HTTPException(status_code=404, detail="product not found")

        cur.execute(
            "INSERT INTO wishlist (id, user_id, product_id, created_at) "
            "VALUES (%s, %s, %s, now()) "
            "ON CONFLICT (user_id, product_id) DO NOTHING RETURNING id",
            (uuid.uuid4().hex, user["id"], product_id),
        )
        row = cur.fetchone()
        conn.commit()

    if row:
        return {"status": "added", "wishlist_id": row["id"]}
    return {"status": "already_in_wishlist"}


@app.delete("/wishlist/{product_id}", tags=["wishlist"])
def remove_from_wishlist(product_id: str, user: dict = Depends(get_current_user)):
    """Remove a product from the current user's wishlist."""
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            "DELETE FROM wishlist WHERE user_id = %s AND product_id = %s RETURNING id",
            (user["id"], product_id),
        )
        row = cur.fetchone()
        conn.commit()

    if not row:
        raise HTTPException(status_code=404, detail="not in wishlist")
    return {"status": "removed"}


# =====================================================================
# Addresses — write
# =====================================================================
class AddressCreate(BaseModel):
    label: str | None = None
    city: str | None = None
    region: str | None = None
    district: str | None = None
    street_address: str | None = None
    house_no: str | None = None
    landmark: str | None = None
    phone: str | None = None
    notes: str | None = None


class AddressUpdate(BaseModel):
    label: str | None = None
    city: str | None = None
    region: str | None = None
    district: str | None = None
    street_address: str | None = None
    house_no: str | None = None
    landmark: str | None = None
    phone: str | None = None
    notes: str | None = None


@app.post("/addresses", tags=["addresses"], status_code=201)
def create_address(body: AddressCreate, user: dict = Depends(get_current_user)):
    """Create a new delivery address for the current user."""
    addr_id = uuid.uuid4().hex
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            """INSERT INTO addresses (
                id, user_id, label, city, region, district, street_address,
                house_no, landmark, phone, notes, created_at
            ) VALUES (
                %s, %s, %s, %s, %s, %s, %s,
                %s, %s, %s, %s, now()
            ) RETURNING *""",
            (
                addr_id, user["id"], body.label, body.city, body.region, body.district,
                body.street_address, body.house_no, body.landmark,
                body.phone, body.notes,
            ),
        )
        row = cur.fetchone()
        conn.commit()
    return row


@app.patch("/addresses/{address_id}", tags=["addresses"])
def update_address(
    address_id: str,
    body: AddressUpdate,
    user: dict = Depends(get_current_user),
):
    """Update own address. Owner or admin only."""
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute("SELECT user_id FROM addresses WHERE id = %s", (address_id,))
        row = cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="address not found")

        if row["user_id"] != user["id"] and not user["is_admin"]:
            raise HTTPException(status_code=403, detail="not your address")

        fields = body.model_dump(exclude_unset=True)
        if not fields:
            raise HTTPException(status_code=400, detail="no fields to update")

        set_parts = [f"{c} = %s" for c in fields]
        params = list(fields.values())
        params.append(address_id)

        cur.execute(
            f"UPDATE addresses SET {', '.join(set_parts)} WHERE id = %s RETURNING *",
            params,
        )
        updated = cur.fetchone()
        conn.commit()
    return updated


@app.delete("/addresses/{address_id}", tags=["addresses"])
def delete_address(address_id: str, user: dict = Depends(get_current_user)):
    """Delete own address. Owner or admin only."""
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute("SELECT user_id FROM addresses WHERE id = %s", (address_id,))
        row = cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="address not found")

        if row["user_id"] != user["id"] and not user["is_admin"]:
            raise HTTPException(status_code=403, detail="not your address")

        cur.execute("DELETE FROM addresses WHERE id = %s", (address_id,))
        conn.commit()
    return {"status": "deleted"}


# =====================================================================
# Chats — write
# =====================================================================
class ChatCreate(BaseModel):
    seller_id: str | None = None
    buyer_id: str | None = None
    product_id: str | None = None
    product_name: str | None = None
    price: float | None = None
    item_images: list[str] | None = None


class ChatMessageCreate(BaseModel):
    text: str
    image_url: str | None = None


@app.post("/chats", tags=["chats"], status_code=201)
def create_chat(body: ChatCreate, user: dict = Depends(get_current_user)):
    """Create or find a chat between the current user and the other party.

    Supports BOTH directions:
      • Buyer taps "Chat with seller" → sends seller_id
      • Seller taps "Message buyer"   → sends buyer_id
    If both buyer_id and seller_id are provided, use them as-is (the caller
    must be one of them).
    """
    # ── Determine actual buyer_id / seller_id ──
    if body.buyer_id and body.seller_id:
        actual_buyer = body.buyer_id
        actual_seller = body.seller_id
        if user["id"] not in (actual_buyer, actual_seller):
            raise HTTPException(status_code=403, detail="not your chat")
        if actual_buyer == actual_seller:
            raise HTTPException(status_code=400, detail="cannot chat with yourself")
    elif body.seller_id:
        # Legacy: caller is the buyer
        if body.seller_id == user["id"]:
            raise HTTPException(status_code=400, detail="cannot chat with yourself")
        actual_buyer = user["id"]
        actual_seller = body.seller_id
    elif body.buyer_id:
        # Seller messaging the buyer
        if body.buyer_id == user["id"]:
            raise HTTPException(status_code=400, detail="cannot chat with yourself")
        actual_buyer = body.buyer_id
        actual_seller = user["id"]
    else:
        raise HTTPException(status_code=400, detail="seller_id or buyer_id required")

    with get_conn() as conn, conn.cursor() as cur:
        cur.execute("SELECT id, display_name FROM users WHERE id = %s", (actual_seller,))
        seller = cur.fetchone()
        if not seller:
            raise HTTPException(status_code=404, detail="seller not found")

        # Dedup: return existing chat for same buyer+seller+product
        cur.execute(
            "SELECT * FROM chats WHERE buyer_id = %s AND seller_id = %s "
            "AND COALESCE(product_id,'') = COALESCE(%s,'') LIMIT 1",
            (actual_buyer, actual_seller, body.product_id),
        )
        existing = cur.fetchone()
        if existing:
            return existing

        chat_id = uuid.uuid4().hex
        cur.execute(
            """INSERT INTO chats (
                id, buyer_id, seller_id, product_id, product_name, price,
                item_images, created_at
            ) VALUES (
                %s, %s, %s, %s, %s, %s, %s, now()
            ) RETURNING *""",
            (
                chat_id, actual_buyer, actual_seller, body.product_id,
                body.product_name, body.price, body.item_images,
            ),
        )
        row = cur.fetchone()
        conn.commit()
    return row


@app.post("/chats/{chat_id}/messages", tags=["chats"], status_code=201)
def send_chat_message(
    chat_id: str,
    body: ChatMessageCreate,
    user: dict = Depends(get_current_user),
):
    """Send a message in a chat. Only buyer or seller of that chat can send."""
    if not body.text or not body.text.strip():
        raise HTTPException(status_code=400, detail="text required")

    with get_conn() as conn, conn.cursor() as cur:
        cur.execute("SELECT buyer_id, seller_id FROM chats WHERE id = %s", (chat_id,))
        chat = cur.fetchone()
        if not chat:
            raise HTTPException(status_code=404, detail="chat not found")
        if user["id"] not in (chat["buyer_id"], chat["seller_id"]):
            raise HTTPException(status_code=403, detail="not your chat")

        msg_id = uuid.uuid4().hex
        cur.execute(
            """INSERT INTO chat_messages (
                id, chat_id, sender_id, sender_name, text, image_url, created_at
            ) VALUES (%s, %s, %s, %s, %s, %s, now()) RETURNING *""",
            (
                msg_id, chat_id, user["id"], user["display_name"],
                body.text.strip(), body.image_url,
            ),
        )
        row = cur.fetchone()

        # Update chat's last_message
        cur.execute(
            "UPDATE chats SET last_message = %s, last_message_time = now() WHERE id = %s",
            (body.text.strip(), chat_id),
        )
        conn.commit()
    return row


@app.post("/chats/{chat_id}/read", tags=["chats"])
def mark_chat_read(chat_id: str, user: dict = Depends(get_current_user)):
    """Mark the chat as read by the current user (updates last_message_seen_by)."""
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute("SELECT buyer_id, seller_id, last_message_seen_by FROM chats WHERE id = %s", (chat_id,))
        chat = cur.fetchone()
        if not chat:
            raise HTTPException(status_code=404, detail="chat not found")
        if user["id"] not in (chat["buyer_id"], chat["seller_id"]):
            raise HTTPException(status_code=403, detail="not your chat")

        seen = set(chat["last_message_seen_by"] or [])
        seen.add(user["id"])

        cur.execute(
            "UPDATE chats SET last_message_seen_by = %s WHERE id = %s RETURNING id, last_message_seen_by",
            (list(seen), chat_id),
        )
        result = cur.fetchone()
        conn.commit()
    return {"status": "ok", "chat": result}


# =====================================================================
# Support — write
# =====================================================================
class SupportMessageCreate(BaseModel):
    text: str


@app.post("/support", tags=["support"], status_code=201)
def create_support_thread(user: dict = Depends(get_current_user)):
    """Open a support thread for the current user (or return the existing active one)."""
    with get_conn() as conn, conn.cursor() as cur:
        # Return existing active thread if any
        cur.execute(
            "SELECT * FROM support_chats WHERE user_id = %s AND is_active = TRUE "
            "ORDER BY created_at DESC LIMIT 1",
            (user["id"],),
        )
        existing = cur.fetchone()
        if existing:
            return existing

        thread_id = uuid.uuid4().hex
        cur.execute(
            """INSERT INTO support_chats (
                id, user_id, is_active, unread_for_admin, unread_for_user, created_at
            ) VALUES (%s, %s, TRUE, 0, 0, now()) RETURNING *""",
            (thread_id, user["id"]),
        )
        row = cur.fetchone()
        conn.commit()
    return row


@app.post("/support/{thread_id}/messages", tags=["support"], status_code=201)
def send_support_message(
    thread_id: str,
    body: SupportMessageCreate,
    user: dict = Depends(get_current_user),
):
    """Send a support message. Owner of the thread or an admin can send."""
    if not body.text or not body.text.strip():
        raise HTTPException(status_code=400, detail="text required")

    with get_conn() as conn, conn.cursor() as cur:
        cur.execute("SELECT user_id, is_active FROM support_chats WHERE id = %s", (thread_id,))
        thread = cur.fetchone()
        if not thread:
            raise HTTPException(status_code=404, detail="support thread not found")
        if not thread["is_active"]:
            raise HTTPException(status_code=400, detail="thread is closed")
        if thread["user_id"] != user["id"] and not user["is_admin"]:
            raise HTTPException(status_code=403, detail="not your thread")

        sender_type = "admin" if user["is_admin"] else "user"
        msg_id = uuid.uuid4().hex
        cur.execute(
            """INSERT INTO support_messages (
                id, thread_id, sender_type, sender_id, sender_name, text, created_at
            ) VALUES (%s, %s, %s, %s, %s, %s, now()) RETURNING *""",
            (
                msg_id, thread_id, sender_type, user["id"],
                user["display_name"], body.text.strip(),
            ),
        )
        row = cur.fetchone()

        cur.execute(
            "UPDATE support_chats SET last_message = %s, last_chat_time = now() WHERE id = %s",
            (body.text.strip(), thread_id),
        )
        conn.commit()
        # fix18-support-hook: in-app + push notifications
    try:
        _uids = []
        if sender_type == "user":
            with get_conn() as _c, _c.cursor() as _cu:
                _cu.execute("SELECT id FROM users WHERE is_admin = TRUE")
                _uids = [r["id"] for r in _cu.fetchall()]
            _t = "New support message"
            _b = str(user.get("display_name") or "User") + ": " + body.text.strip()[:80]
        else:
            _uids = [thread["user_id"]]
            _t = "ZanNext Support"
            _b = body.text.strip()[:80]
        import uuid as _uuid
        for _u in _uids:
            with get_conn() as _c, _c.cursor() as _cu:
                _cu.execute("INSERT INTO notifications (id, user_id, title, body, type, is_read, created_at) "
                            "VALUES (%s, %s, %s, %s, 'message', FALSE, now())",
                            (_uuid.uuid4().hex, _u, _t, _b))
                _c.commit()
        zn_push(_uids, _t, _b, {"route": "SupportChat", "threadId": thread_id})
    except Exception:
        pass
    return row


# =====================================================================
# Reviews — write
# =====================================================================
class ReviewCreate(BaseModel):
    rating: int
    message: str | None = None


@app.post("/products/{product_id}/reviews", tags=["reviews"], status_code=201)
def create_review(
    product_id: str,
    body: ReviewCreate,
    user: dict = Depends(get_current_user),
):
    """Create one review per buyer after a delivered order."""
    if not (1 <= body.rating <= 5):
        raise HTTPException(status_code=400, detail="rating must be 1-5")
    message = (body.message or "").strip()
    if len(message) > 2000:
        raise HTTPException(status_code=400, detail="review message is too long")

    with get_conn() as conn, conn.cursor() as cur:
        cur.execute("SELECT id, seller_id FROM products WHERE id = %s", (product_id,))
        product = cur.fetchone()
        if not product:
            raise HTTPException(status_code=404, detail="product not found")
        if product["seller_id"] == user["id"]:
            raise HTTPException(status_code=403, detail="sellers cannot review their own products")

        cur.execute(
            "SELECT id FROM orders WHERE buyer_id = %s AND product_id = %s "
            "AND lower(status) = 'delivered' LIMIT 1",
            (user["id"], product_id),
        )
        if not cur.fetchone():
            raise HTTPException(status_code=403, detail="a delivered order is required to review this product")

        cur.execute(
            "SELECT id FROM reviews WHERE product_id = %s AND reviewer_id = %s LIMIT 1",
            (product_id, user["id"]),
        )
        if cur.fetchone():
            raise HTTPException(status_code=409, detail="you have already reviewed this product")

        review_id = uuid.uuid4().hex
        cur.execute(
            """INSERT INTO reviews (
                id, product_id, seller_id, reviewer_id, reviewers_name,
                reviewers_image, rating, message, created_at
            ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, now()) RETURNING *""",
            (
                review_id, product_id, product["seller_id"], user["id"],
                user.get("display_name") or "Customer", user.get("photo_url"),
                body.rating, message or None,
            ),
        )
        row = cur.fetchone()

        cur.execute(
            "SELECT AVG(rating)::numeric(2,1) AS avg, COUNT(*) AS n FROM reviews WHERE product_id = %s",
            (product_id,),
        )
        aggregate = cur.fetchone()
        cur.execute(
            "UPDATE products SET rating = COALESCE(%s, 0), reviews_count = %s WHERE id = %s",
            (aggregate["avg"], aggregate["n"], product_id),
        )
        conn.commit()

    # Notification delivery is best-effort and must not roll back a saved review.
    notification_title = "New product review"
    notification_body = f"{user.get('display_name') or 'A customer'} reviewed your product."
    try:
        with get_conn() as conn, conn.cursor() as cur:
            cur.execute(
                "INSERT INTO notifications (id, user_id, title, body, type, product_id, is_read, created_at) "
                "VALUES (%s, %s, %s, %s, 'review', %s, FALSE, now())",
                (uuid.uuid4().hex, product["seller_id"], notification_title, notification_body, product_id),
            )
            conn.commit()
        zn_push([product["seller_id"]], notification_title, notification_body,
                {"route": "ProductDetails", "productId": product_id})
    except Exception:
        pass
    return row

class ReviewReply(BaseModel):
    seller_reply: str


@app.patch("/reviews/{review_id}/reply", tags=["reviews"])
def reply_to_review(
    review_id: str,
    body: ReviewReply,
    user: dict = Depends(get_current_user),
):
    """Seller replies to a review on their own product."""
    text = body.seller_reply.strip()
    if not text:
        raise HTTPException(status_code=400, detail="reply text required")
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute("SELECT seller_id FROM reviews WHERE id = %s", (review_id,))
        row = cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="review not found")
        if row["seller_id"] != user["id"]:
            raise HTTPException(status_code=403, detail="not your review to reply to")
        cur.execute(
            "UPDATE reviews SET seller_reply = %s, seller_reply_date = now() "
            "WHERE id = %s RETURNING *",
            (text, review_id),
        )
        result = cur.fetchone()
        conn.commit()
    return result


@app.delete("/reviews/{review_id}", tags=["reviews"])
def delete_review(review_id: str, user: dict = Depends(get_current_user)):
    """Delete a review. Only the author or an admin can delete."""
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute("SELECT reviewer_id, product_id FROM reviews WHERE id = %s", (review_id,))
        row = cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="review not found")
        if row["reviewer_id"] != user["id"] and not user["is_admin"]:
            raise HTTPException(status_code=403, detail="not your review")

        cur.execute("DELETE FROM reviews WHERE id = %s", (review_id,))

        # Recompute aggregate
        cur.execute(
            "SELECT AVG(rating)::numeric(2,1) AS avg, COUNT(*) AS n FROM reviews WHERE product_id = %s",
            (row["product_id"],),
        )
        agg = cur.fetchone()
        cur.execute(
            "UPDATE products SET rating = COALESCE(%s, 0), reviews_count = %s WHERE id = %s",
            (agg["avg"], agg["n"], row["product_id"]),
        )
        conn.commit()
    return {"status": "deleted"}


# =====================================================================
# Notifications — write
# =====================================================================
@app.patch("/notifications/{notification_id}/read", tags=["notifications"])
def mark_notification_read(
    notification_id: str,
    user: dict = Depends(get_current_user),
):
    """Mark one notification as read. Only its owner can do this."""
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute("SELECT user_id FROM notifications WHERE id = %s", (notification_id,))
        row = cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="notification not found")
        if row["user_id"] != user["id"]:
            raise HTTPException(status_code=403, detail="not your notification")

        cur.execute(
            "UPDATE notifications SET is_read = TRUE WHERE id = %s RETURNING id, is_read",
            (notification_id,),
        )
        result = cur.fetchone()
        conn.commit()
    return {"status": "ok", "notification": result}


@app.post("/notifications/read-all", tags=["notifications"])
def mark_all_notifications_read(user: dict = Depends(get_current_user)):
    """Mark all notifications belonging to the current user as read."""
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            "UPDATE notifications SET is_read = TRUE "
            "WHERE user_id = %s AND is_read = FALSE",
            (user["id"],),
        )
        count = cur.rowcount
        conn.commit()
    return {"status": "ok", "marked_read": count}


# =====================================================================
# Admin — dashboard stats (Day 28)
# =====================================================================
@app.get("/admin/stats", tags=["admin"])
def admin_stats(user: dict = Depends(get_current_user)):
    """Dashboard stats for admin panel. Requires admin."""
    if not user.get("is_admin"):
        raise HTTPException(status_code=403, detail="admin only")

    with get_conn() as conn, conn.cursor() as cur:
        cur.execute("SELECT count(*) AS n FROM users WHERE email NOT LIKE 'deleted_%'")
        users = cur.fetchone()["n"]

        cur.execute("SELECT count(*) AS n FROM products WHERE name <> '[deleted product]'")
        products = cur.fetchone()["n"]

        cur.execute("SELECT count(*) AS n FROM orders")
        orders = cur.fetchone()["n"]

        cur.execute("SELECT count(*) AS n FROM support_chats WHERE unread_for_admin > 0")
        unread_support = cur.fetchone()["n"]

        cur.execute("SELECT count(*) AS n FROM products WHERE status = 'pending'")
        pending_products = cur.fetchone()["n"]
        cur.execute("SELECT count(*) AS n FROM support_chats")
        support_threads = cur.fetchone()["n"]

    return {
        "users": users,
        "products": products,
        "orders": orders,
        "unread_support": unread_support,
        "pending_products": pending_products,
"support_threads": support_threads,
    }


# =====================================================================
# Admin — dashboard lists (Day 28)
# =====================================================================
@app.get("/admin/recent-orders", tags=["admin"])
def admin_recent_orders(user: dict = Depends(get_current_user)):
    """5 latest orders for admin dashboard."""
    if not user.get("is_admin"):
        raise HTTPException(status_code=403, detail="admin only")
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            "SELECT id, buyer_id, seller_id, product_id, buyer_name, seller_name, "
            "product_name, item_images, price, address, status, created_at "
            "FROM orders ORDER BY created_at DESC NULLS LAST LIMIT 5"
        )
        return cur.fetchall()


@app.get("/admin/recent-users", tags=["admin"])
def admin_recent_users(user: dict = Depends(get_current_user)):
    """5 newest users for admin dashboard."""
    if not user.get("is_admin"):
        raise HTTPException(status_code=403, detail="admin only")
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            "SELECT id, email, display_name, photo_url, is_admin, is_online, created_at "
            "FROM users WHERE email NOT LIKE 'deleted_%' "
            "ORDER BY created_at DESC NULLS LAST LIMIT 5"
        )
        return cur.fetchall()


@app.get("/admin/top-products", tags=["admin"])
def admin_top_products(user: dict = Depends(get_current_user)):
    """5 most-viewed products for admin dashboard."""
    if not user.get("is_admin"):
        raise HTTPException(status_code=403, detail="admin only")
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            "SELECT id, seller_id, seller_name, name, price, images, "
            "view_count, rating, status, created_at "
            "FROM products WHERE name <> '[deleted product]' "
            "ORDER BY view_count DESC NULLS LAST LIMIT 5"
        )
        return cur.fetchall()


# =====================================================================
# Admin — all orders
# =====================================================================
@app.get("/admin/orders", tags=["admin"])
def admin_list_orders(
    user: dict = Depends(get_current_user),
    limit: int = Query(100, ge=1, le=500),
    offset: int = Query(0, ge=0),
):
    """All orders (admin only), newest first."""
    if not user.get("is_admin"):
        raise HTTPException(status_code=403, detail="admin only")
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            "SELECT id, buyer_id, seller_id, product_id, buyer_name, buyer_phone, "
            "seller_name, product_name, item_images, price, address, status, "
            "hidden_for_buyer, hidden_for_seller, created_at "
            "FROM orders ORDER BY created_at DESC NULLS LAST LIMIT %s OFFSET %s",
            (limit, offset),
        )
        return cur.fetchall()


# =====================================================================
# Admin — sellers (Day 28)
# =====================================================================
@app.get("/admin/sellers", tags=["admin"])
def admin_list_sellers(user: dict = Depends(get_current_user)):
    """List all non-admin users (potential sellers)."""
    if not user.get("is_admin"):
        raise HTTPException(status_code=403, detail="admin only")
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            "SELECT id, email, display_name, photo_url, phone_number, "
            "city, district, is_admin, is_online, "
            "COALESCE(is_verified, FALSE) AS is_verified, "
            "COALESCE(is_suspended, FALSE) AS is_suspended, "
            "created_at "
            "FROM users WHERE is_admin = FALSE "
            "AND email NOT LIKE 'deleted_%' "
            "ORDER BY created_at DESC NULLS LAST"
        )
        return cur.fetchall()


class AdminUserPatch(BaseModel):
    is_verified: bool | None = None
    is_suspended: bool | None = None


@app.patch("/admin/users/{user_id}", tags=["admin"])
def admin_patch_user(
    user_id: str,
    body: AdminUserPatch,
    user: dict = Depends(get_current_user),
):
    """Admin toggles seller verified / suspended flags."""
    if not user.get("is_admin"):
        raise HTTPException(status_code=403, detail="admin only")

    fields = body.model_dump(exclude_unset=True)
    if not fields:
        raise HTTPException(status_code=400, detail="no fields")

    set_parts = []
    params = []
    for col, val in fields.items():
        set_parts.append(f"{col} = %s")
        params.append(val)
    params.append(user_id)

    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            f"UPDATE users SET {', '.join(set_parts)} WHERE id = %s "
            f"RETURNING id, email, is_verified, is_suspended",
            params,
        )
        row = cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="user not found")
        conn.commit()
    return row


# =====================================================================
# Admin — support inbox (Day 28)
# =====================================================================
@app.get("/admin/support", tags=["admin"])
def admin_list_support(user: dict = Depends(get_current_user)):
    """All support threads (admin only), newest first."""
    if not user.get("is_admin"):
        raise HTTPException(status_code=403, detail="admin only")
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            "SELECT s.id, s.user_id, s.is_active, s.last_message, "
            "s.last_chat_time, s.unread_for_admin, s.unread_for_user, s.created_at, "
            "u.display_name AS user_name, u.email AS user_email, "
            "u.photo_url AS user_photo "
            "FROM support_chats s "
            "LEFT JOIN users u ON u.id = s.user_id "
            "ORDER BY s.last_chat_time DESC NULLS LAST LIMIT 100"
        )
        return cur.fetchall()


@app.patch("/admin/support/{thread_id}/read", tags=["admin"])
def admin_mark_support_read(
    thread_id: str,
    user: dict = Depends(get_current_user),
):
    """Mark a support thread as read by admin."""
    if not user.get("is_admin"):
        raise HTTPException(status_code=403, detail="admin only")
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            "UPDATE support_chats SET unread_for_admin = 0 "
            "WHERE id = %s RETURNING id, unread_for_admin",
            (thread_id,),
        )
        row = cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="thread not found")
        conn.commit()
        return row


@app.delete("/admin/support/{thread_id}", tags=["admin"])
def admin_delete_support_thread(
    thread_id: str,
    user: dict = Depends(get_current_user),
):
    """Delete a support thread and all its messages."""
    if not user.get("is_admin"):
        raise HTTPException(status_code=403, detail="admin only")
    with get_conn() as conn, conn.cursor() as cur:
        # ON DELETE CASCADE on support_messages.thread_id will handle messages
        cur.execute(
            "DELETE FROM support_chats WHERE id = %s RETURNING id",
            (thread_id,),
        )
        row = cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="thread not found")
        conn.commit()
        return {"status": "ok", "deleted": row["id"]}


# =====================================================================
# Admin — category upsert (Day 28)
# =====================================================================
class CategoryUpsert(BaseModel):
    label: str | None = None
    image_url: str | None = None
    route_name: str | None = None


@app.put("/categories/{category_key}", tags=["admin"])
@app.patch("/categories/{category_key}", tags=["admin"])
def upsert_category(
    category_key: str,
    body: CategoryUpsert,
    user: dict = Depends(get_current_user),
):
    """Upsert a category config row (admin only)."""
    if not user.get("is_admin"):
        raise HTTPException(status_code=403, detail="admin only")

    with get_conn() as conn, conn.cursor() as cur:
        # Upsert
        cur.execute(
            """INSERT INTO category_config (category_key, label, image_url, route_name, updated_at)
               VALUES (%s, %s, %s, %s, now())
               ON CONFLICT (category_key) DO UPDATE SET
                 label = COALESCE(EXCLUDED.label, category_config.label),
                 image_url = COALESCE(EXCLUDED.image_url, category_config.image_url),
                 route_name = COALESCE(EXCLUDED.route_name, category_config.route_name),
                 updated_at = now()
               RETURNING category_key, label, image_url, route_name, updated_at""",
            (category_key, body.label, body.image_url, body.route_name),
        )
        row = cur.fetchone()
        conn.commit()
        return row


# =====================================================================
# Admin — broadcast notification (Day 28)
# =====================================================================
class BroadcastRequest(BaseModel):
    title: str
    body: str
    type: str = "info"


@app.delete("/admin/users/{user_id}", tags=["admin"])
def admin_delete_user(user_id: str, user: dict = Depends(get_current_user)):
    """Admin-only hard delete. Refuses to delete self or last admin."""
    if not user.get("is_admin"):
        raise HTTPException(status_code=403, detail="admin only")
    if user_id == user["id"]:
        raise HTTPException(status_code=400, detail="cannot delete yourself")
    with get_conn() as conn, conn.cursor() as cur:
        # Check target exists
        cur.execute("SELECT is_admin FROM users WHERE id = %s", (user_id,))
        row = cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="user not found")
        # Prevent removing the last admin
        if row["is_admin"]:
            cur.execute("SELECT count(*) AS n FROM users WHERE is_admin = TRUE")
            n = cur.fetchone()["n"]
            if n <= 1:
                raise HTTPException(status_code=400, detail="cannot delete the last admin")
        cur.execute("DELETE FROM users WHERE id = %s", (user_id,))
        conn.commit()
    return {"status": "deleted", "user_id": user_id}


@app.delete("/admin/orders/{order_id}", tags=["admin"])
def admin_delete_order(order_id: str, user: dict = Depends(get_current_user)):
    """Admin-only hard delete of an order."""
    if not user.get("is_admin"):
        raise HTTPException(status_code=403, detail="admin only")
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute("SELECT id FROM orders WHERE id = %s", (order_id,))
        if not cur.fetchone():
            raise HTTPException(status_code=404, detail="order not found")
        cur.execute("DELETE FROM orders WHERE id = %s", (order_id,))
        conn.commit()
    return {"status": "deleted", "order_id": order_id}


@app.delete("/admin/products/{product_id}", tags=["admin"])
def admin_delete_product(product_id: str, user: dict = Depends(get_current_user)):
    """Admin-only hard delete of a product."""
    if not user.get("is_admin"):
        raise HTTPException(status_code=403, detail="admin only")
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute("SELECT id FROM products WHERE id = %s", (product_id,))
        if not cur.fetchone():
            raise HTTPException(status_code=404, detail="product not found")
        # Best effort: remove FK references (chat_messages, product_views may cascade)
        try:
            cur.execute("DELETE FROM product_views WHERE product_id = %s", (product_id,))
        except Exception:
            pass
        try:
            cur.execute("DELETE FROM wishlists WHERE product_id = %s", (product_id,))
        except Exception:
            pass
        cur.execute("DELETE FROM products WHERE id = %s", (product_id,))
        conn.commit()
    return {"status": "deleted", "product_id": product_id}


@app.post("/admin/broadcast", tags=["admin"])
def admin_broadcast(
    body: BroadcastRequest,
    user: dict = Depends(get_current_user),
):
    """Send a notification to all non-admin users."""
    if not user.get("is_admin"):
        raise HTTPException(status_code=403, detail="admin only")

    if not body.title.strip() or not body.body.strip():
        raise HTTPException(status_code=400, detail="title and body required")

    with get_conn() as conn, conn.cursor() as cur:
        # Fetch all non-admin, non-deleted users
        cur.execute(
            "SELECT id FROM users WHERE email NOT LIKE 'deleted_%' LIMIT 500"
        )
        user_ids = [r["id"] for r in cur.fetchall()]

        if not user_ids:
            return {"status": "ok", "sent": 0}

        # Insert one notification per user
        for uid in user_ids:
            cur.execute(
                "INSERT INTO notifications (id, user_id, title, body, type, is_read, created_at) "
                "VALUES (%s, %s, %s, %s, %s, FALSE, now())",
                (uuid.uuid4().hex, uid, body.title, body.body, body.type),
            )

        conn.commit()

    return {"status": "ok", "sent": len(user_ids)}


# =====================================================================
# Admin — reports (Day 28)
# =====================================================================
class ReportCreate(BaseModel):
    target_type: str
    target_id: str
    target_label: str | None = None
    reason_id: str
    reason_label: str
    priority: str = "low"
    notes: str | None = None


@app.post("/reports", tags=["reports"], status_code=201)
def create_report(body: ReportCreate, user: dict = Depends(get_current_user)):
    """Create a report for a product or user."""
    if body.target_type not in ("product", "user"):
        raise HTTPException(status_code=400, detail="target_type must be product or user")
    if not body.reason_id or not body.reason_label:
        raise HTTPException(status_code=400, detail="reason required")
    if not body.target_id:
        raise HTTPException(status_code=400, detail="target_id required")

    report_id = uuid.uuid4().hex
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            """INSERT INTO reports (
                id, status, priority, reason_id, reason_label, notes,
                reporter_id, reporter_name, target_id, target_label, target_type,
                created_at
            ) VALUES (
                %s, 'pending', %s, %s, %s, %s,
                %s, %s, %s, %s, %s,
                now()
            ) RETURNING *""",
            (
                report_id,
                body.priority,
                body.reason_id,
                body.reason_label,
                body.notes,
                user["id"],
                user.get("display_name"),
                body.target_id,
                body.target_label,
                body.target_type,
            ),
        )
        row = cur.fetchone()
        conn.commit()
    return row


@app.get("/admin/reports", tags=["admin"])
def admin_list_reports(
    user: dict = Depends(get_current_user),
    status: str | None = None,
    limit: int = Query(200, ge=1, le=500),
):
    """List all reports. Optional ?status= filter."""
    if not user.get("is_admin"):
        raise HTTPException(status_code=403, detail="admin only")
    with get_conn() as conn, conn.cursor() as cur:
        if status and status != 'all':
            cur.execute(
                "SELECT * FROM reports WHERE status = %s "
                "ORDER BY created_at DESC NULLS LAST LIMIT %s",
                (status, limit),
            )
        else:
            cur.execute(
                "SELECT * FROM reports ORDER BY created_at DESC NULLS LAST LIMIT %s",
                (limit,),
            )
        return cur.fetchall()


@app.get("/admin/reports/pending-count", tags=["admin"])
def admin_reports_pending_count(user: dict = Depends(get_current_user)):
    """Count of pending reports for the header badge."""
    if not user.get("is_admin"):
        raise HTTPException(status_code=403, detail="admin only")
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute("SELECT count(*) AS n FROM reports WHERE status = 'pending'")
        return {"pending": cur.fetchone()["n"]}


class ReportResolve(BaseModel):
    status: str


@app.patch("/admin/reports/{report_id}", tags=["admin"])
def admin_resolve_report(
    report_id: str,
    body: ReportResolve,
    user: dict = Depends(get_current_user),
):
    """Mark a report resolved or dismissed."""
    if not user.get("is_admin"):
        raise HTTPException(status_code=403, detail="admin only")
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            "UPDATE reports SET status = %s, resolved_at = now() "
            "WHERE id = %s RETURNING *",
            (body.status, report_id),
        )
        row = cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="report not found")
        conn.commit()
        return row


@app.delete("/admin/reports/{report_id}/target", tags=["admin"])
def admin_delete_reported_target(
    report_id: str,
    user: dict = Depends(get_current_user),
):
    """Delete the reported target (product or user) and mark report resolved."""
    if not user.get("is_admin"):
        raise HTTPException(status_code=403, detail="admin only")

    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            "SELECT target_id, target_type FROM reports WHERE id = %s",
            (report_id,),
        )
        r = cur.fetchone()
        if not r:
            raise HTTPException(status_code=404, detail="report not found")

        target_id = r["target_id"]
        target_type = r["target_type"]

        if target_id:
            if target_type == "product":
                cur.execute("DELETE FROM products WHERE id = %s", (target_id,))
            elif target_type == "user":
                cur.execute("DELETE FROM users WHERE id = %s", (target_id,))

        cur.execute(
            "UPDATE reports SET status = 'resolved', resolved_at = now() "
            "WHERE id = %s RETURNING *",
            (report_id,),
        )
        row = cur.fetchone()
        conn.commit()
        return row


# =====================================================================
# Notifications — create (Day 31)
# =====================================================================
class NotificationCreate(BaseModel):
    user_id: str
    title: str
    body: str
    image_url: str | None = None
    product_id: str | None = None
    type: str | None = None


@app.post("/notifications", tags=["notifications"], status_code=201)
def create_notification(
    body: NotificationCreate,
    user: dict = Depends(get_current_user),
):
    """Create an administrative notification for a target user."""
    if not user.get("is_admin"):
        raise HTTPException(status_code=403, detail="admin only")
    with get_conn() as conn, conn.cursor() as cur:
        nid = uuid.uuid4().hex
        cur.execute(
            """INSERT INTO notifications (id, user_id, title, body, image_url, product_id, type, is_read, created_at)
               VALUES (%s, %s, %s, %s, %s, %s, %s, FALSE, now())
               RETURNING id, user_id, title, body, created_at""",
            (nid, body.user_id, body.title, body.body,
             body.image_url, body.product_id, body.type),
        )
        row = cur.fetchone()
        conn.commit()
        return row


# =====================================================================
# Chats — find or create (Day 31)
# =====================================================================
class ChatFindOrCreate(BaseModel):
    other_user_id: str
    product_id: str | None = None


@app.delete("/chats/{chat_id}", tags=["chats"])
def delete_chat(chat_id: str, user: dict = Depends(get_current_user)):
    """Delete a chat and all its messages. Only buyer or seller may do this."""
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute("SELECT buyer_id, seller_id FROM chats WHERE id = %s", (chat_id,))
        chat = cur.fetchone()
        if not chat:
            raise HTTPException(status_code=404, detail="chat not found")
        if user["id"] not in (chat["buyer_id"], chat["seller_id"]):
            raise HTTPException(status_code=403, detail="not your chat")

        cur.execute("DELETE FROM chat_messages WHERE chat_id = %s", (chat_id,))
        cur.execute("DELETE FROM chats WHERE id = %s", (chat_id,))
        conn.commit()
    return {"status": "deleted", "chat_id": chat_id}


# ── internal: FCM tokens by user id (shared-secret, for Cloudflare Worker) ──
import os as _os
_INTERNAL_SECRET = _os.getenv("INTERNAL_SECRET", "")

@app.get("/internal/fcm-tokens", tags=["internal"])
def internal_fcm_tokens(
    user_ids: str,
    x_internal_secret: str | None = Header(default=None, alias="X-Internal-Secret"),
):
    """
    Return [{user_id, fcm_token}] for the given comma-separated ids.
    Requires X-Internal-Secret header matching INTERNAL_SECRET env var.
    """
    if not _INTERNAL_SECRET or x_internal_secret != _INTERNAL_SECRET:
        raise HTTPException(status_code=403, detail="forbidden")
    ids = [u.strip() for u in user_ids.split(",") if u.strip()]
    if not ids:
        return []
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            "SELECT id AS user_id, fcm_token FROM users "
            "WHERE id = ANY(%s) AND fcm_token IS NOT NULL AND fcm_token <> ''",
            (ids,),
        )
        return cur.fetchall()


@app.post("/chats/find-or-create", tags=["chats"])
def find_or_create_chat(
    body: ChatFindOrCreate,
    user: dict = Depends(get_current_user),
):
    """Find an existing chat between current user and other_user_id, or create one."""
    if body.other_user_id == user["id"]:
        raise HTTPException(status_code=400, detail="cannot chat with yourself")

    with get_conn() as conn, conn.cursor() as cur:
        # Look for an existing chat between the two users
        cur.execute(
            """SELECT id, buyer_id, seller_id, product_id, product_name, last_message, last_message_time, created_at
               FROM chats
               WHERE (buyer_id = %s AND seller_id = %s)
                  OR (buyer_id = %s AND seller_id = %s)
               LIMIT 1""",
            (user["id"], body.other_user_id, body.other_user_id, user["id"]),
        )
        existing = cur.fetchone()
        if existing:
            return existing

        # Create a new chat: current user is buyer, other is seller
        chat_id = uuid.uuid4().hex
        cur.execute(
            """INSERT INTO chats (id, buyer_id, seller_id, product_id, created_at)
               VALUES (%s, %s, %s, %s, now())
               RETURNING id, buyer_id, seller_id, product_id, product_name, last_message, last_message_time, created_at""",
            (chat_id, user["id"], body.other_user_id, body.product_id),
        )
        row = cur.fetchone()
        conn.commit()
        return row


# =====================================================================
# Orders — general update (Day 31)
# =====================================================================
class OrderUpdate(BaseModel):
    buyer_notes: str | None = None
    address: str | None = None


@app.patch("/orders/{order_id}", tags=["orders"])
def update_order(
    order_id: str,
    body: OrderUpdate,
    user: dict = Depends(get_current_user),
):
    """Buyer/admin may edit delivery details while an order is still pending."""
    fields = body.model_dump(exclude_unset=True)
    if not fields:
        raise HTTPException(status_code=400, detail="no editable fields")

    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            "SELECT buyer_id, seller_id, status FROM orders WHERE id = %s FOR UPDATE",
            (order_id,),
        )
        order = cur.fetchone()
        if not order:
            raise HTTPException(status_code=404, detail="order not found")
        if not user.get("is_admin") and user["id"] != order["buyer_id"]:
            raise HTTPException(status_code=403, detail="only the buyer or admin may edit delivery details")
        if not user.get("is_admin") and str(order["status"]).lower() != "pending":
            raise HTTPException(status_code=409, detail="delivery details can only be changed while pending")

        set_parts = [f"{column} = %s" for column in fields]
        params = list(fields.values()) + [order_id]
        cur.execute(
            f"UPDATE orders SET {', '.join(set_parts)} WHERE id = %s RETURNING *",
            params,
        )
        updated = cur.fetchone()
        conn.commit()
        return updated


# ==== ZanNext push + notify helpers (fix18) ====
ZN_WORKER_URL = "https://zannext-notify.ibrahim-tech-projects.workers.dev"

def zn_push(user_ids, title, body, data=None):
    """Best-effort FCM push via the Cloudflare Worker. Never raises."""
    if not ZN_WORKER_URL or not user_ids:
        return 0
    try:
        import json as _json
        from urllib.request import Request as _Req, urlopen as _open
        with get_conn() as _c, _c.cursor() as _cu:
            _cu.execute("SELECT id, fcm_token FROM users WHERE id = ANY(%s) "
                        "AND fcm_token IS NOT NULL AND fcm_token <> ''", (list(user_ids),))
            _rows = _cu.fetchall()
        _sent = 0
        for _r in _rows:
            try:
                _payload = _json.dumps({
                    "token": _r["fcm_token"], "to": _r["fcm_token"],
                    "user_id": _r["id"],
                    "title": title, "body": body, "data": data or {},
                }).encode()
                _open(_Req(ZN_WORKER_URL, data=_payload,
                           headers={"Content-Type": "application/json"}), timeout=5)
                _sent += 1
            except Exception:
                pass
        return _sent
    except Exception:
        return 0

class InternalOrderNotification(BaseModel):
    user_id: str
    order_id: str
    title: str
    body: str = ""
    type: str = "system"


@app.post("/internal/notify", tags=["notifications"])
def zannext_internal_notify(
    body: InternalOrderNotification,
    user: dict = Depends(get_current_user),
):
    """Notify only a participant in an order the caller is also part of."""
    title = body.title.strip()
    message = body.body.strip()
    if not title or len(title) > 120 or len(message) > 500:
        raise HTTPException(status_code=400, detail="invalid notification content")

    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            "SELECT buyer_id, seller_id, product_id FROM orders WHERE id = %s",
            (body.order_id,),
        )
        order = cur.fetchone()
        if not order:
            raise HTTPException(status_code=404, detail="order not found")
        participants = {order["buyer_id"], order["seller_id"]}
        if not user.get("is_admin") and user["id"] not in participants:
            raise HTTPException(status_code=403, detail="not a participant in this order")
        if body.user_id not in participants:
            raise HTTPException(status_code=403, detail="notification target is not an order participant")

        cur.execute(
            "INSERT INTO notifications (id, user_id, title, body, type, product_id, is_read, created_at) "
            "VALUES (%s, %s, %s, %s, %s, %s, FALSE, now())",
            (uuid.uuid4().hex, body.user_id, title, message, body.type, order["product_id"]),
        )
        conn.commit()

    zn_push([body.user_id], title, message,
            {"route": "Order_details", "orderId": body.order_id})
    return {"ok": True}


@app.patch("/users/{user_id}", tags=["users"])
def zannext_update_user(user_id: str, body: dict, user: dict = Depends(get_current_user)):
    """Self-service profile update. Self or admin only. Whitelisted fields."""
    if user["id"] != user_id and not user.get("is_admin"):
        raise HTTPException(status_code=403, detail="can only update your own profile")
    ALLOWED = {
        "display_name": "display_name",
        "email": "email",
        "photo_url": "photo_url",
        "phone_number": "phone_number",
        "region": "region",
        "city": "city",
        "district": "district",
        "gender": "gender",
        "birthday": "birthday",
        "is_online": "is_online",
    }
    sets, vals = [], []
    for k, col in ALLOWED.items():
        if k in body:
            v = body[k]
            if k == "birthday" and v:
                try:
                    from datetime import date as _d
                    v = _d.fromisoformat(str(v)[:10])
                except Exception:
                    continue
            sets.append(f"{col} = %s")
            vals.append(v)
    if "is_online" in body:
        sets.append("last_active = now()")
    if not sets:
        raise HTTPException(status_code=400, detail="no editable fields provided")
    vals.append(user_id)
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            f"UPDATE users SET {', '.join(sets)} WHERE id = %s RETURNING *",
            tuple(vals),
        )
        row = cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="user not found")
        conn.commit()
    row = dict(row)
    for k, v in list(row.items()):
        if hasattr(v, "isoformat"):
            row[k] = v.isoformat()
    return row

@app.delete("/notifications/{notification_id}", tags=["notifications"])
def zannext_delete_notification(notification_id: str, user: dict = Depends(get_current_user)):
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute("DELETE FROM notifications WHERE id = %s AND user_id = %s",
                    (notification_id, user["id"]))
        deleted = cur.rowcount
        conn.commit()
    if deleted == 0:
        raise HTTPException(status_code=404, detail="notification not found")
    return {"ok": True, "deleted": deleted}


# Delivery partner routes are kept separate from buyer/seller order status updates.
from delivery_workflow import router as delivery_router
app.include_router(delivery_router)
