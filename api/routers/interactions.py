"""Dinleme, beğeni, puan ve trend uç noktaları (Kişi C'nin veritabanı nesnelerini kullanır)."""
from fastapi import APIRouter, Query
from pydantic import BaseModel, Field

from .. import db

router = APIRouter(prefix="/api", tags=["Dinleme, Beğeni ve Puan"])


class ListenCreate(BaseModel):
    user_id: int
    song_id: int
    duration_listened_sec: int = Field(ge=0, description="Dinlenen süre (saniye); 30'dan kısa ise atlama sayılır")


class LikeCreate(BaseModel):
    user_id: int
    song_id: int


class RatingSet(BaseModel):
    user_id: int
    song_id: int
    rating: int = Field(description="1–5 arası; aralık dışı değeri veritabanındaki CHECK kısıtı reddeder")


@router.post("/listens", status_code=201, summary="Dinleme kaydı ekle (trigger)",
             description="30 saniyeden kısa dinlemelerde `trg_auto_skip` tetikleyicisi "
                         "`skips` tablosuna otomatik olarak atlama kaydı ekler.")
def add_listen(body: ListenCreate):
    row = db.query_one("""
        SET NOCOUNT ON;
        INSERT INTO listens (user_id, song_id, duration_listened_sec) VALUES (?, ?, ?);
        SELECT CAST(SCOPE_IDENTITY() AS INT) AS listen_id;
    """, body.user_id, body.song_id, body.duration_listened_sec)
    skipped = db.query_one("SELECT skip_id FROM skips WHERE listen_id = ?", row["listen_id"]) is not None
    return {"listen_id": row["listen_id"], **body.model_dump(), "skipped": skipped}


@router.get("/users/{user_id}/listens", summary="Kullanıcının son dinlemeleri")
def listen_history(user_id: int, limit: int = Query(20, ge=1, le=200)):
    return db.query("""
        SELECT TOP (?) l.listen_id, l.listened_at, l.duration_listened_sec,
               s.song_id, s.title, ar.name AS artist, g.name AS genre,
               CAST(CASE WHEN sk.skip_id IS NULL THEN 0 ELSE 1 END AS BIT) AS skipped
        FROM listens l
        JOIN songs   s  ON s.song_id    = l.song_id
        JOIN albums  al ON al.album_id  = s.album_id
        JOIN artists ar ON ar.artist_id = al.artist_id
        JOIN genres  g  ON g.genre_id   = s.genre_id
        LEFT JOIN skips sk ON sk.listen_id = l.listen_id
        WHERE l.user_id = ?
        ORDER BY l.listened_at DESC, l.listen_id DESC
    """, limit, user_id)


@router.get("/users/{user_id}/likes", summary="Kullanıcının beğendiği şarkılar")
def user_likes(user_id: int):
    return db.query("""
        SELECT li.song_id, s.title, li.liked_at
        FROM likes li JOIN songs s ON s.song_id = li.song_id
        WHERE li.user_id = ?
        ORDER BY li.liked_at DESC
    """, user_id)


@router.post("/likes", status_code=201, summary="Şarkıyı beğen")
def like(body: LikeCreate):
    db.execute("INSERT INTO likes (user_id, song_id) VALUES (?, ?)", body.user_id, body.song_id)
    return body.model_dump()


@router.delete("/likes/{user_id}/{song_id}", summary="Beğeniyi kaldır")
def unlike(user_id: int, song_id: int):
    if db.execute("DELETE FROM likes WHERE user_id = ? AND song_id = ?", user_id, song_id) == 0:
        db.require(None, "Bu şarkı beğenilmemiş.")
    return {"user_id": user_id, "song_id": song_id, "deleted": True}


@router.get("/users/{user_id}/ratings", summary="Kullanıcının verdiği puanlar")
def user_ratings(user_id: int):
    return db.query("""
        SELECT r.song_id, s.title, r.rating, r.rated_at
        FROM ratings r JOIN songs s ON s.song_id = r.song_id
        WHERE r.user_id = ?
        ORDER BY r.rated_at DESC
    """, user_id)


@router.put("/ratings", summary="Puan ver veya puanı güncelle",
            description="Kayıt varsa günceller, yoksa ekler (MERGE). 1–5 dışındaki puan CHECK kısıtına takılır.")
def set_rating(body: RatingSet):
    db.execute("""
        MERGE ratings AS t
        USING (SELECT ? AS user_id, ? AS song_id, ? AS rating) AS s
           ON t.user_id = s.user_id AND t.song_id = s.song_id
        WHEN MATCHED THEN
            UPDATE SET rating = s.rating, rated_at = SYSDATETIME()
        WHEN NOT MATCHED THEN
            INSERT (user_id, song_id, rating) VALUES (s.user_id, s.song_id, s.rating);
    """, body.user_id, body.song_id, body.rating)
    return body.model_dump()


@router.get("/trending", summary="Son 14 günün trend şarkıları (trending_songs view'ı)")
def trending():
    return db.query("""
        SELECT t.song_id, t.title, ar.name AS artist, g.name AS genre,
               t.listen_count_14d, t.listener_count_14d
        FROM trending_songs t
        JOIN songs   s  ON s.song_id    = t.song_id
        JOIN albums  al ON al.album_id  = s.album_id
        JOIN artists ar ON ar.artist_id = al.artist_id
        JOIN genres  g  ON g.genre_id   = t.genre_id
        ORDER BY t.listen_count_14d DESC, t.song_id
    """)
