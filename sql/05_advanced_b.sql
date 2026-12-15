-- 05_advanced_b.sql  |  Katalog ve Çalma Listesi Modülü (Kişi B)  |  SQL Server (T-SQL)
-- Bağımlılık: 01_users.sql, 02_catalog.sql ve 03_interactions.sql bu dosyadan önce çalıştırılmalıdır.

USE muzik_db;
GO

-- =========================================================
-- 1. PROCEDURE: add_song_to_playlist
--    Şarkıyı çalma listesinin sonuna ekler (position = mevcut en büyük + 1).
-- =========================================================

CREATE OR ALTER PROCEDURE add_song_to_playlist
    @playlist_id INT,
    @song_id     INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM playlists WHERE playlist_id = @playlist_id)
        THROW 50101, N'Çalma listesi bulunamadı.', 1;

    IF NOT EXISTS (SELECT 1 FROM songs WHERE song_id = @song_id)
        THROW 50102, N'Şarkı bulunamadı.', 1;

    IF EXISTS (SELECT 1 FROM playlist_songs WHERE playlist_id = @playlist_id AND song_id = @song_id)
        THROW 50103, N'Bu şarkı listede zaten var.', 1;

    INSERT INTO playlist_songs (playlist_id, song_id, position)
    SELECT @playlist_id, @song_id, ISNULL(MAX(position), 0) + 1
    FROM playlist_songs
    WHERE playlist_id = @playlist_id;
END;
GO

-- =========================================================
-- 2. TRANSACTION: create_playlist_with_songs
--    Çalma listesini şarkılarıyla birlikte tek işlemde oluşturur.
--    @song_ids: virgülle ayrılmış şarkı numaraları (ör. N'1,11,31').
--    Herhangi bir adım başarısız olursa hiçbir değişiklik kalıcı olmaz.
-- =========================================================

CREATE OR ALTER PROCEDURE create_playlist_with_songs
    @owner_id INT,
    @name     NVARCHAR(100),
    @song_ids NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;

    IF NULLIF(LTRIM(RTRIM(@song_ids)), N'') IS NULL
        THROW 50201, N'Şarkı listesi boş olamaz.', 1;

    DECLARE @playlist_id INT;

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO playlists (owner_id, name)
        VALUES (@owner_id, @name);

        SET @playlist_id = SCOPE_IDENTITY();

        INSERT INTO playlist_songs (playlist_id, song_id, position)
        SELECT @playlist_id,
               TRY_CAST(LTRIM(RTRIM(value)) AS INT),
               ROW_NUMBER() OVER (ORDER BY ordinal)
        FROM STRING_SPLIT(@song_ids, N',', 1);

        COMMIT TRANSACTION;

        SELECT @playlist_id AS playlist_id;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        DECLARE @mesaj NVARCHAR(2048) = N'Liste oluşturulamadı; hiçbir değişiklik kaydedilmedi. Sebep: ' + ERROR_MESSAGE();
        THROW 50202, @mesaj, 1;
    END CATCH;
END;
GO

-- =========================================================
-- 3. INDEX: idx_songs_title
--    Şarkı adına göre aramayı hızlandırır.
-- =========================================================

DROP INDEX IF EXISTS idx_songs_title ON songs;
CREATE NONCLUSTERED INDEX idx_songs_title ON songs (title);
GO

-- =========================================================
-- 4. ÖNERİ FONKSİYONU: rec_content (içerik tabanlı öneri)
--    Kullanıcının dinlediği türlerden, henüz dinlemediği şarkıları önerir.
--    tercih     : türün kullanıcının dinlemeleri içindeki payı (0–1)
--    populerlik : şarkının kendi türündeki dinlenme oranı (0–1)
--    score      = tercih × (0,7 + 0,3 × populerlik)
--    30 saniyeden kısa dinlemeler (atlamalar) tercih hesabına katılmaz.
-- =========================================================

CREATE OR ALTER FUNCTION rec_content (@user_id INT)
RETURNS TABLE
AS
RETURN
WITH kullanici_dinlemeleri AS (
    SELECT s.genre_id
    FROM listens l
    JOIN songs s ON s.song_id = l.song_id
    WHERE l.user_id = @user_id
      AND l.duration_listened_sec >= 30
),
tur_tercihi AS (
    SELECT genre_id,
           CAST(COUNT(*) AS DECIMAL(9,4)) / (SELECT COUNT(*) FROM kullanici_dinlemeleri) AS tercih
    FROM kullanici_dinlemeleri
    GROUP BY genre_id
),
sarki_dinlenme AS (
    SELECT s.song_id, s.genre_id, COUNT(l.listen_id) AS dinlenme
    FROM songs s
    LEFT JOIN listens l ON l.song_id = s.song_id AND l.duration_listened_sec >= 30
    GROUP BY s.song_id, s.genre_id
),
sarki_populerligi AS (
    SELECT song_id, genre_id,
           CAST(dinlenme AS DECIMAL(9,4)) / NULLIF(MAX(dinlenme) OVER (PARTITION BY genre_id), 0) AS populerlik
    FROM sarki_dinlenme
)
SELECT TOP 20
       p.song_id,
       CAST(t.tercih * (0.7 + 0.3 * ISNULL(p.populerlik, 0)) AS DECIMAL(5,4)) AS score,
       CAST(N'icerik' AS NVARCHAR(20)) AS source
FROM sarki_populerligi p
JOIN tur_tercihi t ON t.genre_id = p.genre_id
WHERE NOT EXISTS (SELECT 1 FROM listens l WHERE l.user_id = @user_id AND l.song_id = p.song_id)
ORDER BY score DESC, p.song_id;
GO
