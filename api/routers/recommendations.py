"""Öneri uç noktaları: üç öneri fonksiyonu ve hibrit öneri."""
from typing import Literal

from fastapi import APIRouter

from .. import db

router = APIRouter(prefix="/api", tags=["Öneriler"])

FUNCTIONS = {
    "sosyal": "rec_social",
    "icerik": "rec_content",
    "isbirlikci": "rec_collaborative",
}

SONG_INFO = """
JOIN songs   s  ON s.song_id    = r.song_id
JOIN albums  al ON al.album_id  = s.album_id
JOIN artists ar ON ar.artist_id = al.artist_id
JOIN genres  g  ON g.genre_id   = s.genre_id
"""


@router.get("/users/{user_id}/recommendations", summary="Kullanıcıya şarkı önerileri",
            description="`hibrit`: `get_recommendations` (sosyal 0,3 · içerik 0,3 · işbirlikçi 0,4). "
                        "Diğer yöntemler ilgili öneri fonksiyonunu tek başına çağırır.")
def recommendations(user_id: int, method: Literal["hibrit", "sosyal", "icerik", "isbirlikci"] = "hibrit"):
    db.require(db.query_one("SELECT user_id FROM users WHERE user_id = ?", user_id), "Kullanıcı bulunamadı.")
    if method == "hibrit":
        return db.query(f"""
            SELECT r.song_id, s.title, ar.name AS artist, g.name AS genre, r.score, r.sources
            FROM get_recommendations(?) r {SONG_INFO}
            ORDER BY r.score DESC, r.song_id
        """, user_id)
    return db.query(f"""
        SELECT r.song_id, s.title, ar.name AS artist, g.name AS genre, r.score, r.source AS sources
        FROM {FUNCTIONS[method]}(?) r {SONG_INFO}
        ORDER BY r.score DESC, r.song_id
    """, user_id)
