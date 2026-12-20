USE muzik_db;
GO

-- Mevcut takipçi sayılarını hesapla
UPDATE users
SET follower_count = (SELECT COUNT(*) FROM follows WHERE followed_id = users.user_id);
GO

-- Trigger: follows'a ekleme/silme olunca follower_count güncellenir
CREATE OR ALTER TRIGGER trg_follower_count
ON follows
AFTER INSERT, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE u
    SET u.follower_count = u.follower_count + d.degisim
    FROM users u
    JOIN (
        SELECT followed_id, SUM(delta) AS degisim
        FROM (
            SELECT followed_id,  1 AS delta FROM inserted
            UNION ALL
            SELECT followed_id, -1 AS delta FROM deleted
        ) z
        GROUP BY followed_id
    ) d ON d.followed_id = u.user_id;
END;
GO

-- View: kullanıcı profil özeti
CREATE OR ALTER VIEW user_profile_summary AS
SELECT
    u.user_id,
    u.username,
    u.follower_count                                                    AS takipci_sayisi,
    (SELECT COUNT(*) FROM follows   f WHERE f.follower_id = u.user_id) AS takip_sayisi,
    (SELECT COUNT(*) FROM playlists p WHERE p.owner_id    = u.user_id) AS playlist_sayisi,
    (SELECT COUNT(*) FROM comments  c WHERE c.user_id     = u.user_id) AS yorum_sayisi
FROM users u;
GO

-- Index: takipçi sorguları için
DROP INDEX IF EXISTS idx_follows_followed ON follows;
CREATE NONCLUSTERED INDEX idx_follows_followed ON follows (followed_id);
GO

-- Sosyal Öneri Fonksiyonu (Inline TVF)
-- Sözleşme: song_id (INT), score (DECIMAL(5,4), 0-1 arası), source (N'sosyal'), TOP 20
CREATE OR ALTER FUNCTION rec_social (@user_id INT)
RETURNS TABLE
AS
RETURN (
    SELECT TOP 20
           l.song_id,
           CAST(
               COUNT(*) * 1.0 / NULLIF(MAX(COUNT(*)) OVER (), 0)
               AS DECIMAL(5,4)
           ) AS score,
           CAST(N'sosyal' AS NVARCHAR(20)) AS source
    FROM follows f
    JOIN listens l ON l.user_id = f.followed_id
    WHERE f.follower_id = @user_id
      AND l.listened_at >= DATEADD(DAY, -30, SYSDATETIME())
      AND NOT EXISTS (
          SELECT 1
          FROM listens ul
          WHERE ul.user_id = @user_id
            AND ul.song_id = l.song_id
      )
    GROUP BY l.song_id
    ORDER BY score DESC, l.song_id
);
GO

-- Yıllık Özet Prosedürü (Spotify Wrapped)
CREATE OR ALTER PROCEDURE yearly_wrapped
    @user_id INT,
    @year    INT = 2026
AS
BEGIN
    SET NOCOUNT ON;

    -- 1. En çok dinlenen 5 şarkı
    SELECT TOP 5
           s.song_id,
           s.title  AS sarki,
           ar.name  AS sanatci,
           COUNT(*) AS dinlenme_sayisi
    FROM listens l
    JOIN songs   s  ON s.song_id    = l.song_id
    JOIN albums  al ON al.album_id  = s.album_id
    JOIN artists ar ON ar.artist_id = al.artist_id
    WHERE l.user_id = @user_id
      AND YEAR(l.listened_at) = @year
    GROUP BY s.song_id, s.title, ar.name
    ORDER BY dinlenme_sayisi DESC, s.song_id;

    -- 2. En çok dinlenen 5 sanatçı
    SELECT TOP 5
           ar.artist_id,
           ar.name  AS sanatci,
           COUNT(*) AS dinlenme_sayisi
    FROM listens l
    JOIN songs   s  ON s.song_id    = l.song_id
    JOIN albums  al ON al.album_id  = s.album_id
    JOIN artists ar ON ar.artist_id = al.artist_id
    WHERE l.user_id = @user_id
      AND YEAR(l.listened_at) = @year
    GROUP BY ar.artist_id, ar.name
    ORDER BY dinlenme_sayisi DESC, ar.artist_id;

    -- 3. En çok dinlenen tür
    SELECT TOP 1
           g.genre_id,
           g.name   AS favori_tur,
           COUNT(*) AS dinlenme_sayisi
    FROM listens l
    JOIN songs  s ON s.song_id  = l.song_id
    JOIN genres g ON g.genre_id = s.genre_id
    WHERE l.user_id = @user_id
      AND YEAR(l.listened_at) = @year
    GROUP BY g.genre_id, g.name
    ORDER BY dinlenme_sayisi DESC;

    -- 4. Toplam dinleme süresi (dakika)
    SELECT
        @user_id AS user_id,
        @year    AS yil,
        CAST(ISNULL(SUM(l.duration_listened_sec), 0) / 60.0 AS DECIMAL(10,1)) AS toplam_dakika,
        COUNT(*) AS toplam_dinleme
    FROM listens l
    WHERE l.user_id = @user_id
      AND YEAR(l.listened_at) = @year;

    -- 5. En aktif ay
    SELECT TOP 1
           MONTH(l.listened_at) AS ay,
           COUNT(*)             AS dinlenme_sayisi
    FROM listens l
    WHERE l.user_id = @user_id
      AND YEAR(l.listened_at) = @year
    GROUP BY MONTH(l.listened_at)
    ORDER BY dinlenme_sayisi DESC, ay;
END;
GO

-- Kullanıcı Silme Prosedürü
-- follows.followed_id kuralı NO ACTION olduğu için önce takip kayıtları silinir
CREATE OR ALTER PROCEDURE delete_user
    @user_id INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM follows WHERE followed_id = @user_id;
    DELETE FROM users   WHERE user_id     = @user_id;
END;
GO
