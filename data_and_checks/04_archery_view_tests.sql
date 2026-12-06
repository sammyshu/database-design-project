-- Archery club view tests
-- Each check counts rows that break a rule. Every count should be 0.

DROP TEMPORARY TABLE IF EXISTS ViewCheckSummary;

CREATE TEMPORARY TABLE ViewCheckSummary AS
SELECT Check_, Rule_, Violations
FROM (
  -- Privacy
  SELECT 'V01' AS Check_, 'PublicArcherView exists' AS Rule_,
         1 - (SELECT COUNT(*) FROM information_schema.VIEWS
              WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'PublicArcherView') AS Violations
  UNION ALL
  SELECT 'V02', 'No view shows DateOfBirth',
         (SELECT COUNT(*) FROM information_schema.COLUMNS c
          JOIN information_schema.VIEWS v
            ON v.TABLE_SCHEMA = c.TABLE_SCHEMA AND v.TABLE_NAME = c.TABLE_NAME
          WHERE c.TABLE_SCHEMA = DATABASE() AND c.COLUMN_NAME = 'DateOfBirth')

  -- Scorecards
  UNION ALL
  SELECT 'V03', 'ScorecardReviewView has exactly one row per score',
         ABS((SELECT COUNT(*) FROM Score) - (SELECT COUNT(*) FROM ScorecardReviewView))
  UNION ALL
  SELECT 'V04', 'Scorecard total equals the sum of its arrows',
         (SELECT COUNT(*) FROM ScorecardReviewView v
          LEFT JOIN (SELECT e.ScoreID, SUM(a.ArrowValue) AS Points
                     FROM ArcheryEnd e JOIN Arrow a ON a.ArcheryEndID = e.ArcheryEndID
                     GROUP BY e.ScoreID) r ON r.ScoreID = v.ScoreID
          WHERE NOT (v.TotalPoints <=> r.Points))
  UNION ALL
  SELECT 'V05', 'A complete card has every arrow of its round',
         (SELECT COUNT(*) FROM ScorecardReviewView
          WHERE IsComplete = 1 AND RecordedArrows <> ExpectedArrows)

  -- Official scores
  UNION ALL
  SELECT 'V06', 'History holds only approved, complete, correct-round, eligible cards',
         (SELECT COUNT(*) FROM ArcherScoreHistoryView h
          JOIN ScorecardReviewView v ON v.ScoreID = h.ScoreID
          WHERE v.Status <> 'APPROVED' OR v.IsComplete <> 1
             OR v.RoundCheck <> 'OK' OR v.EligibilityCheck <> 'OK')
  UNION ALL
  SELECT 'V07', 'Every eligible approved card is in the history',
         (SELECT COUNT(*) FROM ScorecardReviewView v
          LEFT JOIN ArcherScoreHistoryView h ON h.ScoreID = v.ScoreID
          WHERE v.Status = 'APPROVED' AND v.IsComplete = 1 AND v.RoundCheck = 'OK'
            AND v.EligibilityCheck = 'OK' AND h.ScoreID IS NULL)

  -- Personal and club bests
  UNION ALL
  SELECT 'V08', 'No score beats the personal best for its archer and round',
         (SELECT COUNT(*) FROM ArcherScoreHistoryView h
          JOIN PersonalBestView p ON p.ArcherID = h.ArcherID AND p.RoundID = h.RoundID
          WHERE h.TotalPoints > p.TotalPoints)
  UNION ALL
  SELECT 'V09', 'Every archer and round in the history has a personal best',
         (SELECT COUNT(*) FROM (SELECT DISTINCT ArcherID, RoundID FROM ArcherScoreHistoryView) h
          LEFT JOIN PersonalBestView p ON p.ArcherID = h.ArcherID AND p.RoundID = h.RoundID
          WHERE p.ScoreID IS NULL)
  UNION ALL
  SELECT 'V10', 'No personal best beats the club record for its round',
         (SELECT COUNT(*) FROM PersonalBestView p
          JOIN ClubRecordView c ON c.RoundID = p.RoundID
          WHERE p.TotalPoints > c.TotalPoints)
  UNION ALL
  SELECT 'V11', 'No score beats the club record for its round and category',
         (SELECT COUNT(*) FROM ArcherScoreHistoryView h
          JOIN ClubRecordByCategoryView c
            ON c.RoundID = h.RoundID AND c.ClassID = h.ClassID AND c.EquipmentID = h.EquipmentID
          WHERE h.TotalPoints > c.TotalPoints)

  -- Competitions and championship
  UNION ALL
  SELECT 'V12', 'CompetitionRoundView has one row per competition, class and equipment',
         ABS((SELECT COUNT(*) FROM CompetitionRoundView)
             - (SELECT COUNT(*) FROM Competition) * (SELECT COUNT(*) FROM Class)
               * (SELECT COUNT(*) FROM Equipment))
  UNION ALL
  SELECT 'V13', 'No category has two equivalency rules active on one competition date',
         (SELECT COUNT(*) FROM CompetitionRoundView WHERE RuleSource = 'AMBIGUOUS')
  UNION ALL
  SELECT 'V14', 'One placing per archer per competition and category',
         (SELECT COUNT(*) FROM (SELECT CompetitionID, ClassID, EquipmentID, ArcherID
                                FROM CompetitionResultsView
                                GROUP BY CompetitionID, ClassID, EquipmentID, ArcherID
                                HAVING COUNT(*) > 1) d)
  UNION ALL
  SELECT 'V15', 'Every result was shot on the required round',
         (SELECT COUNT(*) FROM CompetitionResultsView r
          JOIN CompetitionRoundView c
            ON c.CompetitionID = r.CompetitionID AND c.ClassID = r.ClassID
           AND c.EquipmentID = r.EquipmentID
          WHERE NOT (c.RequiredRoundID <=> r.RoundID))
  UNION ALL
  SELECT 'V16', 'Each category''s placings start at 1',
         (SELECT COUNT(*) FROM (SELECT CompetitionID, ClassID, EquipmentID
                                FROM CompetitionResultsView
                                GROUP BY CompetitionID, ClassID, EquipmentID
                                HAVING MIN(CompetitionPlace) <> 1) d)
  UNION ALL
  SELECT 'V17', 'Championship totals equal the sum of the counted results',
         (SELECT COUNT(*) FROM ChampionshipStandingsView t
          LEFT JOIN (SELECT YEAR(CompetitionDate) AS Yr, ClassID, EquipmentID, ArcherID,
                            SUM(TotalPoints) AS Points, COUNT(*) AS Events
                     FROM CompetitionResultsView WHERE IsChampionship = 1
                     GROUP BY YEAR(CompetitionDate), ClassID, EquipmentID, ArcherID) x
            ON x.Yr = t.ChampionshipYear AND x.ClassID = t.ClassID
           AND x.EquipmentID = t.EquipmentID AND x.ArcherID = t.ArcherID
          WHERE NOT (t.ChampionshipPoints <=> x.Points) OR NOT (t.EventsCounted <=> x.Events))
  UNION ALL
  SELECT 'V18', 'Only championship competitions count toward the championship',
         ABS((SELECT COUNT(*) FROM CompetitionResultsView WHERE IsChampionship = 1)
             - (SELECT COALESCE(SUM(EventsCounted), 0) FROM ChampionshipStandingsView))
) AS checks;

SELECT Check_, Rule_, Violations
FROM ViewCheckSummary
ORDER BY Check_;

SELECT COUNT(*)            AS ChecksRun,
       SUM(Violations > 0) AS ChecksFailed,
       CASE WHEN SUM(Violations) = 0
            THEN CONCAT('PASS - all ', COUNT(*), ' view checks returned no violations')
            ELSE CONCAT('FAIL - ', SUM(Violations > 0), ' of ', COUNT(*), ' view checks failed')
       END                 AS Verdict
FROM ViewCheckSummary;


-- Use cases

-- Archer's official scores for 2026, highest first.
SELECT ScoreDateTime, RoundName, EquipmentName, TotalPoints
FROM ArcherScoreHistoryView
WHERE ArcherID = 2 AND ScoreDateTime >= '2026-01-01' AND ScoreDateTime < '2027-01-01'
ORDER BY TotalPoints DESC, ScoreDateTime DESC;

-- Results of a competition.
SELECT ClassName, EquipmentName, CompetitionPlace, FirstName, LastName,
       RoundName, TotalPoints, Tens, Xs
FROM CompetitionResultsView
WHERE CompetitionID = (SELECT MIN(CompetitionID) FROM CompetitionResultsView)
ORDER BY ClassID, EquipmentID, CompetitionPlace;

-- Staged scorecards awaiting the recorder.
SELECT ScoreID, ScoreDateTime, FirstName, LastName, RoundName, RoundCheck, EligibilityCheck
FROM ScorecardReviewView WHERE Status = 'STAGED' ORDER BY ScoreDateTime;

-- Archer's personal bests.
SELECT RoundName, TotalPoints, ScoreDateTime FROM PersonalBestView
WHERE ArcherID = 2 ORDER BY RoundName;

-- 2026 championship winners.
SELECT ClassName, EquipmentName, ChampionshipPlace, FirstName, LastName,
       EventsCounted, ChampionshipPoints
FROM ChampionshipStandingsView
WHERE ChampionshipYear = 2026 AND ChampionshipPlace = 1
ORDER BY ClassID, EquipmentID;
