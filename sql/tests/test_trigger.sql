USE muzik_db;

-- TEST: trg_auto_skip (30 saniyeden kısa dinleme otomatik atlama kaydı oluşturur)

DECLARE @once INT = (SELECT ISNULL(MAX(listen_id), 0) FROM listens);
DECLARE @atlama_once INT = (SELECT COUNT(*) FROM skips);
DECLARE @sarki INT = (SELECT TOP 1 song_id FROM songs WHERE duration_sec >= 200 ORDER BY song_id);

-- 4 deneme dinlemesi ekle: 10 sn, 29 sn, 30 sn, 200 sn
INSERT INTO listens (user_id, song_id, duration_listened_sec)
VALUES (1, @sarki, 10), (1, @sarki, 29), (1, @sarki, 30), (1, @sarki, 200);

-- Sonuç tablosu
SELECT l.listen_id,
       l.duration_listened_sec AS dinleme_sn,
       CASE WHEN l.duration_listened_sec < 30 THEN N'Atlama olmalı' ELSE N'Atlama olmamalı' END AS beklenen,
       CASE WHEN sk.skip_id IS NOT NULL THEN N'Atlama oluştu' ELSE N'Atlama yok' END AS gerceklesen,
       CASE WHEN (l.duration_listened_sec < 30 AND sk.skip_id IS NOT NULL)
              OR (l.duration_listened_sec >= 30 AND sk.skip_id IS NULL)
            THEN N'GEÇTİ' ELSE N'KALDI' END AS sonuc
FROM listens l
LEFT JOIN skips sk ON sk.listen_id = l.listen_id
WHERE l.listen_id > @once
ORDER BY l.listen_id;

-- Temizlik: deneme satırlarını sil (atlama kayıtları CASCADE ile kendiliğinden silinir)
DELETE FROM listens WHERE listen_id > @once;

-- Temizlik kontrolü: atlama sayısı eski hâline dönmeli
SELECT @atlama_once AS atlama_once, (SELECT COUNT(*) FROM skips) AS atlama_sonra;