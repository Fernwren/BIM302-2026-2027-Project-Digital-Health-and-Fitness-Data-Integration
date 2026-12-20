-- =====================================================================================
-- 02_triggers_checks.sql  ·  triggers and CHECK constraints  ·  PostgreSQL 16
-- Run after 01_ddl.sql and BEFORE 03_data.sql: the tables are still empty, so every sample row
-- loaded by 03_data.sql is checked by these triggers and constraints. The tests are in 04_dml_tests.sql.
--
-- PART A · 3 main triggers on 3 different tables + 1 supporting trigger
-- Primary keys, foreign keys and CHECKs cannot express the following EER rules, so they are
-- enforced by triggers (rule numbers refer to section 9 of iliskisel-sema.md):
--
--   trigger                          table            rule   what it protects
--   ------------------------------   --------------   ----   ------------------------------------------
--   1 trg_record_subclass_complete   record *         1+10   every record is in exactly ONE subclass and the
--                                                            subclass agrees with record_type.structure
--   2 trg_strava_activity_valid      strava_activity  2+7    only a Strava workout can be a Strava activity, and
--                                                            its gear belongs to the athlete who owns it
--   3 trg_lap_within_workout         lap              8      a lap lies inside its workout's time interval
--   4 trg_*_account_platform         strava_account,  2      the account subclass agrees with the platform
--     (supporting)                   apple_account           of the account
--
--   * the same function is also attached to workout, measurement, measurement_group and sleep_session, because
--     inserting or deleting a SUBCLASS row can break the rule without touching record.
--
-- PART B · 5 CHECK constraints added with ALTER TABLE (28 more CHECKs are inline in 01_ddl.sql)
-- Each constraint is dropped first (IF EXISTS), so the script can be re-run on its own.
--
--   constraint                          table              rule
--   ---------------------------------   ----------------   ------------------------------------------
--   ck_record_end_after_start           record             a record cannot end before it starts
--   ck_workout_avg_heart_rate_range     workout            average heart rate must be physiologically possible
--   ck_app_authorization_apple_read     app_authorization  Apple does not report read permission (rule 9)
--   ck_maps_to_activity_confidence      maps_to_activity   confidence of a mapping is a probability, 0..1
--   ck_maps_to_record_confidence        maps_to_record     same for record types
-- =====================================================================================
SET timezone = 'UTC';

-- #####################################################################################
-- PART A · TRIGGERS
-- #####################################################################################

-- -------------------------------------------------------------------------------------
-- TRIGGER 1 · record and its four subclass tables · rules 1 and 10
--   RECORD is the superclass of workout / measurement / measurement_group / sleep_session. The specialization is
--   disjoint and total: a record has exactly one subclass row. The subclass row is inserted AFTER the record row,
--   so the check must wait until the end of the transaction: DEFERRABLE INITIALLY DEFERRED constraint triggers.
--   Expected subclass by record_type.structure:
--       group                          -> measurement_group
--       session + type 'sleep_session' -> sleep_session
--       session (other types)          -> workout
--       instant / interval / series    -> measurement
--   Not covered here: changing record_type.structure while records of that type exist.
-- -------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_record_subclass_complete() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    v_id        BIGINT;
    v_type      TEXT;
    v_structure TEXT;
    v_expected  TEXT;
    v_found     TEXT[];
BEGIN
    IF TG_OP = 'DELETE' THEN v_id := OLD.record_id; ELSE v_id := NEW.record_id; END IF;

    SELECT r.type_code, t.structure INTO v_type, v_structure
      FROM record r JOIN record_type t ON t.type_code = r.type_code
     WHERE r.record_id = v_id;
    IF NOT FOUND THEN
        RETURN NULL;          -- the record itself was deleted (ON DELETE CASCADE removed the subclass row): nothing to check
    END IF;

    v_expected := CASE
        WHEN v_structure = 'group'                                THEN 'measurement_group'
        WHEN v_structure = 'session' AND v_type = 'sleep_session' THEN 'sleep_session'
        WHEN v_structure = 'session'                              THEN 'workout'
        ELSE 'measurement'
    END;

    SELECT array_remove(ARRAY[
               CASE WHEN EXISTS (SELECT 1 FROM workout           WHERE record_id = v_id) THEN 'workout' END,
               CASE WHEN EXISTS (SELECT 1 FROM measurement       WHERE record_id = v_id) THEN 'measurement' END,
               CASE WHEN EXISTS (SELECT 1 FROM measurement_group WHERE record_id = v_id) THEN 'measurement_group' END,
               CASE WHEN EXISTS (SELECT 1 FROM sleep_session     WHERE record_id = v_id) THEN 'sleep_session' END
           ], NULL)
      INTO v_found;

    IF cardinality(v_found) <> 1 THEN
        RAISE EXCEPTION 'record % must be in exactly one subclass, found: %',
            v_id, coalesce(nullif(array_to_string(v_found, ', '), ''), 'none')
            USING ERRCODE = 'integrity_constraint_violation';
    END IF;

    IF v_found[1] <> v_expected THEN
        RAISE EXCEPTION 'record % has type "%" (structure "%") so its subclass must be %, but it is %',
            v_id, v_type, v_structure, v_expected, v_found[1]
            USING ERRCODE = 'integrity_constraint_violation';
    END IF;
    RETURN NULL;   -- AFTER trigger: the return value is ignored
END $$;

DROP TRIGGER IF EXISTS trg_record_subclass_complete ON record;
CREATE CONSTRAINT TRIGGER trg_record_subclass_complete
    AFTER INSERT OR UPDATE OF type_code ON record
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION fn_record_subclass_complete();

-- the same check when a subclass row appears or disappears
DROP TRIGGER IF EXISTS trg_workout_subclass_complete ON workout;
CREATE CONSTRAINT TRIGGER trg_workout_subclass_complete
    AFTER INSERT OR DELETE ON workout
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION fn_record_subclass_complete();

DROP TRIGGER IF EXISTS trg_measurement_subclass_complete ON measurement;
CREATE CONSTRAINT TRIGGER trg_measurement_subclass_complete
    AFTER INSERT OR DELETE ON measurement
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION fn_record_subclass_complete();

DROP TRIGGER IF EXISTS trg_measurement_group_subclass_complete ON measurement_group;
CREATE CONSTRAINT TRIGGER trg_measurement_group_subclass_complete
    AFTER INSERT OR DELETE ON measurement_group
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION fn_record_subclass_complete();

DROP TRIGGER IF EXISTS trg_sleep_session_subclass_complete ON sleep_session;
CREATE CONSTRAINT TRIGGER trg_sleep_session_subclass_complete
    AFTER INSERT OR DELETE ON sleep_session
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION fn_record_subclass_complete();

-- -------------------------------------------------------------------------------------
-- TRIGGER 2 · strava_activity · rules 2 and 7
--   (2) strava_activity is a subclass of workout for the Strava platform only: the foreign key to workout would
--       also accept an Apple or Health Connect workout.
--   (7) strava_activity.gear_id -> gear(gear_id) only guarantees that the gear exists. The activity's owner is
--       record.account_id, the gear's owner is gear.owner_account_id: they must be the same account.
--   Not covered here: changing gear.owner_account_id while activities still use the gear.
-- -------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_strava_activity_valid() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    v_platform       TEXT;
    v_activity_owner BIGINT;
    v_gear_owner     BIGINT;
BEGIN
    SELECT platform_code, account_id INTO v_platform, v_activity_owner FROM record WHERE record_id = NEW.record_id;
    IF v_platform <> 'strava' THEN
        RAISE EXCEPTION 'workout % comes from platform "%", only a Strava workout can be a strava_activity',
            NEW.record_id, v_platform
            USING ERRCODE = 'integrity_constraint_violation';
    END IF;

    IF NEW.gear_id IS NOT NULL THEN
        SELECT owner_account_id INTO v_gear_owner FROM gear WHERE gear_id = NEW.gear_id;
        IF v_gear_owner <> v_activity_owner THEN
            RAISE EXCEPTION 'gear % belongs to account %, but activity % belongs to account %',
                NEW.gear_id, v_gear_owner, NEW.record_id, v_activity_owner
                USING ERRCODE = 'integrity_constraint_violation';
        END IF;
    END IF;
    RETURN NEW;       -- a record_id or gear_id that does not exist is reported by the foreign keys
END $$;

DROP TRIGGER IF EXISTS trg_strava_activity_valid ON strava_activity;
CREATE TRIGGER trg_strava_activity_valid
    BEFORE INSERT OR UPDATE OF gear_id, record_id ON strava_activity
    FOR EACH ROW EXECUTE FUNCTION fn_strava_activity_valid();

-- -------------------------------------------------------------------------------------
-- TRIGGER 3 · lap · rule 8 (a lap lies inside its workout)
--   A lap row has its own start/end time. It must start no earlier and end no later than the
--   workout's record (record.start_time .. record.end_time). If the workout has no end time
--   (end_time IS NULL) only the start is checked.
--   Not covered here: moving the workout's own times after its laps exist. The same function
--   could be attached to workout_segment and sleep_stage (rule 8) with one more CREATE TRIGGER each.
-- -------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_lap_within_workout() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    v_start TIMESTAMPTZ;
    v_end   TIMESTAMPTZ;
BEGIN
    IF NEW.end_time < NEW.start_time THEN
        RAISE EXCEPTION 'lap % of workout %: end_time % is before start_time %',
            NEW.lap_no, NEW.workout_id, NEW.end_time, NEW.start_time
            USING ERRCODE = 'integrity_constraint_violation';
    END IF;
    SELECT start_time, end_time INTO v_start, v_end FROM record WHERE record_id = NEW.workout_id;
    IF NEW.start_time < v_start OR (v_end IS NOT NULL AND NEW.end_time > v_end) THEN
        RAISE EXCEPTION 'lap % (% .. %) is outside workout % (% .. %)',
            NEW.lap_no, NEW.start_time, NEW.end_time, NEW.workout_id, v_start, v_end
            USING ERRCODE = 'integrity_constraint_violation';
    END IF;
    RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS trg_lap_within_workout ON lap;
CREATE TRIGGER trg_lap_within_workout
    BEFORE INSERT OR UPDATE OF start_time, end_time, workout_id ON lap
    FOR EACH ROW EXECUTE FUNCTION fn_lap_within_workout();

-- -------------------------------------------------------------------------------------
-- TRIGGER 4 (supporting) · strava_account, apple_account · rule 2
--   Both subclasses only reference platform_account(account_id), so the foreign key alone would accept a Strava
--   profile for an Apple account. One function serves both tables: the expected platform is the trigger argument.
-- -------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_account_platform() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    v_platform TEXT;
BEGIN
    SELECT platform_code INTO v_platform FROM platform_account WHERE account_id = NEW.account_id;
    IF v_platform <> TG_ARGV[0] THEN
        RAISE EXCEPTION 'account % is on platform "%", so it cannot have a row in %', NEW.account_id, v_platform, TG_TABLE_NAME
            USING ERRCODE = 'integrity_constraint_violation';
    END IF;
    RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS trg_strava_account_platform ON strava_account;
CREATE TRIGGER trg_strava_account_platform
    BEFORE INSERT OR UPDATE OF account_id ON strava_account
    FOR EACH ROW EXECUTE FUNCTION fn_account_platform('strava');

DROP TRIGGER IF EXISTS trg_apple_account_platform ON apple_account;
CREATE TRIGGER trg_apple_account_platform
    BEFORE INSERT OR UPDATE OF account_id ON apple_account
    FOR EACH ROW EXECUTE FUNCTION fn_account_platform('apple_health');

-- #####################################################################################
-- PART B · CHECK CONSTRAINTS
-- #####################################################################################

-- 1) record: end_time is optional (instant records, undetermined duration) but never before start_time
ALTER TABLE record DROP CONSTRAINT IF EXISTS ck_record_end_after_start;
ALTER TABLE record
    ADD CONSTRAINT ck_record_end_after_start CHECK (end_time IS NULL OR end_time >= start_time);

-- 2) workout: average heart rate, when present, is between 20 and 250 bpm (guards against unit mix-ups
--    such as Hz or beats per 15 s from a platform export)
ALTER TABLE workout DROP CONSTRAINT IF EXISTS ck_workout_avg_heart_rate_range;
ALTER TABLE workout
    ADD CONSTRAINT ck_workout_avg_heart_rate_range CHECK (avg_heart_rate_bpm IS NULL OR avg_heart_rate_bpm BETWEEN 20 AND 250);

-- 3) app_authorization: Apple HealthKit never tells an app whether it may READ a type (privacy by design),
--    so for the Apple platform read_status must stay NULL. Possible because the table carries platform_code.
ALTER TABLE app_authorization DROP CONSTRAINT IF EXISTS ck_app_authorization_apple_read;
ALTER TABLE app_authorization
    ADD CONSTRAINT ck_app_authorization_apple_read CHECK (platform_code <> 'apple_health' OR read_status IS NULL);

-- 4) maps_to_activity: confidence 0..1 (1 = exact equivalent, lower for broader/narrower matches)
ALTER TABLE maps_to_activity DROP CONSTRAINT IF EXISTS ck_maps_to_activity_confidence;
ALTER TABLE maps_to_activity
    ADD CONSTRAINT ck_maps_to_activity_confidence CHECK (confidence BETWEEN 0 AND 1);

-- 5) maps_to_record: same rule
ALTER TABLE maps_to_record DROP CONSTRAINT IF EXISTS ck_maps_to_record_confidence;
ALTER TABLE maps_to_record
    ADD CONSTRAINT ck_maps_to_record_confidence CHECK (confidence BETWEEN 0 AND 1);
