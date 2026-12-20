-- test_procedure.sql  |  yearly_wrapped Saklı Yordam Testleri (Kişi A - Şeyma)
-- Bağımlılık: 01–05 arası dosyalar çalıştırılmış olmalıdır.

USE muzik_db;
GO

-- TEST SENARYOSU 1: Dinleme verisi olan aktif bir kullanıcı (Örn: Kullanıcı 1, Yıl: 2026)
-- Beklenen: 5 ayrı sonuç kümesi (Top 5 şarkı, Top 5 sanatçı, Favori tür, Toplam dakika, En aktif ay)
PRINT '--- TEST 1: Kullanici 1 - 2026 Yili Ozeti ---';
EXEC yearly_wrapped @user_id = 1, @year = 2026;
GO

-- TEST SENARYOSU 2: Dinleme verisi olmayan bir yıl (Örn: Kullanıcı 1, Yıl: 2020)
-- Beklenen: İlk 3 ve 5. sonuç boş döner, 4. sonuçta toplam_dakika = 0.0, toplam_dinleme = 0 görünür.
PRINT '--- TEST 2: Kullanici 1 - 2020 Yili Ozeti (Veri Yok) ---';
EXEC yearly_wrapped @user_id = 1, @year = 2020;
GO
