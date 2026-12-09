"""PostgreSQL-backed verified-purchase review tests."""
import os
import unittest
import uuid
from unittest.mock import patch

from fastapi.testclient import TestClient
from psycopg import connect

from config import settings
from deps import get_current_user
from main import app


@unittest.skipUnless(
    os.getenv("ZANNEXT_RUN_DB_INTEGRATION") == "1",
    "requires a disposable PostgreSQL database",
)
class ReviewDatabaseIntegrationTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.client = TestClient(app)

    def setUp(self):
        suffix = uuid.uuid4().hex
        self.buyer_id = f"ci-review-buyer-{suffix}"
        self.seller_id = f"ci-review-seller-{suffix}"
        self.product_id = f"ci-review-product-{suffix}"
        self.order_id = f"ci-review-order-{suffix}"
        self.buyer = {
            "id": self.buyer_id,
            "display_name": "CI Review Buyer",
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
                (self.buyer_id, f"{suffix}-buyer@example.test", "CI Review Buyer"),
            )
            cur.execute(
                "INSERT INTO users (id,email,display_name,is_admin) VALUES (%s,%s,%s,FALSE)",
                (self.seller_id, f"{suffix}-seller@example.test", "CI Review Seller"),
            )
            cur.execute(
                """INSERT INTO products
                   (id,seller_id,seller_name,name,price,category,images,stock,status)
                   VALUES (%s,%s,%s,%s,25.00,'CI test',%s,3,'active')""",
                (
                    self.product_id,
                    self.seller_id,
                    "CI Review Seller",
                    "CI Review Test Product",
                    ["https://example.test/review-product.jpg"],
                ),
            )
            cur.execute(
                """INSERT INTO orders (id,buyer_id,seller_id,product_id,status,total_items,price)
                   VALUES (%s,%s,%s,%s,'delivered',1,25.00)""",
                (self.order_id, self.buyer_id, self.seller_id, self.product_id),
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
            cur.execute("DELETE FROM notifications WHERE user_id = %s", (self.seller_id,))
            cur.execute("DELETE FROM reviews WHERE product_id = %s", (self.product_id,))
            cur.execute("DELETE FROM orders WHERE id = %s", (self.order_id,))
            cur.execute("DELETE FROM products WHERE id = %s", (self.product_id,))
            cur.execute("DELETE FROM users WHERE id IN (%s, %s)", (self.buyer_id, self.seller_id))

    def test_verified_purchase_review_updates_rating_and_notifies_seller_once(self):
        with patch("main.zn_push"):
            created = self.client.post(
                f"/products/{self.product_id}/reviews",
                json={"rating": 5, "message": "Verified purchase integration test"},
            )
            self.assertEqual(created.status_code, 201, created.text)

            duplicate = self.client.post(
                f"/products/{self.product_id}/reviews",
                json={"rating": 4, "message": "Duplicate must be rejected"},
            )
        self.assertEqual(duplicate.status_code, 409, duplicate.text)

        with connect(
            host=settings.DB_HOST,
            port=settings.DB_PORT,
            dbname=settings.DB_NAME,
            user=settings.DB_USER,
            password=settings.DB_PASSWORD,
        ) as conn, conn.cursor() as cur:
            cur.execute("SELECT rating, reviews_count FROM products WHERE id = %s", (self.product_id,))
            self.assertEqual(cur.fetchone(), (5.0, 1))
            cur.execute(
                "SELECT COUNT(*) FROM reviews WHERE product_id = %s AND reviewer_id = %s",
                (self.product_id, self.buyer_id),
            )
            self.assertEqual(cur.fetchone()[0], 1)
            cur.execute(
                "SELECT COUNT(*) FROM notifications WHERE user_id = %s AND product_id = %s AND type = 'review'",
                (self.seller_id, self.product_id),
            )
            self.assertEqual(cur.fetchone()[0], 1)


if __name__ == "__main__":
    unittest.main()
