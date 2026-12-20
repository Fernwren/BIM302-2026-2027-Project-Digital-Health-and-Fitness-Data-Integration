# İlişkisel Şema (Mantıksal Model)

BIM302 · Dijital Sağlık ve Fitness Veri Entegrasyonu · Entegre EER (Google Health Connect + Apple HealthKit + Strava) ilişkisel şemaya çevrildi.

**Yöntem:** Elmasri ve Navathe, *Fundamentals of Database Systems*, Bölüm 9 (ER/EER → ilişkisel eşleme, Adım 1–9). Gösterim, kısıt türleri ve terimler Bölüm 5’teki ilişkisel model slaytlarına göredir.
**Girdi:** entegre EER: 37 varlık (12 zayıf), 41 ilişki (12 tanımlayıcı, 2 üçlü), 4 özelleştirme (2’si ayrık `d`, 2’si tek alt sınıflı) ve 2 kategori (`U`).
**Çıktı:** 52 ilişki (tablo), 3 iterasyon, döngüsel FK yok. Şema diyagramı: `iliskisel-sema.png`.

## 1. Özet

| Adım | Ne yapar | Bu modelde | İt. 1 | İt. 2 | İt. 3 |
|---|---|---|---|---|---|
| 1 | Güçlü varlık → ilişki | 15 güçlü varlık | 15 tablo | – | – |
| 2 | Zayıf varlık → ilişki | 12 zayıf varlık | 3 tablo | 8 tablo | 1 tablo |
| 3 | İkili 1:1 → FK / birleştirme / ilişki tablosu | **1:1 ilişki yok** | – | – | – |
| 4 | İkili 1:N → FK (N tarafına) | 19 ilişki | 10 FK | 6 FK | 3 FK |
| 5 | İkili M:N → ilişki tablosu | 8 ilişki | 4 tablo | 3 tablo | 1 tablo |
| 6 | Çok değerli nitelik → tablo | 6 nitelik | 3 tablo | 2 tablo | 1 tablo |
| 7 | N’li ilişki → tablo | 2 üçlü ilişki | 1 tablo | 1 tablo | – |
| 8 | Özelleştirme / genelleştirme | 4 özelleştirme: 3 × 8A, 1 × 8C | 6 tablo | 1 tablo | – |
| 9 | Kategori (union) → yapay anahtarlı tablo | 2 kategori | 1 tablo | 1 tablo | – |
| | **Yeni tablo** | **52** | **33** | **16** | **3** |
| | **Sonraki tura kalan yapı** | | 28 | 6 | 0 |

Türetilmiş 5 nitelik sütun olmadan görünümle (view) verilir (bölüm 6). EER’deki her varlık, ilişki ve nitelik şemada karşılığını buldu (bölüm 7).

![İlişkisel şema](iliskisel-sema.png)

## 2. Yöntem, gösterim ve iterasyon

**Gösterim (slayt 5-9, 5-25, 5-36).** İlişki şeması `R(A1, A2, …, An)` yazılır. Birincil anahtar (PK) metinde **kalın**, diyagramda altı çizilidir. Yabancı anahtar (FK) *italik* yazılır. Hem PK hem FK olan sütun ***kalın italik***. Diyagramda FK, FK sahibi ilişkiden hedef ilişkiye giden oktur (slayt 5-36). Terim karşılıkları (slayt 5-15): tablo = ilişki (relation), sütun = nitelik (attribute), satır = demet (tuple).

**Neden birden çok iterasyon?** Adım 2, 4, 5, 6 ve 7 bir tabloya FK koyar. FK’nin baktığı tablo ve PK’si o anda var olmalıdır. Ama alt sınıfların tabloları Adım 8’de, kategorilerinki Adım 9’da açılır; zayıf varlığın zayıf varlığı da sahibinin PK’sini bekler. Bu yüzden 9 adım bir kez yürütülür, hedefi henüz olmayan yapılar bekletilir, sonra adımlar yalnızca bekleyenler için baştan yürütülür.

**Kural:** Bir yapı, baktığı bütün tablolar o adım başlamadan önce varsa eşlenir. Yoksa sonraki iterasyona kalır. Bekleyen kalmayınca durulur.

| Bekleme nedeni | Bu modelde |
|---|---|
| Zayıf varlığın sahibi de zayıf | `SOURCE_REVISION` (sahibi `SOURCE_APP`) |
| Zayıf varlığın sahibi alt sınıf ya da kategori | `ACTIVITY_SUMMARY`, `SERIES_POINT`, `SLEEP_STAGE`, `LAP`, `WORKOUT_SEGMENT`, `WORKOUT_EVENT`, `ROUTE_POINT`, `ZONE` |
| İlişkinin bir ucu alt sınıf, kategori ya da bekleyen zayıf varlık | `OF_ACTIVITY`, `IN_GROUP`, `ORIGINAL_UNIT`, `WRITES`, `OWNS_GEAR`, `CREATED_BY_REVISION`, `HAS_EFFORT`, `HAS_COMMENT`, `USES_GEAR`, `GROUPS`, `ATTACHED_TO`, `MEMBER_OF`, `GIVES_KUDOS`, `SOURCE_PRIORITY` |
| Çok değerli niteliğin sahibi bekliyor | `WORKOUT_SEGMENT.Metadata`, `WORKOUT_EVENT.Metadata`, `STRAVA_ACTIVITY.Tags` |
| Alt sınıfın da alt sınıfı var | `WORKOUT` ⊃ `STRAVA_ACTIVITY` (`RECORD` ⊃ `WORKOUT` altında) |
| Kategorinin bir üst sınıfı bekliyor | `ZONE_OWNER` (üst sınıfı `STRAVA_ACTIVITY`) |

En uzun zincir üç turu belirler: `RECORD` → `WORKOUT` (1. tur, Adım 8) → `STRAVA_ACTIVITY` (2. tur, Adım 8) → ona bakan `SEGMENT_EFFORT`, `COMMENT`, `GIVES_KUDOS` ve etiketler (3. tur).

FK satırlarındaki “zorunlu” NOT NULL, “boş olabilir” NULL demektir.

## 3. İterasyon 1

### Adım 1: Güçlü varlıklar

*Kural (slayt 9-5):* her güçlü varlık için, basit niteliklerinin hepsini içeren bir ilişki aç, anahtar niteliklerden birini PK yap. Bileşik niteliğin yerine bileşenleri girer.

*Bu modelde:* 15 güçlü varlık. FK sütunları sonraki adımlarda eklenir; türetilmiş nitelikler (5) sütun olmaz; çok değerli nitelikler (6) Adım 6’dadır.

- USER(**UserID**, DateOfBirth, BiologicalSex)
- PLATFORM(**PlatformCode**, Name, Vendor)
- PLATFORM_ACCOUNT(**AccountID**, ExternalAccountID)
- DEVICE(**DeviceID**, Name, DeviceType, Manufacturer, Model, HardwareVersion, FirmwareVersion, SoftwareVersion, LocalIdentifier, UDI)
- RECORD(**RecordID**, NativeID, StartTime, EndTime, StartUtcOffset, EndUtcOffset, TimeZone, RecordingMethod, ClientRecordID, ClientRecordVersion, LastModified, HasUndeterminedDuration)
- SEGMENT(**SegmentID**, Name, DistanceM, AverageGrade, ElevationHigh, ElevationLow, ClimbCategory)
- SEGMENT_EFFORT(**EffortID**, StartTime, ElapsedTimeSec, MovingTimeSec, PrRank, KomRank)
- COMMENT(**CommentID**, Text, CreatedAt)
- CLUB(**ClubID**, Name, City, Country)
- GEAR(**GearID**, GearType, Name, Brand, Model)
- ACTIVITY_TYPE(**ActivityCode**, Name)
- RECORD_TYPE(**TypeCode**, Name, Structure, AggregationStyle, MinDurationSec, MaxDurationSec)
- METRIC_CATEGORY(**CategoryName**)
- UNIT(**UnitCode**, Dimension, ToBaseFactor, ToBaseOffset)
- WORKOUT_GROUP(**GroupID**, MatchRule, DetectedAt)

### Adım 2: Zayıf varlıklar

*Kural (slayt 9-7):* her zayıf varlık için bir ilişki aç, basit niteliklerini ekle; sahibin PK’sini FK olarak ekle; PK = sahibin PK’si + kısmi anahtar. FK’ler, sahibi silinince zayıf varlık da silinsin diye CASCADE.

*Bu turda:* sahibi `PLATFORM` olan 3 zayıf varlık. Diğer 9’u bekler.

- SOURCE_APP(***PlatformCode***, **AppIdentifier**, Name)
  - FK: `(PlatformCode)` → `PLATFORM` · REGISTERED_ON · zorunlu · ON DELETE CASCADE
- NATIVE_ACTIVITY_TYPE(***PlatformCode***, **NativeCode**, NativeName)
  - FK: `(PlatformCode)` → `PLATFORM` · DEFINES_ACTIVITY_TYPE · zorunlu · ON DELETE CASCADE
- NATIVE_RECORD_TYPE(***PlatformCode***, **NativeName**)
  - FK: `(PlatformCode)` → `PLATFORM` · DEFINES_RECORD_TYPE · zorunlu · ON DELETE CASCADE

### Adım 3: İkili 1:1 ilişkiler

*Kural (slayt 9-8):* üç yol vardır: FK yaklaşımı (toplam katılımlı tarafa FK), birleştirilmiş ilişki (iki tarafın katılımı da toplamsa), çapraz başvuru ilişkisi.

*Bu modelde:* 41 ilişkinin hiçbiri 1:1 değil, bu adım üç turda da boş. (Alt sınıf bağları 1:1 gibi görünür ama Adım 8’in konusudur.)

### Adım 4: İkili 1:N ilişkiler

*Kural (slayt 9-9):* N tarafındaki ilişkiye 1 tarafının PK’sini FK olarak ekle; ilişkinin basit niteliklerini de N tarafına ekle. (1,1) katılım FK’yı NOT NULL yapar, (0,1) boş bırakır.

*Bu turda:* iki ucu da açılmış 10 ilişki.

- PLATFORM_ACCOUNT(**AccountID**, ExternalAccountID, *UserID*, *PlatformCode*)
  - `(UserID)` → `USER` · HAS_ACCOUNT · zorunlu · ON DELETE RESTRICT
  - `(PlatformCode)` → `PLATFORM` · ON_PLATFORM · zorunlu · ON DELETE RESTRICT
- RECORD(**RecordID**, …, *AccountID*, *PlatformCode*, *AppIdentifier*, *DeviceID*, *TypeCode*)
  - `(AccountID, PlatformCode)` → `PLATFORM_ACCOUNT` · OWNS_RECORD · zorunlu · ON DELETE RESTRICT
  - `(PlatformCode, AppIdentifier)` → `SOURCE_APP` · WRITTEN_BY · zorunlu · ON DELETE RESTRICT
  - `(DeviceID)` → `DEVICE` · RECORDED_ON · boş olabilir · ON DELETE SET NULL
  - `(TypeCode)` → `RECORD_TYPE` · OF_TYPE · zorunlu · ON DELETE RESTRICT
- SEGMENT_EFFORT(**EffortID**, StartTime, ElapsedTimeSec, MovingTimeSec, PrRank, KomRank, *SegmentID*)
  - `(SegmentID)` → `SEGMENT` · ON_SEGMENT · zorunlu · ON DELETE RESTRICT
- ACTIVITY_TYPE(**ActivityCode**, Name, *ParentActivityCode*)
  - `(ParentActivityCode)` → `ACTIVITY_TYPE(ActivityCode)` · PARENT_OF · boş olabilir · ON DELETE SET NULL
- RECORD_TYPE(**TypeCode**, Name, Structure, AggregationStyle, MinDurationSec, MaxDurationSec, *CategoryName*, *CanonicalUnitCode*)
  - `(CategoryName)` → `METRIC_CATEGORY` · IN_CATEGORY · zorunlu · ON DELETE RESTRICT
  - `(CanonicalUnitCode)` → `UNIT(UnitCode)` · CANONICAL_UNIT · boş olabilir · ON DELETE RESTRICT

### Adım 5: İkili M:N ilişkiler

*Kural (slayt 9-10):* ilişki için yeni ilişki aç; iki ucun PK’sini FK ekle, PK = ikisinin birleşimi; ilişkinin basit niteliklerini ekle.

- OWNS_DEVICE(***UserID***, ***DeviceID***)
  - FK: `(UserID)` → `USER`; `(DeviceID)` → `DEVICE` · zorunlu · ON DELETE CASCADE
- MAPS_TO_ACTIVITY(***PlatformCode***, ***NativeCode***, ***ActivityCode***, Confidence, MatchKind)
  - FK: `(PlatformCode, NativeCode)` → `NATIVE_ACTIVITY_TYPE`; `(ActivityCode)` → `ACTIVITY_TYPE` · zorunlu · ON DELETE CASCADE
- MAPS_TO_RECORD(***PlatformCode***, ***NativeName***, ***TypeCode***, Confidence, MatchKind)
  - FK: `(PlatformCode, NativeName)` → `NATIVE_RECORD_TYPE`; `(TypeCode)` → `RECORD_TYPE` · zorunlu · ON DELETE CASCADE
- APP_ACCESS(***AccountID***, ***PlatformCode***, ***AppIdentifier***, BackgroundRead, HistoryRead)
  - FK: `(AccountID, PlatformCode)` → `PLATFORM_ACCOUNT`; `(PlatformCode, AppIdentifier)` → `SOURCE_APP` · zorunlu · ON DELETE CASCADE

### Adım 6: Çok değerli nitelikler

*Kural (slayt 9-11):* nitelik için yeni ilişki aç; nitelik + sahibin PK’si (FK olarak); PK = ikisinin birleşimi, nitelik bileşikse bileşenleri. PK’nin anahtar/değer tablolarında neden küçültüldüğü bölüm 8’dedir.

- DEVICE_SENSOR_TYPE(***DeviceID***, **SensorType**)  ← `DEVICE.SensorType{}`
  - FK: `(DeviceID)` → `DEVICE` · zorunlu · ON DELETE CASCADE
- RECORD_METADATA(***RecordID***, **MetaKey**, MetaValue)  ← `RECORD.Metadata{Key,Value}`
  - FK: `(RecordID)` → `RECORD` · zorunlu · ON DELETE CASCADE
- RECORD_TYPE_ALLOWED_VALUE(***TypeCode***, **Value**, Meaning)  ← `RECORD_TYPE.AllowedValues{Value,Meaning}`
  - FK: `(TypeCode)` → `RECORD_TYPE` · zorunlu · ON DELETE CASCADE

### Adım 7: N’li ilişkiler

*Kural (slayt 9-12):* her uç için FK; ilişkinin nitelikleri; PK = FK’ların birleşimi.

- AUTHORIZATION(***AccountID***, ***PlatformCode***, ***AppIdentifier***, ***TypeCode***, ReadStatus, WriteStatus, EarliestReadDate)
  - FK: `(AccountID, PlatformCode)` → `PLATFORM_ACCOUNT`; `(PlatformCode, AppIdentifier)` → `SOURCE_APP`; `(TypeCode)` → `RECORD_TYPE` · zorunlu · ON DELETE CASCADE

`PlatformCode` iki bileşik FK’ya ortaktır: hesap ve uygulama aynı platformdan olmak zorundadır, bu kural FK ile zorlanır (bölüm 8).

### Adım 8: Özelleştirme / genelleştirme

*Kural (slayt 9-18…20):* **8A** üst sınıf ilişkisi + her alt sınıf için `{k} ∪ kendi nitelikleri`, PK = k (her özelleştirmede çalışır). **8B** yalnızca alt sınıf ilişkileri (**tam** özelleştirme ister). **8C** tek ilişki + tür niteliği (**ayrık** alt sınıflar). **8D** tek ilişki + her alt sınıf için mantıksal bayrak (örtüşen alt sınıflar).

| Özelleştirme | Nitelik | Seçilen | Neden |
|---|---|---|---|
| `PLATFORM_ACCOUNT` ⊃ `STRAVA_ACCOUNT`, `APPLE_ACCOUNT` | ayrık, kısmi | **8A** | Alt sınıfların 6 ve 3 kendi niteliği ile kendi ilişkileri (yorum, kudos, kulüp, ekipman, bölge sahipliği) var. 8C’de bu sütunlar diğer platformların hesaplarında boş kalırdı; 8B tam özelleştirme ister, bu kısmi (HC hesabı alt sınıfsız). |
| `RECORD` ⊃ `WORKOUT`, `MEASUREMENT`, `MEASUREMENT_GROUP`, `SLEEP_SESSION` | ayrık, tam | **8A** | 12 ortak nitelik ve 5 ortak ilişki (sahip hesap, kaynak uygulama, sürüm, cihaz, kayıt türü) tek yerde durur. 8B bunları 4 tabloya kopyalar, “bir hesabın bütün kayıtları” sorgusu 4 tablonun birleşimi olur. 8C’de 15 alt sınıf sütununun çoğu her satırda boş kalırdı (slayt 9-4: boş değerleri en aza indir). |
| `GEAR` ⊃ `BIKE` | tek alt sınıf, kısmi | **8C** | `BIKE`’ın tek niteliği `FrameType`, kendi ilişkisi yok ve `GearType` zaten tür niteliği. 8A’da `GearType = bike` ile `BIKE` satırı aynı bilgiyi iki kez tutardı. Kural `CHECK (FrameType IS NULL OR GearType = 'bike')` ile korunur. Bedel: ayakkabılarda tek boş sütun. |

- STRAVA_ACCOUNT(***AccountID***, FirstName, LastName, City, Country, WeightKg, FTP)
  - FK: `(AccountID)` → `PLATFORM_ACCOUNT` · zorunlu · ON DELETE CASCADE
- APPLE_ACCOUNT(***AccountID***, BloodType, FitzpatrickSkinType, WheelchairUse)
  - FK: `(AccountID)` → `PLATFORM_ACCOUNT` · zorunlu · ON DELETE CASCADE
- WORKOUT(***RecordID***, Title, Notes, LocationType, MovingTimeSec, TotalDistanceM, ActiveEnergyKcal, ElevationGainM, AvgSpeedMS, AvgHeartRateBpm, PerceivedExertion)
- MEASUREMENT(***RecordID***, Value, OriginalValue, SampleCount)
- MEASUREMENT_GROUP(***RecordID***)
- SLEEP_SESSION(***RecordID***, Title, Notes)
  - dördünde de FK: `(RecordID)` → `RECORD` · zorunlu · ON DELETE CASCADE
- GEAR(**GearID**, GearType, Name, Brand, Model, FrameType): ayrı `BIKE` ilişkisi açılmaz

`WORKOUT` ⊃ `STRAVA_ACTIVITY` bekler: `WORKOUT` bu adımın içinde açıldı.

### Adım 9: Kategoriler (union)

*Kural (slayt 9-33):* tanımlayıcı üst sınıfların anahtarları farklıysa yapay (surrogate) anahtarlı yeni ilişki aç; bu anahtarı her tanımlayıcı üst sınıf ilişkisine FK ekle. Üyelik kısmi olduğu için FK boş olabilir; bir kategori satırına en çok bir üye baktığı için UNIQUE’tir.

- PRIORITY_SCOPE(**ScopeID**)
- METRIC_CATEGORY(**CategoryName**, *ScopeID*), RECORD_TYPE(**TypeCode**, …, *ScopeID*)
  - FK: `(ScopeID)` → `PRIORITY_SCOPE` · boş olabilir · ON DELETE SET NULL; UNIQUE (ScopeID)

`ZONE_OWNER` bekler: üst sınıflarından `STRAVA_ACTIVITY` henüz yok.

**1. tur sonu:** 33 tablo. 28 yapı bekliyor.

## 4. İterasyon 2 ve 3

### İterasyon 2

Artık alt sınıflar, `PRIORITY_SCOPE` ve `SOURCE_APP` var. Adımlar yalnızca bekleyen 28 yapı için baştan yürütülür.

**Adım 1:** yeni güçlü varlık yok.

**Adım 2:** sahibi 1. turda açılan 8 zayıf varlık (hepsinde FK zorunlu, ON DELETE CASCADE).

- SOURCE_REVISION(***PlatformCode***, ***AppIdentifier***, **RevisionNo**, Version, ProductType, OSVersion) → `SOURCE_APP` · HAS_REVISION. Sahibi de zayıf olduğu için PK üç sütunludur.
- ACTIVITY_SUMMARY(***AccountID***, **Date**, ActiveEnergyBurned, AppleExerciseTime, AppleStandHours, AppleMoveTime, ActiveEnergyBurnedGoal, AppleMoveTimeGoal, AppleExerciseTimeGoal, AppleStandHoursGoal, ActivityMoveMode, IsPaused) → `APPLE_ACCOUNT` · HAS_SUMMARY
- SERIES_POINT(***MeasurementID***, **PointTime**, Value) → `MEASUREMENT(RecordID)` · HAS_POINT
- SLEEP_STAGE(***SessionID***, **StageStart**, StageEnd, StageType) → `SLEEP_SESSION(RecordID)` · HAS_STAGE
- LAP(***WorkoutID***, **LapNo**, NativeID, StartTime, EndTime, DistanceM, NominalLengthM, AvgSpeedMS) → `WORKOUT(RecordID)` · HAS_LAP
- WORKOUT_SEGMENT(***WorkoutID***, **SegmentNo**, NativeID, StartTime, EndTime, NativeSegmentType, RepetitionCount, WeightKg, SetIndex, PerceivedExertion, LocationType, SwimmingLocationType, LapLengthM) → `WORKOUT(RecordID)` · HAS_SEGMENT
- WORKOUT_EVENT(***WorkoutID***, **EventNo**, EventType, StartTime, EndTime) → `WORKOUT(RecordID)` · HAS_EVENT
- ROUTE_POINT(***WorkoutID***, **PointTime**, Latitude, Longitude, Altitude, Speed, Course, HorizontalAccuracy, VerticalAccuracy) → `WORKOUT(RecordID)` · HAS_ROUTE_POINT

`ZONE` bekler: sahibi `ZONE_OWNER` bu turun 9. adımında açılacak.

**Adım 3:** 1:1 ilişki yok.

**Adım 4:** 6 ilişki.

- RECORD’a `RevisionNo`: `(PlatformCode, AppIdentifier, RevisionNo)` → `SOURCE_REVISION` · CREATED_BY_REVISION · boş olabilir · ON DELETE RESTRICT
- WORKOUT’a `PlatformCode`, `NativeCode`: `(PlatformCode, NativeCode)` → `NATIVE_ACTIVITY_TYPE` · OF_ACTIVITY · zorunlu · ON DELETE RESTRICT
  - ek olarak `(RecordID, PlatformCode)` → `RECORD`: yerel tür, kaydın platformundan olmalı
- WORKOUT’a `GroupID` ve ilişkinin nitelikleri `MatchScore`, `IsMaster`: `(GroupID)` → `WORKOUT_GROUP` · IN_GROUP · boş olabilir · ON DELETE SET NULL
- MEASUREMENT’a `OriginalUnitCode`: → `UNIT(UnitCode)` · ORIGINAL_UNIT · boş olabilir · ON DELETE RESTRICT
- COMMENT’e `AuthorAccountID`: → `STRAVA_ACCOUNT(AccountID)` · WRITES · zorunlu · ON DELETE RESTRICT
- GEAR’a `OwnerAccountID`: → `STRAVA_ACCOUNT(AccountID)` · OWNS_GEAR · zorunlu · ON DELETE RESTRICT

**Adım 5:** 3 ilişki (FK’ler zorunlu, ON DELETE CASCADE).

- GROUPS(***MeasurementGroupID***, ***MeasurementID***) → `MEASUREMENT_GROUP(RecordID)`, `MEASUREMENT(RecordID)`
- ATTACHED_TO(***WorkoutID***, ***MeasurementID***) → `WORKOUT(RecordID)`, `MEASUREMENT(RecordID)`
- MEMBER_OF(***AccountID***, ***ClubID***, Membership, IsAdmin) → `STRAVA_ACCOUNT`, `CLUB`

**Adım 6:** 2 nitelik (FK’ler zorunlu, ON DELETE CASCADE).

- WORKOUT_SEGMENT_METADATA(***WorkoutID***, ***SegmentNo***, **MetaKey**, MetaValue) → `WORKOUT_SEGMENT`
- WORKOUT_EVENT_METADATA(***WorkoutID***, ***EventNo***, **MetaKey**, MetaValue) → `WORKOUT_EVENT`

**Adım 7:** 1 üçlü ilişki.

- SOURCE_PRIORITY(***AccountID***, ***PlatformCode***, ***AppIdentifier***, ***ScopeID***, PriorityRank)
  - FK: `(AccountID, PlatformCode)` → `PLATFORM_ACCOUNT`; `(PlatformCode, AppIdentifier)` → `SOURCE_APP`; `(ScopeID)` → `PRIORITY_SCOPE` · zorunlu · ON DELETE CASCADE

**Adım 8:** `WORKOUT` ⊃ `STRAVA_ACTIVITY` (tek alt sınıf, kısmi), seçenek **8A**. 4 kendi niteliği, 1 çok değerli niteliği (etiketler) ve 5 ilişkisi (kudos, yorum, ekipman, segment denemesi, bölge sahipliği) var; bunlar diğer platformların antrenmanlarında boş sütun olmasın.

- STRAVA_ACTIVITY(***RecordID***, IsTrainer, AvgWatts, MaxWatts, Kilojoules)
  - FK: `(RecordID)` → `WORKOUT` · zorunlu · ON DELETE CASCADE

**Adım 9:** `ZONE_OWNER` = `STRAVA_ACCOUNT` ∪ `STRAVA_ACTIVITY`.

- ZONE_OWNER(**OwnerID**)
- STRAVA_ACCOUNT(***AccountID***, …, *OwnerID*), STRAVA_ACTIVITY(***RecordID***, …, *OwnerID*)
  - FK: `(OwnerID)` → `ZONE_OWNER` · boş olabilir · ON DELETE SET NULL; UNIQUE (OwnerID)

**2. tur sonu:** 16 yeni tablo, toplam 49. 6 yapı bekliyor: `ZONE`, `HAS_EFFORT`, `HAS_COMMENT`, `USES_GEAR`, `GIVES_KUDOS`, `STRAVA_ACTIVITY.Tags`.

### İterasyon 3

**Adım 1 ve 3:** yok.

**Adım 2:**

- ZONE(***OwnerID***, **ZoneType**, **ZoneIndex**, MinValue, MaxValue, TimeInZoneSec) → `ZONE_OWNER` · HAS_ZONE · zorunlu · ON DELETE CASCADE

**Adım 4:**

- SEGMENT_EFFORT’a `ActivityID`: → `STRAVA_ACTIVITY(RecordID)` · HAS_EFFORT · zorunlu · ON DELETE CASCADE
- COMMENT’e `ActivityID`: → `STRAVA_ACTIVITY(RecordID)` · HAS_COMMENT · zorunlu · ON DELETE CASCADE
- STRAVA_ACTIVITY’ye `GearID`: → `GEAR` · USES_GEAR · boş olabilir · ON DELETE SET NULL

**Adım 5:**

- GIVES_KUDOS(***AccountID***, ***ActivityID***) → `STRAVA_ACCOUNT`, `STRAVA_ACTIVITY(RecordID)` · zorunlu · ON DELETE CASCADE

**Adım 6:**

- STRAVA_ACTIVITY_TAG(***ActivityID***, **Tag**) → `STRAVA_ACTIVITY(RecordID)` · zorunlu · ON DELETE CASCADE

**Adım 7, 8, 9:** yok.

**3. tur sonu:** 3 yeni tablo, toplam 52. Bekleyen kalmadı, eşleme bitti.

## 5. Nihai şema (52 ilişki)

Her ilişki `R(A1, …, An)` yazımında; **PK**, *FK*, ***PK ve FK***. Altındaki satırlar: FK’ler (ON DELETE seçeneği, slayt 5-42’ye göre her FK için tasarımda belirtilmek zorundadır), NOT NULL, UNIQUE, CHECK. Kural: zayıf varlık, alt sınıf ve ilişki tablolarında CASCADE; boş olabilen tek yönlü başvurularda SET NULL; geri kalanda RESTRICT.

### A. Kişi, platform ve hesap

USER(**UserID**, DateOfBirth, BiologicalSex)

- Açıldığı yer: İterasyon 1, Adım 1

PLATFORM(**PlatformCode**, Name, Vendor)

- Açıldığı yer: İterasyon 1, Adım 1

PLATFORM_ACCOUNT(**AccountID**, ExternalAccountID, *UserID*, *PlatformCode*)

- Açıldığı yer: İterasyon 1, Adım 1
- FK: `(UserID)` → `USER(UserID)` · HAS_ACCOUNT · zorunlu · ON DELETE RESTRICT · Adım 4 (İt. 1)
- FK: `(PlatformCode)` → `PLATFORM(PlatformCode)` · ON_PLATFORM · zorunlu · ON DELETE RESTRICT · Adım 4 (İt. 1)
- NOT NULL (PK dışında): UserID, PlatformCode
- UNIQUE (AccountID, PlatformCode)
- UNIQUE (PlatformCode, ExternalAccountID)
- Not: UNIQUE(AccountID, PlatformCode): bileşik FK hedefi (platform tutarlılığı). UNIQUE(PlatformCode, ExternalAccountID): platformdaki dış kimlik (NULL olabilir).

STRAVA_ACCOUNT(***AccountID***, FirstName, LastName, City, Country, WeightKg, FTP, *OwnerID*)

- Açıldığı yer: İterasyon 1, Adım 8A
- FK: `(AccountID)` → `PLATFORM_ACCOUNT(AccountID)` · SPEC_ACCOUNT · zorunlu · ON DELETE CASCADE · Adım 8A
- FK: `(OwnerID)` → `ZONE_OWNER(OwnerID)` · ZONE_OWNER kategorisi · boş olabilir · ON DELETE SET NULL · Adım 9 (İt. 2)
- UNIQUE (OwnerID)

APPLE_ACCOUNT(***AccountID***, BloodType, FitzpatrickSkinType, WheelchairUse)

- Açıldığı yer: İterasyon 1, Adım 8A
- FK: `(AccountID)` → `PLATFORM_ACCOUNT(AccountID)` · SPEC_ACCOUNT · zorunlu · ON DELETE CASCADE · Adım 8A

ACTIVITY_SUMMARY(***AccountID***, **Date**, ActiveEnergyBurned, AppleExerciseTime, AppleStandHours, AppleMoveTime, ActiveEnergyBurnedGoal, AppleMoveTimeGoal, AppleExerciseTimeGoal, AppleStandHoursGoal, ActivityMoveMode, IsPaused)

- Açıldığı yer: İterasyon 2, Adım 2
- FK: `(AccountID)` → `APPLE_ACCOUNT(AccountID)` · HAS_SUMMARY · zorunlu · ON DELETE CASCADE · Adım 2

### B. Cihaz, veri kaynağı ve izin

DEVICE(**DeviceID**, Name, DeviceType, Manufacturer, Model, HardwareVersion, FirmwareVersion, SoftwareVersion, LocalIdentifier, UDI)

- Açıldığı yer: İterasyon 1, Adım 1

DEVICE_SENSOR_TYPE(***DeviceID***, **SensorType**)

- Açıldığı yer: İterasyon 1, Adım 6
- FK: `(DeviceID)` → `DEVICE(DeviceID)` · SensorType · zorunlu · ON DELETE CASCADE · Adım 6

OWNS_DEVICE(***UserID***, ***DeviceID***)

- Açıldığı yer: İterasyon 1, Adım 5
- FK: `(UserID)` → `USER(UserID)` · OWNS_DEVICE · zorunlu · ON DELETE CASCADE · Adım 5
- FK: `(DeviceID)` → `DEVICE(DeviceID)` · OWNS_DEVICE · zorunlu · ON DELETE CASCADE · Adım 5
- Not: Türetilebilir: RECORDED_ON ve OWNS_RECORD ile tutarlı olmalı.

SOURCE_APP(***PlatformCode***, **AppIdentifier**, Name)

- Açıldığı yer: İterasyon 1, Adım 2
- FK: `(PlatformCode)` → `PLATFORM(PlatformCode)` · REGISTERED_ON · zorunlu · ON DELETE CASCADE · Adım 2

SOURCE_REVISION(***PlatformCode***, ***AppIdentifier***, **RevisionNo**, Version, ProductType, OSVersion)

- Açıldığı yer: İterasyon 2, Adım 2
- FK: `(PlatformCode, AppIdentifier)` → `SOURCE_APP(PlatformCode, AppIdentifier)` · HAS_REVISION · zorunlu · ON DELETE CASCADE · Adım 2
- Not: Sahibi (SOURCE_APP) de zayıf: SOURCE_APP önce eşlendi, anahtarı iki sütunlu.

SOURCE_PRIORITY(***AccountID***, ***PlatformCode***, ***AppIdentifier***, ***ScopeID***, PriorityRank)

- Açıldığı yer: İterasyon 2, Adım 7
- FK: `(AccountID, PlatformCode)` → `PLATFORM_ACCOUNT(AccountID, PlatformCode)` · SOURCE_PRIORITY · zorunlu · ON DELETE CASCADE · Adım 7
- FK: `(PlatformCode, AppIdentifier)` → `SOURCE_APP(PlatformCode, AppIdentifier)` · SOURCE_PRIORITY · zorunlu · ON DELETE CASCADE · Adım 7
- FK: `(ScopeID)` → `PRIORITY_SCOPE(ScopeID)` · SOURCE_PRIORITY · zorunlu · ON DELETE CASCADE · Adım 7
- NOT NULL (PK dışında): PriorityRank
- UNIQUE (AccountID, ScopeID, PriorityRank)
- Not: UNIQUE(AccountID, ScopeID, PriorityRank): aynı hesap ve kapsamda iki uygulama aynı sırayı alamaz.

AUTHORIZATION(***AccountID***, ***PlatformCode***, ***AppIdentifier***, ***TypeCode***, ReadStatus, WriteStatus, EarliestReadDate)

- Açıldığı yer: İterasyon 1, Adım 7
- FK: `(AccountID, PlatformCode)` → `PLATFORM_ACCOUNT(AccountID, PlatformCode)` · AUTHORIZATION · zorunlu · ON DELETE CASCADE · Adım 7
- FK: `(PlatformCode, AppIdentifier)` → `SOURCE_APP(PlatformCode, AppIdentifier)` · AUTHORIZATION · zorunlu · ON DELETE CASCADE · Adım 7
- FK: `(TypeCode)` → `RECORD_TYPE(TypeCode)` · AUTHORIZATION · zorunlu · ON DELETE CASCADE · Adım 7
- Not: Apple'da ReadStatus NULL, EarliestReadDate yalnızca Apple'da dolu.

APP_ACCESS(***AccountID***, ***PlatformCode***, ***AppIdentifier***, BackgroundRead, HistoryRead)

- Açıldığı yer: İterasyon 1, Adım 5
- FK: `(AccountID, PlatformCode)` → `PLATFORM_ACCOUNT(AccountID, PlatformCode)` · APP_ACCESS · zorunlu · ON DELETE CASCADE · Adım 5
- FK: `(PlatformCode, AppIdentifier)` → `SOURCE_APP(PlatformCode, AppIdentifier)` · APP_ACCESS · zorunlu · ON DELETE CASCADE · Adım 5

### C. Kayıt ailesi (RECORD ve alt sınıfları)

RECORD(**RecordID**, NativeID, StartTime, EndTime, StartUtcOffset, EndUtcOffset, TimeZone, RecordingMethod, ClientRecordID, ClientRecordVersion, LastModified, HasUndeterminedDuration, *AccountID*, *PlatformCode*, *AppIdentifier*, *RevisionNo*, *DeviceID*, *TypeCode*)

- Açıldığı yer: İterasyon 1, Adım 1
- FK: `(AccountID, PlatformCode)` → `PLATFORM_ACCOUNT(AccountID, PlatformCode)` · OWNS_RECORD · zorunlu · ON DELETE RESTRICT · Adım 4 (İt. 1)
- FK: `(PlatformCode, AppIdentifier)` → `SOURCE_APP(PlatformCode, AppIdentifier)` · WRITTEN_BY · zorunlu · ON DELETE RESTRICT · Adım 4 (İt. 1)
- FK: `(PlatformCode, AppIdentifier, RevisionNo)` → `SOURCE_REVISION(PlatformCode, AppIdentifier, RevisionNo)` · CREATED_BY_REVISION · boş olabilir · ON DELETE RESTRICT · Adım 4 (İt. 2)
- FK: `(DeviceID)` → `DEVICE(DeviceID)` · RECORDED_ON · boş olabilir · ON DELETE SET NULL · Adım 4 (İt. 1)
- FK: `(TypeCode)` → `RECORD_TYPE(TypeCode)` · OF_TYPE · zorunlu · ON DELETE RESTRICT · Adım 4 (İt. 1)
- NOT NULL (PK dışında): StartTime, AccountID, PlatformCode, AppIdentifier, TypeCode
- UNIQUE (RecordID, PlatformCode)
- UNIQUE (AccountID, PlatformCode, AppIdentifier, ClientRecordID)
- CHECK: `EndTime IS NULL OR EndTime >= StartTime`
- Not: DurationSec türetilmiştir, sütun yok (görünüm). PlatformCode, hem hesabın hem uygulamanın platformunu aynı sütunla bağlar: platform tutarlılığı bileşik FK ile zorlanır. EndTime boş olabilir (süresi belirsiz kayıt).

RECORD_METADATA(***RecordID***, **MetaKey**, MetaValue)

- Açıldığı yer: İterasyon 1, Adım 6
- FK: `(RecordID)` → `RECORD(RecordID)` · Metadata · zorunlu · ON DELETE CASCADE · Adım 6
- Not: Kitap kuralı PK=(RecordID, MetaKey, MetaValue) verir; anahtar/değer sözlüğünde bir anahtarın tek değeri olduğu için normalizasyon kontrolünde (RecordID, MetaKey)'e indirildi.

WORKOUT(***RecordID***, Title, Notes, LocationType, MovingTimeSec, TotalDistanceM, ActiveEnergyKcal, ElevationGainM, AvgSpeedMS, AvgHeartRateBpm, PerceivedExertion, *PlatformCode*, *NativeCode*, *GroupID*, MatchScore, IsMaster)

- Açıldığı yer: İterasyon 1, Adım 8A
- FK: `(RecordID)` → `RECORD(RecordID)` · SPEC_RECORD · zorunlu · ON DELETE CASCADE · Adım 8A
- FK: `(RecordID, PlatformCode)` → `RECORD(RecordID, PlatformCode)` · yerel tür, kaydın platformundan olmalı · zorunlu · ON DELETE CASCADE
- FK: `(PlatformCode, NativeCode)` → `NATIVE_ACTIVITY_TYPE(PlatformCode, NativeCode)` · OF_ACTIVITY · zorunlu · ON DELETE RESTRICT · Adım 4 (İt. 2)
- FK: `(GroupID)` → `WORKOUT_GROUP(GroupID)` · IN_GROUP · boş olabilir · ON DELETE SET NULL · Adım 4 (İt. 2)
- NOT NULL (PK dışında): PlatformCode, NativeCode
- CHECK: `GroupID IS NOT NULL OR (MatchScore IS NULL AND IsMaster IS NULL)`
- CHECK: `MovingTimeSec`, `TotalDistanceM`, `ActiveEnergyKcal` negatif olamaz
- Not: MatchScore ve IsMaster, IN_GROUP ilişkisinin niteliğidir: N tarafına (WORKOUT) eklendi.

MEASUREMENT(***RecordID***, Value, OriginalValue, SampleCount, *OriginalUnitCode*)

- Açıldığı yer: İterasyon 1, Adım 8A
- FK: `(RecordID)` → `RECORD(RecordID)` · SPEC_RECORD · zorunlu · ON DELETE CASCADE · Adım 8A
- FK: `(OriginalUnitCode)` → `UNIT(UnitCode)` · ORIGINAL_UNIT · boş olabilir · ON DELETE RESTRICT · Adım 4 (İt. 2)
- Not: AvgSamplingIntervalSec türetilmiştir (SERIES_POINT'ten), sütun yok. Value kanonik birimde, OriginalValue kaynak birimdedir.

MEASUREMENT_GROUP(***RecordID***)

- Açıldığı yer: İterasyon 1, Adım 8A
- FK: `(RecordID)` → `RECORD(RecordID)` · SPEC_RECORD · zorunlu · ON DELETE CASCADE · Adım 8A
- Not: Kendi niteliği yok; alt sınıf üyeliğini ve GROUPS ilişkisini taşır.

SLEEP_SESSION(***RecordID***, Title, Notes)

- Açıldığı yer: İterasyon 1, Adım 8A
- FK: `(RecordID)` → `RECORD(RecordID)` · SPEC_RECORD · zorunlu · ON DELETE CASCADE · Adım 8A

SLEEP_STAGE(***SessionID***, **StageStart**, StageEnd, StageType)

- Açıldığı yer: İterasyon 2, Adım 2
- FK: `(SessionID)` → `SLEEP_SESSION(RecordID)` · HAS_STAGE · zorunlu · ON DELETE CASCADE · Adım 2
- CHECK: `StageEnd >= StageStart`

SERIES_POINT(***MeasurementID***, **PointTime**, Value)

- Açıldığı yer: İterasyon 2, Adım 2
- FK: `(MeasurementID)` → `MEASUREMENT(RecordID)` · HAS_POINT · zorunlu · ON DELETE CASCADE · Adım 2

GROUPS(***MeasurementGroupID***, ***MeasurementID***)

- Açıldığı yer: İterasyon 2, Adım 5
- FK: `(MeasurementGroupID)` → `MEASUREMENT_GROUP(RecordID)` · GROUPS · zorunlu · ON DELETE CASCADE · Adım 5
- FK: `(MeasurementID)` → `MEASUREMENT(RecordID)` · GROUPS · zorunlu · ON DELETE CASCADE · Adım 5

ATTACHED_TO(***WorkoutID***, ***MeasurementID***)

- Açıldığı yer: İterasyon 2, Adım 5
- FK: `(WorkoutID)` → `WORKOUT(RecordID)` · ATTACHED_TO · zorunlu · ON DELETE CASCADE · Adım 5
- FK: `(MeasurementID)` → `MEASUREMENT(RecordID)` · ATTACHED_TO · zorunlu · ON DELETE CASCADE · Adım 5

WORKOUT_GROUP(**GroupID**, MatchRule, DetectedAt)

- Açıldığı yer: İterasyon 1, Adım 1

### D. Antrenman parçaları

LAP(***WorkoutID***, **LapNo**, NativeID, StartTime, EndTime, DistanceM, NominalLengthM, AvgSpeedMS)

- Açıldığı yer: İterasyon 2, Adım 2
- FK: `(WorkoutID)` → `WORKOUT(RecordID)` · HAS_LAP · zorunlu · ON DELETE CASCADE · Adım 2

WORKOUT_SEGMENT(***WorkoutID***, **SegmentNo**, NativeID, StartTime, EndTime, NativeSegmentType, RepetitionCount, WeightKg, SetIndex, PerceivedExertion, LocationType, SwimmingLocationType, LapLengthM)

- Açıldığı yer: İterasyon 2, Adım 2
- FK: `(WorkoutID)` → `WORKOUT(RecordID)` · HAS_SEGMENT · zorunlu · ON DELETE CASCADE · Adım 2
- CHECK: `EndTime >= StartTime`

WORKOUT_SEGMENT_METADATA(***WorkoutID***, ***SegmentNo***, **MetaKey**, MetaValue)

- Açıldığı yer: İterasyon 2, Adım 6
- FK: `(WorkoutID, SegmentNo)` → `WORKOUT_SEGMENT(WorkoutID, SegmentNo)` · Metadata · zorunlu · ON DELETE CASCADE · Adım 6

WORKOUT_EVENT(***WorkoutID***, **EventNo**, EventType, StartTime, EndTime)

- Açıldığı yer: İterasyon 2, Adım 2
- FK: `(WorkoutID)` → `WORKOUT(RecordID)` · HAS_EVENT · zorunlu · ON DELETE CASCADE · Adım 2
- CHECK: `EndTime >= StartTime`

WORKOUT_EVENT_METADATA(***WorkoutID***, ***EventNo***, **MetaKey**, MetaValue)

- Açıldığı yer: İterasyon 2, Adım 6
- FK: `(WorkoutID, EventNo)` → `WORKOUT_EVENT(WorkoutID, EventNo)` · Metadata · zorunlu · ON DELETE CASCADE · Adım 6

ROUTE_POINT(***WorkoutID***, **PointTime**, Latitude, Longitude, Altitude, Speed, Course, HorizontalAccuracy, VerticalAccuracy)

- Açıldığı yer: İterasyon 2, Adım 2
- FK: `(WorkoutID)` → `WORKOUT(RecordID)` · HAS_ROUTE_POINT · zorunlu · ON DELETE CASCADE · Adım 2

### E. Strava’ya özgü

STRAVA_ACTIVITY(***RecordID***, IsTrainer, AvgWatts, MaxWatts, Kilojoules, *GearID*, *OwnerID*)

- Açıldığı yer: İterasyon 2, Adım 8A
- FK: `(RecordID)` → `WORKOUT(RecordID)` · SPEC_WORKOUT · zorunlu · ON DELETE CASCADE · Adım 8A
- FK: `(GearID)` → `GEAR(GearID)` · USES_GEAR · boş olabilir · ON DELETE SET NULL · Adım 4 (İt. 3)
- FK: `(OwnerID)` → `ZONE_OWNER(OwnerID)` · ZONE_OWNER kategorisi · boş olabilir · ON DELETE SET NULL · Adım 9 (İt. 2)
- UNIQUE (OwnerID)
- Not: KudosCount türetilmiştir (GIVES_KUDOS satır sayısı), sütun yok.

STRAVA_ACTIVITY_TAG(***ActivityID***, **Tag**)

- Açıldığı yer: İterasyon 3, Adım 6
- FK: `(ActivityID)` → `STRAVA_ACTIVITY(RecordID)` · Tags · zorunlu · ON DELETE CASCADE · Adım 6

SEGMENT(**SegmentID**, Name, DistanceM, AverageGrade, ElevationHigh, ElevationLow, ClimbCategory)

- Açıldığı yer: İterasyon 1, Adım 1

SEGMENT_EFFORT(**EffortID**, StartTime, ElapsedTimeSec, MovingTimeSec, PrRank, KomRank, *ActivityID*, *SegmentID*)

- Açıldığı yer: İterasyon 1, Adım 1
- FK: `(ActivityID)` → `STRAVA_ACTIVITY(RecordID)` · HAS_EFFORT · zorunlu · ON DELETE CASCADE · Adım 4 (İt. 3)
- FK: `(SegmentID)` → `SEGMENT(SegmentID)` · ON_SEGMENT · zorunlu · ON DELETE RESTRICT · Adım 4 (İt. 1)
- NOT NULL (PK dışında): ActivityID, SegmentID

COMMENT(**CommentID**, Text, CreatedAt, *ActivityID*, *AuthorAccountID*)

- Açıldığı yer: İterasyon 1, Adım 1
- FK: `(ActivityID)` → `STRAVA_ACTIVITY(RecordID)` · HAS_COMMENT · zorunlu · ON DELETE CASCADE · Adım 4 (İt. 3)
- FK: `(AuthorAccountID)` → `STRAVA_ACCOUNT(AccountID)` · WRITES · zorunlu · ON DELETE RESTRICT · Adım 4 (İt. 2)
- NOT NULL (PK dışında): ActivityID, AuthorAccountID

GIVES_KUDOS(***AccountID***, ***ActivityID***)

- Açıldığı yer: İterasyon 3, Adım 5
- FK: `(AccountID)` → `STRAVA_ACCOUNT(AccountID)` · GIVES_KUDOS · zorunlu · ON DELETE CASCADE · Adım 5
- FK: `(ActivityID)` → `STRAVA_ACTIVITY(RecordID)` · GIVES_KUDOS · zorunlu · ON DELETE CASCADE · Adım 5

CLUB(**ClubID**, Name, City, Country)

- Açıldığı yer: İterasyon 1, Adım 1
- Not: MemberCount türetilmiştir (MEMBER_OF satır sayısı), sütun yok.

MEMBER_OF(***AccountID***, ***ClubID***, Membership, IsAdmin)

- Açıldığı yer: İterasyon 2, Adım 5
- FK: `(AccountID)` → `STRAVA_ACCOUNT(AccountID)` · MEMBER_OF · zorunlu · ON DELETE CASCADE · Adım 5
- FK: `(ClubID)` → `CLUB(ClubID)` · MEMBER_OF · zorunlu · ON DELETE CASCADE · Adım 5

GEAR(**GearID**, GearType, Name, Brand, Model, FrameType, *OwnerAccountID*)

- Açıldığı yer: İterasyon 1, Adım 1
- FK: `(OwnerAccountID)` → `STRAVA_ACCOUNT(AccountID)` · OWNS_GEAR · zorunlu · ON DELETE RESTRICT · Adım 4 (İt. 2)
- NOT NULL (PK dışında): GearType, OwnerAccountID
- CHECK: `FrameType IS NULL OR GearType = 'bike'`
- Not: GEAR ⊃ BIKE tek alt sınıf: Seçenek 8C (tek ilişki + tür niteliği GearType). TotalDistanceM türetilmiştir, sütun yok.

ZONE_OWNER(**OwnerID**)

- Açıldığı yer: İterasyon 2, Adım 9
- Not: STRAVA_ACCOUNT ∪ STRAVA_ACTIVITY. Yapay anahtar OwnerID; iki tanımlayıcı üst sınıfa FK olarak eklendi.

ZONE(***OwnerID***, **ZoneType**, **ZoneIndex**, MinValue, MaxValue, TimeInZoneSec)

- Açıldığı yer: İterasyon 3, Adım 2
- FK: `(OwnerID)` → `ZONE_OWNER(OwnerID)` · HAS_ZONE · zorunlu · ON DELETE CASCADE · Adım 2
- CHECK: `MaxValue > MinValue` (son bölgede `MaxValue` boş)

### F. Tür, eşleme ve birim

ACTIVITY_TYPE(**ActivityCode**, Name, *ParentActivityCode*)

- Açıldığı yer: İterasyon 1, Adım 1
- FK: `(ParentActivityCode)` → `ACTIVITY_TYPE(ActivityCode)` · PARENT_OF · boş olabilir · ON DELETE SET NULL · Adım 4 (İt. 1)
- NOT NULL (PK dışında): Name

NATIVE_ACTIVITY_TYPE(***PlatformCode***, **NativeCode**, NativeName)

- Açıldığı yer: İterasyon 1, Adım 2
- FK: `(PlatformCode)` → `PLATFORM(PlatformCode)` · DEFINES_ACTIVITY_TYPE · zorunlu · ON DELETE CASCADE · Adım 2

MAPS_TO_ACTIVITY(***PlatformCode***, ***NativeCode***, ***ActivityCode***, Confidence, MatchKind)

- Açıldığı yer: İterasyon 1, Adım 5
- FK: `(PlatformCode, NativeCode)` → `NATIVE_ACTIVITY_TYPE(PlatformCode, NativeCode)` · MAPS_TO_ACTIVITY · zorunlu · ON DELETE CASCADE · Adım 5
- FK: `(ActivityCode)` → `ACTIVITY_TYPE(ActivityCode)` · MAPS_TO_ACTIVITY · zorunlu · ON DELETE CASCADE · Adım 5
- CHECK: `Confidence BETWEEN 0 AND 1`

RECORD_TYPE(**TypeCode**, Name, Structure, AggregationStyle, MinDurationSec, MaxDurationSec, *CategoryName*, *CanonicalUnitCode*, *ScopeID*)

- Açıldığı yer: İterasyon 1, Adım 1
- FK: `(CategoryName)` → `METRIC_CATEGORY(CategoryName)` · IN_CATEGORY · zorunlu · ON DELETE RESTRICT · Adım 4 (İt. 1)
- FK: `(CanonicalUnitCode)` → `UNIT(UnitCode)` · CANONICAL_UNIT · boş olabilir · ON DELETE RESTRICT · Adım 4 (İt. 1)
- FK: `(ScopeID)` → `PRIORITY_SCOPE(ScopeID)` · PRIORITY_SCOPE kategorisi · boş olabilir · ON DELETE SET NULL · Adım 9 (İt. 1)
- NOT NULL (PK dışında): CategoryName
- UNIQUE (ScopeID)
- Not: CanonicalUnitCode kategorik türlerde (uyku evresi vb.) boştur.

RECORD_TYPE_ALLOWED_VALUE(***TypeCode***, **Value**, Meaning)

- Açıldığı yer: İterasyon 1, Adım 6
- FK: `(TypeCode)` → `RECORD_TYPE(TypeCode)` · AllowedValues · zorunlu · ON DELETE CASCADE · Adım 6
- Not: Kitap kuralı PK=(TypeCode, Value, Meaning) verir; Value→Meaning bağımlılığı olduğu için (TypeCode, Value)'ya indirildi.

NATIVE_RECORD_TYPE(***PlatformCode***, **NativeName**)

- Açıldığı yer: İterasyon 1, Adım 2
- FK: `(PlatformCode)` → `PLATFORM(PlatformCode)` · DEFINES_RECORD_TYPE · zorunlu · ON DELETE CASCADE · Adım 2
- Not: Anahtardan başka niteliği yok.

MAPS_TO_RECORD(***PlatformCode***, ***NativeName***, ***TypeCode***, Confidence, MatchKind)

- Açıldığı yer: İterasyon 1, Adım 5
- FK: `(PlatformCode, NativeName)` → `NATIVE_RECORD_TYPE(PlatformCode, NativeName)` · MAPS_TO_RECORD · zorunlu · ON DELETE CASCADE · Adım 5
- FK: `(TypeCode)` → `RECORD_TYPE(TypeCode)` · MAPS_TO_RECORD · zorunlu · ON DELETE CASCADE · Adım 5
- CHECK: `Confidence BETWEEN 0 AND 1`

METRIC_CATEGORY(**CategoryName**, *ScopeID*)

- Açıldığı yer: İterasyon 1, Adım 1
- FK: `(ScopeID)` → `PRIORITY_SCOPE(ScopeID)` · PRIORITY_SCOPE kategorisi · boş olabilir · ON DELETE SET NULL · Adım 9 (İt. 1)
- UNIQUE (ScopeID)

PRIORITY_SCOPE(**ScopeID**)

- Açıldığı yer: İterasyon 1, Adım 9
- Not: METRIC_CATEGORY ∪ RECORD_TYPE. Yapay anahtar ScopeID; iki tanımlayıcı üst sınıfa FK olarak eklendi.

UNIT(**UnitCode**, Dimension, ToBaseFactor, ToBaseOffset)

- Açıldığı yer: İterasyon 1, Adım 1

## 6. Türetilmiş nitelikler (sütun yok, görünüm)

Türetilmiş nitelik saklanırsa kaynağıyla tutarsız kalabilir (Bölüm 1: veri fazlalığını denetim altında tut). Bu yüzden sütun yapılmadı; `01_ddl.sql` sonunda görünüm (`CREATE VIEW`) olarak tanımlandı.

| Nitelik | Hesap | Görünüm |
|---|---|---|
| `RECORD.DurationSec` | `EndTime - StartTime` (`EndTime` boşsa boş) | `v_record_duration` |
| `MEASUREMENT.AvgSamplingIntervalSec` | `SERIES_POINT` noktalarından: `(MAX(PointTime) - MIN(PointTime)) / (COUNT(*) - 1)` | `v_measurement_sampling` |
| `STRAVA_ACTIVITY.KudosCount` | `GIVES_KUDOS` satır sayısı, `ActivityID` başına | `v_activity_kudos` |
| `CLUB.MemberCount` | `MEMBER_OF` satır sayısı, `ClubID` başına (yalnızca `Membership = member`) | `v_club_member_count` |
| `GEAR.TotalDistanceM` | o ekipmanı kullanan `STRAVA_ACTIVITY` → `WORKOUT.TotalDistanceM` toplamı | `v_gear_distance` |

## 7. EER kapsamı ve Bölüm 5 kısıtlarıyla uyum

EER’deki her yapının şemadaki karşılığı:

| Kontrol | Sonuç |
|---|---|
| 37 varlık | 36 ilişki (`BIKE`, `GEAR`’a katıldı, Adım 8C; 2’si kategori ilişkisi). Kalan 16 ilişki M:N (8), üçlü (2) ve çok değerli niteliklerden (6) doğdu: 36 + 16 = 52 |
| 177 nitelik (çok değerli bileşenler dahil) | hepsi bir sütunda; anahtar nitelikler PK’de |
| 5 türetilmiş nitelik | bölüm 6’da görünümle, her ilişkinin notunda açıklandı |
| 41 ilişki | 12 tanımlayıcı → zayıf ilişkinin PK’sinde; 19 1:N → FK; 8 M:N → ilişki; 2 üçlü → ilişki |
| 4 özelleştirme, 2 kategori | 3 × 8A, 1 × 8C; 2 × Adım 9 |
| (min,max) katılım | 1:N’de (1,1) uçlar NOT NULL, (0,1) uçlar boş olabilir |

Bölüm 5 (ilişkisel model) kısıt türleri:

| Slayt kavramı | Şemada |
|---|---|
| Alan (domain) kısıtı, slayt 5-22 | Sütun veri türleri `01_ddl.sql`’de seçildi (`dom(A)`); değer aralıkları CHECK ile (örn. `Confidence` 0–1) |
| Anahtar kısıtı, slayt 5-23…25 | Her ilişkide PK, “en küçük aday anahtar” kuralına göre; diğer aday anahtarlar UNIQUE (9 adet). 4 metadata/değer ilişkisinde PK bu yüzden küçültüldü |
| Varlık bütünlüğü, slayt 5-32 | PK sütunlarının hiçbiri NULL olamaz (52 ilişkinin hepsinde PK sütunları NOT NULL) |
| Referans bütünlüğü, slayt 5-33…35 | 71 FK; her biri hedefin PK/UNIQUE sütunlarına bakar; boş olabilen FK kendi PK’sinin parçası değil |
| DELETE seçenekleri, slayt 5-42 | 71 FK’nin hepsinde belirtildi: CASCADE 50, RESTRICT 13, SET NULL 8 |
| PK güncelleme, slayt 5-43 | PK güncelleme = silme + ekleme gibidir; PK değerleri değişmez (yapay anahtar veya dış sistemin kodu), ON UPDATE NO ACTION |
| Atomik değer, slayt 5-19 | Çok değerli ve bileşik nitelikler Adım 6 / bileşenlerine ayrılarak çözüldü |
| NULL, slayt 5-19 | Bilinmeyen / yok / uygulanamaz değerler için; NOT NULL olanlar her ilişkide işaretli |
| Anlamsal kısıtlar, slayt 5-21, 5-38 | İlişkisel modelde ifade edilemeyenler bölüm 9’da; çözümü `CREATE TRIGGER` / `CREATE ASSERTION` |
| Şema diyagramı, slayt 2-7 | `iliskisel-sema.png`: ilişki adı üstte, PK altı çizili, FK okla hedef ilişkiye |

## 8. Normalizasyon notu (3NF / BCNF)

Bağımlılıklar EER’den ve platform notlarından çıkarıldı. Her ilişkide anahtar olmayan bir belirleyen olup olmadığına bakıldı.

| Durum | İlişkiler | Açıklama |
|---|---|---|
| BCNF | 48 ilişki (aşağıdaki 4 anahtar daraltması dahil) | Bütün bağımlılıklar anahtardan geliyor. Birleşik anahtarlı ilişkilerde kısmi bağımlılık yok. |
| Anahtar daraltıldı | `RECORD_METADATA`, `WORKOUT_SEGMENT_METADATA`, `WORKOUT_EVENT_METADATA`, `RECORD_TYPE_ALLOWED_VALUE` | Kitap kuralı PK’ye bileşik niteliğin tamamını koyar. Ama bir anahtarın tek değeri olduğundan (`MetaKey → MetaValue`; bir türde `Value → Meaning`) gerçek aday anahtar daha küçüktür. Kitap PK’si minimal olmayan bir süper anahtar olurdu (slayt 5-23, 5-25: anahtar minimal süper anahtardır, PK en küçük aday anahtar seçilir). |
| **Kontrollü denormalizasyon** | `RECORD`, `SOURCE_PRIORITY`, `AUTHORIZATION`, `APP_ACCESS` | `AccountID → PlatformCode` bağımlılığı var (hesabın platformu belli). Bu ilişkilerde `PlatformCode` zorunlu: `SOURCE_APP`’in anahtarı (`PlatformCode`, `AppIdentifier`) olduğu için FK’ya girmek zorunda (Adım 2). Sonuç: `RECORD`’da `PlatformCode`, anahtar olmayan ve `AccountID`’ye bağlı bir sütun (geçişli bağımlılık, 3NF ihlali); diğer üçünde `PlatformCode` anahtarın parçası ve `AccountID`’ye bağlı (kısmi bağımlılık, 2NF ihlali). **Bilerek kabul edildi:** bileşik FK `(AccountID, PlatformCode) → PLATFORM_ACCOUNT` ve `(PlatformCode, AppIdentifier) → SOURCE_APP` iki ucu aynı `PlatformCode` ile bağlar, böylece tutarsız değer girilemez ve “hesap ile uygulama aynı platformdan” kuralı bildirimli kısıt olur. Alternatif, `SOURCE_APP`’e yapay anahtar eklemek ve kuralı trigger’la korumak; ama kitabın Adım 2’sinden (bileşik PK) sapmak gerekir. |

İlişkiler arası bilinçli tekrarlar (tek ilişki içinde bağımlılık değil): `WORKOUT.PlatformCode` kaydın platformunu yineler (yerel aktivite türü aynı platformdan olmalı, bileşik FK zorlar). `MEASUREMENT.Value` kanonik birimde, `OriginalValue` + `OriginalUnitCode` kaynak birimde tutulur: kaynak veri kaybolmasın diye ikisi de saklanır (slayt 9-4: bütün bilgiyi koru), dönüşüm veri yüklenirken `UNIT.ToBaseFactor` ve `ToBaseOffset` ile yapılır.

**Model ve üretici:** `DEVICE` ve `GEAR`’da `Model → Manufacturer` / `Model → Brand` gibi bir bağımlılık varsayılmadı. Model adı platformlarda serbest metindir, boş olabilir ve iki üretici aynı adı kullanabilir; bu yüzden ayrı tablo açılmadı.

## 9. İlişkisel modelin ifade edemediği kısıtlar

Slayt 9-4: ilişkisel model her kısıtı koruyamaz. Bölüm 5 bunlara anlamsal (semantic) kısıt der. Aşağıdakiler EER’de var, PK ve FK ile yazılamıyor.

| # | Kısıt (EER’de) | SQL’deki durumu |
|---|---|---|
| 1 | `RECORD` özelleştirmesi ayrık ve tam: her kayıt tam bir alt sınıfta | trigger 1 (`record` ve dört alt sınıf tablosunda) |
| 2 | Strava’ya özgü alt sınıflar (`STRAVA_ACCOUNT`, `STRAVA_ACTIVITY`) yalnızca Strava, `APPLE_ACCOUNT` yalnızca Apple platformunda | trigger 4 (hesaplar), trigger 2 (aktivite) |
| 3 | Kategori: her `ZONE_OWNER` / `PRIORITY_SCOPE` satırına tam bir üst sınıf satırı bakar | UNIQUE aynı tablodan iki satırı engeller; iki farklı tablodan birer satır uygulamaya bırakıldı |
| 4 | Alt sınırı 1 ya da 2 olan uçlar: `USER` ≥1 hesap, `MEASUREMENT_GROUP` ≥1 ölçüm, `NATIVE_*` ≥1 eşleme, `WORKOUT_GROUP` ≥2 antrenman | `03_data.sql` sonundaki kontrol bloğu yükleme sırasında denetler |
| 5 | Bir antrenman grubunda en çok bir ana kayıt (`IsMaster`) | kısmi UNIQUE index `uq_workout_one_master_per_group` |
| 6 | Kaydın cihazı, kaydın sahibinin cihazlarından biri olmalı (`OWNS_DEVICE` ile tutarlı) | uygulamaya bırakıldı |
| 7 | Aktivitenin ekipmanı aynı hesabın `GEAR` kaydı | trigger 2 |
| 8 | Tur, antrenman segmenti ve uyku evresinin zamanı ana kaydın aralığında | tur için trigger 3; segment ve evrede yalnızca bitiş ≥ başlangıç CHECK’i |
| 9 | Apple hesabında `ReadStatus` boş (Apple okuma iznini bildirmez) | CHECK `ck_app_authorization_apple_read` |
| 10 | Kaydın alt sınıfı `RECORD_TYPE.Structure` ile uyumlu | trigger 1 |
| 11 | Bir antrenman grubundaki antrenmanlar aynı kişiye ait | uygulamaya bırakıldı |

## 10. DDL’e geçiş

- **Oluşturma sırası (bağımlılık seviyeleri):** üstteki seviyeler önce; silme sırası bunun tersidir. `ACTIVITY_TYPE`’ın kendine FK’sı tablo içinde tanımlanabilir.

| Seviye | Tablolar |
|---|---|
| L0 | ACTIVITY_TYPE, CLUB, DEVICE, PLATFORM, PRIORITY_SCOPE, SEGMENT, UNIT, USER, WORKOUT_GROUP, ZONE_OWNER |
| L1 | DEVICE_SENSOR_TYPE, METRIC_CATEGORY, NATIVE_ACTIVITY_TYPE, NATIVE_RECORD_TYPE, OWNS_DEVICE, PLATFORM_ACCOUNT, SOURCE_APP, ZONE |
| L2 | APPLE_ACCOUNT, APP_ACCESS, MAPS_TO_ACTIVITY, RECORD_TYPE, SOURCE_PRIORITY, SOURCE_REVISION, STRAVA_ACCOUNT |
| L3 | ACTIVITY_SUMMARY, AUTHORIZATION, GEAR, MAPS_TO_RECORD, MEMBER_OF, RECORD, RECORD_TYPE_ALLOWED_VALUE |
| L4 | MEASUREMENT, MEASUREMENT_GROUP, RECORD_METADATA, SLEEP_SESSION, WORKOUT |
| L5 | ATTACHED_TO, GROUPS, LAP, ROUTE_POINT, SERIES_POINT, SLEEP_STAGE, STRAVA_ACTIVITY, WORKOUT_EVENT, WORKOUT_SEGMENT |
| L6 | COMMENT, GIVES_KUDOS, SEGMENT_EFFORT, STRAVA_ACTIVITY_TAG, WORKOUT_EVENT_METADATA, WORKOUT_SEGMENT_METADATA |

- **Ayrılmış sözcükler:** `USER`, `COMMENT`, `GROUPS`, `AUTHORIZATION`, `Date`, `Value` ve `Text` SQL’de ayrılmış ya da anahtar sözcüktür. DDL’de şu adlar kullanıldı: `app_user`, `activity_comment`, `measurement_grouping`, `app_authorization`, `summary_date`, `comment_text`, `measured_value` / `point_value` / `allowed_value`. Mantıksal modelde EER adları korundu.
- **Bileşik FK ve NULL:** `RECORD`’da `RevisionNo` boşken `(PlatformCode, AppIdentifier, RevisionNo)` FK’sı kontrol edilmez (standart SQL varsayılanı). İstenen davranış bu; uygulama bağı `(PlatformCode, AppIdentifier)` FK’sıyla ayrıca korunur.
- **Veri türleri** mantıksal modelde yoktur, `01_ddl.sql`’de seçildi.

## 11. Kaynaklar

- Elmasri ve Navathe, *Fundamentals of Database Systems* ders slaytları: Bölüm 3 (zayıf varlık, kısmi anahtar), Bölüm 4 (özelleştirme, kategori), Bölüm 5 (ilişkisel model, kısıtlar), Bölüm 9 (Adım 1–9, seçenekler 8A–8D).
