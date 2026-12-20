# Müzik Öneri Sistemi

**Kullanıcı Etkileşim Verisine Dayalı Sosyal Müzik Öneri ve Analitik Sistemi**

![SQL Server](https://img.shields.io/badge/SQL%20Server-2019%2B-CC2927?logo=microsoftsqlserver&logoColor=white)
![T-SQL](https://img.shields.io/badge/dil-T--SQL-0078D4)
![SSMS](https://img.shields.io/badge/ara%C3%A7-SSMS-5C2D91)

Dinleme, beğeni, puanlama, atlama ve takip verilerini ilişkisel bir modelde tutan; bu veriler üzerinden kişiselleştirilmiş şarkı önerileri ve dinleme analitiği üreten bir Microsoft SQL Server veritabanı projesi. Üç farklı öneri yöntemi ayrı ayrı geliştirilir ve ağırlıklı bir hibrit modelde birleştirilir.

Veritabanı Sistemleri dersi kapsamında geliştirilmiştir.

## Özellikler

| Özellik | Açıklama | Nesne | Sorumlu |
| --- | --- | --- | --- |
| Sosyal öneri | Takip edilen kullanıcıların dinledikleri şarkılar | `rec_social` | Şeyma |
| Yıllık özet | Kullanıcının yıl içindeki dinleme istatistikleri | `yearly_wrapped` | Şeyma |
| Profil özeti | Kullanıcı başına takipçi, liste ve dinleme bilgileri | `user_profile_summary` | Şeyma |
| Takipçi sayacı | Takip eklendiğinde veya silindiğinde takipçi sayısının güncellenmesi | `trg_follower_count` | Şeyma |
| İçerik tabanlı öneri | Kullanıcının sık dinlediği türlere benzer şarkılar | `rec_content` | Beyza |
| Transaction ile liste oluşturma | Çalma listesi ve şarkılarının tek işlemde eklenmesi | `create_playlist_with_songs` | Beyza |
| Listeye şarkı ekleme | Şarkının çalma listesine sıra numarasıyla eklenmesi | `add_song_to_playlist` | Beyza |
| İşbirlikçi filtreleme | Benzer zevkteki kullanıcıların dinledikleri | `rec_collaborative` | Sema |
| Trend analizi | Son 14 günde öne çıkan şarkılar | `trending_songs` | Sema |
| Otomatik atlama tespiti | 30 saniyeden kısa dinlemelerin atlama olarak kaydedilmesi | `trg_auto_skip` | Sema |
| Hibrit öneri | Üç yöntemin ağırlıklı birleşimi (sosyal 0,3 · içerik 0,3 · işbirlikçi 0,4) | `get_recommendations` | Ortak |

## Veritabanı Yapısı

Sistem üç modülde toplam 13 tablodan oluşur.

| Tablo | Açıklama | Bağlantılar | Sorumlu |
| --- | --- | --- | --- |
| `users` | Kullanıcı hesapları | — | Şeyma |
| `follows` | Takip ilişkileri | `follower_id`, `followed_id` → `users` | Şeyma |
| `comments` | Şarkı yorumları | `user_id` → `users` · `song_id` → `songs` | Şeyma |
| `genres` | Müzik türleri | — | Beyza |
| `artists` | Sanatçılar | — | Beyza |
| `albums` | Albümler | `artist_id` → `artists` | Beyza |
| `songs` | Şarkılar | `album_id` → `albums` · `genre_id` → `genres` | Beyza |
| `playlists` | Çalma listeleri | `owner_id` → `users` | Beyza |
| `playlist_songs` | Liste ve şarkı eşleşmeleri | `playlist_id` → `playlists` · `song_id` → `songs` | Beyza |
| `listens` | Dinleme kayıtları | `user_id` → `users` · `song_id` → `songs` | Sema |
| `likes` | Beğeniler | `user_id` → `users` · `song_id` → `songs` | Sema |
| `ratings` | 1–5 arası puanlar | `user_id` → `users` · `song_id` → `songs` | Sema |
| `skips` | Atlanan dinlemeler | `listen_id` → `listens` · `user_id` → `users` · `song_id` → `songs` | Sema |

Tablo ve sütun adları, veri tipleri, silme kuralları ve nesne adları [`ortak_sema_sozlesmesi.md`](ortak_sema_sozlesmesi.md) belgesinde tanımlıdır. Belge ile kod arasında bir çelişki olursa belge esas alınır.

## Proje Yapısı

```
muzik-oneri-sistemi/
├── sql/
│   ├── 01_users.sql               # users, follows
│   ├── 02_catalog.sql             # genres, artists, albums, songs, playlists, playlist_songs
│   ├── 03_interactions.sql        # listens, likes, ratings, skips
│   ├── 03b_interactions_data.sql  # Etkileşim örnek verisi (dinleme, atlama, beğeni, puan)
│   ├── 04_comments.sql            # comments
│   ├── 05_advanced_a.sql          # Kullanıcı modülü: view, trigger, procedure, index, öneri
│   ├── 05_advanced_b.sql          # Katalog modülü: procedure, transaction, index, öneri
│   ├── 05_advanced_c.sql          # Etkileşim modülü: trigger, view, index, öneri
│   ├── 06_recommendations.sql     # Hibrit öneri
│   ├── queries/
│   │   ├── users_queries.sql
│   │   ├── catalog_queries.sql
│   │   └── interactions_queries.sql
│   └── tests/
│       ├── test_procedure.sql     # yearly_wrapped testi
│       ├── test_trigger.sql       # trg_auto_skip testi
│       └── test_transaction.sql   # create_playlist_with_songs testi
├── api/                           # Web API (Python + FastAPI)
│   ├── main.py                    # Uygulama, arayüzün sunulması
│   ├── db.py                      # SQL Server bağlantısı ve hata dönüşümü
│   ├── requirements.txt
│   └── routers/                   # catalog, users, interactions, recommendations
├── frontend/                      # Arayüz (HTML, CSS, JavaScript)
├── baslat.bat                     # API ve arayüzü tek tıkla başlatır (Windows)
├── data/                          # Veri dosyaları
├── rapor/                         # Proje raporu
├── sunum/                         # Sunum dosyaları
└── ortak_sema_sozlesmesi.md       # Ortak şema sözleşmesi
```

### Dosya sorumluları

| Dosya | Sorumlu |
| --- | --- |
| `sql/01_users.sql` | Şeyma |
| `sql/02_catalog.sql` | Beyza |
| `sql/03_interactions.sql` | Sema |
| `sql/03b_interactions_data.sql` | Sema |
| `sql/04_comments.sql` | Şeyma |
| `sql/05_advanced_a.sql` | Şeyma |
| `sql/05_advanced_b.sql` | Beyza |
| `sql/05_advanced_c.sql` | Sema |
| `sql/06_recommendations.sql` | Ortak |
| `sql/queries/users_queries.sql` | Şeyma |
| `sql/queries/catalog_queries.sql` | Beyza |
| `sql/queries/interactions_queries.sql` | Sema |
| `sql/tests/test_procedure.sql` | Şeyma |
| `sql/tests/test_trigger.sql` | Sema |
| `sql/tests/test_transaction.sql` | Beyza |
| `api/`, `frontend/`, `baslat.bat` | Beyza |

## Kurulum

### Gereksinimler

- Microsoft SQL Server 2019 veya üstü (Express sürümü yeterlidir)
- SQL Server Management Studio (SSMS)
- Web API ve arayüz için: Python 3.10 veya üstü, Microsoft ODBC Driver 17 ya da 18 for SQL Server

### Adımlar

1. Depoyu klonlayın:

   ```bash
   git clone https://github.com/Muzik-Oneri-Sistemi/muzik-oneri-sistemi.git
   ```

2. Veritabanını Türkçe sıralamayla oluşturun:

   ```sql
   CREATE DATABASE muzik_db COLLATE Turkish_CI_AS;
   ```

3. `sql/` klasöründeki betikleri SSMS'te aşağıdaki sırayla çalıştırın. Sıra, yabancı anahtar bağımlılıklarına göre belirlenmiştir.

   | Sıra | Dosya | İçerik |
   | --- | --- | --- |
   | 1 | `01_users.sql` | `users`, `follows` |
   | 2 | `02_catalog.sql` | `genres`, `artists`, `albums`, `songs`, `playlists`, `playlist_songs` |
   | 3 | `03_interactions.sql` | `listens`, `likes`, `ratings`, `skips` |
   | 4 | `03b_interactions_data.sql` | Dinleme, atlama, beğeni ve puan örnek verisi |
   | 5 | `04_comments.sql` | `comments` |
   | 6 | `05_advanced_a.sql`, `05_advanced_b.sql`, `05_advanced_c.sql` | View, trigger, procedure, index ve öneri fonksiyonları |
   | 7 | `06_recommendations.sql` | `get_recommendations` |

   `03b_interactions_data.sql` dinleme tarihlerini çalıştırıldığı güne göre üretir (dinlemelerin %25'i son 14 gün içindedir). Trend listesinin dolu görünmesi için sunumdan hemen önce bu dosya yeniden çalıştırılmalıdır. Dosya başında eski verileri temizlediği için tekrar çalıştırılabilir.

4. Örnek sorgular için `sql/queries/`, testler için `sql/tests/` klasöründeki dosyaları çalıştırın.

## Web API ve Arayüz

Veritabanındaki işlemler Python + FastAPI ile yazılmış bir Web API üzerinden sunulur; arayüz bu API'yi kullanan tek sayfalık bir HTML/JavaScript uygulamasıdır. Veri akışı: **arayüz → Web API (HTTP/JSON) → SQL Server (`muzik_db`)**.

### Çalıştırma

Windows'ta en kolay yol, proje klasöründeki `baslat.bat` dosyasına çift tıklamaktır. Dosya gerekli paketleri kurar, sunucuyu başlatır ve arayüzü tarayıcıda açar. Açılan komut penceresi kapatıldığında sunucu da durur.

Elle çalıştırmak için proje klasöründe:

```bash
py -m pip install -r api/requirements.txt
py -m uvicorn api.main:app --reload
```

- Arayüz: <http://127.0.0.1:8000>
- API belgeleri (Swagger): <http://127.0.0.1:8000/docs>

API varsayılan olarak `.\SQLEXPRESS` sunucusundaki `muzik_db` veritabanına Windows kimlik doğrulamasıyla bağlanır. Farklı bir sunucu için çalıştırmadan önce ortam değişkeni tanımlanır (PowerShell): `$env:MUZIK_DB_SERVER = "localhost"`

### Arayüz sekmeleri

| Sekme | Yapılan işlemler | Kullanılan veritabanı nesneleri |
| --- | --- | --- |
| Keşfet | Şarkı arama ve tür filtresi, dinleme/atlama, beğeni, puan, listeye ekleme | `idx_songs_title`, `trg_auto_skip`, `add_song_to_playlist`, `ratings` CHECK kısıtı |
| Çalma Listeleri | Liste oluşturma, adını ve görünürlüğünü güncelleme, silme, şarkı çıkarma | `create_playlist_with_songs` (transaction), ON DELETE CASCADE |
| Profil | Profil özeti, takip et / bırak, takipçiler, son dinlemeler, yıllık özet | `user_profile_summary`, `trg_follower_count`, `yearly_wrapped` |
| Trendler | Son 14 günün en çok dinlenen şarkıları | `trending_songs` |
| Senin İçin | Hibrit ve yöntem bazlı öneriler | `get_recommendations`, `rec_social`, `rec_content`, `rec_collaborative` |

### Uç noktalar

| Metot | Adres | İşlem |
| --- | --- | --- |
| GET | `/api/songs`, `/api/songs/{id}`, `/api/genres` | Katalog listeleme, arama, şarkı ayrıntısı |
| GET · POST | `/api/playlists` | Listeleri getirme · listeyi şarkılarıyla oluşturma (transaction) |
| GET · PUT · DELETE | `/api/playlists/{id}` | Liste ayrıntısı · güncelleme · silme |
| POST · DELETE | `/api/playlists/{id}/songs`, `/api/playlists/{id}/songs/{song_id}` | Listeye şarkı ekleme (saklı yordam) · çıkarma |
| GET · DELETE | `/api/users`, `/api/users/{id}` | Kullanıcılar, profil · kullanıcı silme (`delete_user`) |
| GET | `/api/users/{id}/followers`, `/following`, `/listens`, `/likes`, `/ratings`, `/wrapped` | Takip, dinleme geçmişi, beğeni, puan, yıllık özet |
| POST · DELETE | `/api/follows` | Takip etme · bırakma (tetikleyici) |
| POST | `/api/listens` | Dinleme kaydı (30 saniyeden kısa ise tetikleyici atlama kaydeder) |
| POST · DELETE | `/api/likes` | Beğenme · beğeniyi kaldırma |
| PUT | `/api/ratings` | Puan verme veya güncelleme (MERGE) |
| GET | `/api/trending` | Trend şarkılar |
| GET | `/api/users/{id}/recommendations?method=hibrit\|sosyal\|icerik\|isbirlikci` | Öneriler |

Saklı yordamlarda `THROW` ile verilen iş kuralı hataları ve kısıt ihlalleri HTTP 400/409 olarak, okunur bir mesajla döner.

## Katkı Kuralları

- Her ekip üyesi yalnızca kendi sorumlu olduğu dosyaları değiştirir.
- Yüklenen her betik, boş bir veritabanında hatasız çalıştırılarak test edilmiş olmalıdır.
- Çalışmaya başlamadan önce depo güncellenir (`git pull`).
- Commit mesajları modül etiketiyle başlar: `[A]`, `[B]` veya `[C]`.
  Örnek: `[C] listens tablosuna örnek veri eklendi`
- Geçici test dosyaları (`gecici_*.sql`) depoya eklenmez.
- Tüm çalışmalar doğrudan `main` dalında yürütülür.
- Ortak sözleşmedeki bir ismin değişmesi için önce ekipte onay alınır, ardından sözleşme güncellenir.

### Geliştirme ortamı

İlk kurulumda Git kimliğinizi tanımlayın:

```bash
git config --global user.name "github-kullanici-adiniz"
git config --global user.email "github-hesabinizdaki-eposta"
git config --global pull.rebase false
```

Günlük çalışma akışı:

```bash
git pull                                   # Son değişiklikleri al
git add sql/03_interactions.sql            # Yalnızca kendi dosyanı ekle
git commit -m "[C] listens tablosu eklendi"
git push                                   # GitHub'a gönder
```

`git push` reddedilirse önce `git pull`, ardından tekrar `git push` çalıştırın.

## Ekip

| Üye | Modül | Sorumlu olduğu tablolar |
| --- | --- | --- |
| Şeyma (A) | Kullanıcı ve sosyal modül, yıllık özet, sosyal öneri | `users`, `follows`, `comments` |
| Beyza (B) | Katalog ve çalma listeleri, içerik tabanlı öneri, transaction | `genres`, `artists`, `albums`, `songs`, `playlists`, `playlist_songs` |
| Sema (C) | Etkileşim ve analitik, işbirlikçi filtreleme, trend analizi | `listens`, `likes`, `ratings`, `skips` |
