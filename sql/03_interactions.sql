USE muzik_db;
GO
DROP TABLE IF EXISTS skips;
DROP TABLE IF EXISTS ratings;
DROP TABLE IF EXISTS likes;
DROP TABLE IF EXISTS listens;


CREATE TABLE listens (
    listen_id             INT IDENTITY(1,1) PRIMARY KEY,
    user_id               INT NOT NULL,
    song_id               INT NOT NULL,
    listened_at           DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    duration_listened_sec INT NOT NULL CHECK (duration_listened_sec >= 0),
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (song_id) REFERENCES songs(song_id) ON DELETE CASCADE
);

CREATE TABLE likes (
    user_id  INT NOT NULL,
    song_id  INT NOT NULL,
    liked_at DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    PRIMARY KEY (user_id, song_id),
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (song_id) REFERENCES songs(song_id) ON DELETE CASCADE
);

CREATE TABLE ratings (
    user_id  INT NOT NULL,
    song_id  INT NOT NULL,
    rating   INT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    rated_at DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    PRIMARY KEY (user_id, song_id),
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (song_id) REFERENCES songs(song_id) ON DELETE CASCADE
);

CREATE TABLE skips (
    skip_id        INT IDENTITY(1,1) PRIMARY KEY,
    listen_id      INT NOT NULL,
    user_id        INT NOT NULL,
    song_id        INT NOT NULL,
    skipped_at     DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    skipped_at_sec INT NOT NULL,
    FOREIGN KEY (listen_id) REFERENCES listens(listen_id) ON DELETE CASCADE,
    FOREIGN KEY (user_id)   REFERENCES users(user_id)     ON DELETE NO ACTION,
    FOREIGN KEY (song_id)   REFERENCES songs(song_id)     ON DELETE NO ACTION
);

