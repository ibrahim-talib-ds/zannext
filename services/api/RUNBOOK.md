# ZanNext Backend — Operations Runbook

**Last updated:** 2026-10-09

Operations guide for the ZanNext FastAPI backend.

## Services running

- local-postgres.service — database
- local-zannext-backend.service — FastAPI
- cron — daily backups at 3 AM

## Daily commands

Restart backend: systemctl --user restart local-zannext-backend

Check status: systemctl --user status local-zannext-backend

Health: curl http://localhost:8000/health

Logs: journalctl --user -u local-zannext-backend -n 50 --no-pager

## Database

Connect: psql -U ibrahim -h localhost -d zannext

Row counts: SELECT relname, n_live_tup FROM pg_stat_user_tables ORDER BY relname;

## Backups

Automatic: cron at 3 AM

Location: ~/Backups/zannext/

Log: cat ~/Backups/zannext/backup.log

Restore: pg_restore -U ibrahim -h localhost -d zannext --clean --if-exists <dumpfile>

## Real users

ibrahimutalibu@gmail.com (admin) — password ZanNext2026dev

ibrahimhorizonschool@gmail.com — password ZanNext2026dev

ibrahim.tech.projects@gmail.com — password ZanNext2026dev

## Code changes

1. Edit main.py
2. Check: .venv/bin/python -m py_compile main.py
3. Restart: systemctl --user restart local-zannext-backend
4. Verify: curl http://localhost:8000/health

## Troubleshooting

If backend not running: journalctl --user -u local-zannext-backend -n 50 --no-pager

If port 8000 busy: sudo ss -tlnp | grep :8000

If Postgres down: systemctl status local-postgres
