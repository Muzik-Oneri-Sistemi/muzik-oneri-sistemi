"""Kullanıcı ve sosyal uç noktaları (Kişi A'nın veritabanı nesnelerini kullanır)."""
from fastapi import APIRouter, Query
from pydantic import BaseModel

from .. import db

router = APIRouter(prefix="/api", tags=["Kullanıcılar ve Takip"])


class FollowCreate(BaseModel):
    follower_id: int
    followed_id: int


@router.get("/users", summary="Kullanıcıları listele")
def list_users():
    return db.query("""
        SELECT user_id, username, country, follower_count
        FROM users
        ORDER BY user_id
    """)


@router.get("/users/{user_id}", summary="Kullanıcı profili (user_profile_summary view'ı)")
def get_user(user_id: int):
    return db.require(db.query_one("""
        SELECT u.user_id, u.username, u.country, u.birth_date, u.created_at,
               v.takipci_sayisi, v.takip_sayisi, v.playlist_sayisi, v.yorum_sayisi,
               (SELECT COUNT(*) FROM listens l WHERE l.user_id = u.user_id) AS dinleme_sayisi
        FROM users u
        JOIN user_profile_summary v ON v.user_id = u.user_id
        WHERE u.user_id = ?
    """, user_id), "Kullanıcı bulunamadı.")


@router.get("/users/{user_id}/followers", summary="Kullanıcının takipçileri")
def followers(user_id: int):
    return db.query("""
        SELECT u.user_id, u.username, f.followed_at
        FROM follows f JOIN users u ON u.user_id = f.follower_id
        WHERE f.followed_id = ?
        ORDER BY u.user_id
    """, user_id)


@router.get("/users/{user_id}/following", summary="Kullanıcının takip ettikleri")
def following(user_id: int):
    return db.query("""
        SELECT u.user_id, u.username, f.followed_at
        FROM follows f JOIN users u ON u.user_id = f.followed_id
        WHERE f.follower_id = ?
        ORDER BY u.user_id
    """, user_id)


def _follower_count(user_id: int) -> int:
    row = db.require(db.query_one("SELECT follower_count FROM users WHERE user_id = ?", user_id),
                     "Kullanıcı bulunamadı.")
    return row["follower_count"]


@router.post("/follows", status_code=201, summary="Kullanıcıyı takip et (trigger)",
             description="`follows` tablosuna eklenen satır `trg_follower_count` tetikleyicisini çalıştırır; "
                         "takip edilen kişinin takipçi sayısı otomatik olarak artar.")
def follow(body: FollowCreate):
    before = _follower_count(body.followed_id)
    db.execute("INSERT INTO follows (follower_id, followed_id) VALUES (?, ?)",
               body.follower_id, body.followed_id)
    return {**body.model_dump(), "follower_count_before": before,
            "follower_count_after": _follower_count(body.followed_id)}


@router.delete("/follows/{follower_id}/{followed_id}", summary="Takibi bırak (trigger)")
def unfollow(follower_id: int, followed_id: int):
    before = _follower_count(followed_id)
    if db.execute("DELETE FROM follows WHERE follower_id = ? AND followed_id = ?",
                  follower_id, followed_id) == 0:
        db.require(None, "Böyle bir takip kaydı yok.")
    return {"follower_id": follower_id, "followed_id": followed_id,
            "follower_count_before": before, "follower_count_after": _follower_count(followed_id)}


@router.get("/users/{user_id}/wrapped", summary="Yıllık dinleme özeti (yearly_wrapped saklı yordamı)")
def wrapped(user_id: int, year: int = Query(2026, ge=2000, le=2100)):
    db.require(db.query_one("SELECT user_id FROM users WHERE user_id = ?", user_id), "Kullanıcı bulunamadı.")
    top_songs, top_artists, top_genre, totals, active_month = (
        db.query_sets("EXEC yearly_wrapped @user_id = ?, @year = ?", user_id, year) + [[]] * 5)[:5]
    return {
        "user_id": user_id,
        "year": year,
        "top_songs": top_songs,
        "top_artists": top_artists,
        "favorite_genre": top_genre[0] if top_genre else None,
        "totals": totals[0] if totals else None,
        "most_active_month": active_month[0] if active_month else None,
    }


@router.delete("/users/{user_id}", summary="Kullanıcıyı sil (delete_user saklı yordamı)",
               description="Önce kullanıcıyı takip eden kayıtlar silinir; dinlemeler, listeler ve diğer "
                           "bağlı kayıtlar ON DELETE CASCADE ile silinir.")
def delete_user(user_id: int):
    db.require(db.query_one("SELECT user_id FROM users WHERE user_id = ?", user_id), "Kullanıcı bulunamadı.")
    db.execute("EXEC delete_user @user_id = ?", user_id)
    return {"deleted_user_id": user_id}
