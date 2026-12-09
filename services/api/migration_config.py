"""Credentials for explicit schema-management commands only.

The API runtime never imports this module or loads .env.migrations.
"""
from __future__ import annotations

import os
from pathlib import Path

from dotenv import dotenv_values

from config import settings

_values = dotenv_values(Path(__file__).with_name(".env.migrations"))

migration_db_user = (
    os.environ.get("MIGRATION_DB_USER")
    or _values.get("MIGRATION_DB_USER")
    or settings.DB_USER
)
migration_db_password = (
    os.environ.get("MIGRATION_DB_PASSWORD")
    or _values.get("MIGRATION_DB_PASSWORD")
    or settings.DB_PASSWORD
)
