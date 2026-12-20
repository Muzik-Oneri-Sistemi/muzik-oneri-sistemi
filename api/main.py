"""Müzik Öneri Sistemi – Web API.

Çalıştırma (proje klasöründe):
    py -m uvicorn api.main:app --reload
Arayüz: http://127.0.0.1:8000   ·   API belgeleri (Swagger): http://127.0.0.1:8000/docs
"""
from pathlib import Path

from fastapi import FastAPI
from fastapi.staticfiles import StaticFiles

from . import db
from .routers import catalog, interactions, recommendations, users

app = FastAPI(
    title="Müzik Öneri Sistemi API",
    version="1.0.0",
    description="SQL Server üzerindeki `muzik_db` veritabanının işlemlerini HTTP üzerinden sunar: "
                "katalog ve çalma listeleri, kullanıcılar ve takip, dinleme/beğeni/puan, trendler ve öneriler.",
)

app.include_router(catalog.router)
app.include_router(users.router)
app.include_router(interactions.router)
app.include_router(recommendations.router)


@app.get("/api/health", tags=["Sistem"], summary="Veritabanı bağlantısı ve tablo sayıları")
def health():
    counts = db.query_one("""
        SELECT DB_NAME() AS database_name,
               (SELECT COUNT(*) FROM users)     AS users,
               (SELECT COUNT(*) FROM songs)     AS songs,
               (SELECT COUNT(*) FROM playlists) AS playlists,
               (SELECT COUNT(*) FROM listens)   AS listens
    """)
    return {"status": "ok", "server": db.SERVER, **counts}


FRONTEND = Path(__file__).resolve().parent.parent / "frontend"
app.mount("/", StaticFiles(directory=FRONTEND, html=True), name="frontend")
