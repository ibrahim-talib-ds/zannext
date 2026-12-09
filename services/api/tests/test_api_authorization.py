"""Regression tests for private API routes and user-scoped access."""
import unittest
from unittest.mock import patch

from fastapi import HTTPException
from fastapi.testclient import TestClient

from deps import get_current_user, get_optional_user
from main import (
    AddressCreate,
    AddressUpdate,
    OrderCreate,
    OrderUpdate,
    CartItemCreate,
    RefreshRequest,
    refresh as refresh_route,
    ReviewCreate,
    _allowed_next_order_statuses,
    _revoke_refresh_token,
    _token_lookup,
    app,
    create_review,
)


class ApiAuthorizationTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.client = TestClient(app)

    def tearDown(self):
        app.dependency_overrides.clear()

    def test_addresses_preserve_zanzibar_region_district_and_shehia(self):
        payload = {
            "label": "Home",
            "city": "Jambiani",
            "region": "Kusini Unguja",
            "district": "Kusini",
            "street_address": "Jambiani, Kusini, Kusini Unguja",
        }
        self.assertEqual(AddressCreate(**payload).region, "Kusini Unguja")
        self.assertEqual(AddressUpdate(**payload).region, "Kusini Unguja")

    def test_private_reads_require_authentication(self):
        requests = [
            ("GET", "/users"),
            ("GET", "/users/another-user"),
            ("GET", "/orders?user_id=another-user"),
            ("GET", "/orders/order-id"),
            ("GET", "/chats?user_id=another-user"),
            ("GET", "/chats/chat-id"),
            ("GET", "/chats/chat-id/messages"),
            ("GET", "/notifications?user_id=another-user"),
            ("GET", "/notifications/notification-id"),
            ("GET", "/wishlist?user_id=another-user"),
            ("GET", "/addresses?user_id=another-user"),
            ("GET", "/support?user_id=another-user"),
            ("GET", "/support/thread-id/messages"),
            ("GET", "/search/history?user_id=another-user"),
            ("POST", "/orders"),
            ("GET", "/cart"),
            ("POST", "/cart/items"),
            ("PATCH", "/cart/items/cart-item-id"),
            ("DELETE", "/cart/items/cart-item-id"),
            ("DELETE", "/cart"),
            ("POST", "/cart/checkout"),
            ("POST", "/products/product-id/reviews"),
            ("POST", "/notifications/read-all"),
            ("POST", "/notifications"),
            ("POST", "/internal/notify"),
        ]
        for method, path in requests:
            with self.subTest(method=method, path=path):
                response = self.client.request(method, path, json={} if method == "POST" else None)
                self.assertEqual(response.status_code, 401, response.text)

    def test_dev_password_endpoint_is_removed(self):
        response = self.client.post(
            "/auth/dev-set-password",
            json={"email": "nobody@example.invalid", "new_password": "not-a-real-password"},
        )
        self.assertEqual(response.status_code, 404)
        self.assertNotIn("dev-set-password", self.client.get("/openapi.json").text)

    def test_non_admin_cannot_list_all_users_or_create_arbitrary_notifications(self):
        app.dependency_overrides[get_current_user] = lambda: {
            "id": "test-user", "is_admin": False, "display_name": "Test User"
        }
        self.assertEqual(self.client.get("/users").status_code, 403)
        self.assertEqual(
            self.client.post(
                "/notifications",
                json={"user_id": "another-user", "title": "test", "body": "test"},
            ).status_code,
            403,
        )

    def test_user_scoped_list_routes_reject_other_user_ids(self):
        app.dependency_overrides[get_current_user] = lambda: {
            "id": "test-user", "is_admin": False, "display_name": "Test User"
        }
        paths = [
            "/orders?user_id=another-user",
            "/chats?user_id=another-user",
            "/notifications?user_id=another-user",
            "/wishlist?user_id=another-user",
            "/addresses?user_id=another-user",
            "/support?user_id=another-user",
            "/search/history?user_id=another-user",
        ]
        for path in paths:
            with self.subTest(path=path):
                self.assertEqual(self.client.get(path).status_code, 403)

    def test_image_proxy_rejects_non_https_and_unapproved_hosts(self):
        insecure = self.client.get(
            "/images/proxy",
            params={"url": "http://res.cloudinary.com/example/image.jpg"},
        )
        unapproved = self.client.get(
            "/images/proxy",
            params={"url": "https://example.invalid/image.jpg"},
        )
        self.assertEqual(insecure.status_code, 400)
        self.assertEqual(unapproved.status_code, 400)

    def test_health_endpoint_remains_public(self):
        self.assertEqual(self.client.get("/health").status_code, 200)

    def test_optional_user_allows_anonymous_public_requests(self):
        self.assertIsNone(get_optional_user(None))

    def test_suspended_user_is_rejected_by_current_user_dependency(self):
        class FakeCursor:
            def __enter__(self):
                return self

            def __exit__(self, *_args):
                return False

            def execute(self, *_args):
                pass

            def fetchone(self):
                return {"id": "suspended-user", "is_admin": False, "is_suspended": True}

        class FakeConnection:
            def __enter__(self):
                return self

            def __exit__(self, *_args):
                return False

            def cursor(self):
                return FakeCursor()

        with patch("deps.decode_access_token", return_value={"type": "access", "sub": "suspended-user"}), \
             patch("deps.get_conn", return_value=FakeConnection()):
            with self.assertRaises(HTTPException) as raised:
                get_current_user("Bearer test-token")
        self.assertEqual(raised.exception.status_code, 403)

    def test_order_payload_excludes_client_authoritative_fields(self):
        order = OrderCreate(
            product_id="product-1",
            buyer_phone="992900000000",
            address="Dushanbe",
            seller_id="other-seller",
            price=0.01,
            product_name="untrusted name",
        )
        self.assertEqual(set(OrderCreate.model_fields), {"product_id", "buyer_phone", "address", "buyer_notes"})
        self.assertFalse(hasattr(order, "price"))
        self.assertFalse(hasattr(order, "seller_id"))
        self.assertEqual(set(OrderUpdate.model_fields), {"buyer_notes", "address"})

    def test_order_status_transitions_are_role_specific(self):
        order = {"buyer_id": "buyer-1", "seller_id": "seller-1"}
        seller = {"id": "seller-1", "is_admin": False}
        buyer = {"id": "buyer-1", "is_admin": False}
        self.assertEqual(_allowed_next_order_statuses("pending", seller, order), {"confirmed", "cancelled"})
        self.assertEqual(_allowed_next_order_statuses("shipped", buyer, order), set())
        self.assertEqual(_allowed_next_order_statuses("pending", buyer, order), {"cancelled"})
        with self.assertRaises(HTTPException) as raised:
            _allowed_next_order_statuses("pending", {"id": "other-user", "is_admin": False}, order)
        self.assertEqual(raised.exception.status_code, 403)

    def test_delivery_workflow_requires_authentication(self):
        requests = [
            ("POST", "/delivery-partners/apply"),
            ("GET", "/delivery/jobs"),
            ("GET", "/admin/delivery-partners"),
            ("PATCH", "/admin/delivery-partners/courier-1/approve"),
            ("PATCH", "/admin/delivery-partners/courier-1/status"),
            ("POST", "/orders/order-1/delivery/assign"),
            ("POST", "/orders/order-1/delivery/approve-fee"),
            ("POST", "/orders/order-1/delivery/accept"),
            ("POST", "/orders/order-1/delivery/pickup"),
            ("POST", "/orders/order-1/delivery/out-for-delivery"),
            ("POST", "/orders/order-1/delivery/complete"),
            ("GET", "/orders/order-1/delivery/handover-code"),
        ]
        for method, path in requests:
            with self.subTest(method=method, path=path):
                response = self.client.request(method, path, json={} if method == "POST" else None)
                self.assertEqual(response.status_code, 401, response.text)

    def test_non_admin_cannot_change_delivery_partner_status(self):
        app.dependency_overrides[get_current_user] = lambda: {
            "id": "ordinary-user", "is_admin": False
        }
        response = self.client.patch(
            "/admin/delivery-partners/courier-1/status",
            json={"status": "suspended"},
        )
        self.assertEqual(response.status_code, 403)

    def test_seller_and_buyer_cannot_self_mark_courier_delivery_complete(self):
        order = {"buyer_id": "buyer-1", "seller_id": "seller-1"}
        seller = {"id": "seller-1", "is_admin": False}
        buyer = {"id": "buyer-1", "is_admin": False}
        self.assertEqual(_allowed_next_order_statuses("confirmed", seller, order), {"cancelled"})
        self.assertEqual(_allowed_next_order_statuses("shipped", buyer, order), set())
        self.assertEqual(_allowed_next_order_statuses("out_for_delivery", buyer, order), set())

    def test_delivery_fee_and_handover_code_validation(self):
        from delivery_workflow import DeliveryAssignment, HandoverCodeSubmission
        self.assertEqual(DeliveryAssignment(delivery_partner_id="courier-1", delivery_fee=2500).delivery_fee, 2500)
        with self.assertRaises(Exception):
            DeliveryAssignment(delivery_partner_id="courier-1", delivery_fee=-1)
        self.assertEqual(HandoverCodeSubmission(code="012345").code, "012345")
        with self.assertRaises(Exception):
            HandoverCodeSubmission(code="1234")

    def test_global_rate_limit_middleware_is_registered(self):
        self.assertTrue(any(item.cls.__name__ == "SlowAPIMiddleware" for item in app.user_middleware))

    def test_notifications_read_all_is_not_a_report_deletion_alias(self):
        operation = app.openapi()["paths"]["/notifications/read-all"]["post"]
        parameter_names = {parameter["name"] for parameter in operation.get("parameters", [])}
        self.assertNotIn("report_id", parameter_names)

    def test_review_requires_a_delivered_order(self):
        class FakeCursor:
            def __init__(self):
                self.results = [
                    {"id": "product-1", "seller_id": "seller-1"},
                    None,
                ]

            def __enter__(self):
                return self

            def __exit__(self, *_args):
                return False

            def execute(self, *_args):
                pass

            def fetchone(self):
                return self.results.pop(0)

        class FakeConnection:
            def __enter__(self):
                return self

            def __exit__(self, *_args):
                return False

            def cursor(self):
                return FakeCursor()

        with patch("main.get_conn", return_value=FakeConnection()):
            with self.assertRaises(HTTPException) as raised:
                create_review(
                    "product-1",
                    ReviewCreate(rating=5, message="Good product"),
                    {"id": "buyer-1", "display_name": "Buyer"},
                )
        self.assertEqual(raised.exception.status_code, 403)

    def test_seller_cannot_review_own_product(self):
        class FakeCursor:
            def __enter__(self):
                return self

            def __exit__(self, *_args):
                return False

            def execute(self, *_args):
                pass

            def fetchone(self):
                return {"id": "product-1", "seller_id": "seller-1"}

        class FakeConnection:
            def __enter__(self):
                return self

            def __exit__(self, *_args):
                return False

            def cursor(self):
                return FakeCursor()

        with patch("main.get_conn", return_value=FakeConnection()):
            with self.assertRaises(HTTPException) as raised:
                create_review(
                    "product-1",
                    ReviewCreate(rating=5),
                    {"id": "seller-1", "display_name": "Seller"},
                )
        self.assertEqual(raised.exception.status_code, 403)

    def test_passwordless_account_login_fails_cleanly(self):
        class FakeCursor:
            def __enter__(self):
                return self

            def __exit__(self, *_args):
                return False

            def execute(self, *_args):
                pass

            def fetchone(self):
                return {
                    "id": "passwordless-user",
                    "email": "passwordless@example.com",
                    "display_name": "Passwordless",
                    "is_admin": False,
                    "password_hash": None,
                    "created_at": None,
                    "is_suspended": False,
                }

        class FakeConnection:
            def __enter__(self):
                return self

            def __exit__(self, *_args):
                return False

            def cursor(self):
                return FakeCursor()

        with patch("main.get_conn", return_value=FakeConnection()):
            response = self.client.post(
                "/auth/login",
                json={"email": "passwordless@example.com", "password": "valid-length-password"},
            )
        self.assertEqual(response.status_code, 401)
        self.assertEqual(response.json()["detail"], "invalid credentials")

    def test_cart_quantity_is_bounded(self):
        with self.assertRaises(Exception):
            CartItemCreate(product_id="product-1", quantity=0)
        with self.assertRaises(Exception):
            CartItemCreate(product_id="product-1", quantity=100)
        self.assertEqual(CartItemCreate(product_id="product-1", quantity=2).quantity, 2)

    def test_readiness_is_public_and_checks_database(self):
        class FakeCursor:
            def __enter__(self):
                return self

            def __exit__(self, *_args):
                return False

            def execute(self, query, *_args):
                self.query = query

            def fetchone(self):
                return (1,)

        class FakeConnection:
            def __enter__(self):
                return self

            def __exit__(self, *_args):
                return False

            def cursor(self):
                return FakeCursor()

        with patch("main.get_conn", return_value=FakeConnection()):
            response = self.client.get("/ready")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()["database"], "ok")

    def test_readiness_returns_503_when_database_is_unavailable(self):
        with patch("main.get_conn", side_effect=RuntimeError("database offline")):
            response = self.client.get("/ready")
        self.assertEqual(response.status_code, 503)

    def test_refresh_token_uses_selector_before_argon2_verification(self):
        class FakeCursor:
            def __init__(self):
                self.row = {"id": "token-row", "token_hash": "argon2-hash"}
                self.queries = []

            def execute(self, query, params=None):
                self.queries.append((query, params))

            def fetchone(self):
                row, self.row = self.row, None
                return row

        cursor = FakeCursor()
        raw_token = "a-high-entropy-test-token"
        with patch("main.verify_password", return_value=True):
            self.assertTrue(_revoke_refresh_token(cursor, raw_token))
        self.assertIn("token_lookup = %s", cursor.queries[0][0])
        self.assertEqual(cursor.queries[0][1], (_token_lookup(raw_token),))
        self.assertIn("UPDATE auth_tokens SET revoked_at", cursor.queries[1][0])
        self.assertEqual(len(_token_lookup(raw_token)), 64)

    def test_refresh_endpoint_uses_indexed_token_selector(self):
        class FakeCursor:
            def __init__(self):
                self.row = {"id": "token-row", "user_id": "user-1", "token_hash": "argon2-hash"}
                self.queries = []

            def __enter__(self):
                return self

            def __exit__(self, *_args):
                return False

            def execute(self, query, params=None):
                self.queries.append((query, params))

            def fetchone(self):
                row, self.row = self.row, None
                return row

        class FakeConnection:
            def __init__(self):
                self.fake_cursor = FakeCursor()

            def __enter__(self):
                return self

            def __exit__(self, *_args):
                return False

            def cursor(self):
                return self.fake_cursor

            def commit(self):
                pass

        connection = FakeConnection()
        with patch("main.get_conn", return_value=connection), \
             patch("main.verify_password", return_value=True), \
             patch("main.create_access_token", return_value="new-access"), \
             patch("main.create_refresh_token", return_value="new-refresh"), \
             patch("main._store_refresh_token") as store:
            result = refresh_route(RefreshRequest(refresh_token="opaque-refresh-token"))
        self.assertEqual(result["refresh_token"], "new-refresh")
        self.assertIn("token_lookup = %s", connection.fake_cursor.queries[0][0])
        self.assertEqual(
            connection.fake_cursor.queries[0][1],
            (_token_lookup("opaque-refresh-token"),),
        )
        store.assert_called_once_with(connection.fake_cursor, "user-1", "new-refresh")


if __name__ == "__main__":
    unittest.main()
