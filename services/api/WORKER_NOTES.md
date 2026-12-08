# ZanNext Cloudflare Worker — Notes

**Worker name:** zannext-notify
**URL:** https://zannext-notify.ibrahim-tech-projects.workers.dev
**Cloudflare account:** ibrahim.tech.projects@gmail.com
**Created:** 2026-09-27 (approx)
**Last verified working:** 2026-10-09

## What it does

Receives POST requests from the Flutter app with:
- `token`: the target device's FCM registration token
- `title`, `body`, `data`: notification content

Signs a JWT with the Firebase service account, exchanges it for a Google OAuth
token, and calls FCM's HTTP v1 API to deliver the push.

## Environment variables

- `FIREBASE_SERVICE_ACCOUNT` — full service account JSON (secret)

## Firebase dependencies

**Only FCM** — Google's push delivery service. Not Firestore. Not Firebase Auth.

## Migration status

**No changes required** for the Firebase → Postgres migration.
The Worker only touches Google for push delivery, which stays.

## Verification

Test with a fake token (should return 400 INVALID_ARGUMENT from FCM — proves
auth chain works):

curl -X POST https://zannext-notify.ibrahim-tech-projects.workers.dev \
  -H "Content-Type: application/json" \
  -d '{"token":"fake","title":"test","body":"test"}'

Expected: success:false, error.code:400, "INVALID_ARGUMENT"

## When to touch this again

- If FCM credentials rotate → update FIREBASE_SERVICE_ACCOUNT
- If you fully decommission Firebase → the service account can stay for FCM-only use
  (FCM and Firestore use different service accounts if you split them properly)
- Otherwise: no action needed
