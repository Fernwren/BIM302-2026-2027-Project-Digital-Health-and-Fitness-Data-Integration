-- =====================================================================================
-- 04_dml_tests.sql  ·  INSERT / UPDATE / DELETE examples and trigger / CHECK tests  ·  PostgreSQL 16
-- Run after 03_data.sql.
--
-- PART A · INSERT, UPDATE and DELETE on 3 tables (CLUB, GEAR, ACTIVITY_COMMENT)
--   In each table a new row is inserted, updated and then deleted: every statement really runs,
--   but the data is the same at the end of the part. club_id, gear_id and comment_id are
--   IDENTITY columns, so the system assigns their values.
-- PART B · trigger tests (triggers are defined in 02_triggers_checks.sql)
-- PART C · CHECK constraint tests (constraints are defined in 02_triggers_checks.sql)
--   A violation is caught and reported as "OK ... rejected"; an accepted case is rolled back,
--   so the data is the same before and after this script.
-- =====================================================================================
SET timezone = 'UTC';

-- #####################################################################################
-- PART A · INSERT, UPDATE, DELETE
-- #####################################################################################

-- -----------------------------------------------------------------------------
-- Table 1 · CLUB
-- Create a new club, change its city, then delete it.
-- -----------------------------------------------------------------------------
INSERT INTO CLUB (name, city, country)
VALUES ('Izmir Evening Runners', 'Izmir', 'Turkey');

UPDATE CLUB
SET    city = 'Bornova'
WHERE  name = 'Izmir Evening Runners';

SELECT * FROM CLUB;

DELETE FROM CLUB
WHERE  name = 'Izmir Evening Runners';


-- -----------------------------------------------------------------------------
-- Table 2 · GEAR
-- Add a running shoe to Strava account 5 (Deniz), rename it, then delete it.
-- A shoe must have no frame_type (ck_gear_rule1: only a bike has a frame type).
-- -----------------------------------------------------------------------------
INSERT INTO GEAR (gear_type, name, brand, model, frame_type, owner_account_id)
VALUES ('shoe', 'Ultraboost', 'Adidas', 'Ultraboost 23', NULL, 5);

UPDATE GEAR
SET    name = 'Ultraboost race'
WHERE  owner_account_id = 5 AND model = 'Ultraboost 23';

SELECT * FROM GEAR WHERE owner_account_id = 5;

DELETE FROM GEAR
WHERE  owner_account_id = 5 AND model = 'Ultraboost 23';


-- -----------------------------------------------------------------------------
-- Table 3 · ACTIVITY_COMMENT
-- Elif (Strava account 1) comments on Deniz's 'Sunday ride' activity (record 29),
-- edits the comment, then deletes it.
-- -----------------------------------------------------------------------------
INSERT INTO ACTIVITY_COMMENT (comment_text, created_at, activity_id, author_account_id)
VALUES ('Great pace!', '2026-11-23 10:00:00+03:00', 29, 1);

UPDATE ACTIVITY_COMMENT
SET    comment_text = 'Great pace, well done!'
WHERE  activity_id = 29 AND author_account_id = 1
       AND created_at = '2026-11-23 10:00:00+03:00';

SELECT * FROM ACTIVITY_COMMENT WHERE activity_id = 29;

DELETE FROM ACTIVITY_COMMENT
WHERE  activity_id = 29 AND author_account_id = 1
       AND created_at = '2026-11-23 10:00:00+03:00';


-- #####################################################################################
-- PART B · TRIGGER TESTS
-- #####################################################################################

-- -------------------------------------------------------------------------------------
-- TRIGGER 1 · record and its four subclass tables (trg_record_subclass_complete)
-- -------------------------------------------------------------------------------------
-- (a) a record with no subclass row is rejected (SET CONSTRAINTS ... IMMEDIATE runs the deferred check now)
DO $$
BEGIN
    INSERT INTO record (start_time, end_time, account_id, platform_code, app_identifier, type_code)
    VALUES ('2026-12-01 08:00:00+00', '2026-12-01 09:00:00+00', 3, 'strava', 'com.strava', 'workout');
    SET CONSTRAINTS ALL IMMEDIATE;
    RAISE EXCEPTION 'trigger 1 (a) did not fire';
EXCEPTION WHEN integrity_constraint_violation THEN
    RAISE NOTICE 'OK  trigger 1 (a), record without subclass, rejected: %', SQLERRM;
END $$;

-- (b) a workout row on a record whose type is "steps" (structure interval) is rejected: subclass does not match the type
DO $$
DECLARE v_id BIGINT;
BEGIN
    INSERT INTO record (start_time, end_time, account_id, platform_code, app_identifier, type_code)
    VALUES ('2026-12-01 00:00:00+00', '2026-12-01 23:59:59+00', 3, 'strava', 'com.strava', 'steps')
    RETURNING record_id INTO v_id;
    INSERT INTO workout (record_id, platform_code, native_code) VALUES (v_id, 'strava', 'Run');
    SET CONSTRAINTS ALL IMMEDIATE;
    RAISE EXCEPTION 'trigger 1 (b) did not fire';
EXCEPTION WHEN integrity_constraint_violation THEN
    RAISE NOTICE 'OK  trigger 1 (b), subclass does not match type, rejected: %', SQLERRM;
END $$;

-- (c) the same record in TWO subclasses is rejected (disjointness)
DO $$
DECLARE v_id BIGINT;
BEGIN
    INSERT INTO record (start_time, end_time, account_id, platform_code, app_identifier, type_code)
    VALUES ('2026-12-01 08:00:00+00', '2026-12-01 09:00:00+00', 3, 'strava', 'com.strava', 'workout')
    RETURNING record_id INTO v_id;
    INSERT INTO workout (record_id, platform_code, native_code) VALUES (v_id, 'strava', 'Run');
    INSERT INTO measurement (record_id) VALUES (v_id);
    SET CONSTRAINTS ALL IMMEDIATE;
    RAISE EXCEPTION 'trigger 1 (c) did not fire';
EXCEPTION WHEN integrity_constraint_violation THEN
    RAISE NOTICE 'OK  trigger 1 (c), record in two subclasses, rejected: %', SQLERRM;
END $$;

-- (d) deleting only the subclass row of an existing record is rejected (the record would be left without a subclass)
DO $$
BEGIN
    DELETE FROM workout WHERE record_id = 3;
    SET CONSTRAINTS ALL IMMEDIATE;
    RAISE EXCEPTION 'trigger 1 (d) did not fire';
EXCEPTION WHEN integrity_constraint_violation THEN
    RAISE NOTICE 'OK  trigger 1 (d), subclass row deleted alone, rejected: %', SQLERRM;
END $$;

-- (e) adding a second subclass row to an existing record is rejected
DO $$
BEGIN
    INSERT INTO measurement (record_id) VALUES (1);
    SET CONSTRAINTS ALL IMMEDIATE;
    RAISE EXCEPTION 'trigger 1 (e) did not fire';
EXCEPTION WHEN integrity_constraint_violation THEN
    RAISE NOTICE 'OK  trigger 1 (e), second subclass row added later, rejected: %', SQLERRM;
END $$;

-- (f) record + matching workout row in one transaction is accepted (rolled back afterwards)
BEGIN;
INSERT INTO record (start_time, end_time, account_id, platform_code, app_identifier, type_code)
VALUES ('2026-12-01 08:00:00+00', '2026-12-01 09:00:00+00', 3, 'strava', 'com.strava', 'workout');
INSERT INTO workout (record_id, platform_code, native_code)
VALUES (currval(pg_get_serial_sequence('record', 'record_id')), 'strava', 'Run');
SET CONSTRAINTS ALL IMMEDIATE;
SELECT 'OK  trigger 1 (f), record + workout in one transaction, accepted' AS result;
ROLLBACK;

-- -------------------------------------------------------------------------------------
-- TRIGGER 2 · strava_activity (trg_strava_activity_valid)
-- -------------------------------------------------------------------------------------
-- (a) Elif's activity "Morning Run" gets Mert's bike (gear 4) -> rejected
DO $$
BEGIN
    UPDATE strava_activity SET gear_id = 4
     WHERE record_id = (SELECT w.record_id FROM workout w JOIN record r USING (record_id)
                         WHERE w.title = 'Morning Run' AND r.account_id = 1);
    RAISE EXCEPTION 'trigger 2 (a) did not fire';
EXCEPTION WHEN integrity_constraint_violation THEN
    RAISE NOTICE 'OK  trigger 2 (a), other athlete''s gear, rejected: %', SQLERRM;
END $$;

-- (b) an Apple workout (record 3) cannot become a Strava activity -> rejected
DO $$
BEGIN
    INSERT INTO strava_activity (record_id) VALUES (3);
    RAISE EXCEPTION 'trigger 2 (b) did not fire';
EXCEPTION WHEN integrity_constraint_violation THEN
    RAISE NOTICE 'OK  trigger 2 (b), Apple workout as Strava activity, rejected: %', SQLERRM;
END $$;

-- (c) the same activity gets another of Elif's own gear (gear 2) -> accepted (rolled back afterwards)
BEGIN;
UPDATE strava_activity SET gear_id = 2
 WHERE record_id = (SELECT w.record_id FROM workout w JOIN record r USING (record_id)
                     WHERE w.title = 'Morning Run' AND r.account_id = 1);
SELECT 'OK  trigger 2 (c), own gear, accepted' AS result;
ROLLBACK;

-- -------------------------------------------------------------------------------------
-- TRIGGER 3 · lap (trg_lap_within_workout)
-- -------------------------------------------------------------------------------------
-- (a) a 6th lap of Elif's "Long run" (06:15 .. 07:10) starting after the workout ended -> rejected
DO $$
BEGIN
    INSERT INTO lap (workout_id, lap_no, start_time, end_time, distance_m)
    SELECT w.record_id, 6, r.end_time + interval '1 minute', r.end_time + interval '12 minutes', 2000
      FROM workout w JOIN record r USING (record_id)
     WHERE w.title = 'Long run' AND r.account_id = 1;
    RAISE EXCEPTION 'trigger 3 (a) did not fire';
EXCEPTION WHEN integrity_constraint_violation THEN
    RAISE NOTICE 'OK  trigger 3 (a), lap outside workout, rejected: %', SQLERRM;
END $$;

-- (b) end before start -> rejected
DO $$
BEGIN
    INSERT INTO lap (workout_id, lap_no, start_time, end_time)
    SELECT w.record_id, 6, r.start_time + interval '20 minutes', r.start_time + interval '10 minutes'
      FROM workout w JOIN record r USING (record_id)
     WHERE w.title = 'Long run' AND r.account_id = 1;
    RAISE EXCEPTION 'trigger 3 (b) did not fire';
EXCEPTION WHEN integrity_constraint_violation THEN
    RAISE NOTICE 'OK  trigger 3 (b), end before start, rejected: %', SQLERRM;
END $$;

-- (c) a lap inside the workout -> accepted (rolled back afterwards)
BEGIN;
INSERT INTO lap (workout_id, lap_no, start_time, end_time, distance_m)
SELECT w.record_id, 6, r.start_time + interval '10 minutes', r.start_time + interval '20 minutes', 2000
  FROM workout w JOIN record r USING (record_id)
 WHERE w.title = 'Long run' AND r.account_id = 1;
SELECT 'OK  trigger 3 (c), lap inside workout, accepted' AS result;
ROLLBACK;

-- -------------------------------------------------------------------------------------
-- TRIGGER 4 (supporting) · strava_account, apple_account (trg_*_account_platform)
-- -------------------------------------------------------------------------------------
-- a Strava profile for Elif's Apple account (account 2) -> rejected
DO $$
BEGIN
    INSERT INTO strava_account (account_id, first_name) VALUES (2, 'Elif');
    RAISE EXCEPTION 'trigger 4 did not fire';
EXCEPTION WHEN integrity_constraint_violation THEN
    RAISE NOTICE 'OK  trigger 4, Strava profile on an Apple account, rejected: %', SQLERRM;
END $$;

-- #####################################################################################
-- PART C · CHECK CONSTRAINT TESTS
-- #####################################################################################

-- 1) ck_record_end_after_start
DO $$
BEGIN
    UPDATE record SET end_time = start_time - interval '1 minute' WHERE record_id = 1;
    RAISE EXCEPTION 'ck_record_end_after_start did not fire';
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'OK  ck_record_end_after_start, end before start, rejected';
END $$;

-- 2) ck_workout_avg_heart_rate_range
DO $$
BEGIN
    UPDATE workout SET avg_heart_rate_bpm = 2.6 WHERE record_id = 1;      -- 2.6 Hz instead of bpm
    RAISE EXCEPTION 'ck_workout_avg_heart_rate_range did not fire';
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'OK  ck_workout_avg_heart_rate_range, 2.6 "bpm", rejected';
END $$;

-- 3) ck_app_authorization_apple_read
DO $$
BEGIN
    UPDATE app_authorization SET read_status = 'granted' WHERE platform_code = 'apple_health';
    RAISE EXCEPTION 'ck_app_authorization_apple_read did not fire';
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'OK  ck_app_authorization_apple_read, Apple read_status set, rejected';
END $$;

-- 4) ck_maps_to_activity_confidence
DO $$
BEGIN
    UPDATE maps_to_activity SET confidence = 1.2 WHERE platform_code = 'strava' AND native_code = 'Run';
    RAISE EXCEPTION 'ck_maps_to_activity_confidence did not fire';
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'OK  ck_maps_to_activity_confidence, 1.2, rejected';
END $$;

-- 5) ck_maps_to_record_confidence
DO $$
BEGIN
    UPDATE maps_to_record SET confidence = -0.1 WHERE platform_code = 'apple_health' AND native_name = 'HKWorkout';
    RAISE EXCEPTION 'ck_maps_to_record_confidence did not fire';
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'OK  ck_maps_to_record_confidence, -0.1, rejected';
END $$;

-- list of all CHECK constraints now in place on these five tables
SELECT conrelid::regclass AS table_name, conname AS constraint_name, pg_get_constraintdef(oid) AS definition
FROM pg_constraint
WHERE contype = 'c'
  AND conname IN ('ck_record_end_after_start', 'ck_workout_avg_heart_rate_range', 'ck_app_authorization_apple_read',
                  'ck_maps_to_activity_confidence', 'ck_maps_to_record_confidence')
ORDER BY conrelid::regclass::text;
