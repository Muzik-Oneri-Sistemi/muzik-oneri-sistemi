USE muzik_db;
GO

-- 1) Kullanıcı başına atlama oranı (en çok atlayan 10 kullanıcı)
SELECT TOP 10
       u.user_id,
       u.username,
       COUNT(*)          AS dinleme_sayisi,
       COUNT(sk.skip_id) AS atlama_sayisi,
       CAST(100.0 * COUNT(sk.skip_id) / COUNT(*) AS DECIMAL(5,2)) AS atlama_orani_yuzde
FROM listens l
JOIN users u ON u.user_id = l.user_id
LEFT JOIN skips sk ON sk.listen_id = l.listen_id
GROUP BY u.user_id, u.username
ORDER BY atlama_orani_yuzde DESC, u.user_id;

-- 2) Türe göre ortalama puan (tür adıyla)
SELECT g.name AS tur_adi,
       COUNT(*) AS puan_sayisi,
       CAST(AVG(CAST(r.rating AS FLOAT)) AS DECIMAL(3,2)) AS ortalama_puan
FROM ratings r
JOIN songs s  ON s.song_id  = r.song_id
JOIN genres g ON g.genre_id = s.genre_id
GROUP BY g.genre_id, g.name
ORDER BY ortalama_puan DESC;

-- 3) En çok beğenilen 10 şarkı
SELECT TOP 10
       s.song_id,
       s.title,
       COUNT(*) AS begeni_sayisi
FROM likes li
JOIN songs s ON s.song_id = li.song_id
GROUP BY s.song_id, s.title
ORDER BY begeni_sayisi DESC, s.song_id;

-- 4) Kullanıcı 1'in sonuna kadar dinleyip hiç puanlamadığı şarkılar
SELECT DISTINCT s.song_id, s.title
FROM listens l
JOIN songs s ON s.song_id = l.song_id
WHERE l.user_id = 1
  AND l.duration_listened_sec >= 30
  AND NOT EXISTS (SELECT 1 FROM ratings r
                  WHERE r.user_id = l.user_id AND r.song_id = l.song_id)
ORDER BY s.song_id;

-- 5) Son 14 günde en aktif 5 kullanıcı
SELECT TOP 5
       user_id,
       COUNT(*)                   AS dinleme_sayisi,
       SUM(duration_listened_sec) AS toplam_sure_sn
FROM listens
WHERE listened_at >= DATEADD(DAY, -14, SYSDATETIME())
GROUP BY user_id
ORDER BY dinleme_sayisi DESC, user_id;

-- 6) Her kullanıcının en çok dinlediği tür (ilk 10 kullanıcı)
WITH tur_say AS (
    SELECT l.user_id,
           g.name AS tur_adi,
           COUNT(*) AS dinleme_sayisi,
           ROW_NUMBER() OVER (PARTITION BY l.user_id ORDER BY COUNT(*) DESC, g.genre_id) AS sira
    FROM listens l
    JOIN songs s  ON s.song_id  = l.song_id
    JOIN genres g ON g.genre_id = s.genre_id
    GROUP BY l.user_id, g.genre_id, g.name
)
SELECT TOP 10 user_id, tur_adi, dinleme_sayisi
FROM tur_say
WHERE sira = 1
ORDER BY user_id;

-- 7) En çok atlanan 10 şarkı
SELECT TOP 10
       s.song_id,
       s.title,
       COUNT(*) AS atlama_sayisi,
       CAST(AVG(CAST(sk.skipped_at_sec AS FLOAT)) AS DECIMAL(5,1)) AS ortalama_atlama_sn
FROM skips sk
JOIN songs s ON s.song_id = sk.song_id
GROUP BY s.song_id, s.title
ORDER BY atlama_sayisi DESC, s.song_id;

-- 8) En az 3 puan almış şarkılar arasında ortalaması en yüksek 10 şarkı
SELECT TOP 10
       s.song_id,
       s.title,
       COUNT(*) AS puan_sayisi,
       CAST(AVG(CAST(r.rating AS FLOAT)) AS DECIMAL(3,2)) AS ortalama_puan
FROM ratings r
JOIN songs s ON s.song_id = r.song_id
GROUP BY s.song_id, s.title
HAVING COUNT(*) >= 3
ORDER BY ortalama_puan DESC, puan_sayisi DESC, s.song_id;

-- 9) 2026 yılında aylara göre dinleme sayısı
SELECT MONTH(listened_at) AS ay,
       COUNT(*)           AS dinleme_sayisi
FROM listens
WHERE YEAR(listened_at) = 2026
GROUP BY MONTH(listened_at)
ORDER BY ay;
GO
