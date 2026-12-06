DROP PROCEDURE IF EXISTS sp_record_score;
DROP PROCEDURE IF EXISTS sp_record_end;
DROP PROCEDURE IF EXISTS sp_record_arrow;
DROP PROCEDURE IF EXISTS sp_set_score_status;
DROP PROCEDURE IF EXISTS sp_my_scores;
DROP PROCEDURE IF EXISTS sp_search_archer;

DELIMITER //

CREATE PROCEDURE sp_record_score(
    IN p_archer INT, IN p_round INT, IN p_equipment INT,
    IN p_class INT, IN p_competition INT, IN p_when DATETIME)
SQL SECURITY DEFINER
BEGIN
    INSERT INTO Score (ArcherID, RoundID, EquipmentID, ClassID, CompetitionID, ScoreDateTime, Status)
    VALUES (p_archer, p_round, p_equipment, p_class, p_competition, p_when, 'STAGED');
    SELECT LAST_INSERT_ID() AS ScoreID;
END//

CREATE PROCEDURE sp_record_end(IN p_score INT, IN p_range INT, IN p_end INT)
SQL SECURITY DEFINER
BEGIN
    INSERT INTO ArcheryEnd (ScoreID, ArcheryRangeID, EndNumber)
    SELECT ScoreID, p_range, p_end FROM Score
    WHERE ScoreID = p_score AND Status = 'STAGED';
    IF ROW_COUNT() = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Score is missing or not staged.';
    END IF;
    SELECT LAST_INSERT_ID() AS ArcheryEndID;
END//

CREATE PROCEDURE sp_record_arrow(IN p_end INT, IN p_number INT, IN p_value INT)
SQL SECURITY DEFINER
BEGIN
    INSERT INTO Arrow (ArcheryEndID, ArrowNumber, ArrowValue)
    SELECT e.ArcheryEndID, p_number, p_value
    FROM ArcheryEnd AS e JOIN Score AS s ON s.ScoreID = e.ScoreID
    WHERE e.ArcheryEndID = p_end AND s.Status = 'STAGED';
    IF ROW_COUNT() = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'End is missing or its score is not staged.';
    END IF;
END//

CREATE PROCEDURE sp_set_score_status(IN p_score INT, IN p_status VARCHAR(10))
SQL SECURITY DEFINER
BEGIN
    IF p_status IS NULL OR p_status NOT IN ('APPROVED', 'REJECTED') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Status must be APPROVED or REJECTED.';
    END IF;

    IF p_status = 'APPROVED' THEN
        UPDATE Score AS s JOIN ScorecardReviewView AS v ON v.ScoreID = s.ScoreID
        SET s.Status = 'APPROVED'
        WHERE s.ScoreID = p_score AND s.Status = 'STAGED'
          AND v.IsComplete = 1 AND v.RoundCheck = 'OK' AND v.EligibilityCheck = 'OK';
        IF ROW_COUNT() = 0 THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Score is not ready for approval.';
        END IF;
    ELSE
        UPDATE Score SET Status = 'REJECTED' WHERE ScoreID = p_score AND Status = 'STAGED';
        IF ROW_COUNT() = 0 THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Score is missing or not staged.';
        END IF;
    END IF;
END//

CREATE PROCEDURE sp_my_scores(IN p_archer INT, IN p_sort VARCHAR(10))
SQL SECURITY DEFINER
BEGIN
    DECLARE v_order VARCHAR(30);
    SET v_order = CASE p_sort
        WHEN 'round' THEN 'RoundName'
        WHEN 'status' THEN 'Status'
        WHEN 'total' THEN 'TotalScore DESC'
        ELSE 'ScoreDateTime DESC'
    END;
    SET @sql = CONCAT(
        'SELECT s.ScoreID, r.RoundName, s.ScoreDateTime, s.Status, ',
        'COALESCE(SUM(a.ArrowValue), 0) AS TotalScore ',
        'FROM Score AS s JOIN `Round` AS r ON r.RoundID = s.RoundID ',
        'LEFT JOIN ArcheryEnd AS e ON e.ScoreID = s.ScoreID ',
        'LEFT JOIN Arrow AS a ON a.ArcheryEndID = e.ArcheryEndID ',
        'WHERE s.ArcherID = ? GROUP BY s.ScoreID, r.RoundName, s.ScoreDateTime, s.Status ',
        'ORDER BY ', v_order, ', s.ScoreID');
    SET @archer = p_archer;
    PREPARE stmt FROM @sql;
    EXECUTE stmt USING @archer;
    DEALLOCATE PREPARE stmt;
END//

CREATE PROCEDURE sp_search_archer(IN p_name VARCHAR(30))
SQL SECURITY DEFINER
BEGIN
    IF p_name IS NULL OR CHAR_LENGTH(TRIM(p_name)) = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Name is required.';
    END IF;
    IF p_name NOT REGEXP '^[[:alpha:] ''-]+$' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Name contains invalid characters.';
    END IF;
    SET @pattern = CONCAT(p_name, '%');
    PREPARE stmt FROM
        'SELECT ArcherID, FirstName, LastName FROM PublicArcherView WHERE LastName LIKE ? OR FirstName LIKE ?';
    EXECUTE stmt USING @pattern, @pattern;
    DEALLOCATE PREPARE stmt;
END//

DELIMITER ;

CREATE ROLE IF NOT EXISTS ArcheryArcherRole;
CREATE ROLE IF NOT EXISTS ArcheryRecorderRole;
CREATE ROLE IF NOT EXISTS ArcheryAppRole;

GRANT SELECT ON PublicArcherView TO ArcheryArcherRole, ArcheryRecorderRole;
GRANT SELECT ON CompetitionResultsView TO ArcheryArcherRole, ArcheryRecorderRole;
GRANT SELECT ON ChampionshipStandingsView TO ArcheryArcherRole, ArcheryRecorderRole;
GRANT SELECT ON RoundDefinitionView TO ArcheryArcherRole, ArcheryRecorderRole;
GRANT SELECT ON EquivalentRoundHistoryView TO ArcheryArcherRole, ArcheryRecorderRole;
GRANT SELECT ON CompetitionRoundView TO ArcheryArcherRole, ArcheryRecorderRole;
GRANT SELECT ON Equipment TO ArcheryArcherRole, ArcheryRecorderRole;
GRANT SELECT ON Class TO ArcheryArcherRole, ArcheryRecorderRole;
GRANT SELECT ON `Round` TO ArcheryArcherRole;
GRANT SELECT ON Competition TO ArcheryArcherRole;
GRANT SELECT ON ArcheryRange TO ArcheryArcherRole;
GRANT SELECT ON Equivalency TO ArcheryArcherRole, ArcheryRecorderRole;
GRANT EXECUTE ON PROCEDURE sp_search_archer TO ArcheryArcherRole, ArcheryRecorderRole, ArcheryAppRole;

GRANT SELECT ON ScorecardReviewView TO ArcheryRecorderRole;
GRANT SELECT ON ScoreArrowDetailView TO ArcheryRecorderRole;
GRANT SELECT, INSERT, UPDATE ON Archer TO ArcheryRecorderRole;
GRANT SELECT, INSERT, UPDATE ON `Round` TO ArcheryRecorderRole;
GRANT SELECT, INSERT, UPDATE ON ArcheryRange TO ArcheryRecorderRole;
GRANT SELECT, INSERT, UPDATE ON Competition TO ArcheryRecorderRole;
GRANT EXECUTE ON PROCEDURE sp_set_score_status TO ArcheryRecorderRole;
GRANT EXECUTE ON PROCEDURE sp_record_score TO ArcheryRecorderRole, ArcheryAppRole;
GRANT EXECUTE ON PROCEDURE sp_record_end TO ArcheryRecorderRole, ArcheryAppRole;
GRANT EXECUTE ON PROCEDURE sp_record_arrow TO ArcheryRecorderRole, ArcheryAppRole;
GRANT EXECUTE ON PROCEDURE sp_my_scores TO ArcheryAppRole;
