# Archived implementation references

This directory contains historical code retained for reference. It is not imported, compiled, deployed, or part of the active ZanNext runtime.

- `flutter/stripe/payment_manager.dart`: the old Flutter Stripe payment sheet. The active checkout is cash-on-delivery only; no server-authoritative payment-intent API or verified webhook exists. The publishable test key has been redacted. Do not restore this code until a payment provider, server-side intent creation, idempotent webhook handling, order/payment state model, and production key configuration are implemented and tested.
- `flutter/cloud_functions.dart`: the former no-op Cloud Functions shim used by the old Stripe flow.
- `firebase-functions/`: old Firebase Function implementation; the active Firebase config points only to `apps/mobile/functions`.

Do not deploy or import archived code without a fresh security and architecture review.
