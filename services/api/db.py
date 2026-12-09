"""ZanNext API PostgreSQL connection pool."""
from psycopg.conninfo import make_conninfo
from psycopg.rows import dict_row
from psycopg_pool import ConnectionPool

from config import settings

CONNINFO = make_conninfo(
    host=settings.DB_HOST,
    port=settings.DB_PORT,
    dbname=settings.DB_NAME,
    user=settings.DB_USER,
    password=settings.DB_PASSWORD,
)

# Keep a bounded pool so API concurrency cannot exhaust PostgreSQL.
_pool = ConnectionPool(
    conninfo=CONNINFO,
    min_size=2,
    max_size=20,
    kwargs={"row_factory": dict_row},
    open=True,
)


def get_conn(timeout: float | None = None):
    """Borrow a connection; optionally bound the time spent waiting for the pool."""
    if timeout is None:
        return _pool.connection()
    return _pool.connection(timeout=timeout)
