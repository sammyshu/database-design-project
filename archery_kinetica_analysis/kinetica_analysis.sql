-- Row counts
SELECT 'Archer' AS TableName, COUNT(*) AS NumRows FROM Archer
UNION ALL SELECT 'Score', COUNT(*) FROM Score
UNION ALL SELECT 'ArcheryEnd', COUNT(*) FROM ArcheryEnd
UNION ALL SELECT 'Arrow', COUNT(*) FROM Arrow;

CREATE VIEW round_arrows AS
SELECT RoundID, SUM(NumberOfEnds) * 6 AS ArrowsNeeded
FROM ArcheryRange
GROUP BY RoundID;

CREATE VIEW score_totals AS
SELECT s.ScoreID, s.ArcherID, s.RoundID, s.EquipmentID, s.ClassID, s.CompetitionID,
       s.ScoreDateTime, s.Status,
       SUM(a.ArrowValue) AS TotalScore,
       COUNT(a.ArrowID) AS ArrowsShot,
       AVG(a.ArrowValue) AS AvgArrow
FROM Score s
JOIN ArcheryEnd e ON e.ScoreID = s.ScoreID
JOIN Arrow a ON a.ArcheryEndID = e.ArcheryEndID
GROUP BY s.ScoreID, s.ArcherID, s.RoundID, s.EquipmentID, s.ClassID, s.CompetitionID,
         s.ScoreDateTime, s.Status;

CREATE VIEW complete_scores AS
SELECT t.*
FROM score_totals t
JOIN round_arrows r ON r.RoundID = t.RoundID
WHERE t.ArrowsShot = r.ArrowsNeeded;

-- Average by equipment
SELECT q.EquipmentName,
       COUNT(*) AS Scores,
       ROUND(AVG(c.AvgArrow), 2) AS AvgArrowValue
FROM complete_scores c
JOIN Equipment q ON q.EquipmentID = c.EquipmentID
WHERE c.Status = 'APPROVED'
GROUP BY q.EquipmentName
ORDER BY AvgArrowValue DESC;

-- Average by distance and equipment
SELECT r.Distance, q.EquipmentName,
       COUNT(*) AS Arrows,
       ROUND(AVG(a.ArrowValue), 2) AS AvgArrowValue
FROM Arrow a
JOIN ArcheryEnd e ON e.ArcheryEndID = a.ArcheryEndID
JOIN ArcheryRange r ON r.ArcheryRangeID = e.ArcheryRangeID
JOIN Score s ON s.ScoreID = e.ScoreID
JOIN Equipment q ON q.EquipmentID = s.EquipmentID
WHERE s.Status = 'APPROVED'
GROUP BY r.Distance, q.EquipmentName
ORDER BY q.EquipmentName, r.Distance;

-- Club best per round and class
SELECT RoundName, ClassName, ArcherID, TotalScore
FROM (
    SELECT rd.RoundName, cl.ClassName, c.ArcherID, c.TotalScore,
           RANK() OVER (PARTITION BY c.RoundID, c.ClassID ORDER BY c.TotalScore DESC) AS Pos
    FROM complete_scores c
    JOIN Round rd ON rd.RoundID = c.RoundID
    JOIN Class cl ON cl.ClassID = c.ClassID
    WHERE c.Status = 'APPROVED'
) best
WHERE Pos = 1
ORDER BY RoundName, ClassName;

-- Yearly trend per equipment
SELECT YEAR(c.ScoreDateTime) AS ScoreYear, q.EquipmentName,
       COUNT(*) AS Scores,
       ROUND(AVG(c.AvgArrow), 2) AS AvgArrowValue
FROM complete_scores c
JOIN Equipment q ON q.EquipmentID = c.EquipmentID
WHERE c.Status = 'APPROVED'
GROUP BY YEAR(c.ScoreDateTime), q.EquipmentName
ORDER BY q.EquipmentName, ScoreYear;

-- Championship top 3 per year and category
SELECT ScoreYear, ClassName, EquipmentName, ArcherID, AvgArrowValue, Pos
FROM (
    SELECT YEAR(c.ScoreDateTime) AS ScoreYear, cl.ClassName, q.EquipmentName, c.ArcherID,
           ROUND(AVG(c.AvgArrow), 2) AS AvgArrowValue,
           RANK() OVER (PARTITION BY YEAR(c.ScoreDateTime), c.ClassID, c.EquipmentID
                        ORDER BY AVG(c.AvgArrow) DESC) AS Pos
    FROM complete_scores c
    JOIN Competition co ON co.CompetitionID = c.CompetitionID
    JOIN Class cl ON cl.ClassID = c.ClassID
    JOIN Equipment q ON q.EquipmentID = c.EquipmentID
    WHERE c.Status = 'APPROVED' AND co.IsChampionship = 1
    GROUP BY YEAR(c.ScoreDateTime), c.ClassID, c.EquipmentID, cl.ClassName, q.EquipmentName, c.ArcherID
) ranked
WHERE Pos <= 3
ORDER BY ScoreYear, ClassName, EquipmentName, Pos;

-- Staged scores far above their category average (z-score >= 2)
SELECT st.ScoreID, st.ArcherID, cl.ClassName, q.EquipmentName,
       ROUND(st.AvgArrow, 2) AS AvgArrow,
       ROUND(p.PeerAvg, 2) AS CategoryAvg,
       ROUND((st.AvgArrow - p.PeerAvg) / p.PeerStd, 2) AS ZScore,
       CASE WHEN (st.AvgArrow - p.PeerAvg) / p.PeerStd >= 2 THEN 'CHECK BEFORE APPROVING'
            ELSE 'normal' END AS Flag
FROM complete_scores st
JOIN (
    SELECT ClassID, EquipmentID,
           AVG(AvgArrow) AS PeerAvg,
           STDDEV(AvgArrow) AS PeerStd,
           COUNT(*) AS PeerScores
    FROM complete_scores
    WHERE Status = 'APPROVED'
    GROUP BY ClassID, EquipmentID
) p ON p.ClassID = st.ClassID AND p.EquipmentID = st.EquipmentID
JOIN Class cl ON cl.ClassID = st.ClassID
JOIN Equipment q ON q.EquipmentID = st.EquipmentID
WHERE st.Status = 'STAGED' AND p.PeerScores >= 5 AND p.PeerStd > 0
ORDER BY ZScore DESC;
