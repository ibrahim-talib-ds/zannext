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
| `GET` | `/admin/delivery-partners` | delivery | Public | List Delivery Partner Applications |
| `PATCH` | `/admin/delivery-partners/{partner_id}/approve` | delivery | Public | Approve Delivery Partner |
| `PATCH` | `/admin/delivery-partners/{partner_id}/status` | delivery | Public | Update Delivery Partner Status |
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
| `POST` | `/delivery-partners/apply` | delivery | Public | Apply As Delivery Partner |
| `GET` | `/delivery-partners/available` | delivery | Public | List Approved Delivery Partners |
| `GET` | `/delivery/jobs` | delivery | Public | List Delivery Jobs |
| `GET` | `/health` | general | Public | Health |
| `GET` | `/images/proxy` | images | Public | Proxy Product Image |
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
| `POST` | `/orders/{order_id}/delivery/accept` | delivery | Public | Accept Delivery Job |
| `POST` | `/orders/{order_id}/delivery/approve-fee` | delivery | Public | Approve Delivery Fee |
| `POST` | `/orders/{order_id}/delivery/assign` | delivery | Public | Assign Delivery Partner |
| `POST` | `/orders/{order_id}/delivery/complete` | delivery | Public | Complete Delivery |
| `GET` | `/orders/{order_id}/delivery/handover-code` | delivery | Public | Get Buyer Handover Code |
| `POST` | `/orders/{order_id}/delivery/out-for-delivery` | delivery | Public | Mark Out For Delivery |
| `POST` | `/orders/{order_id}/delivery/pickup` | delivery | Public | Confirm Delivery Pickup |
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

**Total:** 79 unique paths, 101 operations.

## Status codes

Common responses include 200 OK, 201 Created, 400 Bad Request, 401 Unauthorized, 403 Forbidden, 404 Not Found, 409 Conflict, 422 Validation Error, and 429 Rate Limited. Route-specific schemas and response details are available in `/docs`.
