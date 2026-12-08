# ZanNext API Reference

**Base URL:** http://localhost:8000

**Auth:** JWT in Authorization: Bearer <token>

**Interactive docs:** http://localhost:8000/docs

## Endpoints

Health: GET /health

Auth: POST /auth/signup, POST /auth/login, POST /auth/refresh, POST /auth/logout, GET /auth/me, POST /auth/forgot-password, POST /auth/reset-password

Users: GET /users, GET /users/{id}

Products: GET /products, GET /products/{id}, POST /products, PATCH /products/{id}, DELETE /products/{id}, POST /products/{id}/view, GET /products/{id}/reviews, POST /products/{id}/reviews

Categories: GET /categories

Orders: GET /orders, GET /orders/{id}, POST /orders, PATCH /orders/{id}/status, DELETE /orders/{id}

Chats: GET /chats, GET /chats/{id}, GET /chats/{id}/messages, POST /chats, POST /chats/{id}/messages, POST /chats/{id}/read

Wishlist: GET /wishlist, POST /wishlist/{product_id}, DELETE /wishlist/{product_id}

Addresses: GET /addresses, POST /addresses, PATCH /addresses/{id}, DELETE /addresses/{id}

Notifications: GET /notifications, GET /notifications/{id}, PATCH /notifications/{id}/read, POST /notifications/read-all

Support: GET /support, GET /support/{id}/messages, POST /support, POST /support/{id}/messages

Search: GET /search, GET /search/history

## Total: 35 unique paths, 48 endpoints

## Status codes

200 OK, 201 Created, 400 Bad Request, 401 Unauthorized, 403 Forbidden, 404 Not Found, 409 Conflict, 422 Validation, 429 Rate Limited, 500 Server Error
