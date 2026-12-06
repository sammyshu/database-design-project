# Use Cases and SQL

## 1. How we chose them
The brief talks about two kinds of people who use the database. Archers want to look at their own scores, enter new ones and see how the club did. The club recorder looks after the data: adding archers, rounds and competitions, checking staged scores and approving them. We went through what the brief says each of them needs to be able to do and wrote each one up as a use case.

Each use case below has a short scenario, the SQL that does it and what it returns on our test data. The test data has 500 archers, 500 scores and 42,453 arrows, so most results are small, but they are real rows from the database. The total for a score is never stored. It is always worked out by adding up the arrows with `SUM(ArrowValue)`, which is why that join shows up in so many of the queries.

Four of the use cases change data (2, 9, 11 and 14). Those run inside a transaction so a score, a round or an equivalency is saved completely or not at all, and never left half done.

## 2. Overview
| # | Who | Use case | Where it comes from in the brief |
|---|---|---|---|
| 1 | Archer | See my scores for a date range and round, sorted by date or by score | "look up their own scores over time ... restrict the number of scores by date range and by the type of round ... sorted by date and score" |
| 2 | Archer | Stage a new score from a hand-held device | "enter their scores into a staging table" |
| 3 | Archer | Look up the definition of a round | "look up definitions of rounds" |
| 4 | Archer | Find equivalent rounds, now and in the past | "find out equivalent rounds" and "there needs to be a history" |
| 5 | Archer | See the results of a competition | "see how everyone has placed and who shot what score" |
| 6 | Archer | See the club championship results | "look up the club championship results" |
| 7 | Archer | Find my personal best for a round | "an archer's best score for a round (a PB or personal best)" |
| 8 | Archer | Find the club's best score for a round and who shot it | "the club's best score for a round and the archer who shot it" |
| 9 | Recorder | Add a new round, archer or competition | "enter new archers, new rounds and new competitions" |
| 10 | Recorder | Review the scores waiting to be approved | "add new scores that archers have staged" |
| 11 | Recorder | Approve or reject a staged score | "approving the score as permanent" |
| 12 | Recorder | Check which scores are in a competition and that the right round was shot | "identify which scores participate in a competition", "the correct round is shot" |
| 13 | Recorder | Find an archer's class and default equipment | "identify the archer's class (age, gender)" and "default equipment" |
| 14 | Recorder | Change the equivalent rounds and keep the history | "equivalent rounds have to be time-dependent" |

## 3. The use cases

### Use case 1: See my scores for a date range and round
**Who:** Archer

**Scenario:** Daniel Martinez has been shooting for years and has a long list of scores. He wants to see only what he shot in 2022 on the WA60/1440 round, with the newest first. Later he wants every score he has ever shot, with the highest total at the top. A score he has just staged has no total yet, so the arrows are joined with `LEFT JOIN` to keep it in the list.

```sql
SELECT s.ScoreID, s.ScoreDateTime, r.RoundName, s.Status, SUM(ar.ArrowValue) AS TotalScore
FROM Score s
JOIN Round r ON r.RoundID = s.RoundID
LEFT JOIN ArcheryEnd e ON e.ScoreID = s.ScoreID
LEFT JOIN Arrow ar ON ar.ArcheryEndID = e.ArcheryEndID
WHERE s.ArcherID = 273
  AND s.RoundID = 3
  AND s.ScoreDateTime >= '2022-01-01' AND s.ScoreDateTime < '2023-01-01'
GROUP BY s.ScoreID, s.ScoreDateTime, r.RoundName, s.Status
ORDER BY s.ScoreDateTime DESC;
```
| ScoreID | ScoreDateTime | RoundName | Status | TotalScore |
|---|---|---|---|---|
| 284 | 2022-11-12 10:00:00 | WA60/1440 | APPROVED | 1016 |
| 109 | 2022-01-22 08:30:00 | WA60/1440 | APPROVED | 1032 |

The same archer, all rounds, highest score first:
```sql
SELECT s.ScoreID, s.ScoreDateTime, r.RoundName, s.Status, SUM(ar.ArrowValue) AS TotalScore
FROM Score s
JOIN Round r ON r.RoundID = s.RoundID
LEFT JOIN ArcheryEnd e ON e.ScoreID = s.ScoreID
LEFT JOIN Arrow ar ON ar.ArcheryEndID = e.ArcheryEndID
WHERE s.ArcherID = 273
GROUP BY s.ScoreID, s.ScoreDateTime, r.RoundName, s.Status
ORDER BY TotalScore DESC, s.ScoreDateTime DESC;
```
| ScoreID | ScoreDateTime | RoundName | Status | TotalScore |
|---|---|---|---|---|
| 109 | 2022-01-22 08:30:00 | WA60/1440 | APPROVED | 1032 |
| 284 | 2022-11-12 10:00:00 | WA60/1440 | APPROVED | 1016 |
| 291 | 2023-05-13 09:30:00 | Sydney | APPROVED | 818 |
| 199 | 2024-06-29 10:00:00 | Hobart | APPROVED | 580 |
| 103 | 2021-10-11 08:15:00 | Practice 50m 6e 122cm | REJECTED | 252 |

**Indexes that serve it:** `Score (ArcherID, RoundID, ScoreDateTime)` and `Arrow (ArcheryEndID, ArrowValue)`.

### Use case 2: Stage a new score
**Who:** Archer

**Scenario:** After a practice session on the 70m range Daniel enters his six ends on his phone. The score goes in with the status `STAGED` and no competition, and it waits there until the recorder approves it. A practice score has to be one range of six ends, and the database enforces that with a trigger. The score, its ends and its arrows are saved in one transaction. If any insert fails, none of it is kept. Within each end the arrows are entered highest to lowest, as the brief says.

```sql
START TRANSACTION;

INSERT INTO Score (ArcherID, RoundID, EquipmentID, ClassID, CompetitionID, ScoreDateTime, Status)
VALUES (273, 12, 1, 2, NULL, '2026-12-05 09:30:00', 'STAGED');
SET @score = LAST_INSERT_ID();
SET @range = (SELECT ArcheryRangeID FROM ArcheryRange WHERE RoundID = 12 AND RangeNumber = 1);

INSERT INTO ArcheryEnd (ScoreID, ArcheryRangeID, EndNumber) VALUES (@score, @range, 1);
INSERT INTO Arrow (ArcheryEndID, ArrowNumber, ArrowValue) VALUES (LAST_INSERT_ID(), 1, 10), (LAST_INSERT_ID(), 2, 10), (LAST_INSERT_ID(), 3, 9), (LAST_INSERT_ID(), 4, 9), (LAST_INSERT_ID(), 5, 8), (LAST_INSERT_ID(), 6, 7);
INSERT INTO ArcheryEnd (ScoreID, ArcheryRangeID, EndNumber) VALUES (@score, @range, 2);
INSERT INTO Arrow (ArcheryEndID, ArrowNumber, ArrowValue) VALUES (LAST_INSERT_ID(), 1, 10), (LAST_INSERT_ID(), 2, 9), (LAST_INSERT_ID(), 3, 9), (LAST_INSERT_ID(), 4, 8), (LAST_INSERT_ID(), 5, 8), (LAST_INSERT_ID(), 6, 6);
INSERT INTO ArcheryEnd (ScoreID, ArcheryRangeID, EndNumber) VALUES (@score, @range, 3);
INSERT INTO Arrow (ArcheryEndID, ArrowNumber, ArrowValue) VALUES (LAST_INSERT_ID(), 1, 10), (LAST_INSERT_ID(), 2, 10), (LAST_INSERT_ID(), 3, 9), (LAST_INSERT_ID(), 4, 8), (LAST_INSERT_ID(), 5, 7), (LAST_INSERT_ID(), 6, 7);
INSERT INTO ArcheryEnd (ScoreID, ArcheryRangeID, EndNumber) VALUES (@score, @range, 4);
INSERT INTO Arrow (ArcheryEndID, ArrowNumber, ArrowValue) VALUES (LAST_INSERT_ID(), 1, 9), (LAST_INSERT_ID(), 2, 9), (LAST_INSERT_ID(), 3, 9), (LAST_INSERT_ID(), 4, 8), (LAST_INSERT_ID(), 5, 8), (LAST_INSERT_ID(), 6, 5);
INSERT INTO ArcheryEnd (ScoreID, ArcheryRangeID, EndNumber) VALUES (@score, @range, 5);
INSERT INTO Arrow (ArcheryEndID, ArrowNumber, ArrowValue) VALUES (LAST_INSERT_ID(), 1, 10), (LAST_INSERT_ID(), 2, 10), (LAST_INSERT_ID(), 3, 9), (LAST_INSERT_ID(), 4, 9), (LAST_INSERT_ID(), 5, 7), (LAST_INSERT_ID(), 6, 6);
INSERT INTO ArcheryEnd (ScoreID, ArcheryRangeID, EndNumber) VALUES (@score, @range, 6);
INSERT INTO Arrow (ArcheryEndID, ArrowNumber, ArrowValue) VALUES (LAST_INSERT_ID(), 1, 10), (LAST_INSERT_ID(), 2, 9), (LAST_INSERT_ID(), 3, 8), (LAST_INSERT_ID(), 4, 8), (LAST_INSERT_ID(), 5, 7), (LAST_INSERT_ID(), 6, 7);

COMMIT;
```

Check afterwards. It should show 6 ends, 36 arrows and a total of 302:
```sql
SELECT s.ScoreID, s.Status, COUNT(DISTINCT e.ArcheryEndID) AS Ends, COUNT(ar.ArrowID) AS Arrows, SUM(ar.ArrowValue) AS TotalScore
FROM Score s
JOIN ArcheryEnd e ON e.ScoreID = s.ScoreID
JOIN Arrow ar ON ar.ArcheryEndID = e.ArcheryEndID
WHERE s.ArcherID = 273 AND s.ScoreDateTime = '2026-12-05 09:30:00'
GROUP BY s.ScoreID, s.Status;
```

### Use case 3: Look up the definition of a round
**Who:** Archer

**Scenario:** An archer has heard about the WA900 and wants to know what it involves: how many ranges, at what distance, how many ends and which target face.

```sql
SELECT r.RoundName, ar.RangeNumber, ar.Distance, ar.NumberOfEnds, ar.FaceSize
FROM Round r
JOIN ArcheryRange ar ON ar.RoundID = r.RoundID
WHERE r.RoundName = 'WA900'
ORDER BY ar.RangeNumber;
```
| RoundName | RangeNumber | Distance | NumberOfEnds | FaceSize |
|---|---|---|---|---|
| WA900 | 1 | 60 | 5 | 120cm |
| WA900 | 2 | 50 | 5 | 120cm |
| WA900 | 3 | 40 | 5 | 120cm |

**Index that serves it:** `Round (RoundName)`.

### Use case 4: Find equivalent rounds
**Who:** Archer

**Scenario:** The base round for a competition is WA90/1440, but not every category shoots it. An archer wants to know which round each category shoots on a given date.

```sql
SELECT br.RoundName AS BaseRound, er.RoundName AS EquivalentRound, cl.ClassName, eq.EquipmentName, e.ValidFrom, e.ValidTo
FROM Equivalency e
JOIN Round br ON br.RoundID = e.BaseRoundID
JOIN Round er ON er.RoundID = e.EquivRoundID
JOIN Class cl ON cl.ClassID = e.ClassID
JOIN Equipment eq ON eq.EquipmentID = e.EquipmentID
WHERE e.BaseRoundID = 1
  AND '2026-06-01' BETWEEN e.ValidFrom AND COALESCE(e.ValidTo, '9999-12-31')
ORDER BY cl.ClassID, eq.EquipmentID;
```
| BaseRound | EquivalentRound | ClassName | EquipmentName | ValidFrom | ValidTo |
|---|---|---|---|---|---|
| WA90/1440 | WA70/1440 | Female Open | Recurve | 2020-01-01 | NULL |
| WA90/1440 | AA50/1440 | 60+ Male | Recurve Barebow | 2026-01-01 | NULL |
| WA90/1440 | AA50/1440 | 70+ Female | Longbow | 2020-01-01 | NULL |
| WA90/1440 | AA50/1440 | Under 16 Female | Recurve | 2020-01-01 | NULL |

Archery Australia changes these sometimes, so the history is kept. Here is one category, 60+ Male Recurve Barebow, over time:
```sql
SELECT br.RoundName AS BaseRound, er.RoundName AS EquivalentRound, cl.ClassName, eq.EquipmentName, e.ValidFrom, e.ValidTo
FROM Equivalency e
JOIN Round br ON br.RoundID = e.BaseRoundID
JOIN Round er ON er.RoundID = e.EquivRoundID
JOIN Class cl ON cl.ClassID = e.ClassID
JOIN Equipment eq ON eq.EquipmentID = e.EquipmentID
WHERE e.BaseRoundID = 1 AND e.ClassID = 6 AND e.EquipmentID = 3
ORDER BY e.ValidFrom;
```
| BaseRound | EquivalentRound | ClassName | EquipmentName | ValidFrom | ValidTo |
|---|---|---|---|---|---|
| WA90/1440 | WA60/1440 | 60+ Male | Recurve Barebow | 2020-01-01 | 2025-12-31 |
| WA90/1440 | AA50/1440 | 60+ Male | Recurve Barebow | 2026-01-01 | NULL |

### Use case 5: See the results of a competition
**Who:** Archer

**Scenario:** After a competition archers want to see how everyone placed and who shot what. Archers compete within their own category (class and equipment), so the placing is worked out inside each category. Only approved scores count.

```sql
SELECT cl.ClassName, eq.EquipmentName,
       RANK() OVER (PARTITION BY s.ClassID, s.EquipmentID ORDER BY SUM(ar.ArrowValue) DESC) AS Placing,
       CONCAT(COALESCE(a.FirstName, ''), ' ', COALESCE(a.LastName, '')) AS Archer,
       r.RoundName, SUM(ar.ArrowValue) AS TotalScore
FROM Score s
JOIN Archer a ON a.ArcherID = s.ArcherID
JOIN Class cl ON cl.ClassID = s.ClassID
JOIN Equipment eq ON eq.EquipmentID = s.EquipmentID
JOIN Round r ON r.RoundID = s.RoundID
JOIN ArcheryEnd e ON e.ScoreID = s.ScoreID
JOIN Arrow ar ON ar.ArcheryEndID = e.ArcheryEndID
WHERE s.CompetitionID = 70 AND s.Status = 'APPROVED'
GROUP BY s.ScoreID, s.ClassID, s.EquipmentID, cl.ClassName, eq.EquipmentName, a.FirstName, a.LastName, r.RoundName
ORDER BY s.ClassID, s.EquipmentID, Placing;
```
| ClassName | EquipmentName | Placing | Archer | RoundName | TotalScore |
|---|---|---|---|---|---|
| Female Open | Compound | 1 | Rose Ward | Club 90-70-50-20 5e | 1053 |
| Under 14 Female | Recurve | 1 | Layla Baker | 4x30m 5e 122cm | 930 |
| Under 14 Female | Recurve | 2 | Lucy Nguyen | 4x30m 5e 122cm | 896 |

**Index that serves it:** `Arrow (ArcheryEndID, ArrowValue)` for the totals.

### Use case 6: See the club championship results
**Who:** Archer

**Scenario:** Some competitions count towards the yearly club championship. An archer wants the results of every championship competition in 2022, with the placing in each category so the winners can be picked out (placing 1).

```sql
WITH results AS (
    SELECT c.CompetitionID, c.CompetitionName, c.CompetitionDate, s.ClassID, s.EquipmentID, s.ArcherID, s.ScoreID,
           SUM(ar.ArrowValue) AS TotalScore
    FROM Competition c
    JOIN Score s ON s.CompetitionID = c.CompetitionID AND s.Status = 'APPROVED'
    JOIN ArcheryEnd e ON e.ScoreID = s.ScoreID
    JOIN Arrow ar ON ar.ArcheryEndID = e.ArcheryEndID
    WHERE c.IsChampionship = TRUE
      AND c.CompetitionDate >= '2022-01-01' AND c.CompetitionDate < '2023-01-01'
    GROUP BY c.CompetitionID, c.CompetitionName, c.CompetitionDate, s.ClassID, s.EquipmentID, s.ArcherID, s.ScoreID
)
SELECT res.CompetitionName, res.CompetitionDate, cl.ClassName, eq.EquipmentName,
       CONCAT(COALESCE(a.FirstName, ''), ' ', COALESCE(a.LastName, '')) AS Archer,
       res.TotalScore,
       RANK() OVER (PARTITION BY res.CompetitionID, res.ClassID, res.EquipmentID ORDER BY res.TotalScore DESC) AS Placing
FROM results res
JOIN Archer a ON a.ArcherID = res.ArcherID
JOIN Class cl ON cl.ClassID = res.ClassID
JOIN Equipment eq ON eq.EquipmentID = res.EquipmentID
ORDER BY res.CompetitionDate, res.CompetitionID, res.ClassID, res.EquipmentID, Placing;
```
| CompetitionName | CompetitionDate | ClassName | EquipmentName | Archer | TotalScore | Placing |
|---|---|---|---|---|---|---|
| Twilight Shoot 2022 R20 | 2022-01-22 | Male Open | Recurve | Daniel Martinez | 1032 | 1 |
| Autumn Shoot 2022 R13 | 2022-02-05 | 60+ Male | Compound | Erik Ryan | 1185 | 1 |
| Summer Shoot 2022 R34 | 2022-03-19 | 60+ Female | Compound Barebow | Astrid Olsen | 1035 | 1 |
| Charity Shoot 2022 R10 | 2022-04-09 | Male Open | Recurve | Daniel Nguyen | 515 | 1 |
| Charity Shoot 2022 R10 | 2022-04-09 | Under 14 Female | Recurve Barebow | Aisha Mensah | 541 | 1 |
| Summer Shoot 2022 R21 | 2022-06-11 | 60+ Female | Recurve Barebow | Mia Thompson | 991 | 1 |
| Twilight Shoot 2022 R7 | 2022-08-06 | 50+ Male | Recurve | Daniel Williams | 1109 | 1 |
| Novice Day 2022 R9 | 2022-11-12 | Male Open | Recurve | Daniel Martinez | 1016 | 1 |
| Novice Day 2022 R9 | 2022-11-12 | Under 14 Male | Recurve Barebow | Arjun Singh | 997 | 1 |

**Indexes that serve it:** `Competition (IsChampionship, CompetitionDate)` and `Arrow (ArcheryEndID, ArrowValue)`.

### Use case 7: Find my personal best for a round
**Who:** Archer

**Scenario:** Daniel wants his personal best on each round he has shot. Only approved scores count, so a staged or rejected score can't become a personal best.

```sql
SELECT r.RoundName, MAX(t.TotalScore) AS PersonalBest
FROM (
    SELECT s.ScoreID, s.RoundID, SUM(ar.ArrowValue) AS TotalScore
    FROM Score s
    JOIN ArcheryEnd e ON e.ScoreID = s.ScoreID
    JOIN Arrow ar ON ar.ArcheryEndID = e.ArcheryEndID
    WHERE s.ArcherID = 273 AND s.Status = 'APPROVED'
    GROUP BY s.ScoreID, s.RoundID
) t
JOIN Round r ON r.RoundID = t.RoundID
GROUP BY r.RoundID, r.RoundName
ORDER BY PersonalBest DESC;
```
| RoundName | PersonalBest |
|---|---|
| WA60/1440 | 1032 |
| Sydney | 818 |
| Hobart | 580 |

### Use case 8: Find the club's best score for a round
**Who:** Archer

**Scenario:** An archer wants to know the club's best score on the WA90/1440 and who shot it. If two archers share the top score, both are returned.

```sql
WITH totals AS (
    SELECT s.ScoreID, s.ArcherID, s.ScoreDateTime, SUM(ar.ArrowValue) AS TotalScore
    FROM Score s
    JOIN ArcheryEnd e ON e.ScoreID = s.ScoreID
    JOIN Arrow ar ON ar.ArcheryEndID = e.ArcheryEndID
    WHERE s.RoundID = 1 AND s.Status = 'APPROVED'
    GROUP BY s.ScoreID, s.ArcherID, s.ScoreDateTime
)
SELECT r.RoundName,
       CONCAT(COALESCE(a.FirstName, ''), ' ', COALESCE(a.LastName, '')) AS Archer,
       t.TotalScore, t.ScoreDateTime
FROM totals t
JOIN Archer a ON a.ArcherID = t.ArcherID
JOIN Round r ON r.RoundID = 1
WHERE t.TotalScore = (SELECT MAX(TotalScore) FROM totals);
```
| RoundName | Archer | TotalScore | ScoreDateTime |
|---|---|---|---|
| WA90/1440 | Khalid Wang | 1207 | 2020-09-19 09:30:00 |

### Use case 9: Add a new round, archer or competition
**Who:** Recorder

**Scenario:** The recorder adds a new round called Club 50m Double, which has two ranges of six ends at 50m. A round without its ranges would be useless, so the round and its ranges are saved in one transaction. A trigger turns the 122cm face into 120cm automatically. The recorder then adds a new archer and a new championship competition.

```sql
START TRANSACTION;

INSERT INTO Round (RoundName) VALUES ('Club 50m Double');
SET @round = LAST_INSERT_ID();
INSERT INTO ArcheryRange (RoundID, RangeNumber, Distance, NumberOfEnds, FaceSize)
VALUES (@round, 1, 50, 6, '122cm'), (@round, 2, 50, 6, '122cm');

COMMIT;

INSERT INTO Archer (FirstName, LastName, Gender, DateOfBirth, DefaultEquipmentID)
VALUES ('Sam', 'Nguyen', 'M', '2008-03-14', 1);

INSERT INTO Competition (BaseRoundID, CompetitionName, CompetitionDate, IsChampionship)
VALUES (1, 'Club Classic 2026 R5', '2026-12-19', TRUE);
```

Check the new round with the query from use case 3, changing the name to `'Club 50m Double'`.

### Use case 10: Review the scores waiting to be approved
**Who:** Recorder

**Scenario:** The recorder opens the list of staged scores, oldest first. Next to each one is the equipment the archer shot with and the archer's default equipment, so a mismatch is easy to spot, and the number of ends recorded, so an incomplete score is easy to spot too.

```sql
SELECT s.ScoreID, s.ScoreDateTime,
       CONCAT(COALESCE(a.FirstName, ''), ' ', COALESCE(a.LastName, '')) AS Archer,
       r.RoundName, s.CompetitionID,
       eq.EquipmentName AS ShotWith, deq.EquipmentName AS ArcherDefault,
       COUNT(e.ArcheryEndID) AS EndsRecorded
FROM Score s
JOIN Archer a ON a.ArcherID = s.ArcherID
JOIN Round r ON r.RoundID = s.RoundID
JOIN Equipment eq ON eq.EquipmentID = s.EquipmentID
LEFT JOIN Equipment deq ON deq.EquipmentID = a.DefaultEquipmentID
LEFT JOIN ArcheryEnd e ON e.ScoreID = s.ScoreID
WHERE s.Status = 'STAGED'
GROUP BY s.ScoreID, s.ScoreDateTime, a.FirstName, a.LastName, r.RoundName, s.CompetitionID, eq.EquipmentName, deq.EquipmentName
ORDER BY s.ScoreDateTime;
```
| ScoreID | ScoreDateTime | Archer | RoundName | CompetitionID | ShotWith | ArcherDefault | EndsRecorded |
|---|---|---|---|---|---|---|---|
| 206 | 2020-02-12 16:00:00 | Hugo Russo | Practice 60m 6e 122cm | NULL | Compound | Compound | 6 |
| 292 | 2020-03-12 10:45:00 | Sakura Morris | Practice 70m | NULL | Recurve | Recurve | 6 |
| 370 | 2020-03-12 15:15:00 | Samir Baker | Practice 40m 6e 122cm | NULL | Compound Barebow | Compound Barebow | 6 |
| 257 | 2020-06-15 17:30:00 | Sophie Fraser | Practice 50m 6e 122cm | NULL | Recurve | Recurve | 6 |
| 168 | 2020-07-04 09:00:00 | Zainab Russell | AA50/1440 | 387 | Compound | Compound | 24 |

Showing 5 of 80 rows.

**Index:** none extra. `Score (Status, ScoreDateTime)` was tested in Week 09 and dropped, because about one score in six is staged and only the recorder runs this query.

### Use case 11: Approve or reject a staged score
**Who:** Recorder

**Scenario:** After checking a score the recorder approves it so it becomes permanent. The update only goes through if the score is still staged and has all of its ends (the number of ends recorded must equal the number the round needs). `ROW_COUNT()` shows whether the score was approved. A score that is not right is rejected instead.

```sql
START TRANSACTION;

UPDATE Score s
SET s.Status = 'APPROVED'
WHERE s.ScoreID = 7
  AND s.Status = 'STAGED'
  AND (SELECT COUNT(*) FROM ArcheryEnd e WHERE e.ScoreID = s.ScoreID)
    = (SELECT SUM(ar.NumberOfEnds) FROM ArcheryRange ar WHERE ar.RoundID = s.RoundID);

SELECT ROW_COUNT() AS ScoresApproved;

COMMIT;
```

Rejecting a score:
```sql
UPDATE Score SET Status = 'REJECTED' WHERE ScoreID = 8 AND Status = 'STAGED';
```

### Use case 12: Check the scores in a competition
**Who:** Recorder

**Scenario:** The recorder has to identify which scores belong to a competition and make sure each archer shot the right round. The base round is not always the one shot. If an equivalent round was valid on the day of the competition, that is the round the archer should have shot. This query lists every score in a competition with the round shot, the round expected and a flag.

```sql
SELECT s.ScoreID,
       CONCAT(COALESCE(a.FirstName, ''), ' ', COALESCE(a.LastName, '')) AS Archer,
       cl.ClassName, eq.EquipmentName,
       rs.RoundName AS RoundShot,
       COALESCE(re.RoundName, rb.RoundName) AS RoundExpected,
       CASE WHEN s.RoundID = COALESCE(e.EquivRoundID, c.BaseRoundID) THEN 'OK' ELSE 'WRONG ROUND' END AS RoundCheck
FROM Score s
JOIN Competition c ON c.CompetitionID = s.CompetitionID
JOIN Archer a ON a.ArcherID = s.ArcherID
JOIN Class cl ON cl.ClassID = s.ClassID
JOIN Equipment eq ON eq.EquipmentID = s.EquipmentID
JOIN Round rs ON rs.RoundID = s.RoundID
JOIN Round rb ON rb.RoundID = c.BaseRoundID
LEFT JOIN Equivalency e ON e.BaseRoundID = c.BaseRoundID AND e.ClassID = s.ClassID AND e.EquipmentID = s.EquipmentID
     AND c.CompetitionDate BETWEEN e.ValidFrom AND COALESCE(e.ValidTo, '9999-12-31')
LEFT JOIN Round re ON re.RoundID = e.EquivRoundID
WHERE s.CompetitionID = 181
ORDER BY s.ScoreID;
```
| ScoreID | Archer | ClassName | EquipmentName | RoundShot | RoundExpected | RoundCheck |
|---|---|---|---|---|---|---|
| 35 | Mason  | Under 14 Male | Recurve | WA90/1440 | WA90/1440 | OK |
| 163 | Aisha Suzuki | Female Open | Recurve | WA90/1440 | WA70/1440 | WRONG ROUND |

The second score is flagged because the archer shot the base round when an equivalent round applied to that category on that date.

### Use case 13: Find an archer's class and default equipment
**Who:** Recorder

**Scenario:** The recorder needs to know which classes an archer can enter and what equipment to assume if nothing else is entered. The age is worked out on the day, and the class has to match the archer's gender. Jack Haddad was born in 1952, so he is eligible for four classes.

```sql
SELECT a.ArcherID,
       CONCAT(COALESCE(a.FirstName, ''), ' ', COALESCE(a.LastName, '')) AS Archer,
       a.DateOfBirth,
       TIMESTAMPDIFF(YEAR, a.DateOfBirth, '2026-06-01') AS AgeOnDay,
       cl.ClassName,
       eq.EquipmentName AS DefaultEquipment
FROM Archer a
JOIN Class cl ON cl.GENDER = a.Gender
             AND (cl.MinAge IS NULL OR TIMESTAMPDIFF(YEAR, a.DateOfBirth, '2026-06-01') >= cl.MinAge)
             AND (cl.MaxAge IS NULL OR TIMESTAMPDIFF(YEAR, a.DateOfBirth, '2026-06-01') <= cl.MaxAge)
LEFT JOIN Equipment eq ON eq.EquipmentID = a.DefaultEquipmentID
WHERE a.ArcherID = 17
ORDER BY cl.ClassID;
```
| ArcherID | Archer | DateOfBirth | AgeOnDay | ClassName | DefaultEquipment |
|---|---|---|---|---|---|
| 17 | Jack Haddad | 1952-12-09 | 73 | Male Open | Recurve Barebow |
| 17 | Jack Haddad | 1952-12-09 | 73 | 50+ Male | Recurve Barebow |
| 17 | Jack Haddad | 1952-12-09 | 73 | 60+ Male | Recurve Barebow |
| 17 | Jack Haddad | 1952-12-09 | 73 | 70+ Male | Recurve Barebow |

### Use case 14: Change the equivalent rounds and keep the history
**Who:** Recorder

**Scenario:** From 1 January 2027 the 60+ Male Recurve Barebow category will shoot a different round when the base round is WA90/1440. The old row is closed on the day before and the new one starts the day after, in one transaction, so there is never a gap or an overlap. Nothing is deleted, so past competitions still show the round that applied at the time.

```sql
START TRANSACTION;

UPDATE Equivalency
SET ValidTo = '2026-12-31'
WHERE BaseRoundID = 1 AND ClassID = 6 AND EquipmentID = 3 AND ValidTo IS NULL;

INSERT INTO Equivalency (BaseRoundID, EquivRoundID, ClassID, EquipmentID, ValidFrom, ValidTo)
VALUES (1, 5, 6, 3, '2027-01-01', NULL);

COMMIT;
```

Check it with the second query from use case 4. It now returns three rows.

## 4. Notes
- A score total is always calculated from the arrows. It is not stored, so it can never disagree with the arrows.
- Only approved scores count towards results, personal bests and club bests.
- If a transaction fails halfway, `ROLLBACK;` undoes everything since `START TRANSACTION;`.
- The rules these use cases depend on are checked in `data_and_checks/archery_edge_cases.sql`.
