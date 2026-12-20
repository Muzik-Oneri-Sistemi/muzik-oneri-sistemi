"""SQL Server bağlantısı ve sorgu yardımcıları.

Bağlantı ayarları ortam değişkenleriyle değiştirilebilir:
  MUZIK_DB_SERVER  (varsayılan: .\\SQLEXPRESS)
  MUZIK_DB_NAME    (varsayılan: muzik_db)
Windows kimlik doğrulaması kullanılır.
"""
import os
import re
from contextlib import contextmanager

import pyodbc
from fastapi import HTTPException

SERVER = os.getenv("MUZIK_DB_SERVER", r".\SQLEXPRESS")
DATABASE = os.getenv("MUZIK_DB_NAME", "muzik_db")


def _driver() -> str:
    for name in ("ODBC Driver 18 for SQL Server", "ODBC Driver 17 for SQL Server", "SQL Server"):
        if name in pyodbc.drivers():
            return name
    raise RuntimeError("SQL Server için ODBC sürücüsü bulunamadı.")


CONNECTION_STRING = (
    f"DRIVER={{{_driver()}}};SERVER={SERVER};DATABASE={DATABASE};"
    "Trusted_Connection=yes;TrustServerCertificate=yes;"
)


@contextmanager
def _cursor():
    # autocommit: transaction yönetimi saklı yordamların içinde yapılır
    conn = pyodbc.connect(CONNECTION_STRING, autocommit=True)
    try:
        yield conn.cursor()
    except pyodbc.Error as error:
        raise _sql_error(error) from error
    finally:
        conn.close()


def _rows(cursor: pyodbc.Cursor) -> list[dict]:
    if cursor.description is None:
        return []
    columns = [c[0] for c in cursor.description]
    return [dict(zip(columns, row)) for row in cursor.fetchall()]


def _sql_error(error: pyodbc.Error) -> HTTPException:
    """SQL Server hatasını okunur bir HTTP hatasına çevirir."""
    raw = str(error.args[1]) if len(error.args) > 1 else str(error)
    match = re.search(r"\((\d+)\)\s*\(SQL", raw)
    number = int(match.group(1)) if match else None
    message = raw.split("[SQL Server]")[-1]
    message = re.sub(r"\s*\(\d+\)\s*\(SQL\w+\).*$", "", message, flags=re.S).strip()

    if number is not None and number >= 50000:        # THROW ile fırlatılan iş kuralı hataları
        return HTTPException(status_code=400, detail=message)
    if number == 547:                                  # yabancı anahtar / CHECK kısıtı ihlali
        return HTTPException(status_code=400, detail=f"Kısıt ihlali: {message}")
    if number in (2627, 2601):                         # birincil anahtar / UNIQUE ihlali
        return HTTPException(status_code=409, detail="Bu kayıt zaten var.")
    return HTTPException(status_code=500, detail=f"Veritabanı hatası: {message}")


def query(sql: str, *params) -> list[dict]:
    """Tek sonuç kümesi döndüren sorgu."""
    with _cursor() as cursor:
        cursor.execute(sql, params)
        return _rows(cursor)


def query_one(sql: str, *params) -> dict | None:
    rows = query(sql, *params)
    return rows[0] if rows else None


def query_sets(sql: str, *params) -> list[list[dict]]:
    """Birden fazla sonuç kümesi döndüren saklı yordamlar için (ör. yearly_wrapped)."""
    with _cursor() as cursor:
        cursor.execute(sql, params)
        sets = [_rows(cursor)]
        while cursor.nextset():
            sets.append(_rows(cursor))
        return sets


def execute(sql: str, *params) -> int:
    """Sonuç döndürmeyen komutlar; etkilenen satır sayısını döndürür."""
    with _cursor() as cursor:
        cursor.execute(sql, params)
        return cursor.rowcount


def require(row: dict | None, message: str) -> dict:
    if row is None:
        raise HTTPException(status_code=404, detail=message)
    return row
