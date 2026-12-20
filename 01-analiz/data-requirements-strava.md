# Data Requirements: Strava

The source is the public Strava API v3 documentation. We analysed the data model that the API exposes, not the app's internal database.

## 1. User and Profile Data

Strava is an online service with real user accounts. The account holder is an **athlete** with a numeric id, first and last name, sex (M or F), city, country, weight and FTP (functional threshold power). The athlete can also set a preferred unit system (feet or meters), but this is only a display preference. There is no birth date in the fields we used.

Privacy works on two levels. First, an activity can be private, and an athlete can limit who sees it. Second, an app gets access through OAuth scopes, for example `activity:read` (activities visible to everyone or to followers), `activity:read_all` (also the private ones), `profile:read_all` and `activity:write`. On the consent screen the athlete can uncheck single scopes, so the app may get less than it asked for. The athlete can revoke the access later.

## 2. Devices and Sensors

Strava has no device object. An activity only has `device_name`, a text such as the name of the watch or bike computer. There is no manufacturer, serial number or device id, so two devices of the same model cannot be told apart.

Sensors are not listed either. The only hint is `device_watts`: it is true if the power values come from a power meter and false if Strava estimated them.

Strava does store **equipment** (gear): bikes and shoes with a name, brand, model and the distance logged with them. Bikes also have a frame type. An activity can use one piece of gear.

## 3. Activity and Workout Records

The **activity** is the center of the model. It has:

- name, `sport_type`, start time (UTC and local) and time zone
- distance, moving time, elapsed time, elevation gain
- average speed, average heart rate and calories
- for rides: average power, maximum power and total work in kilojoules
- flags: `trainer` (recorded on a training machine) and `manual` (typed in by hand)
- tags such as commute or race

Moving time and elapsed time are separate fields. This is different from Health Connect, where only start and end time are given.

An activity can have:

- **Laps:** index, distance, elapsed and moving time, average speed. Each lap has its own id.
- **Segment efforts:** a segment is a named part of a road or trail that many athletes ride or run. Each pass over it creates an effort with its time and, if it is good enough, a personal rank (top 3) and an overall rank (top 10).
- **Streams:** the detailed measurements, see section 4.

## 4. Health Metrics, Units and Sampling

Strava stores metrics only as part of an activity. There is no stand-alone record for steps, sleep, weight history or blood pressure. Detailed values come as **streams**, one list per metric:

| Stream | Unit |
|---|---|
| time | seconds from the start |
| distance, altitude | meters |
| latlng | latitude and longitude pair |
| velocity_smooth | meters per second |
| heartrate | beats per minute |
| cadence | rotations per minute |
| watts | watts |
| temp | degrees Celsius |
| grade_smooth | percent |
| moving | true or false |

Points with the same position in the lists belong together. The API can return a stream in low, medium or high **resolution**, and `series_type` says whether it was reduced by time or by distance. So there is no fixed sampling frequency, and a point has an index instead of its own timestamp. The real time of a point is the activity start plus the value of the `time` stream at the same index.

Units are metric and fixed per field. The start time is given in UTC, as local time and with a time zone name.

**Zones** group heart rate or power into ranges. An athlete has zone limits, and an activity can have the seconds spent in each zone.

## 5. Goals, Achievements and Social Features

This is where Strava differs most from the other two platforms. Athletes can give **kudos** and write **comments** on an activity, and join **clubs** (as member or pending, some as admin). Segment ranks work as achievements. We did not find a goal or challenge object in the API models we used.

## 6. Data Sources and Permissions

Activities arrive from a device, from another app as a file upload (FIT, TCX or GPX), or by manual entry. The upload can carry an `external_id`, which should be unique. The activity itself does not say which app wrote it in the way Health Connect does with `dataOrigin`.

**Same workout twice.** Strava checks uploads for duplicates and rejects a file that repeats an existing activity with an error. This protects one account inside Strava. It does not help when the same workout is also stored in Health Connect or Apple Health.

## Structure of the Platform

| Question | Strava |
|---|---|
| What is the data organized around? | Activities. Time series exist only inside an activity, and there are no daily summaries. |
| How are activity types classified? | A flat list, `sport_type`, with 57 values in the current documentation (for example Run, TrailRun, VirtualRun). Variants are separate values without a parent. The older field `type` is less detailed. |
| Which units and time zones are used? | Fixed metric units. UTC start time plus local time and a time zone name. |
| What happens with duplicates? | A duplicate upload is rejected. There is no link to the same workout on other platforms. |
| Where does it overlap with the others? | Activity with `ExerciseSessionRecord` and `HKWorkout`, lap with `ExerciseLap`, streams with series records and quantity samples, `latlng` with the route points. Clubs, comments, kudos, segments and gear have no equivalent. |

## Key Data Elements

- athlete, with zones
- device (name only) and gear (bike, shoe)
- activity, with lap, stream and stream point
- segment and segment effort
- comment, kudos, club

## Our Modeling Decisions

These points are our own decisions. Strava does not provide them.

- **Device key:** we use `device_name` as the key in the Strava model, because nothing else identifies a device.
- **Gear type:** the API has no field for it. An athlete has separate lists of bikes and shoes, and we store the list name as `gear_type`.
- **Power fields:** average power, maximum power and kilojoules stay optional attributes of `ACTIVITY`. They are three fields without a relationship of their own, so a separate subclass is not needed.
- **Zone owner:** zones belong to an athlete or to an activity. We model this as a category (union type) `ZONE_OWNER`.
- **Derived attributes:** kudos count, club member count and gear distance are derived.
- **Scope:** routes, uploads, OAuth scopes and splits are left out of the diagram.

## Sources

Access date: 16 December 2026.

1. Strava Developers, *API v3 Reference*. https://developers.strava.com/docs/reference/
2. Strava Developers, *Authentication* (scopes, consent, revoking access). https://developers.strava.com/docs/authentication/
3. Strava Developers, *Uploading to Strava* (file formats, external id, duplicates). https://developers.strava.com/docs/uploads/
