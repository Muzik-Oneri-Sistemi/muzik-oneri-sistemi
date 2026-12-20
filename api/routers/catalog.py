"""Katalog ve çalma listesi uç noktaları (Kişi B)."""
from fastapi import APIRouter, Query
from pydantic import BaseModel, Field

from .. import db

router = APIRouter(prefix="/api", tags=["Katalog ve Çalma Listeleri"])

SONG_SELECT = """
SELECT s.song_id, s.title, s.duration_sec,
       g.genre_id, g.name AS genre,
       ar.artist_id, ar.name AS artist,
       al.album_id, al.title AS album, al.release_year
FROM songs s
JOIN albums  al ON al.album_id  = s.album_id
JOIN artists ar ON ar.artist_id = al.artist_id
JOIN genres  g  ON g.genre_id   = s.genre_id
"""


class PlaylistCreate(BaseModel):
    owner_id: int = Field(description="Listenin sahibi olan kullanıcı")
    name: str = Field(min_length=1, max_length=100, description="Liste adı")
    song_ids: list[int] = Field(min_length=1, description="Eklenecek şarkıların numaraları, sırasıyla")


class PlaylistUpdate(BaseModel):
    name: str | None = Field(default=None, min_length=1, max_length=100)
    is_public: bool | None = None


class PlaylistSongAdd(BaseModel):
    song_id: int


@router.get("/genres", summary="Türleri ve şarkı sayılarını listele")
def list_genres():
    return db.query("""
        SELECT g.genre_id, g.name, COUNT(s.song_id) AS song_count
        FROM genres g
        LEFT JOIN songs s ON s.genre_id = g.genre_id
        GROUP BY g.genre_id, g.name
        ORDER BY g.genre_id
    """)


@router.get("/songs", summary="Şarkıları listele, ada veya sanatçıya göre ara")
def list_songs(search: str | None = None, genre_id: int | None = None,
               limit: int = Query(200, ge=1, le=500)):
    conditions, params = [], []
    if search:
        conditions.append("(s.title LIKE ? OR ar.name LIKE ?)")
        params += [f"%{search}%", f"%{search}%"]
    if genre_id is not None:
        conditions.append("s.genre_id = ?")
        params.append(genre_id)
    where = f"WHERE {' AND '.join(conditions)}" if conditions else ""
    sql = SONG_SELECT.replace("SELECT s.song_id", "SELECT TOP (?) s.song_id", 1)
    return db.query(f"{sql} {where} ORDER BY s.song_id", limit, *params)


@router.get("/songs/{song_id}", summary="Şarkı ayrıntısı ve istatistikleri")
def get_song(song_id: int):
    song = db.require(db.query_one(f"{SONG_SELECT} WHERE s.song_id = ?", song_id), "Şarkı bulunamadı.")
    stats = db.query_one("""
        SELECT (SELECT COUNT(*) FROM listens WHERE song_id = ?)                       AS listen_count,
               (SELECT COUNT(*) FROM likes   WHERE song_id = ?)                       AS like_count,
               (SELECT CAST(AVG(CAST(rating AS DECIMAL(4,2))) AS DECIMAL(3,2))
                  FROM ratings WHERE song_id = ?)                                     AS avg_rating,
               (SELECT COUNT(*) FROM playlist_songs WHERE song_id = ?)                AS playlist_count
    """, song_id, song_id, song_id, song_id)
    return {**song, **stats}


@router.get("/playlists", summary="Çalma listelerini listele")
def list_playlists(user_id: int | None = None):
    where = "WHERE p.owner_id = ?" if user_id is not None else ""
    params = [user_id] if user_id is not None else []
    return db.query(f"""
        SELECT p.playlist_id, p.name, p.is_public, p.created_at,
               p.owner_id, u.username AS owner,
               COUNT(ps.song_id)              AS song_count,
               ISNULL(SUM(s.duration_sec), 0) AS total_sec
        FROM playlists p
        JOIN users u                ON u.user_id      = p.owner_id
        LEFT JOIN playlist_songs ps ON ps.playlist_id = p.playlist_id
        LEFT JOIN songs s           ON s.song_id      = ps.song_id
        {where}
        GROUP BY p.playlist_id, p.name, p.is_public, p.created_at, p.owner_id, u.username
        ORDER BY p.playlist_id
    """, *params)


def _playlist(playlist_id: int) -> dict:
    playlist = db.require(db.query_one("""
        SELECT p.playlist_id, p.name, p.is_public, p.created_at, p.owner_id, u.username AS owner
        FROM playlists p JOIN users u ON u.user_id = p.owner_id
        WHERE p.playlist_id = ?
    """, playlist_id), "Çalma listesi bulunamadı.")
    sql = SONG_SELECT.replace("SELECT s.song_id", "SELECT ps.position, ps.added_at, s.song_id", 1)
    playlist["songs"] = db.query(f"""
        {sql} JOIN playlist_songs ps ON ps.song_id = s.song_id
        WHERE ps.playlist_id = ?
        ORDER BY ps.position
    """, playlist_id)
    return playlist


@router.get("/playlists/{playlist_id}", summary="Çalma listesi ve şarkıları")
def get_playlist(playlist_id: int):
    return _playlist(playlist_id)


@router.post("/playlists", status_code=201,
             summary="Çalma listesini şarkılarıyla oluştur (transaction)",
             description="`create_playlist_with_songs` saklı yordamını çağırır. Şarkılardan biri "
                         "geçersizse ROLLBACK yapılır; liste de şarkılar da kaydedilmez.")
def create_playlist(body: PlaylistCreate):
    song_ids = ",".join(str(i) for i in body.song_ids)
    row = db.query_one("EXEC create_playlist_with_songs @owner_id = ?, @name = ?, @song_ids = ?",
                       body.owner_id, body.name, song_ids)
    return _playlist(row["playlist_id"])


@router.put("/playlists/{playlist_id}", summary="Çalma listesinin adını veya görünürlüğünü güncelle")
def update_playlist(playlist_id: int, body: PlaylistUpdate):
    db.require(db.query_one("SELECT playlist_id FROM playlists WHERE playlist_id = ?", playlist_id),
               "Çalma listesi bulunamadı.")
    is_public = None if body.is_public is None else int(body.is_public)
    db.execute("""
        UPDATE playlists
        SET name      = COALESCE(?, name),
            is_public = COALESCE(?, is_public)
        WHERE playlist_id = ?
    """, body.name, is_public, playlist_id)
    return _playlist(playlist_id)


@router.delete("/playlists/{playlist_id}", summary="Çalma listesini sil",
               description="Listeye bağlı şarkı kayıtları ON DELETE CASCADE ile silinir.")
def delete_playlist(playlist_id: int):
    if db.execute("DELETE FROM playlists WHERE playlist_id = ?", playlist_id) == 0:
        db.require(None, "Çalma listesi bulunamadı.")
    return {"deleted_playlist_id": playlist_id}


@router.post("/playlists/{playlist_id}/songs", status_code=201,
             summary="Listeye şarkı ekle (saklı yordam)",
             description="`add_song_to_playlist` saklı yordamını çağırır; şarkı listenin sonuna eklenir.")
def add_song(playlist_id: int, body: PlaylistSongAdd):
    db.execute("EXEC add_song_to_playlist @playlist_id = ?, @song_id = ?", playlist_id, body.song_id)
    return _playlist(playlist_id)


@router.delete("/playlists/{playlist_id}/songs/{song_id}", summary="Şarkıyı listeden çıkar",
               description="Şarkı silinir ve sonraki şarkıların sıra numaraları bir azaltılır (tek transaction).")
def remove_song(playlist_id: int, song_id: int):
    db.execute("""
        SET NOCOUNT ON;
        SET XACT_ABORT ON;
        DECLARE @pos INT = (SELECT position FROM playlist_songs WHERE playlist_id = ? AND song_id = ?);
        IF @pos IS NULL
            THROW 50104, N'Şarkı bu listede yok.', 1;
        BEGIN TRANSACTION;
            DELETE FROM playlist_songs WHERE playlist_id = ? AND song_id = ?;
            UPDATE playlist_songs SET position = position - 1 WHERE playlist_id = ? AND position > @pos;
        COMMIT TRANSACTION;
    """, playlist_id, song_id, playlist_id, song_id, playlist_id)
    return _playlist(playlist_id)
