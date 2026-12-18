USE muzik_db;
GO

DROP FUNCTION IF EXISTS get_recommendations;
GO

CREATE FUNCTION get_recommendations (@user_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP 20
           x.song_id,
           s.title,
           CAST(SUM(x.weighted) AS DECIMAL(5,4)) AS score,
           STRING_AGG(x.source, N', ')           AS sources
    FROM (
        SELECT song_id, score * 0.3 AS weighted, source FROM rec_social(@user_id)
        UNION ALL
        SELECT song_id, score * 0.3 AS weighted, source FROM rec_content(@user_id)
        UNION ALL
        SELECT song_id, score * 0.4 AS weighted, source FROM rec_collaborative(@user_id)
    ) x
    JOIN songs s ON s.song_id = x.song_id
    GROUP BY x.song_id, s.title
    ORDER BY SUM(x.weighted) DESC, x.song_id
);
GO