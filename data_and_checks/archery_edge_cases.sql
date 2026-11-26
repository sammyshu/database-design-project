
-- These are the edge case tests. Run the database and data first.
autocommit = 0;
START TRANSACTION;
-- Strict mode for the ENUM Columns (In MariaDB Enum Columns sometimes don't throw proper errors)
SET SESSION sql_mode = 'STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION';

-- !!!!SHOULD PASS!!!!

-- DEFAULTS

-- PAS-1: score 2 was entered without equipment -> default equipment should be used. This must return 2

SELECT EquipmentID FROM Score WHERE ScoreID = 2;


-- PAS-2: Winter Cup isn't a championship. This must return False

SELECT IsChampionship FROM Competition WHERE CompetitionID = 2;


-- PAS-3: the 14 hand entered scores were left at the default status, which should be STAGED. This must return nothing.

SELECT ScoreID, Status FROM Score
WHERE ScoreID <= 14 AND Status != 'STAGED';


-- PAS-4: range 1 was entered as 122cm. This must return 120cm.

SELECT FaceSize FROM ArcheryRange WHERE ArcheryRangeID = 1;


-- PAS-5: the 16 classes and 5 equipment types should all be loaded.

SELECT COUNT(*) AS Classes FROM Class;
SELECT COUNT(*) AS EquipmentTypes FROM Equipment;


-- WRITES THAT SHOULD WORK

-- PAS-6: adding a 20m range to the Old Club Round. 20 is one of the legal distances.

INSERT INTO ArcheryRange (RoundID, RangeNumber, Distance, NumberOfEnds, FaceSize) VALUES (16, 6, 20, 6, '80cm');


-- PAS-7: a rule that ends the day before the existing Under 16 rule starts. No overlap.

INSERT INTO Equivalency (BaseRoundID, EquivRoundID, ClassID, EquipmentID, ValidFrom, ValidTo) VALUES (1, 5, 13, 1, '2019-01-01', '2019-12-31');


-- PAS-8: An archer shoots with no equipment given (DefaultEquipment should be the equipment here)

INSERT INTO Score (ArcherID, RoundID, EquipmentID, ClassID, CompetitionID, ScoreDateTime) VALUES (2, 1, NULL, 2, 3, '2025-09-13 09:00:00');


-- PAS-9: Two identically scored arrows

INSERT INTO Arrow (ArcheryEndID, ArrowNumber, ArrowValue, IsX) VALUES (34, 3, 7, FALSE);


-- PAS-10: Two identically scored arrows

INSERT INTO Arrow (ArcheryEndID, ArrowNumber, ArrowValue, IsX) VALUES (34, 4, 0, FALSE);


-- PAS-11: Identically scored arrows...

INSERT INTO Arrow (ArcheryEndID, ArrowNumber, ArrowValue, IsX) VALUES (35, 2, 10, FALSE);


-- PAS-12: Recorder approval

UPDATE Score SET Status = 'APPROVED' WHERE ScoreID = 1;


-- PAS-13: Recorder approval

UPDATE Score SET Status = 'REJECTED' WHERE ScoreID = 2;


-- !!!!SHOULD FAIL!!!!

-- EQUIPMENT

-- FAI-1: 'Crossbow' is not one of the five equipment types.

INSERT INTO Equipment (EquipmentName) VALUES ('Crossbow');


-- FAI-2: adding 'Recurve' a second time. The PRD says five equipment types, but nothing in the table stops duplicates by itself.

INSERT INTO Equipment (EquipmentName) VALUES ('Recurve');


-- CLASS

-- FAI-3: Adding duplicate class.  Impossible

INSERT INTO Class (ClassName, Gender, MinAge, MaxAge) VALUES ('Female Open', 'F', NULL, NULL);


-- FAI-4: a class with MinAge >MaxAge.  MaxAge >= MinAge.

INSERT INTO Class (ClassName, Gender, MinAge, MaxAge) VALUES ('Broken Class', 'M', 60, 50);


-- FAI-5: a class with gender 'X'. Only M and F exist.

INSERT INTO Class (ClassName, Gender) VALUES ('Mixed Open', 'X');


-- FAI-6: a class with no name. ClassName is NOT NULL.

INSERT INTO Class (ClassName, Gender) VALUES (NULL, 'F');


-- ROUND

-- FAI-7: adding the same roundname a second time

INSERT INTO Round (RoundName) VALUES ('Sydney');


-- FAI-8: a round with no name. RoundName is NOT NULL

INSERT INTO Round (RoundName) VALUES (NULL);


-- RANGE

-- FAI-9: a range at 80m. 80 is not one of the distances in the brief.

INSERT INTO ArcheryRange (RoundID, RangeNumber, Distance, NumberOfEnds, FaceSize) VALUES (12, 2, 80, 6, '122cm');


-- FAI-10: a range at 10m. 10 is not in the distance list either.

INSERT INTO ArcheryRange (RoundID, RangeNumber, Distance, NumberOfEnds, FaceSize) VALUES (12, 2, 10, 6, '80cm');


-- FAI-11: a range at 300m. That is bigger than the Distance column can hold.

INSERT INTO ArcheryRange (RoundID, RangeNumber, Distance, NumberOfEnds, FaceSize) VALUES (12, 2, 300, 6, '122cm');


-- FAI-12: a range with 4 ends. Ranges have 5 or 6 ends.

INSERT INTO ArcheryRange (RoundID, RangeNumber, Distance, NumberOfEnds, FaceSize) VALUES (12, 2, 50, 4, '122cm');


-- FAI-13: a range with 7 ends.

INSERT INTO ArcheryRange (RoundID, RangeNumber, Distance, NumberOfEnds, FaceSize) VALUES (12, 2, 50, 7, '122cm');


-- FAI-14: a 100cm face. Only 80cm and 120 (== 122cm) exist.

INSERT INTO ArcheryRange (RoundID, RangeNumber, Distance, NumberOfEnds, FaceSize) VALUES (12, 2, 50, 6, '100cm');


-- FAI-15: a range with no face size. FaceSize is NOT NULL.

INSERT INTO ArcheryRange (RoundID, RangeNumber, Distance, NumberOfEnds, FaceSize) VALUES (12, 2, 50, 6, NULL);


-- FAI-16: two ranges with the same RangeNumber in one round. Impossible.

INSERT INTO ArcheryRange (RoundID, RangeNumber, Distance, NumberOfEnds, FaceSize) VALUES (1, 1, 90, 6, '122cm');


-- FAI-17: range number 0. Ranges are numbered from 1.

INSERT INTO ArcheryRange (RoundID, RangeNumber, Distance, NumberOfEnds, FaceSize) VALUES (16, 0, 50, 6, '122cm');


-- FAI-18: a range for round 999. That round does not exist.

INSERT INTO ArcheryRange (RoundID, RangeNumber, Distance, NumberOfEnds, FaceSize) VALUES (999, 1, 50, 6, '122cm');


-- ARCHER

-- FAI-19: an archer with no first name and no last name.

INSERT INTO Archer (FirstName, LastName, Gender, DateOfBirth, DefaultEquipmentID) VALUES (NULL, NULL, 'F', '2000-01-01', 1);


-- FAI-20: an archer with both names as empty strings. This gets around the NULL check.

INSERT INTO Archer (FirstName, LastName, Gender, DateOfBirth, DefaultEquipmentID) VALUES ('', '', 'F', '2000-01-01', 1);


-- FAI-21: an archer born on 1880-01-01. (Older than 146)

INSERT INTO Archer (FirstName, LastName, Gender, DateOfBirth, DefaultEquipmentID) VALUES ('Too', 'Old', 'M', '1880-01-01', 1);


-- FAI-22: an archer born on 1879-12-31. Too old

INSERT INTO Archer (FirstName, LastName, Gender, DateOfBirth, DefaultEquipmentID) VALUES ('Way', 'Tooold', 'M', '1879-12-31', 1);


-- FAI-23: an archer born in 2030. Nobody can be born in the future!!!!!!!!!!!!!!

INSERT INTO Archer (FirstName, LastName, Gender, DateOfBirth, DefaultEquipmentID) VALUES ('Not', 'Bornyet', 'F', '2030-01-01', 1);


-- FAI-24: an archer with gender 'X'. Only M and F exist

INSERT INTO Archer (FirstName, LastName, Gender, DateOfBirth, DefaultEquipmentID) VALUES ('Alex', 'Smith', 'X', '2000-01-01', 1);


-- FAI-25: an archer with no gender. Gender is NOT NULL.

INSERT INTO Archer (FirstName, LastName, Gender, DateOfBirth, DefaultEquipmentID) VALUES ('Alex', 'Smith', NULL, '2000-01-01', 1);


-- FAI-26: an archer with no date of birth. DateOfBirth is NOT NULL.

INSERT INTO Archer (FirstName, LastName, Gender, DateOfBirth, DefaultEquipmentID) VALUES ('Alex', 'Smith', 'M', NULL, 1);


-- FAI-27: an archer whose default equipment is 99. There is no equipment 99.

INSERT INTO Archer (FirstName, LastName, Gender, DateOfBirth, DefaultEquipmentID) VALUES ('Alex', 'Smith', 'M', '2000-01-01', 99);


-- COMPETITION

-- FAI-28: a competition based on round 999. That round does not exist.

INSERT INTO Competition (BaseRoundID, CompetitionName, CompetitionDate) VALUES (999, 'Ghost Cup', '2026-05-01');


-- FAI-29: a competition with no date. CompetitionDate is NOT NULL.

INSERT INTO Competition (BaseRoundID, CompetitionName, CompetitionDate) VALUES (1, 'Dateless Cup', NULL);


-- EQUIVALENCY

-- FAI-30: a second equivalencyu of the same ClassID (and baseround) overlapping in time with another one. Equivalencies are timebased

INSERT INTO Equivalency (BaseRoundID, EquivRoundID, ClassID, EquipmentID, ValidFrom, ValidTo) VALUES (1, 3, 1, 1, '2024-01-01', NULL);


-- FAI-31: a rule that ends on the same day the existing Under 16 rule starts, so they overlap by one day.

INSERT INTO Equivalency (BaseRoundID, EquivRoundID, ClassID, EquipmentID, ValidFrom, ValidTo) VALUES (1, 5, 13, 1, '2019-01-01', '2020-01-01');


-- FAI-32: an equivalency where ValidTo < ValidFrom. ValidTo > ValidFrom

INSERT INTO Equivalency (BaseRoundID, EquivRoundID, ClassID, EquipmentID, ValidFrom, ValidTo) VALUES (1, 2, 2, 1, '2026-06-01', '2026-01-01');


-- FAI-33: an equivalency for class 99. That class does not exist.

INSERT INTO Equivalency (BaseRoundID, EquivRoundID, ClassID, EquipmentID, ValidFrom, ValidTo) VALUES (1, 2, 99, 1, '2026-01-01', NULL);


-- FAI-34: Updating the ValidTo of an old equivalency in such a way that invalidates an existing score (NOTE: Should this be allowed? need to check brief)

UPDATE Equivalency SET ValidTo = '2025-06-30' WHERE ClassID = 6 AND EquipmentID = 3 AND BaseRoundID = 1 AND ValidFrom = '2020-01-01';


-- SCORE PRACTICE

-- FAI-35: a practice score on a round (WA90) with four ranges. A practice score must have one range, wa90 has four

INSERT INTO Score (ArcherID, RoundID, EquipmentID, ClassID, ScoreDateTime) VALUES (1, 1, 1, 1, '2026-05-05 10:00:00');


-- FAI-36: a practice score on round 14. Round 14 has 5 ends, invalid for practice scores

INSERT INTO Score (ArcherID, RoundID, EquipmentID, ClassID, ScoreDateTime) VALUES (1, 14, 1, 1, '2026-05-05 10:00:00');


-- FAI-37: another practice score on WA90 (four ranges). Impossible

INSERT INTO Score (ArcherID, RoundID, EquipmentID, ClassID, ScoreDateTime) VALUES (1, 1, 1, 1, '2026-05-05 10:00:00');


-- FAI-38: A score with no equipment on an archer with no default equipment (NOTE: an archer must have default equipment regardless, no?)

INSERT INTO Score (ArcherID, RoundID, EquipmentID, ClassID, ScoreDateTime) VALUES (6, 12, NULL, 12, '2026-07-05 10:00:00');


-- FAI-39: a score for archer 999. That archer does not exist.

INSERT INTO Score (ArcherID, RoundID, EquipmentID, ClassID, ScoreDateTime) VALUES (999, 12, 1, 1, '2026-05-05 10:00:00');


-- FAI-40: a score with Status set to NULL on purpose. Status has a default but the column still allows NULL.

INSERT INTO Score (ArcherID, RoundID, EquipmentID, ClassID, ScoreDateTime, Status) VALUES (1, 12, 1, 1, '2026-05-05 10:00:00', NULL);


-- FAI-41: a score with invalid status

INSERT INTO Score (ArcherID, RoundID, EquipmentID, ClassID, ScoreDateTime, Status) VALUES (1, 12, 1, 1, '2026-05-05 10:00:00', 'PENDING');


-- FAI-42: a score dated in 2027 (future)

INSERT INTO Score (ArcherID, RoundID, EquipmentID, ClassID, ScoreDateTime) VALUES (1, 12, 1, 1, '2027-01-01 10:00:00');


-- FAI-43: a score with no date/time. ScoreDateTime is NOT NULL.

INSERT INTO Score (ArcherID, RoundID, EquipmentID, ClassID, ScoreDateTime) VALUES (1, 12, 1, 1, NULL);


-- FAI-44: a score with equipment 99. There is no equipment 99.

INSERT INTO Score (ArcherID, RoundID, EquipmentID, ClassID, ScoreDateTime) VALUES (1, 12, 99, 1, '2026-05-05 10:00:00');


-- SCORE CLASS

-- FAI-45: Sarah (female) scored in Male Open. The class gender has to match the archer.

INSERT INTO Score (ArcherID, RoundID, EquipmentID, ClassID, ScoreDateTime) VALUES (1, 12, 1, 2, '2026-05-05 10:00:00');


-- FAI-46: Sarah (31) scored in 50+ Female. She is too young for the class.

INSERT INTO Score (ArcherID, RoundID, EquipmentID, ClassID, ScoreDateTime) VALUES (1, 12, 1, 3, '2026-05-05 10:00:00');


-- FAI-47: Okafor scored in Under 14 on her 14th birthday. She is 14 that day and Under 14 stops at 13.

INSERT INTO Score (ArcherID, RoundID, EquipmentID, ClassID, ScoreDateTime) VALUES (4, 13, 1, 15, '2025-06-20 09:00:00');


-- FAI-48: James (35) scored in Under 21 Male. Too old.

INSERT INTO Score (ArcherID, RoundID, EquipmentID, ClassID, ScoreDateTime) VALUES (2, 13, 2, 10, '2026-05-05 10:00:00');


-- FAI-49: Okafor's score dated before she was born. The age comes out negative and slips past the Under 14 check.

INSERT INTO Score (ArcherID, RoundID, EquipmentID, ClassID, ScoreDateTime) VALUES (4, 13, 1, 15, '2010-01-01 09:00:00');


-- FAI-50: a score in class 99. That class does not exist.

INSERT INTO Score (ArcherID, RoundID, EquipmentID, ClassID, ScoreDateTime) VALUES (1, 12, 1, 99, '2026-05-05 10:00:00');


-- SCORE COMPETITION

-- FAI-51: An archer shoots a base round WA90 instead of their equivalent round 

INSERT INTO Score (ArcherID, RoundID, EquipmentID, ClassID, CompetitionID, ScoreDateTime) VALUES (1, 1, 1, 1, 1, '2026-03-14 09:00:00');


-- FAI-52:
INSERT INTO Score (ArcherID, RoundID, EquipmentID, ClassID, CompetitionID, ScoreDateTime) VALUES (1, 3, 1, 1, 1, '2026-03-14 09:00:00');


-- FAI-53: Sarah shoots WA70 but with a Longbow. The WA70 equivalency is only for Recurve.

INSERT INTO Score (ArcherID, RoundID, EquipmentID, ClassID, CompetitionID, ScoreDateTime) VALUES (1, 2, 5, 1, 1, '2026-03-14 09:00:00');


-- FAI-54: An archer shoots an outdated equivalency for their class

INSERT INTO Score (ArcherID, RoundID, EquipmentID, ClassID, CompetitionID, ScoreDateTime) VALUES (3, 3, 3, 6, 1, '2026-03-14 09:00:00');


-- FAI-55: An archer shoots an future equivalency for their class

INSERT INTO Score (ArcherID, RoundID, EquipmentID, ClassID, CompetitionID, ScoreDateTime) VALUES (3, 4, 3, 6, 3, '2025-09-13 09:00:00');


-- FAI-56: An archer inserts a second score into the same competition

INSERT INTO Score (ArcherID, RoundID, EquipmentID, ClassID, CompetitionID, ScoreDateTime) VALUES (2, 1, 2, 2, 1, '2026-03-14 14:00:00');


-- FAI-57: An archer has a compeitition score on a date that the competition was not on

INSERT INTO Score (ArcherID, RoundID, EquipmentID, ClassID, CompetitionID, ScoreDateTime) VALUES (6, 1, 1, 12, 1, '2026-04-01 09:00:00');


-- FAI-58: a score for competition 999. That competition does not exist.

INSERT INTO Score (ArcherID, RoundID, EquipmentID, ClassID, CompetitionID, ScoreDateTime) VALUES (2, 1, 2, 2, 999, '2026-03-14 09:00:00');


-- END

-- FAI-59: an end on score 1 (Practice 70m) pointing at a WA90 range. The range has to belong to the score's round.

INSERT INTO ArcheryEnd (ScoreID, ArcheryRangeID, EndNumber) VALUES (1, 1, 1);


-- FAI-60: end number 7. Ends only go from 1 to 6.

INSERT INTO ArcheryEnd (ScoreID, ArcheryRangeID, EndNumber) VALUES (1, 40, 7);


-- FAI-61: end number 0. Ends only go from 1 to 6.

INSERT INTO ArcheryEnd (ScoreID, ArcheryRangeID, EndNumber) VALUES (1, 40, 0);


-- FAI-62: end 6 on a range with only 5 ends

INSERT INTO ArcheryEnd (ScoreID, ArcheryRangeID, EndNumber) VALUES (14, 29, 6);


-- FAI-63: The same end is recorded twice

INSERT INTO ArcheryEnd (ScoreID, ArcheryRangeID, EndNumber) VALUES (1, 40, 1);


-- FAI-64: an end for score 999. That score does not exist.

INSERT INTO ArcheryEnd (ScoreID, ArcheryRangeID, EndNumber) VALUES (999, 40, 1);


-- ARROW



-- FAI-65: arrow in wrong order

INSERT INTO Arrow (ArcheryEndID, ArrowNumber, ArrowValue, IsX) VALUES (34, 5, 8, FALSE);


-- FAI-66: arrow in wrong order
INSERT INTO Arrow (ArcheryEndID, ArrowNumber, ArrowValue, IsX) VALUES (34, 6, 10, FALSE);


-- FAI-67: Arrowvalue cannot be more than 10

INSERT INTO Arrow (ArcheryEndID, ArrowNumber, ArrowValue, IsX) VALUES (34, 5, 11, FALSE);


-- FAI-68: Arrow value not negatve

INSERT INTO Arrow (ArcheryEndID, ArrowNumber, ArrowValue, IsX) VALUES (34, 5, -1, FALSE);


-- FAI-69: arrow number 7. An end only has six arrows.

INSERT INTO Arrow (ArcheryEndID, ArrowNumber, ArrowValue, IsX) VALUES (34, 7, 0, FALSE);


-- FAI-70: arrow number 1 recorded twice in the same end.

INSERT INTO Arrow (ArcheryEndID, ArrowNumber, ArrowValue, IsX) VALUES (34, 1, 9, FALSE);


-- FAI-71: IsX is only TRUE for ArrowValue of 10

INSERT INTO Arrow (ArcheryEndID, ArrowNumber, ArrowValue, IsX) VALUES (35, 3, 9, TRUE);


-- FAI-72: an arrow with an X should be at the top because X is the tie-breaker (NOTE: Is X in the brief? Where did we get X from? I think I must REMOVE this since X seems to be our own innovation? But why...)

INSERT INTO Arrow (ArcheryEndID, ArrowNumber, ArrowValue, IsX) VALUES (35, 3, 10, TRUE);


-- FAI-73: an arrow for end 999999. That end does not exist.

INSERT INTO Arrow (ArcheryEndID, ArrowNumber, ArrowValue, IsX) VALUES (999999, 1, 5, FALSE);


-- RECORDER

-- FAI-74:   A score should only be approved when all its ends are shot.

UPDATE Score SET Status = 'APPROVED' WHERE ScoreID = 6;


-- FAI-75: Changing an archer's class to something that doesnt match their gender

UPDATE Score SET ClassID = 2 WHERE ScoreID = 8;


-- FAI-76: A score must have equipment

UPDATE Score SET EquipmentID = NULL WHERE ScoreID = 1;


-- FAI-77: Removing the competition ID from a mutli range score ( a practice score must have one range)

UPDATE Score SET CompetitionID = NULL WHERE ScoreID = 7;


-- FAI-78: moving end 1 onto a range from another round. The range has to belong to the score's round.

UPDATE ArcheryEnd SET ArcheryRangeID = 1 WHERE ArcheryEndID = 1;


-- FAI-79: changing arrow 6 of end 1 to a 10 X. That breaks the order (arrow 1 is 9).

UPDATE Arrow SET ArrowValue = 10, IsX = TRUE WHERE ArcheryEndID = 1 AND ArrowNumber = 6;






-- !!!!MORE!!!! (added later)... (NOTE: I need to refactor this file)


-- MOR-1: every end should have exactly 6 arrows. This should fail

SELECT e.ArcheryEndID, e.ScoreID, COUNT(a.ArrowID) AS Arrows
FROM ArcheryEnd e
LEFT JOIN Arrow a ON a.ArcheryEndID = e.ArcheryEndID
GROUP BY e.ArcheryEndID, e.ScoreID
HAVING COUNT(a.ArrowID) != 6;


-- MOR-2: every approved score should have all the ends its round needs. This should be empty. 

SELECT s.ScoreID, s.Status
FROM Score s
WHERE s.Status = 'APPROVED' AND (SELECT COUNT(*) FROM ArcheryEnd e WHERE e.ScoreID = s.ScoreID) != (SELECT SUM(r.NumberOfEnds) FROM ArcheryRange r WHERE r.RoundID = s.RoundID);


-- PRIVACY

-- MOR-3: the public view should not include DateOfBirth

SHOW COLUMNS FROM PublicArcherView;



-- MOR-4: A round must never have no ranges

INSERT INTO Round (RoundName) VALUES ('KG-1 Empty Round');


-- More checks to be added for privacy and other things most likely
ROLLBACK;
