USE muzik_db;
GO

-- Tekrar çalıştırılabilsin diye: önce bağımlı olan (skips) silinir
DROP TABLE IF EXISTS skips, ratings, likes, listens;
GO

CREATE TABLE listens (
    listen_id             INT IDENTITY(1,1) PRIMARY KEY,
    user_id               INT NOT NULL,
    song_id               INT NOT NULL,
    listened_at           DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    duration_listened_sec INT NOT NULL CHECK (duration_listened_sec >= 0),
    CONSTRAINT fk_listens_users FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    CONSTRAINT fk_listens_songs FOREIGN KEY (song_id) REFERENCES songs(song_id) ON DELETE CASCADE
);

CREATE TABLE likes (
    user_id  INT NOT NULL,
    song_id  INT NOT NULL,
    liked_at DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT pk_likes PRIMARY KEY (user_id, song_id),
    CONSTRAINT fk_likes_users FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    CONSTRAINT fk_likes_songs FOREIGN KEY (song_id) REFERENCES songs(song_id) ON DELETE CASCADE
);

CREATE TABLE ratings (
    user_id  INT NOT NULL,
    song_id  INT NOT NULL,
    rating   INT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    rated_at DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT pk_ratings PRIMARY KEY (user_id, song_id),
    CONSTRAINT fk_ratings_users FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    CONSTRAINT fk_ratings_songs FOREIGN KEY (song_id) REFERENCES songs(song_id) ON DELETE CASCADE
);

CREATE TABLE skips (
    skip_id        INT IDENTITY(1,1) PRIMARY KEY,
    listen_id      INT NOT NULL UNIQUE,
    user_id        INT NOT NULL,
    song_id        INT NOT NULL,
    skipped_at     DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    skipped_at_sec INT NOT NULL CHECK (skipped_at_sec >= 0 AND skipped_at_sec < 30),
    CONSTRAINT fk_skips_listens FOREIGN KEY (listen_id) REFERENCES listens(listen_id) ON DELETE CASCADE,
    CONSTRAINT fk_skips_users   FOREIGN KEY (user_id)   REFERENCES users(user_id)     ON DELETE NO ACTION,
    CONSTRAINT fk_skips_songs   FOREIGN KEY (song_id)   REFERENCES songs(song_id)     ON DELETE NO ACTION
);
GO
