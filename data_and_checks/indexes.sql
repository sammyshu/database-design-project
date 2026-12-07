ALTER TABLE Score ADD INDEX IF NOT EXISTS idx_score_archer_round_date (ArcherID, RoundID, ScoreDateTime);
DROP INDEX IF EXISTS fkScoreArcher ON Score;

ALTER TABLE Score ADD INDEX IF NOT EXISTS idx_score_status_date (Status, ScoreDateTime);

ALTER TABLE Arrow ADD INDEX IF NOT EXISTS idx_arrow_end_value (ArcheryEndID, ArrowValue);

ALTER TABLE Competition ADD INDEX IF NOT EXISTS idx_comp_champ_date (IsChampionship, CompetitionDate);

ALTER TABLE Round DROP INDEX IF EXISTS idx_round_name;
ALTER TABLE Round ADD UNIQUE INDEX IF NOT EXISTS uq_round_name (RoundName);

ANALYZE TABLE Score, Arrow, Competition, Round;
