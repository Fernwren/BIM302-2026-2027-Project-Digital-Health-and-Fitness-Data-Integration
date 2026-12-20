-- =====================================================================================
-- 03_data.sql  ·  synthetic sample data (no real personal data)  ·  PostgreSQL 16
-- 4 synthetic users (user_id 1..4), 8 platform accounts: Strava 3, Apple Health 3, Health Connect 2.
-- Contains on purpose: workouts recorded by 2-3 platforms (grouped in workout_group), two duplicate
-- candidates that are NOT grouped yet (user 2 on 2026-11-06, user 3 on 2026-11-09), native activity types
-- that only have an approximate common type (Strava Crossfit/Kitesurf, Apple Pickleball, HC Badminton),
-- common activity types that exist on one platform only (e.g. Apple dance, Strava water sports),
-- unit conversions (lb, mi, kJ) and series data (heart rate, power).
-- maps_to_*.match_kind: exact = same meaning; narrower = the native type is a special case of the common
--   type; broader = the native type covers more than the common type; related = overlapping, no containment.
-- The last block checks the lower bounds of the EER that foreign keys cannot express and aborts the whole
-- load (single transaction) if the data breaks one of them.
-- Run after 01_ddl.sql and 02_triggers_checks.sql. The triggers and CHECK constraints already exist, so every
-- row is checked while it is loaded; the record/subclass trigger is deferred and checks each record at COMMIT.
-- =====================================================================================
SET timezone = 'UTC';
BEGIN;

-- activity_type (16 rows)
INSERT INTO activity_type (activity_code, name, parent_activity_code) VALUES
  ('running', 'Running', NULL),
  ('trail_running', 'Trail running', 'running'),
  ('walking', 'Walking', NULL),
  ('hiking', 'Hiking', 'walking'),
  ('cycling', 'Cycling', NULL),
  ('mountain_biking', 'Mountain biking', 'cycling'),
  ('swimming', 'Swimming', NULL),
  ('pool_swimming', 'Pool swimming', 'swimming'),
  ('open_water_swimming', 'Open water swimming', 'swimming'),
  ('strength_training', 'Strength training', NULL),
  ('yoga', 'Yoga', NULL),
  ('rowing', 'Rowing', NULL),
  ('functional_training', 'Functional training', NULL),
  ('dance', 'Dance', NULL),
  ('racquet_sports', 'Racquet sports', NULL),
  ('water_sports', 'Water sports', NULL);

-- club (3 rows)
INSERT INTO club (club_id, name, city, country) VALUES
  (1, 'Izmir Runners', 'Izmir', 'Turkey'),
  (2, 'Ankara MTB Crew', 'Ankara', 'Turkey'),
  (3, 'Istanbul Cyclists', 'Istanbul', 'Turkey');

-- device (14 rows)
INSERT INTO device (device_id, name, device_type, manufacturer, model, hardware_version, firmware_version, software_version, local_identifier, udi) VALUES
  (1, 'Apple Watch Series 8', 'watch', 'Apple', 'Watch6,14', '1.0', '10.1', '10.1', 'AW-E1F2', NULL),
  (2, 'iPhone 15', 'phone', 'Apple', 'iPhone15,4', NULL, '17.1', '17.1', 'IP-1501', NULL),
  (3, 'Garmin Forerunner 255', 'watch', 'Garmin', 'Forerunner 255', NULL, '15.10', NULL, 'GF-255-A', NULL),
  (4, 'Pixel 8', 'phone', 'Google', 'Pixel 8', NULL, '14', '14', 'PX-0801', NULL),
  (5, 'Polar H10', 'chest_strap', 'Polar', 'H10', NULL, '3.1.1', NULL, 'PH-10A', NULL),
  (6, 'Apple Watch SE', 'watch', 'Apple', 'Watch5,12', '1.0', '10.2', '10.2', 'AW-SE-2', NULL),
  (7, 'iPhone 14', 'phone', 'Apple', 'iPhone14,7', NULL, '17.1', '17.1', 'IP-1407', NULL),
  (8, 'iPhone 13', 'phone', 'Apple', 'iPhone14,5', NULL, '17.0', '17.0', 'IP-1305', NULL),
  (9, 'Galaxy S23', 'phone', 'Samsung', 'SM-S911B', NULL, '14', '14', 'GS-2301', NULL),
  (10, 'Fitbit Charge 6', 'band', 'Fitbit', 'Charge 6', NULL, '1.1', NULL, 'FB-C6-1', NULL),
  (11, 'Apple Watch Series 8', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (12, 'Garmin Forerunner 255', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (13, 'Fitbit Charge 6', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL),
  (14, 'Apple Watch Series 8', 'watch', 'Apple', 'Watch6,14', '1.0', '10.2', '10.2', 'AW-S8-3', NULL);

-- platform (3 rows)
INSERT INTO platform (platform_code, name, vendor) VALUES
  ('strava', 'Strava', 'Strava, Inc.'),
  ('apple_health', 'Apple Health', 'Apple Inc.'),
  ('health_connect', 'Health Connect', 'Google LLC');

-- priority_scope (3 rows)
INSERT INTO priority_scope (scope_id) VALUES
  (1),
  (2),
  (3);

-- segment (4 rows)
INSERT INTO segment (segment_id, name, distance_m, average_grade, elevation_high, elevation_low, climb_category) VALUES
  (1, 'Kordon Flat Sprint', 800, 0.4, 5, 3, 0),
  (2, 'Balcova Hill Climb', 2100, 6.2, 310, 180, 3),
  (3, 'Cankaya Park Loop', 3500, 1.1, 905, 880, 0),
  (4, 'Gediz Flat Section', 5200, 0.2, 40, 36, 0);

-- unit (19 rows)
INSERT INTO unit (unit_code, dimension, to_base_factor, to_base_offset) VALUES
  ('m', 'length', 1, 0),
  ('km', 'length', 1000, 0),
  ('mi', 'length', 1609.344, 0),
  ('s', 'time', 1, 0),
  ('min', 'time', 60, 0),
  ('h', 'time', 3600, 0),
  ('kcal', 'energy', 1, 0),
  ('kJ', 'energy', 0.239006, 0),
  ('bpm', 'frequency', 1, 0),
  ('count', 'count', 1, 0),
  ('kg', 'mass', 1, 0),
  ('lb', 'mass', 0.45359237, 0),
  ('mmHg', 'pressure', 1, 0),
  ('W', 'power', 1, 0),
  ('m/s', 'speed', 1, 0),
  ('km/h', 'speed', 0.277778, 0),
  ('degC', 'temperature', 1, 0),
  ('degF', 'temperature', 0.555556, -17.7778),
  ('mL/kg/min', 'vo2', 1, 0);

-- app_user (4 rows)
INSERT INTO app_user (user_id, date_of_birth, biological_sex) VALUES
  (1, '1992-03-18', 'female'),
  (2, '1988-11-02', 'male'),
  (3, '1995-08-30', 'other'),
  (4, '1999-07-25', 'male');

-- workout_group (3 rows)
INSERT INTO workout_group (group_id, match_rule, detected_at) VALUES
  (1, 'same user, compatible activity type, overlapping time', '2026-11-22 10:00:00+00'),
  (2, 'same user, compatible activity type, overlapping time', '2026-11-22 10:00:00+00'),
  (3, 'same user, compatible activity type, overlapping time', '2026-11-22 10:00:00+00');

-- zone_owner (3 rows)
INSERT INTO zone_owner (owner_id) VALUES
  (1),
  (2),
  (3);

-- device_sensor_type (26 rows)
INSERT INTO device_sensor_type (device_id, sensor_type) VALUES
  (1, 'heart_rate'),
  (1, 'accelerometer'),
  (1, 'gps'),
  (1, 'barometer'),
  (2, 'accelerometer'),
  (2, 'gps'),
  (3, 'heart_rate'),
  (3, 'gps'),
  (3, 'accelerometer'),
  (3, 'barometer'),
  (4, 'accelerometer'),
  (4, 'gps'),
  (5, 'heart_rate'),
  (6, 'heart_rate'),
  (6, 'accelerometer'),
  (6, 'gps'),
  (7, 'accelerometer'),
  (7, 'gps'),
  (8, 'accelerometer'),
  (9, 'accelerometer'),
  (9, 'gps'),
  (10, 'heart_rate'),
  (10, 'accelerometer'),
  (14, 'heart_rate'),
  (14, 'accelerometer'),
  (14, 'gps');

-- metric_category (4 rows)
INSERT INTO metric_category (category_name, scope_id) VALUES
  ('activity', 1),
  ('cardio', NULL),
  ('body', NULL),
  ('sleep', 2);

-- native_activity_type (33 rows)
INSERT INTO native_activity_type (platform_code, native_code, native_name) VALUES
  ('strava', 'Run', 'Run'),
  ('strava', 'TrailRun', 'Trail Run'),
  ('strava', 'VirtualRun', 'Virtual Run'),
  ('strava', 'Walk', 'Walk'),
  ('strava', 'Hike', 'Hike'),
  ('strava', 'Ride', 'Ride'),
  ('strava', 'MountainBikeRide', 'Mountain Bike Ride'),
  ('strava', 'VirtualRide', 'Virtual Ride'),
  ('strava', 'Swim', 'Swim'),
  ('strava', 'WeightTraining', 'Weight Training'),
  ('strava', 'Yoga', 'Yoga'),
  ('strava', 'Rowing', 'Rowing'),
  ('strava', 'Crossfit', 'Crossfit'),
  ('strava', 'Kitesurf', 'Kitesurf'),
  ('apple_health', 'HKWorkoutActivityTypeRunning', 'Running'),
  ('apple_health', 'HKWorkoutActivityTypeWalking', 'Walking'),
  ('apple_health', 'HKWorkoutActivityTypeHiking', 'Hiking'),
  ('apple_health', 'HKWorkoutActivityTypeCycling', 'Cycling'),
  ('apple_health', 'HKWorkoutActivityTypeSwimming', 'Swimming'),
  ('apple_health', 'HKWorkoutActivityTypeTraditionalStrengthTraining', 'Traditional Strength Training'),
  ('apple_health', 'HKWorkoutActivityTypeYoga', 'Yoga'),
  ('apple_health', 'HKWorkoutActivityTypeCardioDance', 'Cardio Dance'),
  ('apple_health', 'HKWorkoutActivityTypePickleball', 'Pickleball'),
  ('health_connect', 'EXERCISE_TYPE_RUNNING', 'Running'),
  ('health_connect', 'EXERCISE_TYPE_WALKING', 'Walking'),
  ('health_connect', 'EXERCISE_TYPE_HIKING', 'Hiking'),
  ('health_connect', 'EXERCISE_TYPE_BIKING', 'Biking'),
  ('health_connect', 'EXERCISE_TYPE_SWIMMING_POOL', 'Swimming (pool)'),
  ('health_connect', 'EXERCISE_TYPE_SWIMMING_OPEN_WATER', 'Swimming (open water)'),
  ('health_connect', 'EXERCISE_TYPE_STRENGTH_TRAINING', 'Strength training'),
  ('health_connect', 'EXERCISE_TYPE_YOGA', 'Yoga'),
  ('health_connect', 'EXERCISE_TYPE_ROWING_MACHINE', 'Rowing machine'),
  ('health_connect', 'EXERCISE_TYPE_BADMINTON', 'Badminton');

-- native_record_type (25 rows)
INSERT INTO native_record_type (platform_code, native_name) VALUES
  ('health_connect', 'ExerciseSessionRecord'),
  ('health_connect', 'HeartRateRecord'),
  ('health_connect', 'StepsRecord'),
  ('health_connect', 'DistanceRecord'),
  ('health_connect', 'ActiveCaloriesBurnedRecord'),
  ('health_connect', 'WeightRecord'),
  ('health_connect', 'BloodPressureRecord'),
  ('health_connect', 'SleepSessionRecord'),
  ('health_connect', 'Vo2MaxRecord'),
  ('apple_health', 'HKWorkout'),
  ('apple_health', 'HKQuantityTypeIdentifierHeartRate'),
  ('apple_health', 'HKQuantityTypeIdentifierStepCount'),
  ('apple_health', 'HKQuantityTypeIdentifierDistanceWalkingRunning'),
  ('apple_health', 'HKQuantityTypeIdentifierActiveEnergyBurned'),
  ('apple_health', 'HKQuantityTypeIdentifierBodyMass'),
  ('apple_health', 'HKQuantityTypeIdentifierBloodPressureSystolic'),
  ('apple_health', 'HKQuantityTypeIdentifierBloodPressureDiastolic'),
  ('apple_health', 'HKCategoryTypeIdentifierSleepAnalysis'),
  ('apple_health', 'HKQuantityTypeIdentifierUVExposure'),
  ('strava', 'activity'),
  ('strava', 'heartrate'),
  ('strava', 'watts'),
  ('strava', 'distance'),
  ('strava', 'temp'),
  ('apple_health', 'HKCorrelationTypeIdentifierBloodPressure');

-- owns_device (14 rows)
INSERT INTO owns_device (user_id, device_id) VALUES
  (1, 1),
  (1, 2),
  (1, 11),
  (2, 3),
  (2, 4),
  (2, 5),
  (2, 12),
  (3, 7),
  (3, 9),
  (3, 10),
  (3, 13),
  (4, 6),
  (4, 8),
  (3, 14);

-- platform_account (8 rows)
INSERT INTO platform_account (account_id, external_account_id, user_id, platform_code) VALUES
  (1, '90010', 1, 'strava'),
  (2, NULL, 1, 'apple_health'),
  (3, '90020', 2, 'strava'),
  (4, NULL, 2, 'health_connect'),
  (5, '90030', 3, 'strava'),
  (6, NULL, 3, 'apple_health'),
  (7, NULL, 3, 'health_connect'),
  (8, NULL, 4, 'apple_health');

-- source_app (7 rows)
INSERT INTO source_app (platform_code, app_identifier, name) VALUES
  ('strava', 'com.strava', 'Strava'),
  ('apple_health', 'com.apple.health', 'Health'),
  ('apple_health', 'com.apple.workout', 'Workout (Apple Watch)'),
  ('apple_health', 'com.nike.nikeplus-gps', 'Nike Run Club'),
  ('health_connect', 'com.google.android.apps.fitness', 'Google Fit'),
  ('health_connect', 'com.fitbit.FitbitMobile', 'Fitbit'),
  ('health_connect', 'com.garmin.android.apps.connectmobile', 'Garmin Connect');

-- zone (15 rows)
INSERT INTO zone (owner_id, zone_type, zone_index, min_value, max_value, time_in_zone_sec) VALUES
  (1, 'heartrate', 0, 0, 120, NULL),
  (1, 'heartrate', 1, 120, 140, NULL),
  (1, 'heartrate', 2, 140, 160, NULL),
  (1, 'heartrate', 3, 160, 180, NULL),
  (1, 'heartrate', 4, 180, NULL, NULL),
  (2, 'heartrate', 0, 0, 130, NULL),
  (2, 'heartrate', 1, 130, 148, NULL),
  (2, 'heartrate', 2, 148, 165, NULL),
  (2, 'heartrate', 3, 165, 182, NULL),
  (2, 'heartrate', 4, 182, NULL, NULL),
  (3, 'heartrate', 0, 0, 120, 180),
  (3, 'heartrate', 1, 120, 140, 900),
  (3, 'heartrate', 2, 140, 160, 1700),
  (3, 'heartrate', 3, 160, 180, 700),
  (3, 'heartrate', 4, 180, NULL, 120);

-- apple_account (3 rows)
INSERT INTO apple_account (account_id, blood_type, fitzpatrick_skin_type, wheelchair_use) VALUES
  (2, 'A+', 3, 'no'),
  (6, '0-', 4, 'no'),
  (8, 'B+', 2, 'no');

-- app_access (3 rows)
INSERT INTO app_access (account_id, platform_code, app_identifier, background_read, history_read) VALUES
  (4, 'health_connect', 'com.garmin.android.apps.connectmobile', TRUE, TRUE),
  (4, 'health_connect', 'com.google.android.apps.fitness', FALSE, FALSE),
  (7, 'health_connect', 'com.fitbit.FitbitMobile', TRUE, FALSE);

-- maps_to_activity (33 rows)
INSERT INTO maps_to_activity (platform_code, native_code, activity_code, confidence, match_kind) VALUES
  ('strava', 'Run', 'running', 1.0, 'exact'),
  ('strava', 'TrailRun', 'trail_running', 1.0, 'exact'),
  ('strava', 'VirtualRun', 'running', 0.9, 'narrower'),
  ('strava', 'Walk', 'walking', 1.0, 'exact'),
  ('strava', 'Hike', 'hiking', 1.0, 'exact'),
  ('strava', 'Ride', 'cycling', 1.0, 'exact'),
  ('strava', 'MountainBikeRide', 'mountain_biking', 1.0, 'exact'),
  ('strava', 'VirtualRide', 'cycling', 0.9, 'narrower'),
  ('strava', 'Swim', 'swimming', 1.0, 'exact'),
  ('strava', 'WeightTraining', 'strength_training', 1.0, 'exact'),
  ('strava', 'Yoga', 'yoga', 1.0, 'exact'),
  ('strava', 'Rowing', 'rowing', 1.0, 'exact'),
  ('apple_health', 'HKWorkoutActivityTypeRunning', 'running', 1.0, 'exact'),
  ('apple_health', 'HKWorkoutActivityTypeWalking', 'walking', 1.0, 'exact'),
  ('apple_health', 'HKWorkoutActivityTypeHiking', 'hiking', 1.0, 'exact'),
  ('apple_health', 'HKWorkoutActivityTypeCycling', 'cycling', 1.0, 'exact'),
  ('apple_health', 'HKWorkoutActivityTypeSwimming', 'swimming', 1.0, 'exact'),
  ('apple_health', 'HKWorkoutActivityTypeTraditionalStrengthTraining', 'strength_training', 1.0, 'exact'),
  ('apple_health', 'HKWorkoutActivityTypeYoga', 'yoga', 1.0, 'exact'),
  ('health_connect', 'EXERCISE_TYPE_RUNNING', 'running', 1.0, 'exact'),
  ('health_connect', 'EXERCISE_TYPE_WALKING', 'walking', 1.0, 'exact'),
  ('health_connect', 'EXERCISE_TYPE_HIKING', 'hiking', 1.0, 'exact'),
  ('health_connect', 'EXERCISE_TYPE_BIKING', 'cycling', 1.0, 'exact'),
  ('health_connect', 'EXERCISE_TYPE_SWIMMING_POOL', 'pool_swimming', 1.0, 'exact'),
  ('health_connect', 'EXERCISE_TYPE_SWIMMING_OPEN_WATER', 'open_water_swimming', 1.0, 'exact'),
  ('health_connect', 'EXERCISE_TYPE_STRENGTH_TRAINING', 'strength_training', 1.0, 'exact'),
  ('health_connect', 'EXERCISE_TYPE_YOGA', 'yoga', 1.0, 'exact'),
  ('health_connect', 'EXERCISE_TYPE_ROWING_MACHINE', 'rowing', 0.9, 'narrower'),
  ('strava', 'Crossfit', 'functional_training', 0.7, 'related'),
  ('strava', 'Kitesurf', 'water_sports', 0.8, 'narrower'),
  ('apple_health', 'HKWorkoutActivityTypeCardioDance', 'dance', 1.0, 'exact'),
  ('apple_health', 'HKWorkoutActivityTypePickleball', 'racquet_sports', 0.8, 'narrower'),
  ('health_connect', 'EXERCISE_TYPE_BADMINTON', 'racquet_sports', 0.8, 'narrower');

-- record_type (14 rows)
INSERT INTO record_type (type_code, name, structure, aggregation_style, min_duration_sec, max_duration_sec, category_name, canonical_unit_code, scope_id) VALUES
  ('workout', 'Workout session', 'session', NULL, NULL, NULL, 'activity', NULL, NULL),
  ('heart_rate', 'Heart rate', 'series', 'discrete', NULL, NULL, 'cardio', 'bpm', 3),
  ('power', 'Cycling power', 'series', 'discrete', NULL, NULL, 'activity', 'W', NULL),
  ('steps', 'Steps', 'interval', 'cumulative', NULL, NULL, 'activity', 'count', NULL),
  ('distance', 'Distance', 'interval', 'cumulative', NULL, NULL, 'activity', 'm', NULL),
  ('active_energy', 'Active energy', 'interval', 'cumulative', NULL, NULL, 'activity', 'kcal', NULL),
  ('weight', 'Body weight', 'instant', 'discrete', NULL, NULL, 'body', 'kg', NULL),
  ('blood_pressure', 'Blood pressure', 'group', NULL, NULL, NULL, 'cardio', NULL, NULL),
  ('blood_pressure_systolic', 'Systolic blood pressure', 'instant', 'discrete', NULL, NULL, 'cardio', 'mmHg', NULL),
  ('blood_pressure_diastolic', 'Diastolic blood pressure', 'instant', 'discrete', NULL, NULL, 'cardio', 'mmHg', NULL),
  ('sleep_session', 'Sleep session', 'session', NULL, NULL, NULL, 'sleep', NULL, NULL),
  ('vo2_max', 'VO2 max', 'instant', 'discrete', NULL, NULL, 'cardio', 'mL/kg/min', NULL),
  ('temperature', 'Temperature', 'series', 'discrete', NULL, NULL, 'activity', 'degC', NULL),
  ('uv_exposure', 'UV exposure', 'interval', 'discrete', NULL, NULL, 'body', 'count', NULL);

-- source_priority (7 rows)
INSERT INTO source_priority (account_id, platform_code, app_identifier, scope_id, priority_rank) VALUES
  (4, 'health_connect', 'com.garmin.android.apps.connectmobile', 1, 1),
  (4, 'health_connect', 'com.google.android.apps.fitness', 1, 2),
  (7, 'health_connect', 'com.fitbit.FitbitMobile', 1, 1),
  (7, 'health_connect', 'com.google.android.apps.fitness', 1, 2),
  (2, 'apple_health', 'com.apple.workout', 3, 1),
  (2, 'apple_health', 'com.nike.nikeplus-gps', 3, 2),
  (6, 'apple_health', 'com.apple.workout', 3, 1);

-- source_revision (3 rows)
INSERT INTO source_revision (platform_code, app_identifier, revision_no, version, product_type, os_version) VALUES
  ('apple_health', 'com.apple.workout', 1, '10.1', 'Watch6,14', '10.1'),
  ('apple_health', 'com.apple.workout', 2, '10.2', 'Watch6,14', '10.2'),
  ('apple_health', 'com.apple.workout', 3, '10.2', 'Watch5,12', '10.2');

-- strava_account (3 rows)
INSERT INTO strava_account (account_id, first_name, last_name, city, country, weight_kg, ftp, owner_id) VALUES
  (1, 'Elif', 'Yilmaz', 'Izmir', 'Turkey', 58.5, 180, 1),
  (3, 'Mert', 'Kaya', 'Ankara', 'Turkey', 78.0, 240, 2),
  (5, 'Deniz', 'Arslan', 'Istanbul', 'Turkey', 65.0, NULL, NULL);

-- activity_summary (8 rows)
INSERT INTO activity_summary (account_id, summary_date, active_energy_burned, apple_exercise_time, apple_stand_hours, apple_move_time, active_energy_burned_goal, apple_move_time_goal, apple_exercise_time_goal, apple_stand_hours_goal, activity_move_mode, is_paused) VALUES
  (2, '2026-11-01', 520.4, 2700, 12, 3300, 600, 3600, 1800, 12, 'active_energy', FALSE),
  (2, '2026-11-02', 610.0, 3600, 13, 3900, 600, 3600, 1800, 12, 'active_energy', FALSE),
  (2, '2026-11-03', 330.5, 1500, 10, 2100, 600, 3600, 1800, 12, 'active_energy', FALSE),
  (6, '2026-11-14', 705.2, 4200, 14, 4800, 600, 3600, 1800, 12, 'active_energy', FALSE),
  (6, '2026-11-15', 280.0, 1200, 9, 1800, 600, 3600, 1800, 12, 'active_energy', FALSE),
  (8, '2026-11-03', 450.0, 2400, 11, 3000, 600, 3600, 1800, 12, 'active_energy', FALSE),
  (8, '2026-11-07', 560.3, 3000, 12, 3600, 600, 3600, 1800, 12, 'active_energy', FALSE),
  (8, '2026-11-21', 810.9, 5400, 15, 6000, 600, 3600, 1800, 12, 'active_energy', FALSE);

-- app_authorization (20 rows)
INSERT INTO app_authorization (account_id, platform_code, app_identifier, type_code, read_status, write_status, earliest_read_date) VALUES
  (4, 'health_connect', 'com.garmin.android.apps.connectmobile', 'workout', 'granted', 'granted', NULL),
  (4, 'health_connect', 'com.garmin.android.apps.connectmobile', 'heart_rate', 'granted', 'granted', NULL),
  (4, 'health_connect', 'com.google.android.apps.fitness', 'steps', 'granted', 'granted', NULL),
  (7, 'health_connect', 'com.fitbit.FitbitMobile', 'workout', 'granted', 'granted', NULL),
  (7, 'health_connect', 'com.fitbit.FitbitMobile', 'sleep_session', 'denied', 'granted', NULL),
  (2, 'apple_health', 'com.apple.workout', 'workout', NULL, 'granted', '2026-01-01 00:00:00+00'),
  (2, 'apple_health', 'com.apple.health', 'heart_rate', NULL, 'granted', '2026-01-01 00:00:00+00'),
  (6, 'apple_health', 'com.apple.workout', 'workout', NULL, 'granted', '2026-03-15 00:00:00+00'),
  (8, 'apple_health', 'com.apple.workout', 'workout', NULL, 'granted', NULL),
  (8, 'apple_health', 'com.apple.health', 'steps', NULL, 'granted', '2026-05-01 00:00:00+00'),
  (4, 'health_connect', 'com.garmin.android.apps.connectmobile', 'sleep_session', 'granted', 'granted', NULL),
  (4, 'health_connect', 'com.google.android.apps.fitness', 'workout', 'granted', 'granted', NULL),
  (4, 'health_connect', 'com.google.android.apps.fitness', 'active_energy', 'granted', 'granted', NULL),
  (4, 'health_connect', 'com.google.android.apps.fitness', 'weight', 'granted', 'granted', NULL),
  (4, 'health_connect', 'com.google.android.apps.fitness', 'blood_pressure', 'granted', 'granted', NULL),
  (4, 'health_connect', 'com.google.android.apps.fitness', 'blood_pressure_systolic', 'granted', 'granted', NULL),
  (4, 'health_connect', 'com.google.android.apps.fitness', 'blood_pressure_diastolic', 'granted', 'granted', NULL),
  (7, 'health_connect', 'com.fitbit.FitbitMobile', 'heart_rate', 'granted', 'granted', NULL),
  (2, 'apple_health', 'com.nike.nikeplus-gps', 'heart_rate', NULL, 'denied', NULL),
  (8, 'apple_health', 'com.nike.nikeplus-gps', 'workout', NULL, 'not_determined', NULL);

-- gear (6 rows)
INSERT INTO gear (gear_id, gear_type, name, brand, model, frame_type, owner_account_id) VALUES
  (1, 'shoe', 'Pegasus 40', 'Nike', 'Pegasus 40', NULL, 1),
  (2, 'bike', 'Indoor trainer bike', 'Wahoo', 'Kickr Bike', 'road', 1),
  (4, 'bike', 'Giant TCR', 'Giant', 'TCR Advanced', 'road', 3),
  (5, 'shoe', 'Clifton 9', 'Hoka', 'Clifton 9', NULL, 3),
  (6, 'bike', 'Rockhopper', 'Specialized', 'Rockhopper', 'mountain', 3),
  (7, 'bike', 'Via Nirone', 'Bianchi', 'Via Nirone 7', 'road', 5);

-- maps_to_record (27 rows)
INSERT INTO maps_to_record (platform_code, native_name, type_code, confidence, match_kind) VALUES
  ('health_connect', 'ExerciseSessionRecord', 'workout', 1.0, 'exact'),
  ('health_connect', 'HeartRateRecord', 'heart_rate', 1.0, 'exact'),
  ('health_connect', 'StepsRecord', 'steps', 1.0, 'exact'),
  ('health_connect', 'DistanceRecord', 'distance', 1.0, 'exact'),
  ('health_connect', 'ActiveCaloriesBurnedRecord', 'active_energy', 1.0, 'exact'),
  ('health_connect', 'WeightRecord', 'weight', 1.0, 'exact'),
  ('health_connect', 'BloodPressureRecord', 'blood_pressure', 1.0, 'exact'),
  ('health_connect', 'SleepSessionRecord', 'sleep_session', 1.0, 'exact'),
  ('health_connect', 'Vo2MaxRecord', 'vo2_max', 1.0, 'exact'),
  ('apple_health', 'HKWorkout', 'workout', 1.0, 'exact'),
  ('apple_health', 'HKQuantityTypeIdentifierHeartRate', 'heart_rate', 1.0, 'exact'),
  ('apple_health', 'HKQuantityTypeIdentifierStepCount', 'steps', 1.0, 'exact'),
  ('apple_health', 'HKQuantityTypeIdentifierDistanceWalkingRunning', 'distance', 1.0, 'exact'),
  ('apple_health', 'HKQuantityTypeIdentifierActiveEnergyBurned', 'active_energy', 1.0, 'exact'),
  ('apple_health', 'HKQuantityTypeIdentifierBodyMass', 'weight', 1.0, 'exact'),
  ('apple_health', 'HKQuantityTypeIdentifierBloodPressureSystolic', 'blood_pressure_systolic', 1.0, 'exact'),
  ('apple_health', 'HKQuantityTypeIdentifierBloodPressureDiastolic', 'blood_pressure_diastolic', 1.0, 'exact'),
  ('apple_health', 'HKCategoryTypeIdentifierSleepAnalysis', 'sleep_session', 0.8, 'related'),
  ('apple_health', 'HKQuantityTypeIdentifierUVExposure', 'uv_exposure', 1.0, 'exact'),
  ('strava', 'activity', 'workout', 1.0, 'exact'),
  ('strava', 'heartrate', 'heart_rate', 1.0, 'exact'),
  ('strava', 'watts', 'power', 1.0, 'exact'),
  ('strava', 'distance', 'distance', 1.0, 'exact'),
  ('strava', 'temp', 'temperature', 1.0, 'exact'),
  ('apple_health', 'HKCorrelationTypeIdentifierBloodPressure', 'blood_pressure', 1.0, 'exact'),
  ('health_connect', 'BloodPressureRecord', 'blood_pressure_systolic', 0.9, 'broader'),
  ('health_connect', 'BloodPressureRecord', 'blood_pressure_diastolic', 0.9, 'broader');

-- member_of (5 rows)
INSERT INTO member_of (account_id, club_id, membership, is_admin) VALUES
  (1, 1, 'member', TRUE),
  (3, 2, 'member', FALSE),
  (3, 3, 'pending', FALSE),
  (5, 3, 'member', FALSE),
  (5, 1, 'member', FALSE);

-- record (70 rows)
INSERT INTO record (record_id, native_id, start_time, end_time, start_utc_offset, end_utc_offset, time_zone, recording_method, client_record_id, client_record_version, last_modified, has_undetermined_duration, account_id, platform_code, app_identifier, revision_no, device_id, type_code) VALUES
  (1, 'app-wk-00001', '2026-10-05 07:30:00+00', '2026-10-05 08:12:00+00', NULL, NULL, NULL, NULL, NULL, NULL, '2026-10-05 08:17:00+00', FALSE, 2, 'apple_health', 'com.apple.workout', 1, 1, 'workout'),
  (2, 'str-wk-00002', '2026-10-05 07:30:40+00', '2026-10-05 08:12:10+00', 10800, 10800, 'Europe/Istanbul', NULL, NULL, NULL, '2026-10-05 08:17:10+00', FALSE, 1, 'strava', 'com.strava', NULL, 11, 'workout'),
  (3, 'app-wk-00003', '2026-10-08 06:45:00+00', '2026-10-08 07:20:00+00', NULL, NULL, NULL, NULL, NULL, NULL, '2026-10-08 07:25:00+00', FALSE, 2, 'apple_health', 'com.apple.workout', 1, 1, 'workout'),
  (4, 'str-wk-00004', '2026-10-10 17:00:00+00', '2026-10-10 17:40:00+00', 10800, 10800, 'Europe/Istanbul', NULL, NULL, NULL, '2026-10-10 17:45:00+00', FALSE, 1, 'strava', 'com.strava', NULL, 11, 'workout'),
  (5, 'app-wk-00005', '2026-10-12 16:00:00+00', '2026-10-12 16:45:00+00', NULL, NULL, NULL, NULL, NULL, NULL, '2026-10-12 16:50:00+00', FALSE, 2, 'apple_health', 'com.apple.workout', 1, 1, 'workout'),
  (6, 'str-wk-00006', '2026-10-15 06:30:00+00', '2026-10-15 07:30:00+00', 10800, 10800, 'Europe/Istanbul', NULL, NULL, NULL, '2026-10-15 07:35:00+00', FALSE, 1, 'strava', 'com.strava', NULL, 11, 'workout'),
  (7, 'app-wk-00007', '2026-10-18 15:10:00+00', '2026-10-18 16:05:00+00', NULL, NULL, NULL, NULL, NULL, NULL, '2026-10-18 16:10:00+00', FALSE, 2, 'apple_health', 'com.apple.workout', 2, 1, 'workout'),
  (8, 'str-wk-00008', '2026-10-20 05:45:00+00', '2026-10-20 06:25:00+00', 10800, 10800, 'Europe/Istanbul', NULL, NULL, NULL, '2026-10-20 06:30:00+00', FALSE, 1, 'strava', 'com.strava', NULL, 11, 'workout'),
  (9, 'app-wk-00009', '2026-10-22 17:30:00+00', '2026-10-22 18:30:00+00', NULL, NULL, NULL, NULL, NULL, NULL, '2026-10-22 18:35:00+00', FALSE, 2, 'apple_health', 'com.apple.workout', 2, 1, 'workout'),
  (10, 'str-wk-00010', '2026-10-28 06:15:00+00', '2026-10-28 07:10:00+00', 10800, 10800, 'Europe/Istanbul', NULL, NULL, NULL, '2026-10-28 07:15:00+00', FALSE, 1, 'strava', 'com.strava', NULL, 11, 'workout'),
  (11, 'app-wk-00011', '2026-11-02 18:00:00+00', '2026-11-02 18:45:00+00', NULL, NULL, NULL, NULL, NULL, NULL, '2026-11-02 18:50:00+00', FALSE, 2, 'apple_health', 'com.apple.workout', 2, 1, 'workout'),
  (12, 'str-wk-00012', '2026-11-04 17:30:00+00', '2026-11-04 18:20:00+00', 10800, 10800, 'Europe/Istanbul', NULL, NULL, NULL, '2026-11-04 18:25:00+00', FALSE, 1, 'strava', 'com.strava', NULL, 11, 'workout'),
  (13, 'hea-wk-00013', '2026-11-02 06:00:00+00', '2026-11-02 07:30:00+00', 10800, 10800, NULL, 'actively_recorded', 'garmin-ride-0001', 1, '2026-11-02 07:35:00+00', FALSE, 4, 'health_connect', 'com.garmin.android.apps.connectmobile', NULL, 3, 'workout'),
  (14, 'str-wk-00014', '2026-11-02 06:00:30+00', '2026-11-02 07:30:00+00', 10800, 10800, 'Europe/Istanbul', NULL, NULL, NULL, '2026-11-02 07:35:00+00', FALSE, 3, 'strava', 'com.strava', NULL, 12, 'workout'),
  (15, 'hea-wk-00015', '2026-10-06 05:50:00+00', '2026-10-06 06:35:00+00', 10800, 10800, NULL, 'actively_recorded', 'garmin-run-0001', 1, '2026-10-06 06:40:00+00', FALSE, 4, 'health_connect', 'com.garmin.android.apps.connectmobile', NULL, 3, 'workout'),
  (16, 'str-wk-00016', '2026-10-09 18:20:00+00', '2026-10-09 19:00:00+00', 10800, 10800, 'Europe/Istanbul', NULL, NULL, NULL, '2026-10-09 19:05:00+00', FALSE, 3, 'strava', 'com.strava', NULL, 12, 'workout'),
  (17, 'hea-wk-00017', '2026-10-14 19:00:00+00', '2026-10-14 19:30:00+00', 10800, 10800, NULL, 'manual_entry', NULL, NULL, '2026-10-14 19:35:00+00', FALSE, 4, 'health_connect', 'com.google.android.apps.fitness', NULL, 4, 'workout'),
  (18, 'str-wk-00018', '2026-10-17 07:00:00+00', '2026-10-17 09:00:00+00', 10800, 10800, 'Europe/Istanbul', NULL, NULL, NULL, '2026-10-17 09:05:00+00', FALSE, 3, 'strava', 'com.strava', NULL, 12, 'workout'),
  (19, 'hea-wk-00019', '2026-10-19 18:30:00+00', '2026-10-19 19:30:00+00', 10800, 10800, NULL, 'manual_entry', NULL, NULL, '2026-10-19 19:35:00+00', FALSE, 4, 'health_connect', 'com.google.android.apps.fitness', NULL, 4, 'workout'),
  (20, 'str-wk-00020', '2026-10-24 06:30:00+00', '2026-10-24 08:15:00+00', 10800, 10800, 'Europe/Istanbul', NULL, NULL, NULL, '2026-10-24 08:20:00+00', FALSE, 3, 'strava', 'com.strava', NULL, 12, 'workout'),
  (21, 'hea-wk-00021', '2026-10-25 08:00:00+00', '2026-10-25 10:30:00+00', 10800, 10800, NULL, 'actively_recorded', NULL, NULL, '2026-10-25 10:35:00+00', FALSE, 4, 'health_connect', 'com.garmin.android.apps.connectmobile', NULL, 3, 'workout'),
  (22, 'str-wk-00022', '2026-11-06 05:45:00+00', '2026-11-06 06:34:00+00', 10800, 10800, 'Europe/Istanbul', NULL, NULL, NULL, '2026-11-06 06:39:00+00', FALSE, 3, 'strava', 'com.strava', NULL, 12, 'workout'),
  (23, 'hea-wk-00023', '2026-11-06 05:45:20+00', '2026-11-06 06:34:05+00', 10800, 10800, NULL, 'actively_recorded', 'garmin-run-0002', 1, '2026-11-06 06:39:05+00', FALSE, 4, 'health_connect', 'com.garmin.android.apps.connectmobile', NULL, 3, 'workout'),
  (24, 'app-wk-00024', '2026-11-14 08:00:00+00', '2026-11-14 08:45:00+00', NULL, NULL, NULL, NULL, NULL, NULL, '2026-11-14 08:50:00+00', FALSE, 6, 'apple_health', 'com.apple.workout', 2, 14, 'workout'),
  (25, 'hea-wk-00025', '2026-11-14 08:00:20+00', '2026-11-14 08:44:50+00', 10800, 10800, NULL, 'automatically_recorded', 'fitbit-run-0001', 1, '2026-11-14 08:49:50+00', FALSE, 7, 'health_connect', 'com.fitbit.FitbitMobile', NULL, 10, 'workout'),
  (26, 'str-wk-00026', '2026-11-14 08:00:10+00', '2026-11-14 08:45:05+00', 10800, 10800, 'Europe/Istanbul', NULL, NULL, NULL, '2026-11-14 08:50:05+00', FALSE, 5, 'strava', 'com.strava', NULL, 13, 'workout'),
  (27, 'hea-wk-00027', '2026-11-09 06:30:00+00', '2026-11-09 07:10:00+00', 10800, 10800, NULL, 'actively_recorded', 'fitbit-swim-0001', 1, '2026-11-09 07:15:00+00', FALSE, 7, 'health_connect', 'com.fitbit.FitbitMobile', NULL, 10, 'workout'),
  (28, 'app-wk-00028', '2026-11-09 06:31:00+00', '2026-11-09 07:10:00+00', NULL, NULL, NULL, NULL, NULL, NULL, '2026-11-09 07:15:00+00', FALSE, 6, 'apple_health', 'com.apple.workout', 2, 14, 'workout'),
  (29, 'str-wk-00029', '2026-11-22 09:00:00+00', '2026-11-22 10:15:00+00', 10800, 10800, 'Europe/Istanbul', NULL, NULL, NULL, '2026-11-22 10:20:00+00', FALSE, 5, 'strava', 'com.strava', NULL, 13, 'workout'),
  (30, 'app-wk-00030', '2026-11-18 12:15:00+00', '2026-11-18 12:45:00+00', NULL, NULL, NULL, NULL, NULL, NULL, '2026-11-18 12:50:00+00', FALSE, 6, 'apple_health', 'com.apple.workout', 2, 14, 'workout'),
  (31, 'hea-wk-00031', '2026-11-19 19:00:00+00', '2026-11-19 19:45:00+00', 10800, 10800, NULL, 'actively_recorded', NULL, NULL, '2026-11-19 19:50:00+00', FALSE, 7, 'health_connect', 'com.fitbit.FitbitMobile', NULL, 10, 'workout'),
  (32, 'hea-wk-00032', '2026-11-12 17:00:00+00', '2026-11-12 17:50:00+00', 10800, 10800, NULL, 'manual_entry', NULL, NULL, '2026-11-12 17:55:00+00', FALSE, 7, 'health_connect', 'com.fitbit.FitbitMobile', NULL, 10, 'workout'),
  (33, 'app-wk-00033', '2026-10-30 16:00:00+00', '2026-10-30 16:30:00+00', NULL, NULL, NULL, NULL, NULL, NULL, '2026-10-30 16:35:00+00', FALSE, 8, 'apple_health', 'com.apple.workout', 3, 6, 'workout'),
  (34, 'app-wk-00034', '2026-11-03 15:00:00+00', '2026-11-03 16:00:00+00', NULL, NULL, NULL, NULL, NULL, NULL, '2026-11-03 16:05:00+00', FALSE, 8, 'apple_health', 'com.apple.workout', 3, 6, 'workout'),
  (35, 'app-wk-00035', '2026-11-07 17:00:00+00', '2026-11-07 18:15:00+00', NULL, NULL, NULL, NULL, NULL, NULL, '2026-11-07 18:20:00+00', FALSE, 8, 'apple_health', 'com.apple.workout', 3, 6, 'workout'),
  (36, 'app-wk-00036', '2026-11-21 08:00:00+00', '2026-11-21 11:00:00+00', NULL, NULL, NULL, NULL, NULL, NULL, '2026-11-21 11:05:00+00', FALSE, 8, 'apple_health', 'com.apple.workout', 3, 6, 'workout'),
  (37, 'app-series-00037', '2026-10-05 07:30:00+00', '2026-10-05 08:12:00+00', NULL, NULL, NULL, NULL, NULL, NULL, '2026-10-05 08:17:00+00', FALSE, 2, 'apple_health', 'com.apple.workout', 1, 1, 'heart_rate'),
  (38, 'str-series-00038', '2026-10-05 07:30:40+00', '2026-10-05 08:12:10+00', 10800, 10800, 'Europe/Istanbul', NULL, NULL, NULL, '2026-10-05 08:17:10+00', FALSE, 1, 'strava', 'com.strava', NULL, 11, 'heart_rate'),
  (39, 'hea-series-00039', '2026-11-02 06:00:00+00', '2026-11-02 07:30:00+00', 10800, 10800, NULL, 'actively_recorded', NULL, NULL, '2026-11-02 07:35:00+00', FALSE, 4, 'health_connect', 'com.garmin.android.apps.connectmobile', NULL, 3, 'heart_rate'),
  (40, 'str-series-00040', '2026-11-02 06:00:30+00', '2026-11-02 07:30:00+00', 10800, 10800, 'Europe/Istanbul', NULL, NULL, NULL, '2026-11-02 07:35:00+00', FALSE, 3, 'strava', 'com.strava', NULL, 12, 'heart_rate'),
  (41, 'app-series-00041', '2026-11-14 08:00:00+00', '2026-11-14 08:45:00+00', NULL, NULL, NULL, NULL, NULL, NULL, '2026-11-14 08:50:00+00', FALSE, 6, 'apple_health', 'com.apple.workout', 2, 14, 'heart_rate'),
  (42, 'hea-series-00042', '2026-11-14 08:00:20+00', '2026-11-14 08:44:50+00', 10800, 10800, NULL, 'automatically_recorded', NULL, NULL, '2026-11-14 08:49:50+00', FALSE, 7, 'health_connect', 'com.fitbit.FitbitMobile', NULL, 10, 'heart_rate'),
  (43, 'str-series-00043', '2026-11-14 08:00:10+00', '2026-11-14 08:45:05+00', 10800, 10800, 'Europe/Istanbul', NULL, NULL, NULL, '2026-11-14 08:50:05+00', FALSE, 5, 'strava', 'com.strava', NULL, 13, 'heart_rate'),
  (44, 'hea-series-00044', '2026-10-06 05:50:00+00', '2026-10-06 06:35:00+00', 10800, 10800, NULL, 'actively_recorded', NULL, NULL, '2026-10-06 06:40:00+00', FALSE, 4, 'health_connect', 'com.garmin.android.apps.connectmobile', NULL, 3, 'heart_rate'),
  (45, 'app-series-00045', '2026-11-21 08:00:00+00', '2026-11-21 11:00:00+00', NULL, NULL, NULL, NULL, NULL, NULL, '2026-11-21 11:05:00+00', FALSE, 8, 'apple_health', 'com.apple.workout', 3, 6, 'heart_rate'),
  (46, 'str-series-00046', '2026-11-02 06:00:30+00', '2026-11-02 07:30:00+00', 10800, 10800, 'Europe/Istanbul', NULL, NULL, NULL, '2026-11-02 07:35:00+00', FALSE, 3, 'strava', 'com.strava', NULL, 12, 'power'),
  (47, 'str-series-00047', '2026-10-24 06:30:00+00', '2026-10-24 08:15:00+00', 10800, 10800, 'Europe/Istanbul', NULL, NULL, NULL, '2026-10-24 08:20:00+00', FALSE, 3, 'strava', 'com.strava', NULL, 12, 'power'),
  (48, 'hea-m-00048', '2026-11-01 00:00:00+00', '2026-11-01 23:59:59+00', 10800, 10800, NULL, 'automatically_recorded', NULL, NULL, '2026-11-02 00:04:59+00', FALSE, 4, 'health_connect', 'com.google.android.apps.fitness', NULL, 4, 'steps'),
  (49, 'hea-m-00049', '2026-11-02 00:00:00+00', '2026-11-02 23:59:59+00', 10800, 10800, NULL, 'automatically_recorded', NULL, NULL, '2026-11-03 00:04:59+00', FALSE, 4, 'health_connect', 'com.google.android.apps.fitness', NULL, 4, 'steps'),
  (50, 'hea-m-00050', '2026-11-03 00:00:00+00', '2026-11-03 23:59:59+00', 10800, 10800, NULL, 'automatically_recorded', NULL, NULL, '2026-11-04 00:04:59+00', FALSE, 4, 'health_connect', 'com.google.android.apps.fitness', NULL, 4, 'steps'),
  (51, 'app-m-00051', '2026-11-01 00:00:00+00', '2026-11-01 23:59:59+00', NULL, NULL, NULL, NULL, NULL, NULL, '2026-11-02 00:04:59+00', FALSE, 2, 'apple_health', 'com.apple.health', NULL, 2, 'steps'),
  (52, 'app-m-00052', '2026-11-02 00:00:00+00', '2026-11-02 23:59:59+00', NULL, NULL, NULL, NULL, NULL, NULL, '2026-11-03 00:04:59+00', FALSE, 2, 'apple_health', 'com.apple.health', NULL, 2, 'steps'),
  (53, 'app-m-00053', '2026-11-03 00:00:00+00', '2026-11-03 23:59:59+00', NULL, NULL, NULL, NULL, NULL, NULL, '2026-11-04 00:04:59+00', FALSE, 8, 'apple_health', 'com.apple.health', NULL, 8, 'steps'),
  (54, 'app-m-00054', '2026-11-07 00:00:00+00', '2026-11-07 23:59:59+00', NULL, NULL, NULL, NULL, NULL, NULL, '2026-11-08 00:04:59+00', FALSE, 8, 'apple_health', 'com.apple.health', NULL, 8, 'steps'),
  (55, 'app-m-00055', '2026-11-01 06:30:00+00', '2026-11-01 06:30:00+00', NULL, NULL, NULL, NULL, NULL, NULL, '2026-11-01 06:35:00+00', FALSE, 2, 'apple_health', 'com.apple.health', NULL, 2, 'weight'),
  (56, 'hea-m-00056', '2026-11-01 07:00:00+00', '2026-11-01 07:00:00+00', 10800, 10800, NULL, 'manual_entry', NULL, NULL, '2026-11-01 07:05:00+00', FALSE, 4, 'health_connect', 'com.google.android.apps.fitness', NULL, 4, 'weight'),
  (57, 'app-m-00057', '2026-11-03 07:10:00+00', '2026-11-03 07:10:00+00', NULL, NULL, NULL, NULL, NULL, NULL, '2026-11-03 07:15:00+00', FALSE, 8, 'apple_health', 'com.apple.health', NULL, 8, 'weight'),
  (58, 'app-m-00058', '2026-11-07 00:00:00+00', '2026-11-07 23:59:59+00', NULL, NULL, NULL, NULL, NULL, NULL, '2026-11-08 00:04:59+00', FALSE, 8, 'apple_health', 'com.apple.health', NULL, 8, 'distance'),
  (59, 'hea-m-00059', '2026-11-02 00:00:00+00', '2026-11-02 23:59:59+00', 10800, 10800, NULL, 'automatically_recorded', NULL, NULL, '2026-11-03 00:04:59+00', FALSE, 4, 'health_connect', 'com.google.android.apps.fitness', NULL, 4, 'active_energy'),
  (60, 'hc-bp-00001', '2026-11-04 08:00:00+00', '2026-11-04 08:00:00+00', 10800, 10800, NULL, 'manual_entry', NULL, NULL, '2026-11-04 08:05:00+00', FALSE, 4, 'health_connect', 'com.google.android.apps.fitness', NULL, 4, 'blood_pressure'),
  (61, 'hea-m-00061', '2026-11-04 08:00:00+00', '2026-11-04 08:00:00+00', 10800, 10800, NULL, 'manual_entry', NULL, NULL, '2026-11-04 08:05:00+00', FALSE, 4, 'health_connect', 'com.google.android.apps.fitness', NULL, 4, 'blood_pressure_systolic'),
  (62, 'hea-m-00062', '2026-11-04 08:00:00+00', '2026-11-04 08:00:00+00', 10800, 10800, NULL, 'manual_entry', NULL, NULL, '2026-11-04 08:05:00+00', FALSE, 4, 'health_connect', 'com.google.android.apps.fitness', NULL, 4, 'blood_pressure_diastolic'),
  (63, 'apl-bp-00001', '2026-11-05 09:00:00+00', '2026-11-05 09:00:00+00', NULL, NULL, NULL, NULL, NULL, NULL, '2026-11-05 09:05:00+00', FALSE, 8, 'apple_health', 'com.apple.health', NULL, 8, 'blood_pressure'),
  (64, 'app-m-00064', '2026-11-05 09:00:00+00', '2026-11-05 09:00:00+00', NULL, NULL, NULL, NULL, NULL, NULL, '2026-11-05 09:05:00+00', FALSE, 8, 'apple_health', 'com.apple.health', NULL, 8, 'blood_pressure_systolic'),
  (65, 'app-m-00065', '2026-11-05 09:00:00+00', '2026-11-05 09:00:00+00', NULL, NULL, NULL, NULL, NULL, NULL, '2026-11-05 09:05:00+00', FALSE, 8, 'apple_health', 'com.apple.health', NULL, 8, 'blood_pressure_diastolic'),
  (66, 'hea-sl-00066', '2026-11-03 19:30:00+00', '2026-11-04 03:20:00+00', 10800, 10800, NULL, 'automatically_recorded', NULL, NULL, '2026-11-04 03:25:00+00', FALSE, 4, 'health_connect', 'com.garmin.android.apps.connectmobile', NULL, 3, 'sleep_session'),
  (67, 'app-sl-00067', '2026-11-02 20:00:00+00', '2026-11-03 04:00:00+00', NULL, NULL, NULL, NULL, NULL, NULL, '2026-11-03 04:05:00+00', FALSE, 2, 'apple_health', 'com.apple.health', NULL, 1, 'sleep_session'),
  (68, 'hea-sl-00068', '2026-11-14 20:00:00+00', '2026-11-15 04:10:00+00', 10800, 10800, NULL, 'automatically_recorded', NULL, NULL, '2026-11-15 04:15:00+00', FALSE, 7, 'health_connect', 'com.fitbit.FitbitMobile', NULL, 10, 'sleep_session'),
  (69, 'app-sl-00069', '2026-11-14 20:10:00+00', '2026-11-15 04:05:00+00', NULL, NULL, NULL, NULL, NULL, NULL, '2026-11-15 04:10:00+00', FALSE, 6, 'apple_health', 'com.apple.health', NULL, 14, 'sleep_session'),
  (70, 'app-sl-00070', '2026-11-06 21:30:00+00', '2026-11-07 05:00:00+00', NULL, NULL, NULL, NULL, NULL, NULL, '2026-11-07 05:05:00+00', FALSE, 8, 'apple_health', 'com.apple.health', NULL, 6, 'sleep_session');

-- record_type_allowed_value (6 rows)
INSERT INTO record_type_allowed_value (type_code, allowed_value, meaning) VALUES
  ('sleep_session', 'in_bed', 'In bed, not necessarily asleep'),
  ('sleep_session', 'sleeping', 'Asleep, stage not known'),
  ('sleep_session', 'awake', 'Awake during the session'),
  ('sleep_session', 'light', 'Light sleep (Apple asleepCore)'),
  ('sleep_session', 'deep', 'Deep sleep'),
  ('sleep_session', 'rem', 'REM sleep');

-- measurement (27 rows)
INSERT INTO measurement (record_id, measured_value, original_value, sample_count, original_unit_code) VALUES
  (37, NULL, NULL, 8, 'bpm'),
  (38, NULL, NULL, 8, 'bpm'),
  (39, NULL, NULL, 8, 'bpm'),
  (40, NULL, NULL, 8, 'bpm'),
  (41, NULL, NULL, 8, 'bpm'),
  (42, NULL, NULL, 8, 'bpm'),
  (43, NULL, NULL, 8, 'bpm'),
  (44, NULL, NULL, 8, 'bpm'),
  (45, NULL, NULL, 8, 'bpm'),
  (46, NULL, NULL, 8, 'W'),
  (47, NULL, NULL, 8, 'W'),
  (48, 9120.0, 9120.0, NULL, 'count'),
  (49, 12840.0, 12840.0, NULL, 'count'),
  (50, 6410.0, 6410.0, NULL, 'count'),
  (51, 11250.0, 11250.0, NULL, 'count'),
  (52, 14030.0, 14030.0, NULL, 'count'),
  (53, 8720.0, 8720.0, NULL, 'count'),
  (54, 10110.0, 10110.0, NULL, 'count'),
  (55, 58.513, 129.0, NULL, 'lb'),
  (56, 78.2, 78.2, NULL, 'kg'),
  (57, 72.5, 72.5, NULL, 'kg'),
  (58, 8207.65, 5.1, NULL, 'mi'),
  (59, 573.61, 2400.0, NULL, 'kJ'),
  (61, 122.0, 122.0, NULL, 'mmHg'),
  (62, 80.0, 80.0, NULL, 'mmHg'),
  (64, 118.0, 118.0, NULL, 'mmHg'),
  (65, 76.0, 76.0, NULL, 'mmHg');

-- measurement_group (2 rows)
INSERT INTO measurement_group (record_id) VALUES
  (60),
  (63);

-- record_metadata (9 rows)
INSERT INTO record_metadata (record_id, meta_key, meta_value) VALUES
  (60, 'body_position', 'sitting_down'),
  (60, 'measurement_location', 'left_upper_arm'),
  (37, 'source_sensor', 'optical_wrist'),
  (38, 'series_type', 'time'),
  (38, 'resolution', 'high'),
  (40, 'series_type', 'time'),
  (40, 'resolution', 'high'),
  (43, 'series_type', 'time'),
  (43, 'resolution', 'high');

-- sleep_session (5 rows)
INSERT INTO sleep_session (record_id, title, notes) VALUES
  (66, 'Night sleep', NULL),
  (67, NULL, NULL),
  (68, NULL, NULL),
  (69, NULL, NULL),
  (70, NULL, NULL);

-- workout (36 rows)
INSERT INTO workout (record_id, title, notes, location_type, moving_time_sec, total_distance_m, active_energy_kcal, elevation_gain_m, avg_speed_ms, avg_heart_rate_bpm, perceived_exertion, platform_code, native_code, group_id, match_score, is_master) VALUES
  (1, 'Morning run', NULL, 'outdoor', 2430, 5200, 342.0, 38, 2.140, 156, 6.5, 'apple_health', 'HKWorkoutActivityTypeRunning', 1, 0.96, TRUE),
  (2, 'Morning Run', NULL, NULL, 2400, 5190, 338.0, 36, 2.163, 155, NULL, 'strava', 'Run', 1, 0.96, FALSE),
  (3, NULL, NULL, 'outdoor', 2100, 4100, 270.0, 22, 1.952, 149, NULL, 'apple_health', 'HKWorkoutActivityTypeRunning', NULL, NULL, NULL),
  (4, 'Evening Zwift', NULL, 'indoor', 2400, 17500, 396.0, 0, 7.292, 141, NULL, 'strava', 'VirtualRide', NULL, NULL, NULL),
  (5, 'Yoga flow', NULL, 'indoor', 2700, NULL, 120.0, NULL, NULL, 95, 3.0, 'apple_health', 'HKWorkoutActivityTypeYoga', NULL, NULL, NULL),
  (6, 'Kordon trail', NULL, NULL, 3600, 8300, 590.0, 340, 2.306, 162, NULL, 'strava', 'TrailRun', NULL, NULL, NULL),
  (7, NULL, NULL, 'outdoor', 3300, 4800, 180.0, 12, 1.455, 104, NULL, 'apple_health', 'HKWorkoutActivityTypeWalking', NULL, NULL, NULL),
  (8, 'Pool swim', NULL, NULL, 2400, 1200, 290.0, NULL, 0.5, NULL, NULL, 'strava', 'Swim', NULL, NULL, NULL),
  (9, 'Gym session', NULL, 'indoor', 3600, NULL, 260.0, NULL, NULL, 118, 7.0, 'apple_health', 'HKWorkoutActivityTypeTraditionalStrengthTraining', NULL, NULL, NULL),
  (10, 'Long run', NULL, NULL, 3300, 10050, 655.0, 85, 3.045, 158, NULL, 'strava', 'Run', NULL, NULL, NULL),
  (11, 'Dance cardio', NULL, 'indoor', 2700, NULL, 290.0, NULL, NULL, 134, 6.0, 'apple_health', 'HKWorkoutActivityTypeCardioDance', NULL, NULL, NULL),
  (12, 'WOD', NULL, 'indoor', 3000, NULL, 420.0, NULL, NULL, 148, NULL, 'strava', 'Crossfit', NULL, NULL, NULL),
  (13, 'Road ride', NULL, NULL, 5400, 41200, 905.0, 410, 7.63, 148, 6.0, 'health_connect', 'EXERCISE_TYPE_BIKING', 2, 0.98, TRUE),
  (14, 'Road ride', NULL, NULL, 5370, 41150, 1210.0, 405, 7.663, 147, NULL, 'strava', 'Ride', 2, 0.98, FALSE),
  (15, 'Interval run', NULL, NULL, 2700, 6100, 410.0, 40, 2.259, 152, 6.0, 'health_connect', 'EXERCISE_TYPE_RUNNING', NULL, NULL, NULL),
  (16, 'Easy run', NULL, NULL, 2400, 5400, 420.0, 30, 2.25, 150, NULL, 'strava', 'Run', NULL, NULL, NULL),
  (17, 'Erg 30', NULL, NULL, 1800, 4500, 250.0, NULL, 2.5, 143, 7.0, 'health_connect', 'EXERCISE_TYPE_ROWING_MACHINE', NULL, NULL, NULL),
  (18, 'Forest MTB', NULL, NULL, 7200, 28000, 1150.0, 760, 3.889, 145, NULL, 'strava', 'MountainBikeRide', NULL, NULL, NULL),
  (19, 'Badminton', NULL, NULL, 3600, NULL, 400.0, NULL, NULL, 138, 6.0, 'health_connect', 'EXERCISE_TYPE_BADMINTON', NULL, NULL, NULL),
  (20, 'Saturday ride', NULL, NULL, 6300, 52000, 1320.0, 520, 8.254, 140, NULL, 'strava', 'Ride', NULL, NULL, NULL),
  (21, 'Hike', NULL, NULL, 9000, 11200, 780.0, 620, 1.244, 118, 4.0, 'health_connect', 'EXERCISE_TYPE_HIKING', NULL, NULL, NULL),
  (22, 'Run', NULL, NULL, 2940, 7000, 485.0, 55, 2.381, 153, NULL, 'strava', 'Run', NULL, NULL, NULL),
  (23, 'Run', NULL, NULL, 2925, 6980, 470.0, 54, 2.386, 153, 6.0, 'health_connect', 'EXERCISE_TYPE_RUNNING', NULL, NULL, NULL),
  (24, 'Run', NULL, 'outdoor', 2700, 6500, 430.0, 48, 2.407, 160, 7.0, 'apple_health', 'HKWorkoutActivityTypeRunning', 3, 0.95, TRUE),
  (25, 'Run', NULL, NULL, 2670, 6420, 425.0, NULL, 2.404, 158, NULL, 'health_connect', 'EXERCISE_TYPE_RUNNING', 3, 0.93, FALSE),
  (26, 'Saturday run', NULL, NULL, 2695, 6470, 428.0, 47, 2.401, 159, NULL, 'strava', 'Run', 3, 0.94, FALSE),
  (27, 'Pool', NULL, NULL, 2400, 1500, 310.0, NULL, 0.625, 132, 6.0, 'health_connect', 'EXERCISE_TYPE_SWIMMING_POOL', NULL, NULL, NULL),
  (28, 'Swim', NULL, 'indoor', 2340, 1480, 300.0, NULL, 0.632, 130, NULL, 'apple_health', 'HKWorkoutActivityTypeSwimming', NULL, NULL, NULL),
  (29, 'Sunday ride', NULL, NULL, 4500, 30000, 842.0, 220, 6.667, 138, NULL, 'strava', 'Ride', NULL, NULL, NULL),
  (30, NULL, NULL, 'outdoor', 1800, 2300, 90.0, 6, 1.278, 98, NULL, 'apple_health', 'HKWorkoutActivityTypeWalking', NULL, NULL, NULL),
  (31, 'Evening yoga', NULL, NULL, 2700, NULL, 115.0, NULL, NULL, 92, 3.0, 'health_connect', 'EXERCISE_TYPE_YOGA', NULL, NULL, NULL),
  (32, 'Legs day', NULL, NULL, 3000, NULL, 240.0, NULL, NULL, 120, 8.0, 'health_connect', 'EXERCISE_TYPE_STRENGTH_TRAINING', NULL, NULL, NULL),
  (33, 'Run', NULL, 'outdoor', 1800, 4300, 290.0, 15, 2.389, 163, 7.0, 'apple_health', 'HKWorkoutActivityTypeRunning', NULL, NULL, NULL),
  (34, 'Ride', NULL, 'outdoor', 3600, 21000, 480.0, 90, 5.833, 142, 6.0, 'apple_health', 'HKWorkoutActivityTypeCycling', NULL, NULL, NULL),
  (35, 'Pickleball', NULL, 'outdoor', 4500, NULL, 410.0, NULL, NULL, 131, 6.0, 'apple_health', 'HKWorkoutActivityTypePickleball', NULL, NULL, NULL),
  (36, 'Weekend hike', NULL, 'outdoor', 10800, 12400, 810.9, 520, 1.148, 124, 5.0, 'apple_health', 'HKWorkoutActivityTypeHiking', NULL, NULL, NULL);

-- attached_to (11 rows)
INSERT INTO attached_to (workout_id, measurement_id) VALUES
  (1, 37),
  (2, 38),
  (13, 39),
  (14, 40),
  (24, 41),
  (25, 42),
  (26, 43),
  (15, 44),
  (36, 45),
  (14, 46),
  (20, 47);

-- measurement_grouping (4 rows)
INSERT INTO measurement_grouping (measurement_group_id, measurement_id) VALUES
  (60, 61),
  (60, 62),
  (63, 64),
  (63, 65);

-- lap (9 rows)
INSERT INTO lap (workout_id, lap_no, native_id, start_time, end_time, distance_m, nominal_length_m, avg_speed_ms) VALUES
  (10, 1, 'lap-1', '2026-10-28 06:15:00+00', '2026-10-28 06:26:00+00', 2010, NULL, 3.045),
  (10, 2, 'lap-2', '2026-10-28 06:26:00+00', '2026-10-28 06:37:00+00', 2010, NULL, 3.045),
  (10, 3, 'lap-3', '2026-10-28 06:37:00+00', '2026-10-28 06:48:00+00', 2010, NULL, 3.045),
  (10, 4, 'lap-4', '2026-10-28 06:48:00+00', '2026-10-28 06:59:00+00', 2010, NULL, 3.045),
  (10, 5, 'lap-5', '2026-10-28 06:59:00+00', '2026-10-28 07:10:00+00', 2010, NULL, 3.045),
  (27, 1, NULL, '2026-11-09 06:30:00+00', '2026-11-09 06:40:00+00', NULL, 25.0, NULL),
  (27, 2, NULL, '2026-11-09 06:40:00+00', '2026-11-09 06:50:00+00', NULL, 25.0, NULL),
  (27, 3, NULL, '2026-11-09 06:50:00+00', '2026-11-09 07:00:00+00', NULL, 25.0, NULL),
  (27, 4, NULL, '2026-11-09 07:00:00+00', '2026-11-09 07:10:00+00', NULL, 25.0, NULL);

-- route_point (11 rows)
INSERT INTO route_point (workout_id, point_time, latitude, longitude, altitude, speed, course, horizontal_accuracy, vertical_accuracy) VALUES
  (6, '2026-10-15 06:30:00+00', 38.4237, 27.1428, 12.0, 2.3, 290.0, 5.0, 8.0),
  (6, '2026-10-15 06:40:00+00', 38.4251, 27.1389, 19.5, 2.3, 290.0, 5.0, 8.0),
  (6, '2026-10-15 06:50:00+00', 38.4272, 27.135, 27.0, 2.3, 290.0, 5.0, 8.0),
  (6, '2026-10-15 07:00:00+00', 38.429, 27.1311, 34.5, 2.3, 290.0, 5.0, 8.0),
  (6, '2026-10-15 07:10:00+00', 38.4311, 27.1275, 42.0, 2.3, 290.0, 5.0, 8.0),
  (6, '2026-10-15 07:20:00+00', 38.4335, 27.124, 49.5, 2.3, 290.0, 5.0, 8.0),
  (36, '2026-11-21 08:00:00+00', 38.28, 27.01, 140, 1.1, 45.0, 4.0, 6.0),
  (36, '2026-11-21 08:40:00+00', 38.285, 27.015, 230, 1.1, 45.0, 4.0, 6.0),
  (36, '2026-11-21 09:20:00+00', 38.291, 27.023, 320, 1.1, 45.0, 4.0, 6.0),
  (36, '2026-11-21 10:00:00+00', 38.2975, 27.031, 410, 1.1, 45.0, 4.0, 6.0),
  (36, '2026-11-21 10:40:00+00', 38.303, 27.0405, 500, 1.1, 45.0, 4.0, 6.0);

-- series_point (88 rows)
INSERT INTO series_point (measurement_id, point_time, point_value) VALUES
  (37, '2026-10-05 07:30:00+00', 138.0),
  (37, '2026-10-05 07:36:00+00', 148.9),
  (37, '2026-10-05 07:42:00+00', 159.8),
  (37, '2026-10-05 07:48:00+00', 165.7),
  (37, '2026-10-05 07:54:00+00', 167.2),
  (37, '2026-10-05 08:00:00+00', 167.7),
  (37, '2026-10-05 08:06:00+00', 159.9),
  (37, '2026-10-05 08:12:00+00', 146.8),
  (38, '2026-10-05 07:30:40+00', 137.0),
  (38, '2026-10-05 07:36:35+00', 148.8),
  (38, '2026-10-05 07:42:31+00', 160.1),
  (38, '2026-10-05 07:48:27+00', 165.7),
  (38, '2026-10-05 07:54:22+00', 168.9),
  (38, '2026-10-05 08:00:18+00', 165.6),
  (38, '2026-10-05 08:06:14+00', 159.1),
  (38, '2026-10-05 08:12:10+00', 148.1),
  (39, '2026-11-02 06:00:00+00', 131.7),
  (39, '2026-11-02 06:12:51+00', 140.7),
  (39, '2026-11-02 06:25:42+00', 153.8),
  (39, '2026-11-02 06:38:34+00', 156.0),
  (39, '2026-11-02 06:51:25+00', 158.7),
  (39, '2026-11-02 07:04:17+00', 158.7),
  (39, '2026-11-02 07:17:08+00', 152.0),
  (39, '2026-11-02 07:30:00+00', 142.0),
  (40, '2026-11-02 06:00:30+00', 129.0),
  (40, '2026-11-02 06:13:17+00', 142.1),
  (40, '2026-11-02 06:26:04+00', 150.0),
  (40, '2026-11-02 06:38:51+00', 157.2),
  (40, '2026-11-02 06:51:38+00', 158.1),
  (40, '2026-11-02 07:04:25+00', 157.4),
  (40, '2026-11-02 07:17:12+00', 148.8),
  (40, '2026-11-02 07:30:00+00', 138.3),
  (41, '2026-11-14 08:00:00+00', 139.3),
  (41, '2026-11-14 08:06:25+00', 153.9),
  (41, '2026-11-14 08:12:51+00', 165.0),
  (41, '2026-11-14 08:19:17+00', 170.5),
  (41, '2026-11-14 08:25:42+00', 173.9),
  (41, '2026-11-14 08:32:08+00', 171.0),
  (41, '2026-11-14 08:38:34+00', 164.2),
  (41, '2026-11-14 08:45:00+00', 151.1),
  (42, '2026-11-14 08:00:20+00', 140.2),
  (42, '2026-11-14 08:06:41+00', 150.9),
  (42, '2026-11-14 08:13:02+00', 164.1),
  (42, '2026-11-14 08:19:24+00', 167.1),
  (42, '2026-11-14 08:25:45+00', 170.4),
  (42, '2026-11-14 08:32:07+00', 169.1),
  (42, '2026-11-14 08:38:28+00', 159.8),
  (42, '2026-11-14 08:44:50+00', 148.8),
  (43, '2026-11-14 08:00:10+00', 140.1),
  (43, '2026-11-14 08:06:35+00', 153.3),
  (43, '2026-11-14 08:13:00+00', 162.4),
  (43, '2026-11-14 08:19:25+00', 168.3),
  (43, '2026-11-14 08:25:50+00', 171.3),
  (43, '2026-11-14 08:32:15+00', 171.0),
  (43, '2026-11-14 08:38:40+00', 163.7),
  (43, '2026-11-14 08:45:05+00', 149.8),
  (44, '2026-10-06 05:50:00+00', 133.9),
  (44, '2026-10-06 05:56:25+00', 144.7),
  (44, '2026-10-06 06:02:51+00', 157.4),
  (44, '2026-10-06 06:09:17+00', 162.4),
  (44, '2026-10-06 06:15:42+00', 164.8),
  (44, '2026-10-06 06:22:08+00', 162.9),
  (44, '2026-10-06 06:28:34+00', 153.7),
  (44, '2026-10-06 06:35:00+00', 143.2),
  (45, '2026-11-21 08:00:00+00', 108.3),
  (45, '2026-11-21 08:25:42+00', 117.8),
  (45, '2026-11-21 08:51:25+00', 126.6),
  (45, '2026-11-21 09:17:08+00', 132.8),
  (45, '2026-11-21 09:42:51+00', 133.5),
  (45, '2026-11-21 10:08:34+00', 133.9),
  (45, '2026-11-21 10:34:17+00', 127.3),
  (45, '2026-11-21 11:00:00+00', 118.6),
  (46, '2026-11-02 06:00:30+00', 165.0),
  (46, '2026-11-02 06:13:17+00', 215.0),
  (46, '2026-11-02 06:26:04+00', 265.0),
  (46, '2026-11-02 06:38:51+00', 185.0),
  (46, '2026-11-02 06:51:38+00', 295.0),
  (46, '2026-11-02 07:04:25+00', 220.0),
  (46, '2026-11-02 07:17:12+00', 150.0),
  (46, '2026-11-02 07:30:00+00', 235.0),
  (47, '2026-10-24 06:30:00+00', 150.0),
  (47, '2026-10-24 06:45:00+00', 200.0),
  (47, '2026-10-24 07:00:00+00', 250.0),
  (47, '2026-10-24 07:15:00+00', 170.0),
  (47, '2026-10-24 07:30:00+00', 280.0),
  (47, '2026-10-24 07:45:00+00', 205.0),
  (47, '2026-10-24 08:00:00+00', 135.0),
  (47, '2026-10-24 08:15:00+00', 220.0);

-- sleep_stage (19 rows)
INSERT INTO sleep_stage (session_id, stage_start, stage_end, stage_type) VALUES
  (66, '2026-11-03 19:30:00+00', '2026-11-03 20:10:00+00', 'awake_in_bed'),
  (66, '2026-11-03 20:10:00+00', '2026-11-03 22:00:00+00', 'light'),
  (66, '2026-11-03 22:00:00+00', '2026-11-03 23:30:00+00', 'deep'),
  (66, '2026-11-03 23:30:00+00', '2026-11-04 01:00:00+00', 'rem'),
  (66, '2026-11-04 01:00:00+00', '2026-11-04 03:20:00+00', 'light'),
  (67, '2026-11-02 20:00:00+00', '2026-11-02 21:30:00+00', 'light'),
  (67, '2026-11-02 21:30:00+00', '2026-11-02 23:00:00+00', 'deep'),
  (67, '2026-11-02 23:00:00+00', '2026-11-03 00:30:00+00', 'rem'),
  (67, '2026-11-03 00:30:00+00', '2026-11-03 04:00:00+00', 'light'),
  (68, '2026-11-14 20:00:00+00', '2026-11-14 20:30:00+00', 'awake'),
  (68, '2026-11-14 20:30:00+00', '2026-11-14 23:00:00+00', 'light'),
  (68, '2026-11-14 23:00:00+00', '2026-11-15 00:40:00+00', 'deep'),
  (68, '2026-11-15 00:40:00+00', '2026-11-15 04:10:00+00', 'rem'),
  (69, '2026-11-14 20:10:00+00', '2026-11-14 23:00:00+00', 'light'),
  (69, '2026-11-14 23:00:00+00', '2026-11-15 00:30:00+00', 'deep'),
  (69, '2026-11-15 00:30:00+00', '2026-11-15 04:05:00+00', 'rem'),
  (70, '2026-11-06 21:30:00+00', '2026-11-07 00:00:00+00', 'light'),
  (70, '2026-11-07 00:00:00+00', '2026-11-07 01:30:00+00', 'deep'),
  (70, '2026-11-07 01:30:00+00', '2026-11-07 05:00:00+00', 'rem');

-- strava_activity (13 rows)
INSERT INTO strava_activity (record_id, is_trainer, avg_watts, max_watts, kilojoules, gear_id, owner_id) VALUES
  (2, FALSE, NULL, NULL, NULL, 1, NULL),
  (4, TRUE, 150.0, 410, 360.0, 2, NULL),
  (6, FALSE, NULL, NULL, NULL, 1, 3),
  (8, FALSE, NULL, NULL, NULL, NULL, NULL),
  (10, FALSE, NULL, NULL, NULL, 1, NULL),
  (12, TRUE, NULL, NULL, NULL, NULL, NULL),
  (14, FALSE, 205.0, 690, 1100.0, 4, NULL),
  (16, FALSE, NULL, NULL, NULL, 5, NULL),
  (18, FALSE, NULL, NULL, NULL, 6, NULL),
  (20, FALSE, 190.0, 720, 1200.0, 4, NULL),
  (22, FALSE, NULL, NULL, NULL, 5, NULL),
  (26, FALSE, NULL, NULL, NULL, NULL, NULL),
  (29, FALSE, 170.0, NULL, 765.0, 7, NULL);

-- workout_event (2 rows)
INSERT INTO workout_event (workout_id, event_no, event_type, start_time, end_time) VALUES
  (1, 1, 'pause', '2026-10-05 07:45:00+00', '2026-10-05 07:46:30+00'),
  (1, 2, 'resume', '2026-10-05 07:46:30+00', '2026-10-05 07:46:30+00');

-- workout_segment (5 rows)
INSERT INTO workout_segment (workout_id, segment_no, native_id, start_time, end_time, native_segment_type, repetition_count, weight_kg, set_index, perceived_exertion, location_type, swimming_location_type, lap_length_m) VALUES
  (32, 1, NULL, '2026-11-12 17:00:00+00', '2026-11-12 17:10:00+00', 'EXERCISE_SEGMENT_TYPE_SQUAT', 10, 60.0, 1, 6.0, NULL, NULL, NULL),
  (32, 2, NULL, '2026-11-12 17:15:00+00', '2026-11-12 17:25:00+00', 'EXERCISE_SEGMENT_TYPE_SQUAT', 10, 70.0, 2, 7.0, NULL, NULL, NULL),
  (32, 3, NULL, '2026-11-12 17:30:00+00', '2026-11-12 17:40:00+00', 'EXERCISE_SEGMENT_TYPE_SQUAT', 8, 80.0, 3, 8.0, NULL, NULL, NULL),
  (36, 1, 'hkact-1', '2026-11-21 08:00:00+00', '2026-11-21 09:30:00+00', 'HKWorkoutActivityTypeHiking', NULL, NULL, NULL, NULL, 'outdoor', NULL, NULL),
  (36, 2, 'hkact-2', '2026-11-21 09:30:00+00', '2026-11-21 11:00:00+00', 'HKWorkoutActivityTypeWalking', NULL, NULL, NULL, NULL, 'outdoor', NULL, NULL);

-- activity_comment (5 rows)
INSERT INTO activity_comment (comment_id, comment_text, created_at, activity_id, author_account_id) VALUES
  (1, 'Great trail effort!', '2026-10-15 09:00:00+00', 6, 3),
  (2, 'Beautiful route', '2026-10-15 09:30:00+00', 6, 5),
  (3, 'Strong ride', '2026-11-02 09:00:00+00', 14, 1),
  (4, 'Nice long run', '2026-10-28 09:10:00+00', 10, 3),
  (5, 'Sunday vibes', '2026-11-22 12:00:00+00', 29, 3);

-- gives_kudos (10 rows)
INSERT INTO gives_kudos (account_id, activity_id) VALUES
  (3, 6),
  (5, 6),
  (1, 14),
  (5, 14),
  (1, 16),
  (3, 10),
  (5, 10),
  (3, 29),
  (1, 29),
  (1, 20);

-- segment_effort (8 rows)
INSERT INTO segment_effort (effort_id, start_time, elapsed_time_sec, moving_time_sec, pr_rank, kom_rank, activity_id, segment_id) VALUES
  (1, '2026-10-15 06:40:00+00', 190, 190, 3, NULL, 6, 1),
  (2, '2026-10-15 07:05:00+00', 640, 610, 2, NULL, 6, 2),
  (3, '2026-10-28 06:20:00+00', 175, 175, 1, NULL, 10, 1),
  (4, '2026-10-09 18:30:00+00', 760, 755, 4, NULL, 16, 3),
  (5, '2026-10-24 07:00:00+00', 640, 640, 2, 12, 20, 4),
  (6, '2026-11-06 05:55:00+00', 745, 745, 1, NULL, 22, 3),
  (7, '2026-11-02 06:20:00+00', 650, 650, 5, 30, 14, 4),
  (8, '2026-11-22 09:20:00+00', 700, 690, 3, NULL, 29, 4);

-- strava_activity_tag (5 rows)
INSERT INTO strava_activity_tag (activity_id, tag) VALUES
  (6, 'trail'),
  (6, 'race-prep'),
  (14, 'group-ride'),
  (20, 'long'),
  (10, 'long');

-- workout_event_metadata (1 rows)
INSERT INTO workout_event_metadata (workout_id, event_no, meta_key, meta_value) VALUES
  (1, 1, 'reason', 'traffic_light');

-- workout_segment_metadata (3 rows)
INSERT INTO workout_segment_metadata (workout_id, segment_no, meta_key, meta_value) VALUES
  (32, 1, 'exercise', 'squat'),
  (32, 2, 'exercise', 'squat'),
  (32, 3, 'exercise', 'squat');

-- EER lower bounds that foreign keys cannot express (rule 4 of the logical model):
--   USER (1,M) accounts, MEASUREMENT_GROUP (1,M) measurements, NATIVE_ACTIVITY_TYPE / NATIVE_RECORD_TYPE (1,M) mappings,
--   WORKOUT_GROUP (2,M) workouts. A violation raises an exception and the whole load is rolled back.
DO $$
DECLARE v_bad TEXT;
BEGIN
    SELECT string_agg('app_user ' || user_id, ', ') INTO v_bad FROM app_user u
     WHERE NOT EXISTS (SELECT 1 FROM platform_account a WHERE a.user_id = u.user_id);
    IF v_bad IS NOT NULL THEN RAISE EXCEPTION 'user without account: %', v_bad; END IF;

    SELECT string_agg('measurement_group ' || record_id, ', ') INTO v_bad FROM measurement_group g
     WHERE NOT EXISTS (SELECT 1 FROM measurement_grouping x WHERE x.measurement_group_id = g.record_id);
    IF v_bad IS NOT NULL THEN RAISE EXCEPTION 'measurement group without measurement: %', v_bad; END IF;

    SELECT string_agg(platform_code || '/' || native_code, ', ') INTO v_bad FROM native_activity_type n
     WHERE NOT EXISTS (SELECT 1 FROM maps_to_activity m WHERE m.platform_code = n.platform_code AND m.native_code = n.native_code);
    IF v_bad IS NOT NULL THEN RAISE EXCEPTION 'native activity type without mapping: %', v_bad; END IF;

    SELECT string_agg(platform_code || '/' || native_name, ', ') INTO v_bad FROM native_record_type n
     WHERE NOT EXISTS (SELECT 1 FROM maps_to_record m WHERE m.platform_code = n.platform_code AND m.native_name = n.native_name);
    IF v_bad IS NOT NULL THEN RAISE EXCEPTION 'native record type without mapping: %', v_bad; END IF;

    SELECT string_agg('workout_group ' || group_id, ', ') INTO v_bad FROM workout_group g
     WHERE (SELECT count(*) FROM workout w WHERE w.group_id = g.group_id) < 2;
    IF v_bad IS NOT NULL THEN RAISE EXCEPTION 'workout group with fewer than 2 workouts: %', v_bad; END IF;
END $$;

-- keep identity sequences in step with the explicitly inserted ids
DO $$
BEGIN
    PERFORM setval(pg_get_serial_sequence('app_user', 'user_id'), (SELECT max(user_id) FROM app_user));
    PERFORM setval(pg_get_serial_sequence('platform_account', 'account_id'), (SELECT max(account_id) FROM platform_account));
    PERFORM setval(pg_get_serial_sequence('device', 'device_id'), (SELECT max(device_id) FROM device));
    PERFORM setval(pg_get_serial_sequence('record', 'record_id'), (SELECT max(record_id) FROM record));
    PERFORM setval(pg_get_serial_sequence('segment', 'segment_id'), (SELECT max(segment_id) FROM segment));
    PERFORM setval(pg_get_serial_sequence('segment_effort', 'effort_id'), (SELECT max(effort_id) FROM segment_effort));
    PERFORM setval(pg_get_serial_sequence('activity_comment', 'comment_id'), (SELECT max(comment_id) FROM activity_comment));
    PERFORM setval(pg_get_serial_sequence('club', 'club_id'), (SELECT max(club_id) FROM club));
    PERFORM setval(pg_get_serial_sequence('gear', 'gear_id'), (SELECT max(gear_id) FROM gear));
    PERFORM setval(pg_get_serial_sequence('workout_group', 'group_id'), (SELECT max(group_id) FROM workout_group));
    PERFORM setval(pg_get_serial_sequence('zone_owner', 'owner_id'), (SELECT max(owner_id) FROM zone_owner));
    PERFORM setval(pg_get_serial_sequence('priority_scope', 'scope_id'), (SELECT max(scope_id) FROM priority_scope));
END $$;

COMMIT;