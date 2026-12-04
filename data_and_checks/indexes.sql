ALTER TABLE Score ADD INDEX idx_score_archer_round_date (ArcherID, RoundID, ScoreDateTime);
DROP INDEX IF EXISTS fkScoreArcher ON Score;
ALTER TABLE Arrow ADD INDEX idx_arrow_end_value (ArcheryEndID, ArrowValue);
ALTER TABLE Competition ADD INDEX idx_comp_champ_date (IsChampionship, CompetitionDate);
ALTER TABLE Round ADD INDEX idx_round_name (RoundName);
