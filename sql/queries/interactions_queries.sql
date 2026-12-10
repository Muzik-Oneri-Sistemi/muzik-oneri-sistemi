--  En çok dinlenen şarkılar
SELECT TOP 10
       s.song_id,
       s.title,
       COUNT(l.listen_id) AS dinlenme_sayisi
FROM songs s
JOIN listens l ON l.song_id = s.song_id
GROUP BY s.song_id, s.title
ORDER BY dinlenme_sayisi DESC;

-- EN ÇOK BEĞENİLEN ŞARKILAR
SELECT TOP 10
       s.song_id,
       s.title,
       COUNT(*) AS begeni_sayisi
FROM songs s
JOIN likes k ON k.song_id = s.song_id
GROUP BY s.song_id, s.title
ORDER BY begeni_sayisi DESC;


--EN ÇOK DİNLENEN ŞARKILAR
SELECT TOP 10
       s.song_id,
       s.title,
       COUNT(l.listen_id) AS dinlenme_sayisi
FROM songs s
JOIN listens l ON l.song_id = s.song_id
GROUP BY s.song_id, s.title
ORDER BY dinlenme_sayisi DESC;

--KULLANICI GEÇMİŞİ
SELECT l.listened_at,
       s.title,
       l.duration_listened_sec
FROM listens l
JOIN songs s ON s.song_id = l.song_id
WHERE l.user_id = 2
ORDER BY l.listened_at DESC;
