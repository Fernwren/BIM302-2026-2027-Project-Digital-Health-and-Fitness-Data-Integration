# Data Requirements: Apple HealthKit

HealthKit is the framework behind the Apple Health app. The source is Apple's public developer documentation and one support page.

## 1. User and Profile Data

HealthKit is a store on the device (iPhone, Apple Watch and newer iPads), not an online account. There is no user id and no name. The store keeps a few **characteristics** that normally do not change: date of birth, biological sex, blood type, Fitzpatrick skin type and wheelchair use. Only the user can enter them in the Health app. Other apps can read them but cannot write them.

Height and weight are not part of the profile. They are normal samples with a date, like in Health Connect.

Privacy works with a permission per data type, separately for reading and for writing (sharing). Two details matter for our model:

- An app can find out whether it may **write** a type. It is never told whether **reading** was denied. In that case it only sees the data it saved itself.
- The user can allow only a recent window of the history. The app can then read the earliest allowed date for that type.

## 2. Devices and Sensors

A sample can have a **device** with name, manufacturer, model, hardware, firmware and software version, a local identifier and a UDI for medical devices. The fields are optional, and HealthKit has no single key that always identifies a device. Sensors are not stored.

## 3. Activity and Workout Records

A workout is an `HKWorkout`. It has an activity type, start date, end date and duration. It is a sample like any other, but it also works as a container:

- **Associated samples:** heart rate, distance or energy samples can be attached to the workout. Totals and averages are calculated from them.
- **Workout activities:** the parts of a workout, for example swim, bike and run in a triathlon. Every workout has at least one. If the app sets none, HealthKit adds one with the type of the workout.
- **Workout events:** moments such as pause, resume or lap.
- **Route:** a series of locations with time, latitude, longitude, altitude, speed, course and accuracy.

This is a clear difference from Health Connect. There, a heart rate record and an exercise session match only by time. In HealthKit the link between a workout and its samples is stored.

## 4. Health Metrics, Units and Sampling

All measurements are **samples**. Each sample has a UUID, a type, a start date, an end date, its source, an optional device and optional metadata. If the sample is one moment in time, the end date equals the start date. Samples cannot be changed after they are saved.

| Kind of sample | Content | Example |
|---|---|---|
| Quantity | A number with a unit | Heart rate, steps, body mass |
| Category | One value from a fixed list | Sleep analysis |
| Correlation | A group of samples that belong together | Blood pressure (systolic and diastolic) |
| Workout | A physical activity | Running |

- **Units:** each quantity type accepts a defined kind of unit, for example count, energy or length. The value can be read in any compatible unit.
- **Aggregation:** a quantity type is either cumulative (values are added, like steps) or discrete (average, minimum and maximum make sense, like heart rate).
- **Sampling:** we did not find a fixed frequency. It depends on the app or device that writes the samples.
- **Time zone:** dates are absolute points in time. There is no offset field in a sample. An app can store the time zone as metadata.

**Sleep** has no session object. Every stage is its own category sample: in bed, awake, core, deep, REM or unspecified sleep. The in-bed sample overlaps the stage samples, while the stage samples do not overlap each other.

## 5. Goals, Achievements and Social Features

HealthKit has daily goals. `HKActivitySummary` holds one summary per day for the Activity rings: active energy, move time, exercise time and stand hours, each with its goal. Apps can read these summaries but cannot save them. We found no social features such as friends, comments or clubs in HealthKit.

## 6. Data Sources and Permissions

HealthKit records the source of every saved object automatically. The **source** is an app or a device with a bundle identifier, and the **source revision** adds its version, the product type and the operating system version. Metadata can hold extra keys, either predefined or chosen by the app.

In the Health app the user can open a data type, see its sources and change their **order**. Health uses the sources in this order. So the priority is set per data type, while Health Connect sets it per category.

**Same data twice.** An app can give an object a sync identifier and a sync version. If it saves the same identifier again with a higher version, the old object is replaced. This works like `clientRecordId` in Health Connect. We did not find a documented rule for recognizing the same workout when two different apps write it.

## Structure of the Platform

| Question | Apple HealthKit |
|---|---|
| What is the data organized around? | Time-stamped samples. There is also a daily summary, but only for the Activity rings. |
| How are activity types classified? | A flat list, `HKWorkoutActivityType`. Indoor or outdoor is a separate property, not a different type. |
| Which units and time zones are used? | Typed quantities with compatible units. Absolute dates without an offset. |
| What happens with duplicates? | Same app: sync identifier and version. Different apps: both are kept, and the source order decides which one Health uses first. |
| Where does it overlap with the others? | `HKWorkout` with `ExerciseSessionRecord` and the Strava activity, quantity samples with measurement records and streams, route locations with route points. Activity summaries and stored characteristics have no equivalent. |

## Key Data Elements

- user, with characteristics and daily activity summary
- source, source revision, device
- sample type and sample (quantity, category, correlation, workout, route)
- workout activity, workout event, location point
- authorization and source priority

## Our Modeling Decisions

These points are our own decisions. HealthKit does not provide them.

- **Artificial keys:** `UserID`, `DeviceID` and `RevisionID` do not exist in HealthKit. A source is identified by its bundle identifier.
- **Partial specialization:** we model five kinds of samples. HealthKit has more (for example electrocardiogram or clinical records), so the specialization of `SAMPLE` is partial.
- **Activity summary:** a weak entity of `USER` with the date as partial key, because there is one summary per user and day.
- **Read status:** the attribute stays in the `AUTHORIZATION` relationship for the common model, but it is always empty for Apple.
- **Sensor type:** it is not in the API. We added it to `DEVICE`, because the project asks for sensors.
- **Number of routes per workout:** a workout can have zero or more routes in our model. This is an assumption.

## Sources

Access date: 16 December 2026.

1. Apple Developer, *About the HealthKit framework*. https://developer.apple.com/documentation/healthkit/about-the-healthkit-framework
2. Apple Developer, *Authorizing access to health data*. https://developer.apple.com/documentation/healthkit/authorizing-access-to-health-data
3. Apple Developer, *HKWorkout*. https://developer.apple.com/documentation/healthkit/hkworkout
4. Apple Developer, *HKWorkoutActivity*. https://developer.apple.com/documentation/healthkit/hkworkoutactivity
5. Apple Developer, *HKActivitySummary*. https://developer.apple.com/documentation/healthkit/hkactivitysummary
6. Apple Developer, *HKCategoryValueSleepAnalysis*. https://developer.apple.com/documentation/healthkit/hkcategoryvaluesleepanalysis
7. Apple Developer, *HKMetadataKeySyncIdentifier*. https://developer.apple.com/documentation/healthkit/hkmetadatakeysyncidentifier
8. Apple Support, *Manage Health data on your iPhone, iPad, or Apple Watch* (order of data sources). https://support.apple.com/108779
