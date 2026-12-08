"""Database-backed cart regression tests; enable with ZANNEXT_RUN_DB_INTEGRATION=1."""
import os
import unittest
import uuid

from fastapi.testclient import TestClient
from psycopg import connect

from config import settings
from deps import get_current_user
from main import app


@unittest.skipUnless(
    os.getenv("ZANNEXT_RUN_DB_INTEGRATION") == "1",
    "requires a disposable PostgreSQL database",
)
class CartDatabaseIntegrationTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.client = TestClient(app)

    def setUp(self):
        suffix = uuid.uuid4().hex
        self.buyer_id = f"ci-cart-buyer-{suffix}"
        self.seller_id = f"ci-cart-seller-{suffix}"
        self.product_id = f"ci-cart-product-{suffix}"
        self.product_id_2 = f"ci-cart-product-2-{suffix}"
        self.buyer = {
            "id": self.buyer_id,
            "display_name": "CI Cart Buyer",
            "is_admin": False,
        }
        with connect(
            host=settings.DB_HOST,
            port=settings.DB_PORT,
            dbname=settings.DB_NAME,
            user=settings.DB_USER,
            password=settings.DB_PASSWORD,
        ) as conn, conn.cursor() as cur:
            cur.execute(
                "INSERT INTO users (id,email,display_name,is_admin) VALUES (%s,%s,%s,FALSE)",
                (self.buyer_id, f"{suffix}-buyer@example.test", "CI Cart Buyer"),
            )
            cur.execute(
                "INSERT INTO users (id,email,display_name,is_admin) VALUES (%s,%s,%s,FALSE)",
                (self.seller_id, f"{suffix}-seller@example.test", "CI Cart Seller"),
            )
            cur.execute(
                """INSERT INTO products
                   (id,seller_id,seller_name,name,price,images,stock,status)
                   VALUES (%s,%s,%s,%s,%s,%s,%s,'active')""",
                (
                    self.product_id,
                    self.seller_id,
                    "CI Cart Seller",
                    "CI Cart Test Product",
                    123.45,
                    ["https://example.test/cart-product.jpg"],
                    5,
                ),
            )
            cur.execute(
                """INSERT INTO products
                   (id,seller_id,seller_name,name,price,images,stock,status)
                   VALUES (%s,%s,%s,%s,%s,%s,%s,'active')""",
                (
                    self.product_id_2,
                    self.seller_id,
                    "CI Cart Seller",
                    "CI Cart Second Product",
                    50.00,
                    ["https://example.test/cart-product-2.jpg"],
                    4,
                ),
            )
        app.dependency_overrides[get_current_user] = lambda: self.buyer

    def tearDown(self):
        app.dependency_overrides.clear()
        with connect(
            host=settings.DB_HOST,
            port=settings.DB_PORT,
            dbname=settings.DB_NAME,
            user=settings.DB_USER,
            password=settings.DB_PASSWORD,
        ) as conn, conn.cursor() as cur:
            cur.execute("DELETE FROM cart_items WHERE user_id = %s", (self.buyer_id,))
            cur.execute(
                "DELETE FROM orders WHERE buyer_id = %s OR seller_id = %s",
                (self.buyer_id, self.seller_id),
            )
            cur.execute("DELETE FROM products WHERE id IN (%s, %s)", (self.product_id, self.product_id_2))
            cur.execute(
                "DELETE FROM users WHERE id IN (%s, %s)",
                (self.buyer_id, self.seller_id),
            )

    def test_checkout_reserves_quantity_and_cancellation_restores_it(self):
        added = self.client.post(
            "/cart/items", json={"product_id": self.product_id, "quantity": 2}
        )
        self.assertEqual(added.status_code, 201, added.text)
        item_id = added.json()["id"]

        updated = self.client.patch(
            f"/cart/items/{item_id}", json={"quantity": 3}
        )
        self.assertEqual(updated.status_code, 200, updated.text)

        over_stock = self.client.patch(
            f"/cart/items/{item_id}", json={"quantity": 6}
        )
        self.assertEqual(over_stock.status_code, 409, over_stock.text)
        second_add = self.client.post(
            "/cart/items", json={"product_id": self.product_id_2, "quantity": 1}
        )
        self.assertEqual(second_add.status_code, 201, second_add.text)

        # A later unavailable line must roll back earlier stock reservations and keep the cart.
        with connect(
            host=settings.DB_HOST,
            port=settings.DB_PORT,
            dbname=settings.DB_NAME,
            user=settings.DB_USER,
            password=settings.DB_PASSWORD,
        ) as conn, conn.cursor() as cur:
            cur.execute("UPDATE products SET stock = 0 WHERE id = %s", (self.product_id_2,))
        blocked_checkout = self.client.post(
            "/cart/checkout",
            json={"buyer_phone": "+255700000000", "address": "CI integration delivery address"},
        )
        self.assertEqual(blocked_checkout.status_code, 409, blocked_checkout.text)
        self.assertEqual(len(self.client.get("/cart").json()), 2)
        with connect(
            host=settings.DB_HOST,
            port=settings.DB_PORT,
            dbname=settings.DB_NAME,
            user=settings.DB_USER,
            password=settings.DB_PASSWORD,
        ) as conn, conn.cursor() as cur:
            cur.execute("UPDATE products SET stock = 4 WHERE id = %s", (self.product_id_2,))
            cur.execute("SELECT stock FROM products WHERE id = %s", (self.product_id,))
            self.assertEqual(cur.fetchone()[0], 5)

        checkout = self.client.post(
            "/cart/checkout",
            json={
                "buyer_phone": "+255700000000",
                "address": "CI integration delivery address",
                "buyer_notes": "temporary integration fixture",
            },
        )
        self.assertEqual(checkout.status_code, 201, checkout.text)
        payload = checkout.json()
        self.assertEqual(payload["order_count"], 2)
        self.assertAlmostEqual(float(payload["total_amount"]), 420.35, places=2)
        orders = {order["product_id"]: order for order in payload["orders"]}
        first_order = orders[self.product_id]
        second_order = orders[self.product_id_2]
        self.assertEqual(first_order["total_items"], 3)
        self.assertAlmostEqual(float(first_order["price"]), 370.35, places=2)
        self.assertEqual(second_order["total_items"], 1)
        self.assertAlmostEqual(float(second_order["price"]), 50.00, places=2)
        self.assertEqual(self.client.get("/cart").json(), [])

        with connect(
            host=settings.DB_HOST,
            port=settings.DB_PORT,
            dbname=settings.DB_NAME,
            user=settings.DB_USER,
            password=settings.DB_PASSWORD,
        ) as conn, conn.cursor() as cur:
            cur.execute("SELECT stock FROM products WHERE id = %s", (self.product_id,))
            self.assertEqual(cur.fetchone()[0], 2)
            cur.execute("SELECT stock FROM products WHERE id = %s", (self.product_id_2,))
            self.assertEqual(cur.fetchone()[0], 3)

        for order in (first_order, second_order):
            cancelled = self.client.patch(
                f"/orders/{order['id']}/status", json={"status": "cancelled"}
            )
            self.assertEqual(cancelled.status_code, 200, cancelled.text)
        with connect(
            host=settings.DB_HOST,
            port=settings.DB_PORT,
            dbname=settings.DB_NAME,
            user=settings.DB_USER,
            password=settings.DB_PASSWORD,
        ) as conn, conn.cursor() as cur:
            cur.execute("SELECT stock FROM products WHERE id = %s", (self.product_id,))
            self.assertEqual(cur.fetchone()[0], 5)
            cur.execute("SELECT stock FROM products WHERE id = %s", (self.product_id_2,))
            self.assertEqual(cur.fetchone()[0], 4)


if __name__ == "__main__":
    unittest.main()
