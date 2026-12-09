# ZanNext API Reference

**Local base URL:** `http://localhost:8000` (configure the deployed HTTPS origin per environment)

**Authentication:** JWT bearer token in `Authorization: Bearer <token>` for protected routes.

**Interactive reference:** `/docs` (Swagger UI) and `/redoc` (ReDoc) on the running API.

This file is generated from the active FastAPI OpenAPI schema. Do not edit the endpoint table manually.

| Method | Path | Tag | Access | Summary |
|---|---|---|---|---|
| `GET` | `/addresses` | addresses | Public | List Addresses |
| `POST` | `/addresses` | addresses | Public | Create Address |
| `DELETE` | `/addresses/{address_id}` | addresses | Public | Delete Address |
| `PATCH` | `/addresses/{address_id}` | addresses | Public | Update Address |
| `POST` | `/admin/broadcast` | admin | Public | Admin Broadcast |
| `GET` | `/admin/orders` | admin | Public | Admin List Orders |
| `DELETE` | `/admin/orders/{order_id}` | admin | Public | Admin Delete Order |
| `DELETE` | `/admin/products/{product_id}` | admin | Public | Admin Delete Product |
| `GET` | `/admin/recent-orders` | admin | Public | Admin Recent Orders |
| `GET` | `/admin/recent-users` | admin | Public | Admin Recent Users |
| `GET` | `/admin/reports` | admin | Public | Admin List Reports |
| `GET` | `/admin/reports/pending-count` | admin | Public | Admin Reports Pending Count |
| `PATCH` | `/admin/reports/{report_id}` | admin | Public | Admin Resolve Report |
| `DELETE` | `/admin/reports/{report_id}/target` | admin | Public | Admin Delete Reported Target |
| `GET` | `/admin/sellers` | admin | Public | Admin List Sellers |
| `GET` | `/admin/stats` | admin | Public | Admin Stats |
| `GET` | `/admin/support` | admin | Public | Admin List Support |
| `DELETE` | `/admin/support/{thread_id}` | admin | Public | Admin Delete Support Thread |
| `PATCH` | `/admin/support/{thread_id}/read` | admin | Public | Admin Mark Support Read |
| `GET` | `/admin/top-products` | admin | Public | Admin Top Products |
| `DELETE` | `/admin/users/{user_id}` | admin | Public | Admin Delete User |
| `PATCH` | `/admin/users/{user_id}` | admin | Public | Admin Patch User |
| `POST` | `/auth/forgot-password` | auth | Public | Forgot Password |
| `POST` | `/auth/login` | auth | Public | Login |
| `POST` | `/auth/logout` | auth | Public | Logout |
| `GET` | `/auth/me` | auth | Public | Me |
| `POST` | `/auth/refresh` | auth | Public | Refresh |
| `POST` | `/auth/reset-password` | auth | Public | Reset Password |
| `POST` | `/auth/signup` | auth | Public | Signup |
| `GET` | `/auth/verify-reset-token` | auth | Public | Verify Reset Token |
| `DELETE` | `/cart` | cart | Public | Clear Cart |
| `GET` | `/cart` | cart | Public | List Cart |
| `POST` | `/cart/checkout` | cart | Public | Checkout Cart |
| `POST` | `/cart/items` | cart | Public | Add Cart Item |
| `DELETE` | `/cart/items/{item_id}` | cart | Public | Remove Cart Item |
| `PATCH` | `/cart/items/{item_id}` | cart | Public | Update Cart Item |
| `GET` | `/categories` | categories | Public | List Categories |
| `PATCH` | `/categories/{category_key}` | admin | Public | Upsert Category |
| `PUT` | `/categories/{category_key}` | admin | Public | Upsert Category |
| `GET` | `/chats` | chats | Public | List Chats |
| `POST` | `/chats` | chats | Public | Create Chat |
| `POST` | `/chats/find-or-create` | chats | Public | Find Or Create Chat |
| `DELETE` | `/chats/{chat_id}` | chats | Public | Delete Chat |
| `GET` | `/chats/{chat_id}` | chats | Public | Get Chat |
| `GET` | `/chats/{chat_id}/messages` | chats | Public | List Chat Messages |
| `POST` | `/chats/{chat_id}/messages` | chats | Public | Send Chat Message |
| `POST` | `/chats/{chat_id}/read` | chats | Public | Mark Chat Read |
| `GET` | `/health` | general | Public | Health |
| `GET` | `/internal/fcm-tokens` | internal | Public | Internal Fcm Tokens |
| `POST` | `/internal/notify` | notifications | Public | Zannext Internal Notify |
| `GET` | `/notifications` | notifications | Public | List Notifications |
| `POST` | `/notifications` | notifications | Public | Create Notification |
| `POST` | `/notifications/read-all` | notifications | Public | Mark All Notifications Read |
| `DELETE` | `/notifications/{notification_id}` | notifications | Public | Zannext Delete Notification |
| `GET` | `/notifications/{notification_id}` | notifications | Public | Get Notification |
| `PATCH` | `/notifications/{notification_id}/read` | notifications | Public | Mark Notification Read |
| `GET` | `/orders` | orders | Public | List Orders |
| `POST` | `/orders` | orders | Public | Create Order |
| `DELETE` | `/orders/{order_id}` | orders | Public | Hide Order |
| `GET` | `/orders/{order_id}` | orders | Public | Get Order |
| `PATCH` | `/orders/{order_id}` | orders | Public | Update Order |
| `PATCH` | `/orders/{order_id}/status` | orders | Public | Update Order Status |
| `GET` | `/products` | products | Public | List Products |
| `POST` | `/products` | products | Public | Create Product |
| `DELETE` | `/products/{product_id}` | products | Public | Delete Product |
| `GET` | `/products/{product_id}` | products | Public | Get Product |
| `PATCH` | `/products/{product_id}` | products | Public | Update Product |
| `GET` | `/products/{product_id}/reviews` | reviews | Public | List Product Reviews |
| `POST` | `/products/{product_id}/reviews` | reviews | Public | Create Review |
| `POST` | `/products/{product_id}/view` | products | Public | Record Product View |
| `GET` | `/ready` | general | Public | Readiness |
| `POST` | `/reports` | reports | Public | Create Report |
| `GET` | `/reviews` | reviews | Public | List All Reviews |
| `DELETE` | `/reviews/{review_id}` | reviews | Public | Delete Review |
| `PATCH` | `/reviews/{review_id}/reply` | reviews | Public | Reply To Review |
| `GET` | `/search` | search | Public | Search Products |
| `GET` | `/search/history` | search | Public | Get Search History |
| `GET` | `/support` | support | Public | List Support Threads |
| `POST` | `/support` | support | Public | Create Support Thread |
| `GET` | `/support/{thread_id}/messages` | support | Public | List Support Messages |
| `POST` | `/support/{thread_id}/messages` | support | Public | Send Support Message |
| `GET` | `/users` | users | Public | List Users |
| `GET` | `/users/{user_id}` | users | Public | Get User |
| `PATCH` | `/users/{user_id}` | users | Public | Zannext Update User |
| `GET` | `/wishlist` | wishlist | Public | List Wishlist |
| `DELETE` | `/wishlist/{product_id}` | wishlist | Public | Remove From Wishlist |
| `POST` | `/wishlist/{product_id}` | wishlist | Public | Add To Wishlist |

**Total:** 65 unique paths, 87 operations.

## Status codes

Common responses include 200 OK, 201 Created, 400 Bad Request, 401 Unauthorized, 403 Forbidden, 404 Not Found, 409 Conflict, 422 Validation Error, and 429 Rate Limited. Route-specific schemas and response details are available in `/docs`.


## Delivery partner workflow (Zanzibar-first rollout)

ZanNext coordinates a delivery handoff; it does not receive, store, escrow, or transfer buyer/seller funds. The buyer and seller agree the product payment directly. The seller proposes an approved courier and a delivery fee; the buyer must accept that fee before the courier can accept the job.

1. Authenticated user applies: `POST /delivery-partners/apply`.
2. Administrator reviews applications: `GET /admin/delivery-partners`; approves with `PATCH /admin/delivery-partners/{partner_id}/approve`.
3. Seller confirms the order, then proposes courier + fee: `POST /orders/{order_id}/delivery/assign`.
4. Buyer accepts the proposed fee: `POST /orders/{order_id}/delivery/approve-fee`.
5. Assigned courier views jobs: `GET /delivery/jobs`; accepts, confirms pickup and starts delivery through `POST /orders/{order_id}/delivery/{accept|pickup|out-for-delivery}`.
6. Buyer retrieves the one-time handover code from `GET /orders/{order_id}/delivery/handover-code`; courier submits it to `POST /orders/{order_id}/delivery/complete`.

Courier accounts require administrator approval. Seller/buyer order-status updates cannot mark a new order as shipped or delivered; completion is restricted to the assigned approved courier and a correct buyer handover code. Handover attempts are capped at five. The current code is shown to the buyer in-app; an SMS/WhatsApp delivery integration is not included yet.

Admins can approve, reject, suspend, or reinstate couriers through `PATCH /admin/delivery-partners/{partner_id}/status` with `{ "status": "approved|rejected|suspended" }`. Suspension/rejection is blocked while the courier has an active accepted/picked-up/out-for-delivery job; unaccepted assignments are released for seller reassignment. The migration `20261209_005_delivery_partner_workflow.sql` must be applied before deploying this API version. Database integration testing against a live PostgreSQL instance is still required. Delivery fee agreement and direct settlement remain between buyer and seller; ZanNext does not guarantee payment or courier performance.
