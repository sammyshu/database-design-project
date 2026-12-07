ALTER TABLE Score ADD INDEX IF NOT EXISTS fkScoreArcher (ArcherID);
ALTER TABLE Score DROP INDEX IF EXISTS idx_score_archer_round_date;
ALTER TABLE Score DROP INDEX IF EXISTS idx_score_archer_date;
ALTER TABLE Score DROP INDEX IF EXISTS idx_score_round_status;
ALTER TABLE Score DROP INDEX IF EXISTS idx_score_status_date;
ALTER TABLE Arrow DROP INDEX IF EXISTS idx_arrow_end_value;
ALTER TABLE Competition DROP INDEX IF EXISTS idx_comp_champ_date;
ALTER TABLE Round DROP INDEX IF EXISTS idx_round_name;
ALTER TABLE Round DROP INDEX IF EXISTS uq_round_name;

SHOW INDEX FROM Score;
SHOW INDEX FROM Arrow;
SHOW INDEX FROM ArcheryEnd;
SHOW INDEX FROM Competition;
SHOW INDEX FROM Round;
ANALYZE TABLE Score, Arrow, ArcheryEnd, Competition, Round;
SELECT Status, COUNT(*) AS n FROM Score GROUP BY Status;
SELECT IsChampionship, COUNT(*) AS n FROM Competition GROUP BY IsChampionship;
SELECT ArcherID, COUNT(*) AS scores FROM Score GROUP BY ArcherID ORDER BY scores DESC LIMIT 5;

ANALYZE SELECT s.ScoreID, s.RoundID, s.ScoreDateTime FROM Score s WHERE s.ArcherID = 2 AND s.RoundID = 11 AND s.ScoreDateTime >= '2022-01-01' AND s.ScoreDateTime < '2027-01-01' ORDER BY s.ScoreDateTime DESC;
CREATE INDEX idx_score_archer_date ON Score (ArcherID, ScoreDateTime);
ANALYZE SELECT s.ScoreID, s.RoundID, s.ScoreDateTime FROM Score s WHERE s.ArcherID = 2 AND s.RoundID = 11 AND s.ScoreDateTime >= '2022-01-01' AND s.ScoreDateTime < '2027-01-01' ORDER BY s.ScoreDateTime DESC;
CREATE INDEX IF NOT EXISTS fkScoreArcher ON Score (ArcherID);
DROP INDEX idx_score_archer_date ON Score;

CREATE INDEX idx_score_archer_round_date ON Score (ArcherID, RoundID, ScoreDateTime);
ANALYZE SELECT s.ScoreID, s.RoundID, s.ScoreDateTime FROM Score s WHERE s.ArcherID = 2 AND s.RoundID = 11 AND s.ScoreDateTime >= '2022-01-01' AND s.ScoreDateTime < '2027-01-01' ORDER BY s.ScoreDateTime DESC;
ANALYZE SELECT s.ScoreID, s.RoundID, s.ScoreDateTime FROM Score s WHERE s.ArcherID = 2 AND s.ScoreDateTime >= '2022-01-01' AND s.ScoreDateTime < '2027-01-01' ORDER BY s.ScoreDateTime DESC;
DROP INDEX IF EXISTS fkScoreArcher ON Score;
SHOW INDEX FROM Score;

ANALYZE SELECT s.ScoreID, s.ScoreDateTime, SUM(a.ArrowValue) AS TotalPoints FROM Score s JOIN ArcheryEnd e ON e.ScoreID = s.ScoreID JOIN Arrow a ON a.ArcheryEndID = e.ArcheryEndID WHERE s.ArcherID = 2 GROUP BY s.ScoreID, s.ScoreDateTime ORDER BY TotalPoints DESC;
CREATE INDEX idx_arrow_end_value ON Arrow (ArcheryEndID, ArrowValue);
ANALYZE SELECT s.ScoreID, s.ScoreDateTime, SUM(a.ArrowValue) AS TotalPoints FROM Score s JOIN ArcheryEnd e ON e.ScoreID = s.ScoreID JOIN Arrow a ON a.ArcheryEndID = e.ArcheryEndID WHERE s.ArcherID = 2 GROUP BY s.ScoreID, s.ScoreDateTime ORDER BY TotalPoints DESC;

ANALYZE SELECT s.ScoreID, s.ArcherID, SUM(a.ArrowValue) AS TotalPoints FROM Score s JOIN ArcheryEnd e ON e.ScoreID = s.ScoreID JOIN Arrow a ON a.ArcheryEndID = e.ArcheryEndID WHERE s.RoundID = 11 AND s.Status = 'APPROVED' GROUP BY s.ScoreID, s.ArcherID ORDER BY TotalPoints DESC LIMIT 1;
CREATE INDEX idx_score_round_status ON Score (RoundID, Status);
ANALYZE SELECT s.ScoreID, s.ArcherID, SUM(a.ArrowValue) AS TotalPoints FROM Score s JOIN ArcheryEnd e ON e.ScoreID = s.ScoreID JOIN Arrow a ON a.ArcheryEndID = e.ArcheryEndID WHERE s.RoundID = 11 AND s.Status = 'APPROVED' GROUP BY s.ScoreID, s.ArcherID ORDER BY TotalPoints DESC LIMIT 1;
CREATE INDEX IF NOT EXISTS fkScoreRound ON Score (RoundID);
DROP INDEX idx_score_round_status ON Score;

ANALYZE SELECT CompetitionID, CompetitionName, CompetitionDate FROM Competition WHERE IsChampionship = TRUE ORDER BY CompetitionDate;
CREATE INDEX idx_comp_champ_date ON Competition (IsChampionship, CompetitionDate);
ANALYZE SELECT CompetitionID, CompetitionName, CompetitionDate FROM Competition WHERE IsChampionship = TRUE ORDER BY CompetitionDate;

ANALYZE SELECT ScoreID, ArcherID, ScoreDateTime FROM Score WHERE Status = 'STAGED' ORDER BY ScoreDateTime;
CREATE INDEX idx_score_status_date ON Score (Status, ScoreDateTime);
ANALYZE SELECT ScoreID, ArcherID, ScoreDateTime FROM Score WHERE Status = 'STAGED' ORDER BY ScoreDateTime;

ANALYZE SELECT RoundID, RoundName FROM Round WHERE RoundName = 'Hobart';
CREATE UNIQUE INDEX uq_round_name ON Round (RoundName);
ANALYZE SELECT RoundID, RoundName FROM Round WHERE RoundName = 'Hobart';
START TRANSACTION;
INSERT IGNORE INTO Round (RoundName) VALUES ('Sydney');
SHOW WARNINGS;
ROLLBACK;

ANALYZE TABLE Score, Arrow, Competition, Round;
SHOW INDEX FROM Score;
SHOW INDEX FROM Arrow;
SHOW INDEX FROM Competition;
SHOW INDEX FROM Round;
