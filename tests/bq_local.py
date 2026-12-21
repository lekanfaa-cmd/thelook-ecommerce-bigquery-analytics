"""Run the BigQuery SQL files locally against DuckDB.

The SQL in sql/ is written for BigQuery. For automated testing, each query is
transpiled from BigQuery SQL to DuckDB SQL with sqlglot and run against a small,
hand-built copy of the thelook_ecommerce schema whose correct answers are known.
"""
import re
from datetime import datetime, time
from pathlib import Path

import duckdb
import sqlglot

SQL_DIR = Path(__file__).resolve().parents[1] / "sql"
TABLE_REF = re.compile(r"`bigquery-public-data\.thelook_ecommerce\.(\w+)`")


def load_sql(name: str) -> str:
    return (SQL_DIR / name).read_text()


def to_duckdb(bigquery_sql: str) -> str:
    local = TABLE_REF.sub(r"\1", bigquery_sql)
    return sqlglot.transpile(local, read="bigquery", write="duckdb")[0]


def _as_bigquery_value(value):
    # BigQuery's DATE_TRUNC(date, MONTH) returns a DATE. Some DuckDB versions
    # return a midnight TIMESTAMP for the same expression, so fold it back to a date.
    if isinstance(value, datetime) and value.time() == time(0):
        return value.date()
    return value


def run(con: duckdb.DuckDBPyConnection, name: str) -> list[dict]:
    cur = con.execute(to_duckdb(load_sql(name)))
    cols = [d[0] for d in cur.description]
    return [{c: _as_bigquery_value(v) for c, v in zip(cols, row)} for row in cur.fetchall()]
