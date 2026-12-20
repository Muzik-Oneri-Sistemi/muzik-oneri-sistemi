-- test_transaction.sql  |  create_playlist_with_songs transaction testleri (Kişi B)
-- Bağımlılık: 01–05 arası dosyalar çalıştırılmış olmalıdır.
-- Rapor: 10.3 Başarılı senaryo testi · 10.4 Hata senaryosu ve ROLLBACK testi

USE muzik_db;
GO
SET NOCOUNT ON;

-- Önceki çalıştırmadan kalan test listesi varsa silinir (dosya tekrar çalıştırılabilsin diye)
DELETE FROM playlists WHERE name = N'Transaction Test Listesi';
GO

-- TEST SENARYOSU 1 (10.3): Geçerli şarkılarla liste oluşturma → COMMIT
-- Beklenen: liste sayısı 1 artar; liste 3 şarkıyla, 1-2-3 sırasıyla oluşur.
PRINT '--- TEST 1: Basarili senaryo (COMMIT) ---';
DECLARE @liste_once INT = (SELECT COUNT(*) FROM playlists);

EXEC create_playlist_with_songs @owner_id = 5, @name = N'Transaction Test Listesi', @song_ids = N'1,11,31';

SELECT @liste_once                      AS liste_sayisi_once,
       (SELECT COUNT(*) FROM playlists) AS liste_sayisi_sonra;

SELECT p.playlist_id, p.name AS liste, ps.position AS sira, s.title AS sarki
FROM playlists p
JOIN playlist_songs ps ON ps.playlist_id = p.playlist_id
JOIN songs s           ON s.song_id      = ps.song_id
WHERE p.name = N'Transaction Test Listesi'
ORDER BY ps.position;
GO

-- TEST SENARYOSU 2 (10.4): Var olmayan şarkı (999) → yabancı anahtar hatası → ROLLBACK
-- Beklenen: hata mesajı döner; liste ve liste-şarkı sayıları değişmez; açık transaction kalmaz.
PRINT '--- TEST 2: Hata senaryosu - olmayan sarki (ROLLBACK) ---';
DECLARE @liste_once INT = (SELECT COUNT(*) FROM playlists),
        @satir_once INT = (SELECT COUNT(*) FROM playlist_songs);

BEGIN TRY
    EXEC create_playlist_with_songs @owner_id = 5, @name = N'Hatalı Liste', @song_ids = N'1,999';
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS hata_no, ERROR_MESSAGE() AS hata_mesaji;
END CATCH;

SELECT @liste_once                                                AS liste_sayisi_once,
       (SELECT COUNT(*) FROM playlists)                           AS liste_sayisi_sonra,
       @satir_once                                                AS liste_sarki_once,
       (SELECT COUNT(*) FROM playlist_songs)                      AS liste_sarki_sonra,
       (SELECT COUNT(*) FROM playlists WHERE name = N'Hatalı Liste') AS hatali_liste_sayisi,
       @@TRANCOUNT                                                AS acik_transaction;
GO

-- TEST SENARYOSU 3 (10.4): Aynı şarkı iki kez → birincil anahtar hatası → ROLLBACK
-- Beklenen: ilk şarkı eklenmiş olsa bile geri alınır; liste oluşmaz.
PRINT '--- TEST 3: Hata senaryosu - ayni sarki iki kez (ROLLBACK) ---';
DECLARE @liste_once INT = (SELECT COUNT(*) FROM playlists);

BEGIN TRY
    EXEC create_playlist_with_songs @owner_id = 5, @name = N'Tekrarlı Liste', @song_ids = N'2,2';
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS hata_no, ERROR_MESSAGE() AS hata_mesaji;
END CATCH;

SELECT @liste_once                                                   AS liste_sayisi_once,
       (SELECT COUNT(*) FROM playlists)                              AS liste_sayisi_sonra,
       (SELECT COUNT(*) FROM playlists WHERE name = N'Tekrarlı Liste') AS tekrarli_liste_sayisi,
       @@TRANCOUNT                                                   AS acik_transaction;
GO

-- TEMİZLİK: Test 1'de oluşturulan liste silinir (şarkı kayıtları ON DELETE CASCADE ile silinir)
DELETE FROM playlists WHERE name = N'Transaction Test Listesi';
GO
