"""Approved courier workflow. The platform coordinates delivery but never collects money."""
from __future__ import annotations

import hashlib
import secrets
import uuid
from datetime import datetime, timezone

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field

from db import get_conn
from deps import get_current_user

router = APIRouter(tags=["delivery"])


def _require_approved_courier(cur, user_id: str) -> None:
    cur.execute("SELECT status FROM delivery_partners WHERE user_id = %s", (user_id,))
    partner = cur.fetchone()
    if not partner or partner["status"] != "approved":
        raise HTTPException(status_code=403, detail="approved delivery partner account required")


class DeliveryPartnerApplication(BaseModel):
    vehicle_type: str | None = Field(default=None, max_length=80)


class DeliveryAssignment(BaseModel):
    delivery_partner_id: str
    delivery_fee: float = Field(ge=0, le=10000000)
    delivery_partner_notes: str | None = Field(default=None, max_length=500)


class DeliveryPartnerStatusUpdate(BaseModel):
    status: str = Field(pattern=r"^(approved|suspended|rejected)$")


class HandoverCodeSubmission(BaseModel):
    code: str = Field(min_length=6, max_length=6, pattern=r"^[0-9]{6}$")


@router.post("/delivery-partners/apply", status_code=201)
def apply_as_delivery_partner(body: DeliveryPartnerApplication, user: dict = Depends(get_current_user)):
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            """INSERT INTO delivery_partners (user_id, vehicle_type)
               VALUES (%s, %s)
               ON CONFLICT (user_id) DO UPDATE
                 SET vehicle_type = EXCLUDED.vehicle_type,
                     status = 'pending', updated_at = now()
                 WHERE delivery_partners.status IN ('pending', 'rejected')
               RETURNING user_id, status, vehicle_type, created_at""",
            (user["id"], body.vehicle_type),
        )
        row = cur.fetchone()
        if not row:
            raise HTTPException(status_code=409, detail="application cannot be changed in its current state")
        conn.commit()
    return row


@router.get("/admin/delivery-partners")
def list_delivery_partner_applications(user: dict = Depends(get_current_user)):
    if not user.get("is_admin"):
        raise HTTPException(status_code=403, detail="admin only")
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            """SELECT dp.user_id, dp.status, dp.vehicle_type, dp.created_at,
                      u.display_name, u.phone_number
               FROM delivery_partners dp JOIN users u ON u.id = dp.user_id
               ORDER BY dp.created_at"""
        )
        return cur.fetchall()


@router.patch("/admin/delivery-partners/{partner_id}/approve")
def approve_delivery_partner(partner_id: str, user: dict = Depends(get_current_user)):
    if not user.get("is_admin"):
        raise HTTPException(status_code=403, detail="admin only")
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            """UPDATE delivery_partners
               SET status = 'approved', approved_by = %s, approved_at = now(), updated_at = now()
               WHERE user_id = %s AND status IN ('pending', 'rejected')
               RETURNING user_id, status, approved_at""",
            (user["id"], partner_id),
        )
        row = cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="pending delivery partner application not found")
        conn.commit()
    return row


@router.patch("/admin/delivery-partners/{partner_id}/status")
def update_delivery_partner_status(
    partner_id: str, body: DeliveryPartnerStatusUpdate,
    user: dict = Depends(get_current_user),
):
    """Admin-only approval, rejection, or suspension of a courier account."""
    if not user.get("is_admin"):
        raise HTTPException(status_code=403, detail="admin only")
    with get_conn() as conn, conn.cursor() as cur:
        if body.status in ("suspended", "rejected"):
            cur.execute(
                """SELECT COUNT(*) AS active_count FROM orders
                   WHERE delivery_partner_id = %s
                     AND delivery_status IN ('accepted', 'picked_up', 'out_for_delivery')""",
                (partner_id,),
            )
            if int(cur.fetchone()["active_count"] or 0) > 0:
                raise HTTPException(
                    status_code=409,
                    detail="courier has an active delivery; resolve it before suspension or rejection",
                )
            cur.execute(
                """UPDATE orders SET delivery_partner_id = NULL, delivery_status = 'requested',
                          delivery_fee = NULL, delivery_partner_notes = NULL
                   WHERE delivery_partner_id = %s AND delivery_status = 'assigned'""",
                (partner_id,),
            )
        cur.execute(
            """UPDATE delivery_partners
               SET status = %s,
                   approved_by = CASE WHEN %s = 'approved' THEN %s ELSE approved_by END,
                   approved_at = CASE WHEN %s = 'approved' THEN now() ELSE approved_at END,
                   updated_at = now()
               WHERE user_id = %s
               RETURNING user_id, status, approved_at, updated_at""",
            (body.status, body.status, user["id"], body.status, partner_id),
        )
        row = cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="delivery partner not found")
        conn.commit()
    return row


@router.get("/delivery/jobs")
def list_delivery_jobs(user: dict = Depends(get_current_user)):
    with get_conn() as conn, conn.cursor() as cur:
        _require_approved_courier(cur, user["id"])
        cur.execute(
            """SELECT id, seller_id, seller_name, buyer_name, buyer_phone,
                      product_name, item_images, address, delivery_status, delivery_fee, delivery_fee_currency,
                      delivery_partner_notes, delivery_requested_at
               FROM orders
               WHERE delivery_partner_id = %s
                 AND delivery_status IN ('assigned', 'accepted', 'picked_up', 'out_for_delivery')
               ORDER BY delivery_requested_at DESC""",
            (user["id"],),
        )
        return cur.fetchall()


@router.post("/orders/{order_id}/delivery/assign")
def assign_delivery_partner(order_id: str, body: DeliveryAssignment, user: dict = Depends(get_current_user)):
    """Seller selects an approved courier and records the agreed fee; no payment is processed."""
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute("SELECT seller_id, status, delivery_status FROM orders WHERE id = %s FOR UPDATE", (order_id,))
        order = cur.fetchone()
        if not order:
            raise HTTPException(status_code=404, detail="order not found")
        if order["seller_id"] != user["id"] and not user.get("is_admin"):
            raise HTTPException(status_code=403, detail="seller access required")
        if order["status"] != "confirmed" or order["delivery_status"] not in ("not_requested", "requested"):
            raise HTTPException(status_code=409, detail="seller must confirm the order before assigning delivery")
        _require_approved_courier(cur, body.delivery_partner_id)
        cur.execute(
            """UPDATE orders SET delivery_partner_id = %s, delivery_fee = %s,
                      delivery_partner_notes = %s, delivery_status = 'requested',
                      delivery_requested_at = COALESCE(delivery_requested_at, now())
               WHERE id = %s RETURNING id, delivery_partner_id, delivery_fee,
                 delivery_fee_currency, delivery_status""",
            (body.delivery_partner_id, body.delivery_fee, body.delivery_partner_notes, order_id),
        )
        result = cur.fetchone()
        conn.commit()
    return result


@router.post("/orders/{order_id}/delivery/accept")
def accept_delivery_job(order_id: str, user: dict = Depends(get_current_user)):
    with get_conn() as conn, conn.cursor() as cur:
        _require_approved_courier(cur, user["id"])
        cur.execute(
            """UPDATE orders SET delivery_status = 'accepted', delivery_accepted_at = now()
               WHERE id = %s AND delivery_partner_id = %s AND delivery_status = 'assigned'
               RETURNING id, delivery_status, delivery_accepted_at""",
            (order_id, user["id"]),
        )
        row = cur.fetchone()
        if not row:
            raise HTTPException(status_code=409, detail="delivery job is not assigned to you or is no longer available")
        conn.commit()
    return row


@router.post("/orders/{order_id}/delivery/pickup")
def confirm_delivery_pickup(order_id: str, user: dict = Depends(get_current_user)):
    with get_conn() as conn, conn.cursor() as cur:
        _require_approved_courier(cur, user["id"])
        cur.execute(
            """UPDATE orders SET delivery_status = 'picked_up', delivery_picked_up_at = now()
               WHERE id = %s AND delivery_partner_id = %s AND delivery_status = 'accepted'
               RETURNING id, delivery_status, delivery_picked_up_at""",
            (order_id, user["id"]),
        )
        row = cur.fetchone()
        if not row:
            raise HTTPException(status_code=409, detail="accept the assigned job before confirming pickup")
        conn.commit()
    return row


@router.post("/orders/{order_id}/delivery/out-for-delivery")
def mark_out_for_delivery(order_id: str, user: dict = Depends(get_current_user)):
    code = f"{secrets.randbelow(1000000):06d}"
    code_hash = hashlib.sha256(code.encode('ascii')).hexdigest()
    with get_conn() as conn, conn.cursor() as cur:
        _require_approved_courier(cur, user["id"])
        cur.execute(
            """UPDATE orders SET delivery_status = 'out_for_delivery', handover_code_hash = %s, handover_attempts = 0
               WHERE id = %s AND delivery_partner_id = %s AND delivery_status = 'picked_up'
               RETURNING id, buyer_id, product_name, delivery_status""",
            (code_hash, order_id, user["id"]),
        )
        row = cur.fetchone()
        if not row:
            raise HTTPException(status_code=409, detail="confirm pickup before starting delivery")
        cur.execute(
            """INSERT INTO notifications (id, user_id, title, body, product_id, type, is_read, created_at)
               VALUES (%s, %s, %s, %s, %s, 'delivery_handover', FALSE, now())""",
            (uuid.uuid4().hex, row["buyer_id"], "Delivery handover code",
             f"Your one-time delivery handover code is {code}", order_id),
        )
        conn.commit()
    return {"id": row["id"], "delivery_status": row["delivery_status"]}


@router.post("/orders/{order_id}/delivery/complete")
def complete_delivery(order_id: str, body: HandoverCodeSubmission, user: dict = Depends(get_current_user)):
    with get_conn() as conn, conn.cursor() as cur:
        _require_approved_courier(cur, user["id"])
        cur.execute(
            """SELECT handover_code_hash, handover_attempts FROM orders
               WHERE id = %s AND delivery_partner_id = %s
                 AND delivery_status = 'out_for_delivery' FOR UPDATE""",
            (order_id, user["id"]),
        )
        row = cur.fetchone()
        if not row or not row["handover_code_hash"]:
            raise HTTPException(status_code=409, detail="order is not out for delivery")
        if int(row["handover_attempts"] or 0) >= 5:
            raise HTTPException(status_code=429, detail="handover code attempts exhausted; contact support")
        if not secrets.compare_digest(hashlib.sha256(body.code.encode('ascii')).hexdigest(), row["handover_code_hash"]):
            cur.execute("UPDATE orders SET handover_attempts = handover_attempts + 1 WHERE id = %s", (order_id,))
            conn.commit()
            raise HTTPException(status_code=400, detail="handover code is incorrect")
        cur.execute(
            """UPDATE orders SET delivery_status = 'delivered', delivery_completed_at = now(),
                      status = 'delivered', handover_code_hash = NULL
               WHERE id = %s RETURNING id, status, delivery_status, delivery_completed_at""",
            (order_id,),
        )
        result = cur.fetchone()
        conn.commit()
    return result

@router.get("/orders/{order_id}/delivery/handover-code")
def get_buyer_handover_code(order_id: str, user: dict = Depends(get_current_user)):
    """Only the buyer can retrieve the one-time code to show the courier at handover."""
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            """SELECT delivery_status FROM orders
               WHERE id = %s AND buyer_id = %s""",
            (order_id, user["id"]),
        )
        row = cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="order not found")
        if row["delivery_status"] != "out_for_delivery":
            raise HTTPException(status_code=409, detail="handover code is not available yet")
        cur.execute(
            """SELECT body FROM notifications WHERE user_id = %s AND product_id = %s
               AND type = 'delivery_handover' ORDER BY created_at DESC LIMIT 1""",
            (user["id"], order_id),
        )
        notification = cur.fetchone()
        if not notification:
            raise HTTPException(status_code=404, detail="handover code notification not found")
        code = notification["body"].rsplit(" ", 1)[-1]
        return {"code": code, "delivery_status": row["delivery_status"]}

@router.post("/orders/{order_id}/delivery/approve-fee")
def approve_delivery_fee(order_id: str, user: dict = Depends(get_current_user)):
    """Buyer explicitly accepts the proposed courier and delivery fee."""
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            """UPDATE orders SET delivery_status = 'assigned'
               WHERE id = %s AND buyer_id = %s AND status = 'confirmed'
                 AND delivery_status = 'requested' AND delivery_partner_id IS NOT NULL
               RETURNING id, delivery_partner_id, delivery_fee, delivery_fee_currency, delivery_status""",
            (order_id, user["id"]),
        )
        row = cur.fetchone()
        if not row:
            raise HTTPException(status_code=409, detail="no delivery proposal is awaiting your approval")
        conn.commit()
    return row

@router.get("/delivery-partners/available")
def list_approved_delivery_partners(user: dict = Depends(get_current_user)):
    """Expose only approved partner public contact details to authenticated marketplace users."""
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            """SELECT dp.user_id, dp.vehicle_type, u.display_name, u.phone_number
               FROM delivery_partners dp JOIN users u ON u.id = dp.user_id
               WHERE dp.status = 'approved'
               ORDER BY u.display_name"""
        )
        return cur.fetchall()
