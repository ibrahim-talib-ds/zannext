# Legacy Firebase artifacts

These files are retained for reference only and are not part of the active Firebase deployment. The old Stripe Functions were not connected to the API-backed checkout and must not be deployed without a new server-authoritative payment design. The old Firestore rules were permissive and have been archived here; the active `apps/mobile/firestore.rules` denies all client access because ZanNext client data is served by FastAPI/PostgreSQL.
