USE muzik_db;
GO

DROP FUNCTION IF EXISTS rec_collaborative;
DROP TRIGGER IF EXISTS trg_auto_skip;
DROP VIEW IF EXISTS trending_songs;
DROP INDEX IF EXISTS idx_listens_user_time ON listens;
GO

-- 1) INDEX
CREATE INDEX idx_listens_user_time
ON listens (user_id, listened_at)
INCLUDE (song_id, duration_listened_sec);
GO

-- 2) TRIGGER
CREATE TRIGGER trg_auto_skip
ON listens
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO skips (listen_id, user_id, song_id, skipped_at, skipped_at_sec)
    SELECT i.listen_id,
           i.user_id,
           i.song_id,
           DATEADD(SECOND, i.duration_listened_sec, i.listened_at),
           i.duration_listened_sec
    FROM inserted i
    WHERE i.duration_listened_sec < 30;
END
GO

-- 3) VIEW
CREATE VIEW trending_songs AS
SELECT TOP 20
       s.song_id,
       s.title,
       s.genre_id,
       COUNT(*)                  AS listen_count_14d,
       COUNT(DISTINCT l.user_id) AS listener_count_14d
FROM listens l
JOIN songs s ON s.song_id = l.song_id
WHERE l.listened_at >= DATEADD(DAY, -14, SYSDATETIME())
  AND l.duration_listened_sec >= 30
GROUP BY s.song_id, s.title, s.genre_id
ORDER BY listen_count_14d DESC, s.song_id;
GO

-- 4) ÖNERİ FONKSİYONU
CREATE FUNCTION rec_collaborative (@user_id INT)
RETURNS TABLE
AS
RETURN
(
    WITH pos AS (
        SELECT DISTINCT user_id, song_id
        FROM listens
        WHERE duration_listened_sec >= 30
    ),
    cnt AS (
        SELECT user_id, COUNT(*) AS n
        FROM pos
        GROUP BY user_id
    ),
    similar_users AS (
        SELECT b.user_id AS other_id,
               CAST(COUNT(*) AS FLOAT) / SQRT(CAST(ca.n AS FLOAT) * cb.n) AS similarity
        FROM pos a
        JOIN pos b  ON b.song_id = a.song_id AND b.user_id <> a.user_id
        JOIN cnt ca ON ca.user_id = a.user_id
        JOIN cnt cb ON cb.user_id = b.user_id
        WHERE a.user_id = @user_id
        GROUP BY b.user_id, ca.n, cb.n
    ),
    candidates AS (
        SELECT p.song_id, SUM(su.similarity) AS total
        FROM similar_users su
        JOIN pos p ON p.user_id = su.other_id
        WHERE NOT EXISTS (SELECT 1 FROM listens l
                          WHERE l.user_id = @user_id AND l.song_id = p.song_id)
        GROUP BY p.song_id
    )
    SELECT TOP 20
           c.song_id,
           CAST(c.total / (SELECT SUM(similarity) FROM similar_users) AS DECIMAL(5,4)) AS score,
           CAST(N'isbirlikci' AS NVARCHAR(20)) AS source
    FROM candidates c
    ORDER BY c.total DESC, c.song_id
);
GO
