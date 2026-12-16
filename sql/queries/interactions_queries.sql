USE muzik_db;
GO

-- 1) Kullanıcı başına atlama oranı (en çok atlayan 10 kullanıcı)
SELECT TOP 10
       l.user_id,
       COUNT(*)           AS dinleme_sayisi,
       COUNT(sk.skip_id)  AS atlama_sayisi,
       CAST(100.0 * COUNT(sk.skip_id) / COUNT(*) AS DECIMAL(5,2)) AS atlama_orani_yuzde
FROM listens l
LEFT JOIN skips sk ON sk.listen_id = l.listen_id
GROUP BY l.user_id
ORDER BY atlama_orani_yuzde DESC, l.user_id;

-- 2) Türe göre ortalama puan
SELECT s.genre_id,
       COUNT(*) AS puan_sayisi,
       CAST(AVG(CAST(r.rating AS FLOAT)) AS DECIMAL(3,2)) AS ortalama_puan
FROM ratings r
JOIN songs s ON s.song_id = r.song_id
GROUP BY s.genre_id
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
GO