-- catalog_queries.sql  |  Katalog ve Çalma Listesi Modülü (Kişi B)  |  SQL Server (T-SQL)
-- Bağımlılık: 01–05 arası dosyalar çalıştırılmış olmalıdır.

USE muzik_db;
GO

-- 1. Kullanıcı başına herkese açık çalma listesi sayısı (en az bir listesi olan kullanıcılar)
SELECT u.user_id,
       u.username,
       SUM(CASE WHEN p.is_public = 1 THEN 1 ELSE 0 END) AS acik_liste_sayisi,
       COUNT(p.playlist_id)                             AS toplam_liste_sayisi
FROM users u
JOIN playlists p ON p.owner_id = u.user_id
GROUP BY u.user_id, u.username
ORDER BY acik_liste_sayisi DESC, u.user_id;

-- 2. Tür başına şarkı sayısı ve ortalama süre
SELECT g.name                                  AS tur,
       COUNT(s.song_id)                        AS sarki_sayisi,
       AVG(s.duration_sec)                     AS ortalama_sure_sn,
       CAST(AVG(s.duration_sec) / 60.0 AS DECIMAL(4,1)) AS ortalama_sure_dk
FROM genres g
LEFT JOIN songs s ON s.genre_id = g.genre_id
GROUP BY g.genre_id, g.name
ORDER BY g.genre_id;

-- 3. En uzun 10 şarkı
SELECT TOP 10
       s.title        AS sarki,
       ar.name        AS sanatci,
       g.name         AS tur,
       s.duration_sec AS sure_sn
FROM songs s
JOIN albums  al ON al.album_id  = s.album_id
JOIN artists ar ON ar.artist_id = al.artist_id
JOIN genres  g  ON g.genre_id   = s.genre_id
ORDER BY s.duration_sec DESC;

-- 4. Sanatçı başına albüm ve şarkı sayısı
SELECT ar.name                     AS sanatci,
       ar.country                  AS ulke,
       COUNT(DISTINCT al.album_id) AS album_sayisi,
       COUNT(s.song_id)            AS sarki_sayisi
FROM artists ar
JOIN albums al     ON al.artist_id = ar.artist_id
LEFT JOIN songs s  ON s.album_id   = al.album_id
GROUP BY ar.artist_id, ar.name, ar.country
ORDER BY sarki_sayisi DESC, ar.name;

-- 5. Çalma listelerinin özeti: sahibi, şarkı sayısı ve toplam süre
SELECT p.playlist_id,
       p.name                                         AS liste,
       u.username                                     AS sahibi,
       CASE WHEN p.is_public = 1 THEN N'Açık' ELSE N'Gizli' END AS gorunurluk,
       COUNT(ps.song_id)                              AS sarki_sayisi,
       CAST(ISNULL(SUM(s.duration_sec), 0) / 60.0 AS DECIMAL(5,1)) AS toplam_sure_dk
FROM playlists p
JOIN users u                ON u.user_id      = p.owner_id
LEFT JOIN playlist_songs ps ON ps.playlist_id = p.playlist_id
LEFT JOIN songs s           ON s.song_id      = ps.song_id
GROUP BY p.playlist_id, p.name, u.username, p.is_public
ORDER BY p.playlist_id;

-- 6. En çok çalma listesine eklenen şarkılar
SELECT TOP 10
       s.title                     AS sarki,
       ar.name                     AS sanatci,
       COUNT(ps.playlist_id)       AS liste_sayisi
FROM playlist_songs ps
JOIN songs   s  ON s.song_id    = ps.song_id
JOIN albums  al ON al.album_id  = s.album_id
JOIN artists ar ON ar.artist_id = al.artist_id
GROUP BY s.song_id, s.title, ar.name
ORDER BY liste_sayisi DESC, s.title;

-- 7. Türlere göre hiçbir çalma listesinde yer almayan şarkı sayısı
SELECT g.name           AS tur,
       COUNT(s.song_id) AS listede_olmayan_sarki
FROM genres g
JOIN songs s ON s.genre_id = g.genre_id
WHERE NOT EXISTS (SELECT 1 FROM playlist_songs ps WHERE ps.song_id = s.song_id)
GROUP BY g.genre_id, g.name
ORDER BY g.genre_id;

-- 8. Ortalama süreden uzun şarkılar (alt sorgu)
SELECT s.title        AS sarki,
       g.name         AS tur,
       s.duration_sec AS sure_sn
FROM songs s
JOIN genres g ON g.genre_id = s.genre_id
WHERE s.duration_sec > (SELECT AVG(duration_sec) FROM songs)
ORDER BY s.duration_sec DESC;

-- 9. Albümlerin on yıllara göre dağılımı (yılı bilinmeyenler ayrı gösterilir)
SELECT CASE WHEN release_year IS NULL THEN N'Bilinmiyor'
            ELSE CONCAT((release_year / 10) * 10, N'–', (release_year / 10) * 10 + 9) END AS donem,
       COUNT(*) AS album_sayisi
FROM albums
GROUP BY CASE WHEN release_year IS NULL THEN N'Bilinmiyor'
              ELSE CONCAT((release_year / 10) * 10, N'–', (release_year / 10) * 10 + 9) END
ORDER BY donem;

-- 10. Türlerin dinlenme sayısı ve dinlenen farklı şarkı sayısı
SELECT g.name                    AS tur,
       COUNT(l.listen_id)        AS dinlenme_sayisi,
       COUNT(DISTINCT l.song_id) AS dinlenen_farkli_sarki
FROM genres g
JOIN songs s        ON s.genre_id = g.genre_id
LEFT JOIN listens l ON l.song_id  = s.song_id
GROUP BY g.genre_id, g.name
ORDER BY dinlenme_sayisi DESC;
