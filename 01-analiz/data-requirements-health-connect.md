# Data Requirements: Google Health Connect

## 1. User and Profile Data

Health Connect has no user account and no profile. It is a store on the Android device, and the data belongs to the Android user of that phone. There is no name, birth date or gender field. Height and weight are not profile fields either, they are saved as normal measurement records (`HeightRecord`, `WeightRecord`).

Privacy works through permissions. Each app asks for a separate read and a separate write permission for every data type, and the user can change them at any time. Removing a permission does not delete the data that is already stored. There are two special permissions: reading in the background and reading history.

By default, an app can read data from up to 30 days before the first permission was granted. On Android 14 and higher this limit applies only to data written by other apps, because an app can read its own data without a time limit. On Android 13 and lower the limit applies to all data. The history permission (`PERMISSION_READ_HEALTH_DATA_HISTORY`) removes the limit. Without it, reading records older than 30 days gives an error.

## 2. Devices and Sensors

Every record has a `device` field in its metadata. The device type is required for automatically and actively recorded data (watch, phone, scale, ring, fitness band, chest strap and so on). For manually entered data and unknown recording methods it is optional. Manufacturer and model are optional, and newer versions also have an optional unique device identifier (UDI) for medical devices.

A device has no id of its own, so the platform gives no way to tell two devices apart except by this information. The sensor type is not stored. The data type already tells it (for example heart rate comes from a heart rate sensor).

## 3. Activity and Workout Records

A workout is an `ExerciseSessionRecord`. It has a start and end time (with zone offset), an exercise type, a title and notes. Newer Android versions also allow a perceived exertion value from 0 to 10 (Borg CR10 scale). A session can have three lists:

- **Route:** points with time, latitude and longitude, and optionally altitude, horizontal accuracy and vertical accuracy. The route is read separately and needs its own permission.
- **Laps:** start time, end time and an optional length.
- **Segments:** start time, end time, segment type and repetition count, and optionally weight, set index and rate of perceived exertion (0 to 10).

Duration is not a field of the session. We derive it from end time minus start time. This is elapsed time, not necessarily moving time.

Distance, calories, steps and heart rate are not stored inside the session. They are separate record types, and they match a session only by time range. There is no foreign key between them. Exercise types are a flat list of 62 constants (running, biking, swimming and so on), without any hierarchy.

## 4. Health Metrics, Units and Sampling

Health Connect is organized around time-stamped records. An exercise session is one record type among others, not the center of all data. In the pages we used, daily summaries are described as results of aggregation, not as a stored record type.

The documentation lists 42 record classes in 7 categories: Activity (15), Body Measurement (7), Cycle Tracking (7), Nutrition (2), Sleep (1), Vitals (9) and Wellness (1). Every record class has one of three structures:

| Structure | Meaning | Example |
|---|---|---|
| Instantaneous | One point in time | `WeightRecord`, `OxygenSaturationRecord` |
| Interval | Start and end time | `StepsRecord`, `DistanceRecord`, `SleepSessionRecord` |
| Series | List of samples inside an interval | `HeartRateRecord`, `SpeedRecord` |

| Metric | Structure | Value | Sampling |
|---|---|---|---|
| Heart rate | Series | beats per minute | Set by the writing app |
| Steps | Interval | count | Interval length varies |
| Sleep | Interval with stages | stage type and times | Per stage |
| Weight | Instantaneous | mass | Per measurement |
| Oxygen saturation | Instantaneous | percentage | Per measurement |
| Distance | Interval | length | Interval length varies |
| Calories (active and total) | Interval | energy | Interval length varies |

Most record classes hold a single value. Some hold several fields: blood pressure (systolic, diastolic, body position, measurement location), blood glucose (level, specimen source, meal type, relation to meal) and VO2 max (measurement method, value).

Quantities such as length, energy, mass and percentage use unit classes, so the platform does not force one unit. Other values are plain numbers with a fixed meaning, like beats per minute and count. We did not find a fixed sampling frequency in the documentation. Each sample in a series has its own time, and the gap between samples depends on the app that wrote it.

Times are stored as a UTC instant with a zone offset. The offset can be missing. On Android 14, a missing offset is filled from the default time zone of the device. On Android 13 and lower, a record can be written without an offset.

Sleep is a `SleepSessionRecord` with an optional title, optional notes and a list of stages: unknown, awake, sleeping, out of bed, awake in bed, light, deep and REM. Stages do not overlap, but there can be gaps between them. A stage has no id of its own.

## 5. Goals, Achievements and Social Features

Health Connect has no daily goals (like a step goal), badges, challenges or friends. The only thing close to a goal is a training plan (`PlannedExerciseSessionRecord`). Each step of a plan can have a completion goal (for example a number of repetitions) and performance targets (for example a heart rate range), and a finished workout can point to its plan. This feature is behind a feature flag and exists only in new versions.

## 6. Data Sources and Permissions

Every record has a `dataOrigin`, which is the package name of the app that wrote it. It is added automatically when the record is created. Each record also has a unique id and a last modified time in its metadata. The recording method is one of four values: manual entry, actively recorded, automatically recorded and unknown.

Permissions are given per app, per data type and per access type (read or write). Only for activity and sleep data the user sets a priority order between apps, and only the user can change it. This matters when the same data comes from two apps. The aggregate function keeps the data of the app with the higher priority, but both records stay in the store. The user can also remove an app from the list. That app still writes data to Health Connect, but its data is not counted in the totals.

The same workout may arrive from two devices, two apps, or an import from another platform. App priority only affects the aggregated totals between apps. We did not find a documented rule for matching the same workout when one app writes it twice or when it is imported from another platform.

Records also have a `clientRecordId` and a `clientRecordVersion`, both supplied by the writing app. If the app writes with the same `clientRecordId` and a higher version, the old record is overwritten. This handles updates from the app that wrote the record. It does not identify the same workout across different apps.

## Key Data Elements

- user (artificial, see Our Modeling Decisions)
- permission
- source app (`dataOrigin`)
- device
- record (with type, structure and unit)
- exercise session, with route point, lap and segment
- measurement record (instantaneous, interval and series with its samples)
- sleep session and sleep stage

## Our Modeling Decisions

These points are our own decisions. Health Connect does not provide them.

- **User:** The platform has no user identity, so we add an artificial `user_id` to show who owns a record.
- **Device:** We make `DEVICE` a separate entity with an artificial `device_id`. The same device information may be repeated in many records. Treating identical device information as one device is our assumption. Two watches of the same brand and model cannot be told apart this way, and the UDI is optional.
- **User and device link:** The platform does not store it. We build it through the records, because every record has a user and may have a device.
- **Units:** We convert every value to one canonical unit per record type (m, kcal, kg and so on).
- **Zone offset:** The offset columns can be NULL, since the platform allows a missing offset.
- **Scope:** We model 28 of the 42 record classes. The other 14 are outside our integration scope: all of cycle tracking (7), nutrition (2) and wellness (1), plus four classes from the other categories: `BodyTemperatureRecord`, `SkinTemperatureRecord`, `ActivityIntensityRecord` and `PlannedExerciseSessionRecord` (training plans). Blood pressure, blood glucose and VO2 max are included as their own subclasses.
- **Categories and app priority:** We keep the category as its own entity, because the user sets the app priority order per category and the platform only supports it for activity and sleep. Priority is therefore a relationship between user, source app and category.
- **Duplicates:** For our database, matching candidate workouts by user, exercise type and overlapping time is our own proposed rule.

## Sources

Access date for all sources: 28 November 2026.

1. Android Developers, *Health Connect data types*. https://developer.android.com/health-and-fitness/health-connect/data-types
2. Android Developers, *Health Connect data type format*. https://developer.android.com/health-and-fitness/health-connect/data-format
3. Android Developers, *Health Connect metadata requirements*. https://developer.android.com/health-and-fitness/health-connect/metadata
4. Android Developers, *Write data*. https://developer.android.com/health-and-fitness/health-connect/write-data
5. Android Developers, *Read raw data*. https://developer.android.com/health-and-fitness/health-connect/read-data
6. Android Developers, *Aggregate data*. https://developer.android.com/health-and-fitness/health-connect/aggregate-data
7. Android Developers, *Develop workout experiences with Health Connect*. https://developer.android.com/health-and-fitness/health-connect/experiences/workouts
8. Android Developers, *Track sleep sessions*. https://developer.android.com/health-and-fitness/health-connect/features/sleep-sessions
9. Android Developers, *Health Connect training plans*. https://developer.android.com/health-and-fitness/health-connect/features/training-plans
10. Android Developers, *ExerciseSessionRecord* (platform reference, perceived exertion). https://developer.android.com/reference/android/health/connect/datatypes/ExerciseSessionRecord
11. Android Developers, *ExerciseSessionType* (62 exercise type constants). https://developer.android.com/reference/android/health/connect/datatypes/ExerciseSessionType
12. Android Developers, *ExerciseLap*. https://developer.android.com/reference/androidx/health/connect/client/records/ExerciseLap
13. Android Developers, *ExerciseSegment*. https://developer.android.com/reference/androidx/health/connect/client/records/ExerciseSegment
14. Android Developers, *OxygenSaturationRecord*. https://developer.android.com/reference/androidx/health/connect/client/records/OxygenSaturationRecord
15. Android Developers, *HeartRateRecord.Sample*. https://developer.android.com/reference/kotlin/androidx/health/connect/client/records/HeartRateRecord.Sample
16. Android Developers, *BloodPressureRecord*. https://developer.android.com/reference/androidx/health/connect/client/records/BloodPressureRecord
17. Android Developers, *BloodGlucoseRecord*. https://developer.android.com/reference/androidx/health/connect/client/records/BloodGlucoseRecord
18. Google Android Help, *Manage your Health Connect data* (app priority, removing an app). https://support.google.com/android/answer/12990553
19. Google Android Help, *Manage connected apps in Health Connect* (permissions, stored data is kept). https://support.google.com/android/answer/12201230
