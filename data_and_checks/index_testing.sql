


















SHOW INDEX FROM Score;      
SHOW INDEX FROM Arrow;
SHOW INDEX FROM ArcheryEnd;
SHOW INDEX FROM Competition;




ANALYZE TABLE Score, Arrow, ArcheryEnd, Competition;


SELECT Status, COUNT(*) AS n FROM Score GROUP BY Status;
SELECT IsChampionship, COUNT(*) AS n FROM Competition GROUP BY IsChampionship;
SELECT ArcherID, COUNT(*) AS scores FROM Score GROUP BY ArcherID ORDER BY scores DESC LIMIT 5;






ANALYZE
SELECT s.ScoreID, s.RoundID, s.ScoreDateTime
FROM Score s
WHERE s.ArcherID = 2
  AND s.RoundID = 11
  AND s.ScoreDateTime BETWEEN '2022-01-01' AND '2026-12-31'
ORDER BY s.ScoreDateTime DESC;


CREATE INDEX idx_score_archer_date ON Score (ArcherID, ScoreDateTime);
ANALYZE
SELECT s.ScoreID, s.RoundID, s.ScoreDateTime
FROM Score s
WHERE s.ArcherID = 2
  AND s.RoundID = 11
  AND s.ScoreDateTime BETWEEN '2022-01-01' AND '2026-12-31'
ORDER BY s.ScoreDateTime DESC;


CREATE INDEX IF NOT EXISTS fkScoreArcher ON Score (ArcherID);
DROP INDEX idx_score_archer_date ON Score;


CREATE INDEX idx_score_archer_round_date ON Score (ArcherID, RoundID, ScoreDateTime);
ANALYZE
SELECT s.ScoreID, s.RoundID, s.ScoreDateTime
FROM Score s
WHERE s.ArcherID = 2
  AND s.RoundID = 11
  AND s.ScoreDateTime BETWEEN '2022-01-01' AND '2026-12-31'
ORDER BY s.ScoreDateTime DESC;

ANALYZE
SELECT s.ScoreID, s.RoundID, s.ScoreDateTime
FROM Score s
WHERE s.ArcherID = 2
  AND s.ScoreDateTime BETWEEN '2022-01-01' AND '2026-12-31'
ORDER BY s.ScoreDateTime DESC;
CREATE INDEX IF NOT EXISTS fkScoreArcher ON Score (ArcherID);   
DROP INDEX idx_score_archer_round_date ON Score;











ANALYZE
SELECT s.ScoreID, s.ScoreDateTime, SUM(a.ArrowValue) AS TotalPoints
FROM Score s
JOIN ArcheryEnd e ON e.ScoreID = s.ScoreID
JOIN Arrow a      ON a.ArcheryEndID = e.ArcheryEndID
WHERE s.ArcherID = 2
GROUP BY s.ScoreID, s.ScoreDateTime
ORDER BY TotalPoints DESC;


CREATE INDEX idx_arrow_end_value ON Arrow (ArcheryEndID, ArrowValue);
ANALYZE
SELECT s.ScoreID, s.ScoreDateTime, SUM(a.ArrowValue) AS TotalPoints
FROM Score s
JOIN ArcheryEnd e ON e.ScoreID = s.ScoreID
JOIN Arrow a      ON a.ArcheryEndID = e.ArcheryEndID
WHERE s.ArcherID = 2
GROUP BY s.ScoreID, s.ScoreDateTime
ORDER BY TotalPoints DESC;

DROP INDEX idx_arrow_end_value ON Arrow;






ANALYZE
SELECT s.ScoreID, s.ArcherID, SUM(a.ArrowValue) AS TotalPoints
FROM Score s
JOIN ArcheryEnd e ON e.ScoreID = s.ScoreID
JOIN Arrow a      ON a.ArcheryEndID = e.ArcheryEndID
WHERE s.RoundID = 11 AND s.Status = 'APPROVED'
GROUP BY s.ScoreID, s.ArcherID
ORDER BY TotalPoints DESC
LIMIT 1;


CREATE INDEX idx_score_round_status ON Score (RoundID, Status);
ANALYZE
SELECT s.ScoreID, s.ArcherID, SUM(a.ArrowValue) AS TotalPoints
FROM Score s
JOIN ArcheryEnd e ON e.ScoreID = s.ScoreID
JOIN Arrow a      ON a.ArcheryEndID = e.ArcheryEndID
WHERE s.RoundID = 11 AND s.Status = 'APPROVED'
GROUP BY s.ScoreID, s.ArcherID
ORDER BY TotalPoints DESC
LIMIT 1;

CREATE INDEX IF NOT EXISTS fkScoreRound ON Score (RoundID);
DROP INDEX idx_score_round_status ON Score;





ANALYZE
SELECT CompetitionID, CompetitionName, CompetitionDate
FROM Competition
WHERE IsChampionship = TRUE
ORDER BY CompetitionDate;


CREATE INDEX idx_comp_champ_date ON Competition (IsChampionship, CompetitionDate);
ANALYZE
SELECT CompetitionID, CompetitionName, CompetitionDate
FROM Competition
WHERE IsChampionship = TRUE
ORDER BY CompetitionDate;
DROP INDEX idx_comp_champ_date ON Competition;





ANALYZE
SELECT ScoreID, ArcherID, ScoreDateTime
FROM Score
WHERE Status = 'STAGED'
ORDER BY ScoreDateTime;


CREATE INDEX idx_score_status_date ON Score (Status, ScoreDateTime);
ANALYZE
SELECT ScoreID, ArcherID, ScoreDateTime
FROM Score
WHERE Status = 'STAGED'
ORDER BY ScoreDateTime;
DROP INDEX idx_score_status_date ON Score;





EXPLAIN SELECT * FROM ArcheryRange WHERE RoundID = 1 ORDER BY RangeNumber;
EXPLAIN SELECT * FROM ArcheryEnd WHERE ScoreID = 1 ORDER BY ArcheryRangeID, EndNumber;
EXPLAIN SELECT * FROM Arrow WHERE ArcheryEndID = 1 ORDER BY ArrowNumber;
EXPLAIN SELECT * FROM Equivalency
WHERE ClassID = 2 AND EquipmentID = 1 AND BaseRoundID = 1
  AND ValidFrom <= '2026-06-01' AND (ValidTo IS NULL OR ValidTo >= '2026-06-01');






SELECT table_name, index_name, ROUND(stat_value * @@innodb_page_size / 1024) AS size_kb
FROM mysql.innodb_index_stats
WHERE database_name = DATABASE() AND stat_name = 'size'
  AND LOWER(table_name) IN ('score','arrow','archeryend','competition');













--




--





--






