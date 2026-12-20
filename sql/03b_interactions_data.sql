USE muzik_db;
GO
SET NOCOUNT ON;

DELETE FROM ratings;
DELETE FROM likes;
DELETE FROM listens;
GO

-- 1) LISTENS: 50 kullanıcı x 40 dinleme
DECLARE @now DATETIME2 = SYSDATETIME();
DECLARE @yil_basi DATETIME2 = '2026-01-01';
DECLARE @aralik INT = DATEDIFF(SECOND, @yil_basi, DATEADD(DAY, -14, @now));
DECLARE @u INT = 1;
DECLARE @k INT;
DECLARE @fav INT;
DECLARE @genre INT;
DECLARE @song INT;
DECLARE @sure INT;
DECLARE @zaman DATETIME2;
DECLARE @atla_ihtimal FLOAT;

WHILE @u <= 50
BEGIN
    SET @fav = ((@u - 1) % 8) + 1;
    SET @k = 1;
    WHILE @k <= 40
    BEGIN
        IF RAND() < 0.7 SET @genre = @fav; ELSE SET @genre = CAST(FLOOR(RAND() * 8) AS INT) + 1;

        SELECT TOP 1 @song = song_id FROM songs WHERE genre_id = @genre ORDER BY NEWID();

        IF @genre = @fav SET @atla_ihtimal = 0.1; ELSE SET @atla_ihtimal = 0.4;
        IF RAND() < @atla_ihtimal SET @sure = CAST(FLOOR(RAND() * 30) AS INT); ELSE SET @sure = 30 + CAST(FLOOR(RAND() * 211) AS INT);

        IF RAND() < 0.25 SET @zaman = DATEADD(SECOND, -CAST(FLOOR(RAND() * 1209600) AS INT), @now); ELSE SET @zaman = DATEADD(SECOND, CAST(FLOOR(RAND() * @aralik) AS INT), @yil_basi);

        INSERT INTO listens (user_id, song_id, listened_at, duration_listened_sec) VALUES (@u, @song, @zaman, @sure);

        SET @k += 1;
    END
    SET @u += 1;
END
GO

-- 1b) Dinleme süresi şarkının kendi süresini geçemez
UPDATE l
SET l.duration_listened_sec = s.duration_sec
FROM listens l
JOIN songs s ON s.song_id = l.song_id
WHERE l.duration_listened_sec > s.duration_sec;
GO

-- 2) SKIPS
INSERT INTO skips (listen_id, user_id, song_id, skipped_at, skipped_at_sec)
SELECT l.listen_id, l.user_id, l.song_id, DATEADD(SECOND, l.duration_listened_sec, l.listened_at), l.duration_listened_sec
FROM listens l
WHERE l.duration_listened_sec < 30
  AND NOT EXISTS (SELECT 1 FROM skips s WHERE s.listen_id = l.listen_id);
GO

-- 3) LIKES
INSERT INTO likes (user_id, song_id, liked_at)
SELECT user_id, song_id, son_dinleme
FROM (
    SELECT l.user_id, l.song_id, MAX(l.listened_at) AS son_dinleme, ROW_NUMBER() OVER (ORDER BY l.user_id, l.song_id) AS sira
    FROM listens l
    JOIN songs s ON s.song_id = l.song_id
    WHERE l.duration_listened_sec >= 30 AND s.genre_id = ((l.user_id - 1) % 8) + 1
    GROUP BY l.user_id, l.song_id
) t
WHERE sira % 2 = 0;
GO

-- 4) RATINGS
INSERT INTO ratings (user_id, song_id, rating, rated_at)
SELECT l.user_id, l.song_id,
       CASE WHEN s.genre_id = ((l.user_id - 1) % 8) + 1 THEN 4 + ABS(CHECKSUM(l.user_id, l.song_id, 3)) % 2 ELSE 1 + ABS(CHECKSUM(l.user_id, l.song_id, 3)) % 3 END,
       MAX(l.listened_at)
FROM listens l
JOIN songs s ON s.song_id = l.song_id
GROUP BY l.user_id, l.song_id, s.genre_id
HAVING ABS(CHECKSUM(l.user_id, l.song_id, 2)) % 10 < 3;
GO
