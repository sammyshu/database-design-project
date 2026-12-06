-- Archery club views (MySQL 8.0+ / MariaDB 10.2+)

-- Archer details visible to other archers. Date of birth is excluded for privacy.
CREATE OR REPLACE VIEW PublicArcherView AS
SELECT a.ArcherID, a.FirstName, a.LastName, a.Gender,
       a.DefaultEquipmentID, eq.EquipmentName AS DefaultEquipmentName
FROM Archer AS a
LEFT JOIN Equipment AS eq ON eq.EquipmentID = a.DefaultEquipmentID;

-- Ranges that make up each round.
CREATE OR REPLACE VIEW RoundDefinitionView AS
SELECT r.RoundID, r.RoundName, g.ArcheryRangeID, g.RangeNumber,
       g.Distance AS DistanceMetres, g.FaceSize, g.NumberOfEnds,
       g.NumberOfEnds * 6 AS ArrowsInRange,
       SUM(g.NumberOfEnds) OVER (PARTITION BY r.RoundID) AS EndsInRound,
       SUM(g.NumberOfEnds * 6) OVER (PARTITION BY r.RoundID) AS ArrowsInRound
FROM `Round` AS r
JOIN ArcheryRange AS g ON g.RoundID = r.RoundID;

-- Equivalent round rules and the dates they apply. A NULL ValidTo means still in force.
CREATE OR REPLACE VIEW EquivalentRoundHistoryView AS
SELECT e.BaseRoundID, b.RoundName AS BaseRoundName,
       e.ClassID, cl.ClassName, e.EquipmentID, eq.EquipmentName,
       e.EquivRoundID, r.RoundName AS EquivRoundName, e.ValidFrom, e.ValidTo
FROM Equivalency AS e
JOIN `Round` AS b ON b.RoundID = e.BaseRoundID
JOIN `Round` AS r ON r.RoundID = e.EquivRoundID
JOIN Class AS cl ON cl.ClassID = e.ClassID
JOIN Equipment AS eq ON eq.EquipmentID = e.EquipmentID;

-- The round each category must shoot at each competition. An equivalent round active
-- on the competition date applies; otherwise the base round applies.
CREATE OR REPLACE VIEW CompetitionRoundView AS
WITH active_rules AS (
    SELECT c.CompetitionID, e.ClassID, e.EquipmentID,
           COUNT(*) AS MatchingRules, MIN(e.EquivRoundID) AS EquivRoundID
    FROM Competition AS c
    JOIN Equivalency AS e ON e.BaseRoundID = c.BaseRoundID
                         AND e.ValidFrom <= c.CompetitionDate
                         AND (e.ValidTo IS NULL OR e.ValidTo >= c.CompetitionDate)
    GROUP BY c.CompetitionID, e.ClassID, e.EquipmentID
)
SELECT c.CompetitionID, c.CompetitionName, c.CompetitionDate, c.IsChampionship,
       c.BaseRoundID, b.RoundName AS BaseRoundName,
       cl.ClassID, cl.ClassName, eq.EquipmentID, eq.EquipmentName,
       r.RoundID AS RequiredRoundID, r.RoundName AS RequiredRoundName,
       CASE WHEN ar.MatchingRules IS NULL THEN 'BASE'
            WHEN ar.MatchingRules = 1 THEN 'EQUIVALENT'
            ELSE 'AMBIGUOUS' END AS RuleSource
FROM Competition AS c
JOIN `Round` AS b ON b.RoundID = c.BaseRoundID
CROSS JOIN Class AS cl
CROSS JOIN Equipment AS eq
LEFT JOIN active_rules AS ar ON ar.CompetitionID = c.CompetitionID
                            AND ar.ClassID = cl.ClassID AND ar.EquipmentID = eq.EquipmentID
LEFT JOIN `Round` AS r ON r.RoundID = CASE WHEN ar.MatchingRules IS NULL THEN c.BaseRoundID
                                          WHEN ar.MatchingRules = 1 THEN ar.EquivRoundID END;

-- Every arrow of every scorecard.
CREATE OR REPLACE VIEW ScoreArrowDetailView AS
SELECT s.ScoreID, s.ArcherID, s.Status, s.RoundID, g.ArcheryRangeID,
       g.RangeNumber, g.Distance AS DistanceMetres, g.FaceSize,
       en.ArcheryEndID, en.EndNumber, a.ArrowID, a.ArrowNumber, a.ArrowValue
FROM Score AS s
JOIN ArcheryEnd AS en ON en.ScoreID = s.ScoreID
JOIN ArcheryRange AS g ON g.ArcheryRangeID = en.ArcheryRangeID
JOIN Arrow AS a ON a.ArcheryEndID = en.ArcheryEndID;

-- One row per scorecard, any status, with totals and validity checks for the recorder.
CREATE OR REPLACE VIEW ScorecardReviewView AS
WITH round_sizes AS (
    SELECT RoundID, COUNT(*) AS ExpectedRanges, SUM(NumberOfEnds) AS ExpectedEnds
    FROM ArcheryRange
    GROUP BY RoundID
), end_totals AS (
    SELECT en.ArcheryEndID, en.ScoreID, g.RoundID, en.EndNumber, g.NumberOfEnds,
           COUNT(a.ArrowID) AS ArrowsInEnd, SUM(a.ArrowValue) AS EndPoints,
           SUM(a.ArrowValue = 10) AS EndTens
    FROM ArcheryEnd AS en
    JOIN ArcheryRange AS g ON g.ArcheryRangeID = en.ArcheryRangeID
    LEFT JOIN Arrow AS a ON a.ArcheryEndID = en.ArcheryEndID
    GROUP BY en.ArcheryEndID, en.ScoreID, g.RoundID, en.EndNumber, g.NumberOfEnds
), card_totals AS (
    SELECT s.ScoreID, COUNT(e.ArcheryEndID) AS RecordedEnds,
           COALESCE(SUM(e.ArrowsInEnd), 0) AS RecordedArrows, SUM(e.EndPoints) AS TotalPoints,
           COALESCE(SUM(e.EndTens), 0) AS Tens,
           SUM(CASE WHEN e.RoundID = s.RoundID AND e.EndNumber BETWEEN 1 AND e.NumberOfEnds
                         AND e.ArrowsInEnd = 6 THEN 1 ELSE 0 END) AS CompleteEndsInRound
    FROM Score AS s
    LEFT JOIN end_totals AS e ON e.ScoreID = s.ScoreID
    GROUP BY s.ScoreID
)
SELECT s.ScoreID, s.Status, s.ScoreDateTime, s.ArcherID, a.FirstName, a.LastName,
       s.RoundID, r.RoundName, s.ClassID, cl.ClassName, s.EquipmentID, eq.EquipmentName,
       a.DefaultEquipmentID, de.EquipmentName AS CurrentDefaultEquipmentName,
       s.CompetitionID, c.CompetitionName, c.CompetitionDate, c.IsChampionship,
       c.BaseRoundID, cr.RequiredRoundID, cr.RequiredRoundName,
       COALESCE(rs.ExpectedEnds, 0) AS ExpectedEnds, ct.RecordedEnds, ct.CompleteEndsInRound,
       COALESCE(rs.ExpectedEnds * 6, 0) AS ExpectedArrows, ct.RecordedArrows, ct.TotalPoints,
       ct.Tens,
       CASE WHEN ct.RecordedEnds = rs.ExpectedEnds AND ct.CompleteEndsInRound = rs.ExpectedEnds
            THEN 1 ELSE 0 END AS IsComplete,
       CASE WHEN a.Gender <> cl.Gender THEN 'WRONG_GENDER'
            WHEN a.DateOfBirth > DATE(s.ScoreDateTime) THEN 'SHOT_BEFORE_BIRTH'
            WHEN cl.MinAge IS NOT NULL
                 AND TIMESTAMPDIFF(YEAR, a.DateOfBirth, DATE(s.ScoreDateTime)) < cl.MinAge
                 THEN 'TOO_YOUNG_FOR_CLASS'
            WHEN cl.MaxAge IS NOT NULL
                 AND TIMESTAMPDIFF(YEAR, a.DateOfBirth, DATE(s.ScoreDateTime)) > cl.MaxAge
                 THEN 'TOO_OLD_FOR_CLASS'
            WHEN s.CompetitionID IS NOT NULL AND DATE(s.ScoreDateTime) <> c.CompetitionDate
                 THEN 'NOT_ON_COMPETITION_DATE'
            ELSE 'OK' END AS EligibilityCheck,
       CASE WHEN s.EquipmentID IS NULL THEN 'MISSING_EQUIPMENT'
            WHEN s.CompetitionID IS NULL THEN
                CASE WHEN rs.ExpectedRanges = 1 AND rs.ExpectedEnds = 6 THEN 'OK'
                     ELSE 'INVALID_PRACTICE_ROUND' END
            WHEN cr.RuleSource = 'AMBIGUOUS' THEN 'AMBIGUOUS_EQUIVALENCY'
            WHEN cr.RequiredRoundID = s.RoundID THEN 'OK'
            ELSE 'WRONG_COMPETITION_ROUND' END AS RoundCheck
FROM Score AS s
JOIN Archer AS a ON a.ArcherID = s.ArcherID
JOIN `Round` AS r ON r.RoundID = s.RoundID
JOIN Class AS cl ON cl.ClassID = s.ClassID
JOIN card_totals AS ct ON ct.ScoreID = s.ScoreID
LEFT JOIN Equipment AS eq ON eq.EquipmentID = s.EquipmentID
LEFT JOIN Equipment AS de ON de.EquipmentID = a.DefaultEquipmentID
LEFT JOIN Competition AS c ON c.CompetitionID = s.CompetitionID
LEFT JOIN CompetitionRoundView AS cr ON cr.CompetitionID = s.CompetitionID
                                    AND cr.ClassID = s.ClassID AND cr.EquipmentID = s.EquipmentID
LEFT JOIN round_sizes AS rs ON rs.RoundID = s.RoundID;

-- Official scores: approved, complete, correct round and eligible class.
CREATE OR REPLACE VIEW ArcherScoreHistoryView AS
SELECT ScoreID, ArcherID, FirstName, LastName, ScoreDateTime, RoundID, RoundName,
       ClassID, ClassName, EquipmentID, EquipmentName, CompetitionID, CompetitionName,
       CompetitionDate, IsChampionship, BaseRoundID, RecordedArrows, TotalPoints, Tens
FROM ScorecardReviewView
WHERE Status = 'APPROVED' AND IsComplete = 1 AND RoundCheck = 'OK'
  AND EligibilityCheck = 'OK';

-- Each archer's best score per round. Equal best scores are all kept.
CREATE OR REPLACE VIEW PersonalBestView AS
WITH bests AS (
    SELECT h.*, MAX(h.TotalPoints) OVER (PARTITION BY h.ArcherID, h.RoundID) AS BestPoints
    FROM ArcherScoreHistoryView AS h
)
SELECT ScoreID, ArcherID, FirstName, LastName, RoundID, RoundName, ScoreDateTime,
       ClassID, ClassName, EquipmentID, EquipmentName, CompetitionID, TotalPoints
FROM bests
WHERE TotalPoints = BestPoints;

-- The club's best score per round.
CREATE OR REPLACE VIEW ClubRecordView AS
WITH round_maxima AS (
    SELECT p.*, MAX(p.TotalPoints) OVER (PARTITION BY p.RoundID) AS RecordPoints
    FROM PersonalBestView AS p
)
SELECT ScoreID, ArcherID, FirstName, LastName, RoundID, RoundName, ScoreDateTime,
       ClassID, ClassName, EquipmentID, EquipmentName, CompetitionID, TotalPoints
FROM round_maxima
WHERE TotalPoints = RecordPoints;

-- The club's best score per round within each class and equipment category.
CREATE OR REPLACE VIEW ClubRecordByCategoryView AS
WITH category_maxima AS (
    SELECT h.*, MAX(h.TotalPoints) OVER (PARTITION BY h.RoundID, h.ClassID, h.EquipmentID)
               AS RecordPoints
    FROM ArcherScoreHistoryView AS h
)
SELECT ScoreID, ArcherID, FirstName, LastName, RoundID, RoundName, ClassID, ClassName,
       EquipmentID, EquipmentName, ScoreDateTime, CompetitionID, TotalPoints
FROM category_maxima
WHERE TotalPoints = RecordPoints;

-- Competition placings per category. Ties on points are broken by the most 10s.
CREATE OR REPLACE VIEW CompetitionResultsView AS
WITH entries AS (
    SELECT h.*, ROW_NUMBER() OVER (
        PARTITION BY h.CompetitionID, h.ClassID, h.EquipmentID, h.ArcherID
        ORDER BY h.TotalPoints DESC, h.Tens DESC, h.ScoreDateTime, h.ScoreID
    ) AS AttemptNumberByScore
    FROM ArcherScoreHistoryView AS h
    WHERE h.CompetitionID IS NOT NULL
)
SELECT CompetitionID, CompetitionName, CompetitionDate, IsChampionship, BaseRoundID,
       ClassID, ClassName, EquipmentID, EquipmentName, ArcherID, FirstName, LastName,
       ScoreID, ScoreDateTime, RoundID, RoundName, TotalPoints, Tens,
       RANK() OVER (PARTITION BY CompetitionID, ClassID, EquipmentID
                    ORDER BY TotalPoints DESC, Tens DESC) AS CompetitionPlace
FROM entries
WHERE AttemptNumberByScore = 1;

-- Club championship standings: total of each archer's scores from championship
-- competitions in the calendar year, per category.
CREATE OR REPLACE VIEW ChampionshipStandingsView AS
WITH totals AS (
    SELECT YEAR(CompetitionDate) AS ChampionshipYear, ClassID, ClassName,
           EquipmentID, EquipmentName, ArcherID, FirstName, LastName,
           COUNT(*) AS EventsCounted, SUM(TotalPoints) AS ChampionshipPoints
    FROM CompetitionResultsView
    WHERE IsChampionship = 1
    GROUP BY YEAR(CompetitionDate), ClassID, ClassName, EquipmentID, EquipmentName,
             ArcherID, FirstName, LastName
)
SELECT t.*, RANK() OVER (PARTITION BY t.ChampionshipYear, t.ClassID, t.EquipmentID
                         ORDER BY t.ChampionshipPoints DESC) AS ChampionshipPlace
FROM totals AS t;

/* Example queries

-- Archer's scores for a round in a date range, highest first.
SELECT ScoreID, ScoreDateTime, RoundName, EquipmentName, TotalPoints
FROM ArcherScoreHistoryView
WHERE ArcherID = 7 AND RoundID = 3
  AND ScoreDateTime >= '2026-03-01' AND ScoreDateTime < '2026-04-01'
ORDER BY TotalPoints DESC, ScoreDateTime DESC, ScoreID;

-- Round definition, equivalent rules and required rounds.
SELECT * FROM RoundDefinitionView WHERE RoundID = 3 ORDER BY RangeNumber;
SELECT * FROM EquivalentRoundHistoryView
WHERE BaseRoundID = 3 AND ClassID = 2 AND EquipmentID = 1
  AND ValidFrom <= '2026-03-15' AND (ValidTo IS NULL OR ValidTo >= '2026-03-15');
SELECT * FROM CompetitionRoundView WHERE CompetitionID = 9 ORDER BY ClassID, EquipmentID;

-- Recorder queue: staged cards and approved cards that fail a check.
SELECT ScoreID, ArcherID, Status, EquipmentName, CurrentDefaultEquipmentName, RoundName,
       RequiredRoundName, RoundCheck, EligibilityCheck, RecordedArrows, ExpectedArrows,
       IsComplete, TotalPoints
FROM ScorecardReviewView
WHERE Status = 'STAGED'
   OR (Status = 'APPROVED' AND (IsComplete = 0 OR RoundCheck <> 'OK' OR EligibilityCheck <> 'OK'))
ORDER BY ScoreDateTime, ScoreID;

-- Arrow-by-arrow scorecard.
SELECT * FROM ScoreArrowDetailView WHERE ScoreID = 42
ORDER BY RangeNumber, EndNumber, ArrowNumber;

-- Personal bests and club records.
SELECT * FROM PersonalBestView WHERE ArcherID = 7 AND RoundID = 3 ORDER BY ScoreDateTime, ScoreID;
SELECT * FROM ClubRecordView WHERE RoundID = 3 ORDER BY ScoreDateTime, ScoreID;
SELECT * FROM ClubRecordByCategoryView WHERE RoundID = 3 ORDER BY ClassID, EquipmentID;

-- Scorecards that break a class or date rule.
SELECT ScoreID, Status, ClassName, EligibilityCheck
FROM ScorecardReviewView WHERE EligibilityCheck <> 'OK' ORDER BY ScoreID;

-- Public archer list.
SELECT * FROM PublicArcherView ORDER BY LastName, FirstName;

-- Competition results.
SELECT * FROM CompetitionResultsView WHERE CompetitionID = 9
ORDER BY ClassID, EquipmentID, CompetitionPlace, ArcherID;

-- Scores counted toward the 2026 championship.
SELECT CompetitionID, CompetitionName, CompetitionDate, ClassID, EquipmentID,
       ArcherID, ScoreID, RoundID, RoundName, TotalPoints
FROM CompetitionResultsView
WHERE IsChampionship = 1 AND CompetitionDate >= '2026-01-01' AND CompetitionDate < '2027-01-01'
ORDER BY CompetitionDate, CompetitionID, ClassID, EquipmentID, ArcherID;

-- 2026 championship standings.
SELECT * FROM ChampionshipStandingsView WHERE ChampionshipYear = 2026
ORDER BY ClassID, EquipmentID, ChampionshipPlace, ArcherID;
*/
