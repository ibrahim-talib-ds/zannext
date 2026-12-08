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


def get_conn():
    """Borrow a connection; returning the context returns it to the pool."""
    return _pool.connection()
