-- 02_catalog.sql  |  Katalog ve Çalma Listesi Modülü (Kişi B)  |  SQL Server (T-SQL)
-- Bağımlılık: 01_users.sql bu dosyadan önce çalıştırılmalıdır.
--
-- Katalog: 8 tür, 120 şarkı (her türden 15).
-- Şarkı numaraları (song_id) türlere göre bloklar halindedir:
--    1–10 Pop        11–20 Rock      21–30 Rap        31–40 Arabesk
--   41–50 Elektronik 51–60 Jazz      61–75 Klasik
--   76–80 Pop        81–85 Rock      86–90 Rap        91–95 Arabesk
--   96–100 Elektronik 101–105 Jazz   106–120 Türk Halk Müziği
-- 1–60 aralığı 03_interactions.sql verisiyle uyumludur; değiştirilmemelidir.

USE muzik_db;
GO

-- =========================================================
-- 1. TABLOLAR
-- =========================================================

CREATE TABLE genres (
    genre_id INT IDENTITY(1,1) PRIMARY KEY,
    name     NVARCHAR(100) NOT NULL UNIQUE
);

-- debut_year: 1600–2100 aralığı (klasik besteciler dahil); bilinmeyen değerler NULL.
CREATE TABLE artists (
    artist_id  INT IDENTITY(1,1) PRIMARY KEY,
    name       NVARCHAR(100) NOT NULL,
    country    NVARCHAR(50),
    debut_year INT CHECK (debut_year BETWEEN 1600 AND 2100)
);

-- Single çıkışlar albüm olarak tutulur (albüm adı = şarkı adı).
CREATE TABLE albums (
    album_id     INT IDENTITY(1,1) PRIMARY KEY,
    artist_id    INT NOT NULL,
    title        NVARCHAR(150) NOT NULL,
    release_year INT CHECK (release_year BETWEEN 1900 AND 2100),
    FOREIGN KEY (artist_id) REFERENCES artists(artist_id) ON DELETE NO ACTION
);

CREATE TABLE songs (
    song_id      INT IDENTITY(1,1) PRIMARY KEY,
    album_id     INT NOT NULL,
    genre_id     INT NOT NULL,
    title        NVARCHAR(150) NOT NULL,
    duration_sec INT NOT NULL CHECK (duration_sec > 0),
    FOREIGN KEY (album_id) REFERENCES albums(album_id) ON DELETE NO ACTION,
    FOREIGN KEY (genre_id) REFERENCES genres(genre_id) ON DELETE NO ACTION
);

CREATE TABLE playlists (
    playlist_id INT IDENTITY(1,1) PRIMARY KEY,
    owner_id    INT NOT NULL,
    name        NVARCHAR(100) NOT NULL,
    is_public   BIT NOT NULL DEFAULT 1,
    created_at  DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    FOREIGN KEY (owner_id) REFERENCES users(user_id) ON DELETE CASCADE
);

CREATE TABLE playlist_songs (
    playlist_id INT NOT NULL,
    song_id     INT NOT NULL,
    added_at    DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    position    INT NOT NULL CHECK (position > 0),
    PRIMARY KEY (playlist_id, song_id),
    FOREIGN KEY (playlist_id) REFERENCES playlists(playlist_id) ON DELETE CASCADE,
    FOREIGN KEY (song_id)     REFERENCES songs(song_id)         ON DELETE CASCADE
);
GO

-- =========================================================
-- 2. VERİ (süreler ve bazı yıllar yaklaşıktır)
-- =========================================================

-- Tür numaraları sabittir; yeni türler sona eklenir.
INSERT INTO genres (name) VALUES
    (N'Pop'),               -- 1
    (N'Rock'),              -- 2
    (N'Rap'),               -- 3
    (N'Arabesk'),           -- 4
    (N'Elektronik'),        -- 5
    (N'Jazz'),              -- 6
    (N'Klasik'),            -- 7
    (N'Türk Halk Müziği');  -- 8

INSERT INTO artists (name, country, debut_year) VALUES
    -- Pop
    (N'Tarkan',              N'Türkiye',  1992),
    (N'Sezen Aksu',          N'Türkiye',  1975),
    (N'Bengü',               N'Türkiye',  NULL),
    (N'Fettah Can',          N'Türkiye',  NULL),
    (N'Sertab Erener',       N'Türkiye',  1992),
    (N'Hadise',              N'Belçika',  2005),
    (N'Semicenk',            N'Türkiye',  NULL),
    (N'Emre Fel',            N'Türkiye',  NULL),
    (N'Kenan Doğulu',        N'Türkiye',  1993),
    (N'Hande Yener',         N'Türkiye',  2000),
    (N'Mustafa Sandal',      N'Türkiye',  1994),
    -- Rock
    (N'mor ve ötesi',        N'Türkiye',  1995),
    (N'Duman',               N'Türkiye',  1999),
    (N'maNga',               N'Türkiye',  2004),
    (N'Teoman',              N'Türkiye',  1996),
    (N'Barış Manço',         N'Türkiye',  NULL),
    (N'Cem Karaca',          N'Türkiye',  NULL),
    (N'Erkin Koray',         N'Türkiye',  NULL),
    (N'Gripin',              N'Türkiye',  2004),
    (N'Pinhani',             N'Türkiye',  2004),
    (N'Athena',              N'Türkiye',  NULL),
    -- Rap
    (N'Ceza',                N'Türkiye',  NULL),
    (N'Sagopa Kajmer',       N'Türkiye',  NULL),
    (N'Ben Fero',            N'Türkiye',  NULL),
    (N'Norm Ender',          N'Türkiye',  NULL),
    (N'Şanışer',             N'Türkiye',  NULL),
    (N'Hira-i Zerdüş',       N'Türkiye',  NULL),
    (N'Sefo',                N'Türkiye',  NULL),
    (N'Gazapizm',            N'Türkiye',  NULL),
    -- Arabesk
    (N'Müslüm Gürses',       N'Türkiye',  NULL),
    (N'Ferdi Tayfur',        N'Türkiye',  NULL),
    (N'Orhan Gencebay',      N'Türkiye',  NULL),
    (N'İbrahim Tatlıses',    N'Türkiye',  NULL),
    (N'Muazzez Ersoy',       N'Türkiye',  NULL),
    (N'Azer Bülbül',         N'Türkiye',  NULL),
    -- Elektronik
    (N'Daft Punk',           N'Fransa',   NULL),
    (N'Avicii',              N'İsveç',    NULL),
    (N'Calvin Harris',       N'İskoçya',  2007),
    (N'David Guetta',        N'Fransa',   2002),
    (N'Mahmut Orhan',        N'Türkiye',  NULL),
    (N'Swedish House Mafia', N'İsveç',    2010),
    (N'Martin Garrix',       N'Hollanda', 2013),
    (N'Kygo',                N'Norveç',   NULL),
    (N'Burak Yeter',         N'Türkiye',  NULL),
    -- Jazz
    (N'Miles Davis',         N'ABD',      NULL),
    (N'John Coltrane',       N'ABD',      NULL),
    (N'Dave Brubeck',        N'ABD',      NULL),
    (N'Norah Jones',         N'ABD',      2002),
    (N'Louis Armstrong',     N'ABD',      NULL),
    (N'Chet Baker',          N'ABD',      NULL),
    (N'Bill Evans',          N'ABD',      NULL),
    (N'Thelonious Monk',     N'ABD',      NULL),
    (N'Herbie Hancock',      N'ABD',      NULL),
    (N'Duke Ellington',      N'ABD',      NULL),
    -- Klasik (debut_year: ilk eser yılı, yaklaşık)
    (N'Beethoven',           N'Almanya',  1782),
    (N'Mozart',              N'Avusturya',1761),
    (N'Vivaldi',             N'İtalya',   1703),
    (N'Bach',                N'Almanya',  1703),
    (N'Chopin',              N'Polonya',  1817),
    (N'Çaykovski',           N'Rusya',    1865),
    (N'Debussy',             N'Fransa',   1884),
    (N'Satie',               N'Fransa',   1887),
    (N'Fazıl Say',           N'Türkiye',  NULL),
    -- Türk Halk Müziği
    (N'Kazım Koyuncu',       N'Türkiye',  NULL),
    (N'Volkan Konak',        N'Türkiye',  NULL),
    (N'Şevval Sam',          N'Türkiye',  NULL),
    (N'Resul Dindar',        N'Türkiye',  NULL),
    (N'Koliva',              N'Türkiye',  NULL),
    (N'Selçuk Balcı',        N'Türkiye',  NULL),
    (N'Hülya Polat',         N'Türkiye',  NULL);
GO

-- artist_id, sanatçı adı üzerinden eşleştirilir; bilinmeyen yıllar NULL.
INSERT INTO albums (artist_id, title, release_year)
SELECT ar.artist_id, v.baslik, v.yil
FROM (VALUES
    -- Pop
    (N'Tarkan',              N'Karma',                       2001),
    (N'Tarkan',              N'Ölürüm Sana',                 1997),
    (N'Tarkan',              N'Biz Çocukken',                NULL),
    (N'Sezen Aksu',          N'Firuze',                      1982),
    (N'Bengü',               N'Saat 03.00',                  NULL),
    (N'Fettah Can',          N'Boş Bardak',                  NULL),
    (N'Sertab Erener',       N'Everyway That I Can',         2003),
    (N'Hadise',              N'Düm Tek Tek',                 2009),
    (N'Hadise',              N'Ara Beni',                    NULL),
    (N'Semicenk',            N'Küle Dönmüşsün',              NULL),
    (N'Semicenk',            N'Çıkmaz Bir Sokakta',          NULL),
    (N'Emre Fel',            N'Henüz On Yaşında',            NULL),
    (N'Kenan Doğulu',        N'Çakkıdı',                     NULL),
    (N'Hande Yener',         N'Acele Etme',                  NULL),
    (N'Mustafa Sandal',      N'Araba',                       NULL),
    -- Rock
    (N'mor ve ötesi',        N'Dünya Yalan Söylüyor',        2004),
    (N'mor ve ötesi',        N'Deli',                        2008),
    (N'Duman',               N'Belki Alışman Lazım',         2002),
    (N'Duman',               N'Senden Daha Güzel',           NULL),
    (N'Duman',               N'Köprüaltı',                   NULL),
    (N'maNga',               N'maNga',                       2004),
    (N'maNga',               N'Bir Kadın Çizeceksin',        NULL),
    (N'Teoman',              N'İstanbul''da Sonbahar',       NULL),
    (N'Barış Manço',         N'Gülpembe',                    NULL),
    (N'Cem Karaca',          N'Islak Islak',                 NULL),
    (N'Erkin Koray',         N'Cemalim',                     NULL),
    (N'Gripin',              N'Böyle Kahpedir Dünya',        NULL),
    (N'Pinhani',             N'Ne Güzel Güldün',             NULL),
    (N'Athena',              N'Holigan',                     NULL),
    -- Rap
    (N'Ceza',                N'Med Cezir',                   2002),
    (N'Ceza',                N'Rapstar',                     2004),
    (N'Ceza',                N'Yerli Plaka',                 2006),
    (N'Ceza',                N'Suspus',                      2015),
    (N'Ceza',                N'Holocaust',                   NULL),
    (N'Ceza',                N'Fark Var',                    NULL),
    (N'Sagopa Kajmer',       N'Galiba',                      NULL),
    (N'Sagopa Kajmer',       N'Uzun Yollara Devam',          NULL),
    (N'Ben Fero',            N'Demet Akalın',                NULL),
    (N'Norm Ender',          N'Mekanın Sahibi',              2019),
    (N'Şanışer',             N'Susamam',                     2017),
    (N'Hira-i Zerdüş',       N'Papatya',                     NULL),
    (N'Sefo',                N'Bilmem Mi?',                  NULL),
    (N'Gazapizm',            N'Heyecanı Yok',                NULL),
    (N'Gazapizm',            N'Unutulacak Dünler',           NULL),
    -- Arabesk
    (N'Müslüm Gürses',       N'Affet',                       NULL),
    (N'Müslüm Gürses',       N'Nilüfer',                     NULL),
    (N'Müslüm Gürses',       N'Paramparça',                  NULL),
    (N'Müslüm Gürses',       N'Mutlu Ol Yeter',              NULL),
    (N'Ferdi Tayfur',        N'Bana Da Söyle',               NULL),
    (N'Ferdi Tayfur',        N'Çeşme',                       NULL),
    (N'Ferdi Tayfur',        N'Huzurum Kalmadı',             NULL),
    (N'Orhan Gencebay',      N'Batsın Bu Dünya',             NULL),
    (N'Orhan Gencebay',      N'Hatasız Kul Olmaz',           NULL),
    (N'Orhan Gencebay',      N'Bir Teselli Ver',             NULL),
    (N'İbrahim Tatlıses',    N'Mavi Mavi',                   NULL),
    (N'İbrahim Tatlıses',    N'Haydi Söyle',                 NULL),
    (N'İbrahim Tatlıses',    N'Leylim Ley',                  NULL),
    (N'Muazzez Ersoy',       N'Duydum ki Unutmuşsun',        NULL),
    (N'Azer Bülbül',         N'Duydunuz Mu',                 NULL),
    -- Elektronik
    (N'Daft Punk',           N'Homework',                    1997),
    (N'Daft Punk',           N'Discovery',                   2001),
    (N'Daft Punk',           N'Random Access Memories',      2013),
    (N'Avicii',              N'Levels',                      2011),
    (N'Avicii',              N'True',                        2013),
    (N'Calvin Harris',       N'18 Months',                   2012),
    (N'Calvin Harris',       N'Motion',                      2014),
    (N'David Guetta',        N'Nothing but the Beat',        2011),
    (N'Mahmut Orhan',        N'Feel',                        2016),
    (N'Swedish House Mafia', N'Until Now',                   2012),
    (N'Martin Garrix',       N'Animals',                     2013),
    (N'Kygo',                N'Firestone',                   2014),
    (N'Burak Yeter',         N'Tuesday',                     2016),
    -- Jazz
    (N'Miles Davis',         N'Kind of Blue',                1959),
    (N'John Coltrane',       N'Giant Steps',                 1960),
    (N'Dave Brubeck',        N'Time Out',                    1959),
    (N'Norah Jones',         N'Come Away with Me',           2002),
    (N'Louis Armstrong',     N'What a Wonderful World',      1967),
    (N'Chet Baker',          N'Chet Baker Sings',            1954),
    (N'Bill Evans',          N'Waltz for Debby',             1962),
    (N'Thelonious Monk',     N'''Round Midnight',            NULL),
    (N'Herbie Hancock',      N'Empyrean Isles',              1964),
    (N'Duke Ellington',      N'Take the A Train',            1941),
    -- Klasik (kayıt yılı belirsiz: NULL)
    (N'Beethoven',           N'Seçme Eserler',               NULL),
    (N'Mozart',              N'Seçme Eserler',               NULL),
    (N'Vivaldi',             N'Dört Mevsim',                 NULL),
    (N'Bach',                N'Seçme Eserler',               NULL),
    (N'Chopin',              N'Noktürnler',                  NULL),
    (N'Çaykovski',           N'Fındıkkıran',                 NULL),
    (N'Debussy',             N'Seçme Eserler',               NULL),
    (N'Satie',               N'Seçme Eserler',               NULL),
    (N'Fazıl Say',           N'Kara Toprak',                 NULL),
    -- Türk Halk Müziği
    (N'Kazım Koyuncu',       N'Hayde',                       NULL),
    (N'Kazım Koyuncu',       N'Ben Seni Sevduğumi',          NULL),
    (N'Kazım Koyuncu',       N'Koyverdun Gittun Beni',       NULL),
    (N'Volkan Konak',        N'Cerrahpaşa',                  NULL),
    (N'Şevval Sam',          N'Karadeniz',                   2008),
    (N'Resul Dindar',        N'En Sonum',                    NULL),
    (N'Resul Dindar',        N'Dalgalan Karadeniz',          NULL),
    (N'Koliva',              N'Yüksek Dağlara Doğru',        NULL),
    (N'Koliva',              N'Aşk Sana Benzer',             NULL),
    (N'Koliva',              N'Oy Oy Sevduğum',              NULL),
    (N'Selçuk Balcı',        N'Kapundaki Nar Midur',         NULL),
    (N'Selçuk Balcı',        N'Dağların Karı Yetmez',        NULL),
    (N'Selçuk Balcı',        N'Anlatamam Derdumi',           NULL),
    (N'Hülya Polat',         N'Kocari',                      NULL)
) AS v (sanatci, baslik, yil)
JOIN artists ar ON ar.name = v.sanatci;
GO

-- song_id değerleri blok düzenine göre açıkça atanır (IDENTITY_INSERT);
-- album_id, sanatçı ve albüm adı üzerinden eşleştirilir.
SET IDENTITY_INSERT songs ON;

INSERT INTO songs (song_id, album_id, genre_id, title, duration_sec)
SELECT v.no, al.album_id, v.tur, v.sarki, v.sure
FROM (VALUES
    -- 1 · Pop (1–10)
    (  1, N'Tarkan',              N'Karma',                  1, N'Kuzu Kuzu',               233),
    (  2, N'Sezen Aksu',          N'Firuze',                 1, N'Firuze',                  242),
    (  3, N'Tarkan',              N'Ölürüm Sana',            1, N'Şımarık',                 234),
    (  4, N'Tarkan',              N'Biz Çocukken',           1, N'Biz Çocukken',            220),
    (  5, N'Bengü',               N'Saat 03.00',             1, N'Saat 03.00',              215),
    (  6, N'Fettah Can',          N'Boş Bardak',             1, N'Boş Bardak',              230),
    (  7, N'Sertab Erener',       N'Everyway That I Can',    1, N'Everyway That I Can',     183),
    (  8, N'Hadise',              N'Düm Tek Tek',            1, N'Düm Tek Tek',             180),
    (  9, N'Hadise',              N'Ara Beni',               1, N'Ara Beni',                210),
    ( 10, N'Semicenk',            N'Küle Dönmüşsün',         1, N'Küle Dönmüşsün',          200),
    -- 2 · Rock (11–20)
    ( 11, N'mor ve ötesi',        N'Dünya Yalan Söylüyor',   2, N'Bir Derdim Var',          262),
    ( 12, N'mor ve ötesi',        N'Dünya Yalan Söylüyor',   2, N'Cambaz',                  245),
    ( 13, N'mor ve ötesi',        N'Deli',                   2, N'Deli',                    180),
    ( 14, N'Duman',               N'Belki Alışman Lazım',    2, N'Bu Akşam',                252),
    ( 15, N'Duman',               N'Senden Daha Güzel',      2, N'Senden Daha Güzel',       235),
    ( 16, N'Duman',               N'Köprüaltı',              2, N'Köprüaltı',               240),
    ( 17, N'maNga',               N'maNga',                  2, N'Cevapsız Sorular',        261),
    ( 18, N'maNga',               N'Bir Kadın Çizeceksin',   2, N'Bir Kadın Çizeceksin',    245),
    ( 19, N'Teoman',              N'İstanbul''da Sonbahar',  2, N'İstanbul''da Sonbahar',   272),
    ( 20, N'Barış Manço',         N'Gülpembe',               2, N'Gülpembe',                290),
    -- 3 · Rap (21–30)
    ( 21, N'Ceza',                N'Holocaust',              3, N'Holocaust',               280),
    ( 22, N'Ceza',                N'Med Cezir',              3, N'Med Cezir',               250),
    ( 23, N'Ceza',                N'Suspus',                 3, N'Suspus',                  230),
    ( 24, N'Ceza',                N'Rapstar',                3, N'Rapstar',                 245),
    ( 25, N'Sagopa Kajmer',       N'Galiba',                 3, N'Galiba',                  270),
    ( 26, N'Sagopa Kajmer',       N'Uzun Yollara Devam',     3, N'Uzun Yollara Devam',      300),
    ( 27, N'Ben Fero',            N'Demet Akalın',           3, N'Demet Akalın',            190),
    ( 28, N'Norm Ender',          N'Mekanın Sahibi',         3, N'Mekanın Sahibi',          200),
    ( 29, N'Şanışer',             N'Susamam',                3, N'Susamam',                 871),
    ( 30, N'Hira-i Zerdüş',       N'Papatya',                3, N'Papatya',                 210),
    -- 4 · Arabesk (31–40)
    ( 31, N'Müslüm Gürses',       N'Affet',                  4, N'Affet',                   290),
    ( 32, N'Müslüm Gürses',       N'Nilüfer',                4, N'Nilüfer',                 260),
    ( 33, N'Müslüm Gürses',       N'Paramparça',             4, N'Paramparça',              300),
    ( 34, N'Ferdi Tayfur',        N'Bana Da Söyle',          4, N'Bana Da Söyle',           280),
    ( 35, N'Ferdi Tayfur',        N'Çeşme',                  4, N'Çeşme',                   270),
    ( 36, N'Ferdi Tayfur',        N'Huzurum Kalmadı',        4, N'Huzurum Kalmadı',         300),
    ( 37, N'Orhan Gencebay',      N'Batsın Bu Dünya',        4, N'Batsın Bu Dünya',         330),
    ( 38, N'Orhan Gencebay',      N'Hatasız Kul Olmaz',      4, N'Hatasız Kul Olmaz',       300),
    ( 39, N'İbrahim Tatlıses',    N'Mavi Mavi',              4, N'Mavi Mavi',               250),
    ( 40, N'Muazzez Ersoy',       N'Duydum ki Unutmuşsun',   4, N'Duydum ki Unutmuşsun',    240),
    -- 5 · Elektronik (41–50)
    ( 41, N'Daft Punk',           N'Discovery',              5, N'One More Time',           320),
    ( 42, N'Daft Punk',           N'Homework',               5, N'Around the World',        429),
    ( 43, N'Daft Punk',           N'Random Access Memories', 5, N'Get Lucky',               369),
    ( 44, N'Avicii',              N'Levels',                 5, N'Levels',                  200),
    ( 45, N'Avicii',              N'True',                   5, N'Wake Me Up',              247),
    ( 46, N'Avicii',              N'True',                   5, N'Hey Brother',             255),
    ( 47, N'Calvin Harris',       N'Motion',                 5, N'Summer',                  222),
    ( 48, N'Calvin Harris',       N'18 Months',              5, N'Feel So Close',           206),
    ( 49, N'David Guetta',        N'Nothing but the Beat',   5, N'Titanium',                245),
    ( 50, N'Mahmut Orhan',        N'Feel',                   5, N'Feel',                    250),
    -- 6 · Jazz (51–60)
    ( 51, N'Miles Davis',         N'Kind of Blue',           6, N'So What',                 562),
    ( 52, N'Miles Davis',         N'Kind of Blue',           6, N'Blue in Green',           337),
    ( 53, N'Miles Davis',         N'Kind of Blue',           6, N'Freddie Freeloader',      586),
    ( 54, N'John Coltrane',       N'Giant Steps',            6, N'Giant Steps',             286),
    ( 55, N'John Coltrane',       N'Giant Steps',            6, N'Naima',                   261),
    ( 56, N'Dave Brubeck',        N'Time Out',               6, N'Take Five',               324),
    ( 57, N'Dave Brubeck',        N'Time Out',               6, N'Blue Rondo à la Turk',    404),
    ( 58, N'Norah Jones',         N'Come Away with Me',      6, N'Don''t Know Why',         186),
    ( 59, N'Norah Jones',         N'Come Away with Me',      6, N'Come Away With Me',       198),
    ( 60, N'Louis Armstrong',     N'What a Wonderful World', 6, N'What a Wonderful World',  139),
    -- 7 · Klasik (61–75)
    ( 61, N'Beethoven',           N'Seçme Eserler',          7, N'Für Elise',               175),
    ( 62, N'Beethoven',           N'Seçme Eserler',          7, N'5. Senfoni',              450),
    ( 63, N'Beethoven',           N'Seçme Eserler',          7, N'Ay Işığı Sonatı',         360),
    ( 64, N'Mozart',              N'Seçme Eserler',          7, N'Eine kleine Nachtmusik',  350),
    ( 65, N'Mozart',              N'Seçme Eserler',          7, N'Türk Marşı',              210),
    ( 66, N'Mozart',              N'Seçme Eserler',          7, N'Lacrimosa',               190),
    ( 67, N'Vivaldi',             N'Dört Mevsim',            7, N'Dört Mevsim – İlkbahar',  200),
    ( 68, N'Vivaldi',             N'Dört Mevsim',            7, N'Dört Mevsim – Kış',       210),
    ( 69, N'Bach',                N'Seçme Eserler',          7, N'G Telinde Arya',          300),
    ( 70, N'Bach',                N'Seçme Eserler',          7, N'Toccata ve Füg',          540),
    ( 71, N'Chopin',              N'Noktürnler',             7, N'Nocturne Op. 9 No. 2',    270),
    ( 72, N'Çaykovski',           N'Fındıkkıran',            7, N'Şeker Perisinin Dansı',   110),
    ( 73, N'Debussy',             N'Seçme Eserler',          7, N'Clair de Lune',           300),
    ( 74, N'Satie',               N'Seçme Eserler',          7, N'Gymnopédie No. 1',        190),
    ( 75, N'Fazıl Say',           N'Kara Toprak',            7, N'Kara Toprak',             330),
    -- 1 · Pop (76–80)
    ( 76, N'Semicenk',            N'Çıkmaz Bir Sokakta',     1, N'Çıkmaz Bir Sokakta',      205),
    ( 77, N'Emre Fel',            N'Henüz On Yaşında',       1, N'Henüz On Yaşında',        225),
    ( 78, N'Kenan Doğulu',        N'Çakkıdı',                1, N'Çakkıdı',                 228),
    ( 79, N'Hande Yener',         N'Acele Etme',             1, N'Acele Etme',              235),
    ( 80, N'Mustafa Sandal',      N'Araba',                  1, N'Araba',                   214),
    -- 2 · Rock (81–85)
    ( 81, N'Cem Karaca',          N'Islak Islak',            2, N'Islak Islak',             330),
    ( 82, N'Erkin Koray',         N'Cemalim',                2, N'Cemalim',                 255),
    ( 83, N'Gripin',              N'Böyle Kahpedir Dünya',   2, N'Böyle Kahpedir Dünya',    250),
    ( 84, N'Pinhani',             N'Ne Güzel Güldün',        2, N'Ne Güzel Güldün',         240),
    ( 85, N'Athena',              N'Holigan',                2, N'Holigan',                 235),
    -- 3 · Rap (86–90)
    ( 86, N'Ceza',                N'Fark Var',               3, N'Fark Var',                240),
    ( 87, N'Ceza',                N'Yerli Plaka',            3, N'Yerli Plaka',             230),
    ( 88, N'Sefo',                N'Bilmem Mi?',             3, N'Bilmem Mi?',              180),
    ( 89, N'Gazapizm',            N'Heyecanı Yok',           3, N'Heyecanı Yok',            205),
    ( 90, N'Gazapizm',            N'Unutulacak Dünler',      3, N'Unutulacak Dünler',       250),
    -- 4 · Arabesk (91–95)
    ( 91, N'Müslüm Gürses',       N'Mutlu Ol Yeter',         4, N'Mutlu Ol Yeter',          290),
    ( 92, N'Orhan Gencebay',      N'Bir Teselli Ver',        4, N'Bir Teselli Ver',         320),
    ( 93, N'İbrahim Tatlıses',    N'Haydi Söyle',            4, N'Haydi Söyle',             260),
    ( 94, N'İbrahim Tatlıses',    N'Leylim Ley',             4, N'Leylim Ley',              230),
    ( 95, N'Azer Bülbül',         N'Duydunuz Mu',            4, N'Duydunuz Mu',             270),
    -- 5 · Elektronik (96–100)
    ( 96, N'David Guetta',        N'Nothing but the Beat',   5, N'Without You',             208),
    ( 97, N'Swedish House Mafia', N'Until Now',              5, N'Don''t You Worry Child',  212),
    ( 98, N'Martin Garrix',       N'Animals',                5, N'Animals',                 183),
    ( 99, N'Kygo',                N'Firestone',              5, N'Firestone',               271),
    (100, N'Burak Yeter',         N'Tuesday',                5, N'Tuesday',                 238),
    -- 6 · Jazz (101–105)
    (101, N'Chet Baker',          N'Chet Baker Sings',       6, N'My Funny Valentine',      140),
    (102, N'Bill Evans',          N'Waltz for Debby',        6, N'Waltz for Debby',         415),
    (103, N'Thelonious Monk',     N'''Round Midnight',       6, N'''Round Midnight',        190),
    (104, N'Herbie Hancock',      N'Empyrean Isles',         6, N'Cantaloupe Island',       333),
    (105, N'Duke Ellington',      N'Take the A Train',       6, N'Take the A Train',        175),
    -- 8 · Türk Halk Müziği (106–120)
    (106, N'Kazım Koyuncu',       N'Hayde',                  8, N'Hayde',                   280),
    (107, N'Kazım Koyuncu',       N'Ben Seni Sevduğumi',     8, N'Ben Seni Sevduğumi',      250),
    (108, N'Kazım Koyuncu',       N'Koyverdun Gittun Beni',  8, N'Koyverdun Gittun Beni',   260),
    (109, N'Volkan Konak',        N'Cerrahpaşa',             8, N'Cerrahpaşa',              300),
    (110, N'Şevval Sam',          N'Karadeniz',              8, N'Hey Gidi Karadeniz',      240),
    (111, N'Şevval Sam',          N'Karadeniz',              8, N'Gelevera Deresi',         300),
    (112, N'Resul Dindar',        N'En Sonum',               8, N'En Sonum',                270),
    (113, N'Resul Dindar',        N'Dalgalan Karadeniz',     8, N'Dalgalan Karadeniz',      240),
    (114, N'Koliva',              N'Yüksek Dağlara Doğru',   8, N'Yüksek Dağlara Doğru',    260),
    (115, N'Koliva',              N'Aşk Sana Benzer',        8, N'Aşk Sana Benzer',         240),
    (116, N'Koliva',              N'Oy Oy Sevduğum',         8, N'Oy Oy Sevduğum',          230),
    (117, N'Selçuk Balcı',        N'Kapundaki Nar Midur',    8, N'Kapundaki Nar Midur',     220),
    (118, N'Selçuk Balcı',        N'Dağların Karı Yetmez',   8, N'Dağların Karı Yetmez',    290),
    (119, N'Selçuk Balcı',        N'Anlatamam Derdumi',      8, N'Anlatamam Derdumi',       280),
    (120, N'Hülya Polat',         N'Kocari',                 8, N'Kocari',                  240)
) AS v (no, sanatci, album, tur, sarki, sure)
JOIN artists ar ON ar.name      = v.sanatci
JOIN albums  al ON al.artist_id = ar.artist_id AND al.title = v.album;

SET IDENTITY_INSERT songs OFF;
GO

-- Doğrulama: eşleşmeyen bir sanatçı/albüm adı şarkının eklenmemesine yol açar; bu durumda çalıştırma durdurulur.
IF (SELECT COUNT(*) FROM songs) <> 120
    THROW 50001, N'Şarkı sayısı 120 değil: sanatçı veya albüm adlarından biri yanlış yazılmış.', 1;
GO

INSERT INTO playlists (owner_id, name, is_public) VALUES
    (1, N'Yol Şarkıları',     1),   -- 1
    (2, N'Gece Listesi',      0),   -- 2
    (1, N'Arabesk Akşamları', 1),   -- 3
    (3, N'Ders Çalışırken',   1),   -- 4
    (4, N'Karadeniz Havası',  0);   -- 5

INSERT INTO playlist_songs (playlist_id, song_id, position) VALUES
    (1, 1, 1), (1, 11, 2), (1, 14, 3),                                 -- Kuzu Kuzu, Bir Derdim Var, Bu Akşam
    (2, 31, 1), (2, 2, 2),                                             -- Affet, Firuze
    (3, 31, 1), (3, 34, 2), (3, 37, 3), (3, 40, 4), (3, 91, 5),        -- Affet, Bana Da Söyle, Batsın Bu Dünya, Duydum ki Unutmuşsun, Mutlu Ol Yeter
    (4, 61, 1), (4, 73, 2), (4, 74, 3), (4, 52, 4), (4, 58, 5),        -- Für Elise, Clair de Lune, Gymnopédie No. 1, Blue in Green, Don't Know Why
    (5, 106, 1), (5, 111, 2), (5, 112, 3), (5, 114, 4), (5, 117, 5);   -- Hayde, Gelevera Deresi, En Sonum, Yüksek Dağlara Doğru, Kapundaki Nar Midur
GO

-- =========================================================
-- 3. DOĞRULAMA SORGULARI
-- =========================================================

-- Tür başına şarkı sayısı (her tür için 15 beklenir)
SELECT g.genre_id, g.name AS tur, COUNT(s.song_id) AS sarki_sayisi
FROM genres g
LEFT JOIN songs s ON s.genre_id = g.genre_id
GROUP BY g.genre_id, g.name
ORDER BY g.genre_id;

-- Şarkı, sanatçı ve tür listesi
SELECT s.song_id, s.title AS sarki, ar.name AS sanatci, g.name AS tur
FROM songs s
JOIN albums  al ON s.album_id   = al.album_id
JOIN artists ar ON al.artist_id = ar.artist_id
JOIN genres  g  ON s.genre_id   = g.genre_id
ORDER BY s.song_id;

-- Kısıt testleri (her biri hata vermelidir):
-- INSERT INTO songs (album_id, genre_id, title, duration_sec) VALUES (1, 1, N'Hatalı', 0);   -- süre 0
-- INSERT INTO songs (album_id, genre_id, title, duration_sec) VALUES (999, 1, N'Hatalı', 100); -- olmayan albüm
-- INSERT INTO genres (name) VALUES (N'Pop');                                                   -- aynı tür
-- INSERT INTO playlist_songs (playlist_id, song_id, position) VALUES (1, 1, 4);                -- aynı şarkı aynı listede
-- INSERT INTO artists (name, debut_year) VALUES (N'Hatalı', 1500);                             -- 1600'den önce
