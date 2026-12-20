# Entegre EER: Yaklaşım ve Tasarım Kararları

Google Health Connect (HC), Apple HealthKit ve Strava EER'leri tek modelde birleştirildi. Çizim: `entegre-eer.png` ve `entegre.drawio`.

**Kaynak modeller:** HC `health-connect.drawio` (23 varlık), Apple `apple-health.drawio` (15 varlık), Strava `strava.drawio` (14 varlık, sadeleştirilmiş sürüm).

**Sayılar:** 37 varlık (12 zayıf), 41 ilişki (12 tanesi tanımlayıcı, 2 üçlü), 4 özelleştirme (2 ayrık `d`; 2 tek alt sınıflı: `WORKOUT` ⊃ `STRAVA_ACTIVITY`, `GEAR` ⊃ `BIKE`) ve 2 kategori (union, `U`).
**Renkler:** beyaz = en az iki platformdan birleşen varlık (15), turuncu = yalnızca Strava (10), mavi = yalnızca Apple (4), sarı = entegrasyon için eklenen, hiçbir platformda olmayan varlık (8).

## 1. Proje PDF'indeki beş soruya cevap

| Soru | Cevap | Çizimde |
|---|---|---|
| Ortak varlıklar nasıl belirlendi? | Üç platformda da aynı işi gören kavramlar birleşti: kişi, cihaz, veri kaynağı uygulaması, antrenman, tur, rota noktası, ölçüm, seri örnek, uyku. | `USER`, `DEVICE`, `SOURCE_APP`, `WORKOUT`, `LAP`, `ROUTE_POINT`, `MEASUREMENT`, `SERIES_POINT`, `SLEEP_SESSION` |
| İsim ve aktivite türü farkları? | Her platformun kendi türü ham haliyle saklanır, ortak sınıflandırmaya güven puanıyla (0 ile 1) eşlenir. Ortak sınıflandırma hiyerarşiktir. | `NATIVE_ACTIVITY_TYPE` → `MAPS_TO_ACTIVITY` → `ACTIVITY_TYPE`, `PARENT_OF` |
| Birim ve örnekleme çakışmaları? | Her ölçüm türünün tek kanonik birimi var. Ölçüm kanonik birimde saklanır, kaynak değer ve birim de korunur. Örnekleme sıklığı sabit değil, noktalardan türetilir. | `UNIT`, `CANONICAL_UNIT`, `ORIGINAL_UNIT`, `SERIES_POINT`, `AvgSamplingIntervalSec` |
| Birden çok platformda hesabı olan kişi? | `USER` gerçek kişi, `PLATFORM_ACCOUNT` her platformdaki hesap ya da yerel depo. Veri hesaba aittir. | `HAS_ACCOUNT (1,M)`, `OWNS_RECORD` |
| Aynı antrenman iki kaynaktan gelirse? | İkisi de saklanır, `WORKOUT_GROUP` altında toplanır. Eşleşme güveni ve ana kayıt işareti ilişki üzerindedir. | `WORKOUT_GROUP`, `IN_GROUP (MatchScore, IsMaster)` |

## 2. Hangi varlık nereden geldi

`-` = o platformda karşılığı yok.

| Birleşik varlık | Health Connect | Apple HealthKit | Strava (sade) |
|---|---|---|---|
| `USER` | `USER` | `USER` (DateOfBirth, BiologicalSex) | `ATHLETE.sex` |
| `PLATFORM_ACCOUNT` (yeni) | - | - | `ATHLETE.athlete_id` |
| `STRAVA_ACCOUNT` | - | - | `ATHLETE` (kalan nitelikler) |
| `APPLE_ACCOUNT` | - | `USER` (BloodType, FitzpatrickSkinType, WheelchairUse) | - |
| `ACTIVITY_SUMMARY` | - | `ACTIVITY_SUMMARY` | - |
| `PLATFORM` (yeni) | - | - | - |
| `DEVICE` | `DEVICE` | `DEVICE` (SensorType dahil) | `DEVICE` (`device_name` → `Name`) |
| `SOURCE_APP` | `DATA_ORIGIN` | `SOURCE` | Strava'nın kendisi |
| `SOURCE_REVISION` | - | `SOURCE_REVISION` | - |
| `RECORD` | `RECORD`, `INSTANT_RECORD`, `INTERVAL_RECORD` | `SAMPLE` | `ACTIVITY` (ortak kısım) |
| `WORKOUT` | `EXERCISE_SESSION` | `WORKOUT` | `ACTIVITY` |
| `STRAVA_ACTIVITY` | - | - | `ACTIVITY` (`trainer`, `average_watts`, `max_watts`, `kilojoules`, `kudos_count`, `tags`) |
| `MEASUREMENT` | `MEASUREMENT_RECORD`, `QUANTITY_RECORD`, `SERIES_RECORD`, `BLOOD_GLUCOSE_RECORD`, `VO2_MAX_RECORD` | `QUANTITY_SAMPLE`, `CATEGORY_SAMPLE` | `STREAM` (her akış türü bir ölçüm) |
| `MEASUREMENT_GROUP` | `BLOOD_PRESSURE_RECORD` | `CORRELATION` | - |
| `SERIES_POINT` | `SERIES_SAMPLE` | (quantity series, Count) | `STREAM_POINT` |
| `SLEEP_SESSION`, `SLEEP_STAGE` | `SLEEP_SESSION`, `SLEEP_STAGE` | `CATEGORY_SAMPLE` (sleepAnalysis) | - |
| `LAP` | `EXERCISE_LAP` | `WORKOUT_EVENT` (lap olayı) | `LAP` |
| `WORKOUT_SEGMENT` | `EXERCISE_SEGMENT` | `WORKOUT_ACTIVITY` | - |
| `WORKOUT_EVENT` | - | `WORKOUT_EVENT` | - |
| `ROUTE_POINT` | `ROUTE_POINT` | `LOCATION_POINT` (`WORKOUT_ROUTE` kabı kalktı) | `STREAM_POINT` (latlng akışı) |
| `SEGMENT`, `SEGMENT_EFFORT`, `COMMENT`, `CLUB` | - | - | aynı adlı varlıklar |
| `GEAR`, `BIKE` | - | - | aynı adlı varlıklar |
| `ZONE_OWNER`, `ZONE` | - | - | aynı adlı varlıklar |
| `RECORD_TYPE` | `RECORD_TYPE` | `SAMPLE_TYPE` | akış türleri (`stream_type` değerleri) |
| `NATIVE_RECORD_TYPE` (yeni) | - | - | - |
| `METRIC_CATEGORY` | `CATEGORY` | `SAMPLE_TYPE.TypeCategory` | - |
| `ACTIVITY_TYPE` (yeni) | - | - | - |
| `NATIVE_ACTIVITY_TYPE` | `EXERCISE_TYPE` | `WORKOUT.WorkoutActivityType` | `ACTIVITY.sport_type` |
| `UNIT` (yeni) | `RECORD_TYPE.canonical_unit` | `QUANTITY_SAMPLE.Unit` | - |
| `PRIORITY_SCOPE` (yeni, kategori) | `CATEGORY` | `SAMPLE_TYPE` | - |
| `WORKOUT_GROUP` (yeni) | - | - | - |

İlişkilerden `AUTHORIZATION` HC'nin `GRANTS`, `FOR_TYPE`, `PERMISSION` üçlüsünün ve Apple'ın `AUTHORIZATION`'ının birleşimidir. `SOURCE_PRIORITY`, HC `PRIORITIZES` ile Apple `SOURCE_PRIORITY`'nin birleşimidir. `APP_ACCESS`, HC'nin uygulama düzeyindeki iki özel iznini (arka planda okuma, geçmiş okuma) taşır. Strava akışı `ATTACHED_TO` ile antrenmana bağlanır.

## 3. Özelleştirme, kategori ve zayıf varlık gerekçeleri

### Özelleştirme ve kategori

| Yapı | Neden | Neden böyle |
|---|---|---|
| `RECORD` ⊃ `WORKOUT`, `MEASUREMENT`, `MEASUREMENT_GROUP`, `SLEEP_SESSION` (**d, tam**) | Hepsi zaman damgalı, sahibi, kaynağı ve cihazı olan kayıt. Alt sınıfların kendi nitelikleri ve ilişkileri var (antrenman için tur ve rota, ölçüm için birim, uyku için evre). | Her kayıt tam olarak bir türdedir (ayrık), kayıt başka türde olamaz (tam). HC'nin INSTANT/INTERVAL ayrımı Apple gibi tek yapıya indirildi: anlık kayıtta `EndTime = StartTime`. |
| `PLATFORM_ACCOUNT` ⊃ `STRAVA_ACCOUNT`, `APPLE_ACCOUNT` (**d, kısmi**) | Strava profili (FTP, kilo, kulüp, ekipman) ile Apple profili (kan grubu, Fitzpatrick cilt tipi) birbirinden farklı. Boş sütunlarla karışmasın. | Hesap tek platformdadır (ayrık). HC hesabının özel niteliği olmadığı için alt sınıfı yok (kısmi). |
| `WORKOUT` ⊃ `STRAVA_ACTIVITY` (tek alt sınıf, daire çizilmez) | Strava'ya özgü 6 nitelik (`IsTrainer`, `AvgWatts`, `MaxWatts`, `Kilojoules`, `KudosCount`, `Tags`) ve 5 ilişki (kudos, yorum, ekipman, segment denemesi, bölge sahipliği). Diğer platformların antrenmanlarına boş sütun taşımasın. | Tek alt sınıf olduğu için ayrık ya da örtüşen kavramı geçerli değil; slayt 4-5’teki `MANAGER` gibi daire çizilmez. |
| `GEAR` ⊃ `BIKE` (tek alt sınıf, daire çizilmez) | `FrameType` yalnızca bisiklette var. | Ayakkabıya özgü nitelik ya da ilişki yok, boş bir `SHOE` alt sınıfı bilgi taşımazdı. Tek alt sınıf olduğu için ayrık ya da örtüşen kavramı geçerli değil; slayt 4-5’teki `MANAGER` gibi daire çizilmez. Tür `GEAR.GearType` ile ayırt edilir (API'de ayrı alan değil, sporcunun `bikes` ve `shoes` listesinden belirlenir). |
| `ZONE_OWNER` ⊂ `STRAVA_ACCOUNT` ∪ `STRAVA_ACTIVITY` (**kategori, U**) | Bölge hem sporcunun bölge aralığı hem aktivitenin bölge dağılımı olabilir. Sahibi iki farklı varlık türünden biri. | Üst sınıflar farklı varlık türleri ve ortak anahtar yok, `OwnerID` yapay anahtar. Kategori (union) tipinin kullanım amacı bu. |
| `PRIORITY_SCOPE` ⊂ `METRIC_CATEGORY` ∪ `RECORD_TYPE` (**kategori, U**) | HC kaynak önceliğini kategori başına (etkinlik, uyku), Apple tür başına tutar. Öncelik kuralı bu iki farklı varlıktan birine bağlanır. | Aynı sebep: iki farklı varlık türü, ortak anahtar yok (`ScopeID` yapay). |

### Zayıf varlıklar

| Zayıf varlık | Sahibi | Kısmi anahtar | Neden zayıf |
|---|---|---|---|
| `SOURCE_APP` | `PLATFORM` | AppIdentifier | HC package name ile Apple bundle identifier ayrı ad alanları. Kimlik platform ve tanımlayıcıdır. |
| `SOURCE_REVISION` | `SOURCE_APP` | RevisionNo | Sürüm uygulamasız anlamsız. Apple'da yoktur, yapay anahtardır. |
| `NATIVE_ACTIVITY_TYPE` | `PLATFORM` | NativeCode | Kod yalnızca kendi platformunda anlamlı (HC sabiti, Apple enum'u, Strava `sport_type`). |
| `NATIVE_RECORD_TYPE` | `PLATFORM` | NativeName | Aynı sebep. |
| `ACTIVITY_SUMMARY` | `APPLE_ACCOUNT` | Date | Kullanıcı başına gün başına tek özet, kendi kimliği yok. |
| `SERIES_POINT` | `MEASUREMENT` | PointTime | Nokta ölçümsüz var olamaz, kendi kimliği yok (HC, Strava). |
| `SLEEP_STAGE` | `SLEEP_SESSION` | StageStart | HC'de evrenin kimliği yok. |
| `LAP`, `WORKOUT_SEGMENT`, `WORKOUT_EVENT`, `ROUTE_POINT` | `WORKOUT` | LapNo, SegmentNo, EventNo, PointTime | Antrenman silinince birlikte silinir. **`LAP` için dikkat:** Strava `lap_id` genel benzersiz, sade Strava'da `LAP` güçlü. HC'nin lap'inin kimliği yok. Entegre modelde zayıf tutuldu, `lap_id` `NativeID`'de. |
| `ZONE` | `ZONE_OWNER` | ZoneType, ZoneIndex | Bölge sahipsiz var olamaz, kimliği sahip + tür + sıra. |

`SEGMENT_EFFORT` ve `COMMENT` güçlü varlıktır: Strava onlara genel benzersiz kimlik verir (`effort_id`, `comment_id`), kimlikleri aktiviteye bağlı değildir.

## 4. Modelleme kararları

Bunlar takımın kararlarıdır, platform dokümanları böyle bir kural vermez.

- **Sahiplik hesaba ait, kişiye değil.** Kişi ile hesap eşleşmesi kullanıcı beyanıyla girilir, platformlar böyle bir bilgi vermez.
- **Rota noktası `WORKOUT`'a, segment denemesi `STRAVA_ACTIVITY`'ye bağlı.** HC ve Apple rotayı her antrenmana bağlayabiliyor, bu yüzden `ROUTE_POINT` genel tutuldu. Segment denemesi yalnızca Strava'da var.
- **`WORKOUT_SEGMENT` yorumdur.** HC `ExerciseSegment` ile Apple `HKWorkoutActivity` "antrenmanın zaman aralıklı parçası" olarak birleştirildi. İkisi kavramsal olarak tam aynı şey değil. Apple her `HKWorkout`'a en az bir `HKWorkoutActivity` bağlar ve eklenmemişse antrenmanın türünde kendisi ekler. Bu yüzden `WORKOUT_SEGMENT` yalnızca birden çok etkinlikli Apple antrenmanında yazılır.
- **Apple `WORKOUT_ROUTE` kabı kalktı.** Noktalar doğrudan antrenmana bağlı. Apple'da bir antrenmanın birden çok rotası olabilir, zaman sırasıyla birleşir. Rotanın kendi `UUID`'si ve kaynağı kayboluyor.
- **`WORKOUT` özet nitelikleri** (`TotalDistanceM`, `ActiveEnergyKcal`, `ElevationGainM`, `AvgSpeedMS`, `AvgHeartRateBpm`): Strava doğrudan verir. Apple'da `statistics(for:)` ile `HAS_QUANTITY`'den, HC'de zaman aralığı örtüşen kayıtlardan doldurulur, boş olabilir. HC'nin bir kaydı bir antrenmana bağlamadığı için bu örtüşme kuralı bizim. `ActiveEnergyKcal` aktif enerjidir, Strava `calories` alanını "tüketilen kilokalori" diye tanımlar, aktif mi toplam mı olduğunu belirtmez; bu yüzden platformlar arası kalori karşılaştırması yaklaşıktır.
- **`trainer` ve `manual` (Strava):** `trainer = true` ise `WORKOUT.LocationType = indoor` yazılır, `IsTrainer` ham bayrak olarak kalır. `trainer = false` iç/dış mekân bilgisi vermez, `LocationType` boş kalır (outdoor yazılmaz). `manual = true` ise `RECORD.RecordingMethod` manuel girişe ayarlanır (HC `MANUAL_ENTRY`), `false` ise boş.
- **HC `ExerciseLap.length`:** nominal tur uzunluğudur (havuz boyu, pist turu), ölçülen mesafe değildir. `LAP.DistanceM`'e yazılmaz, HC turlarında boş kalır. Nominal uzunluk `LAP.NominalLengthM`'e yazılır.
- **Platform tutarlılığı:** `WRITTEN_BY` uygulaması ile `OWNS_RECORD` hesabı aynı platformdan olmalıdır. Aynı kural `SOURCE_PRIORITY`, `AUTHORIZATION` ve `APP_ACCESS` için de geçerlidir. EER bunu ifade edemez, notta durur.
- **Apple `ReadStatus`:** `authorizationStatus(for:)` yalnızca yazma durumunu verir, okuma izni uygulamaya bildirilmez. Apple'da `ReadStatus` NULL'dır, okuma kapsamı yalnızca `EarliestReadDate` ile görülür.
- **Birim:** tek kanonik birim yalnızca sayısal `RECORD_TYPE`'larda vardır (`CANONICAL_UNIT` tarafı (0,1)); kategorik türlerin birimi yoktur.
- **Strava akışı:** her `stream_type` bir `MEASUREMENT` (türü `RECORD_TYPE`'ta), her nokta bir `SERIES_POINT`. `point_index` için `PointTime = aktivite başlangıcı + time akışı`. `resolution` ve `series_type` `RECORD.Metadata`'ya gider. `latlng` akışı çift değer taşıdığı için `ROUTE_POINT`'e yazılır. **Çizimde gösterilemeyen kural:** `ATTACHED_TO` çoktan çoğa (Apple için gerekli), ama bir Strava akışı tam bir antrenmana bağlıdır.
- **Bisiklet gücü alanları** (`AvgWatts`, `MaxWatts`, `Kilojoules`) ayrı alt sınıfa konmadı: yalnızca üç alan, kendi ilişkisi yok ve hangi `sport_type`'ların bisiklet sayıldığı API belgesinde yazılı değil. Bu yüzden `STRAVA_ACTIVITY`'de isteğe bağlı nitelik olarak duruyor, bisiklet dışında NULL olur.
- **Uyku:** Apple'da oturum yok, evre başına bir örnek var. Apple evreleri ardışık örneklerden türetilen bir `SLEEP_SESSION` altına yazılır. Bu bizim kuralımız. `inBed`'in HC'de tam karşılığı yok.
- **HC'ye özgü alanlar** (kan basıncı vücut pozisyonu, glikoz öğün ilişkisi, VO2 yöntemi) `RECORD.Metadata` anahtar/değer çiftlerine gitti. Tip güvenliği kaybı var. Kan basıncı `MEASUREMENT_GROUP` altında iki ölçüm (sistolik, diastolik) olur.
- **Çift antrenman kuralı** (aynı kişi, uyumlu ortak tür, çakışan zaman aralığı) bizim önerimiz. HC aynı uygulamanın tekrarını `ClientRecordID` ve sürümle çözer, farklı kaynaklar arasında kural vermez.
- **Eşleme puanları takım kararıdır.** `MAPS_TO_ACTIVITY` ve `MAPS_TO_RECORD` satırları `04-sql/03_data.sql`'dedir. `MatchKind` eşlemenin yönünü söyler (`exact`, `narrower`, `broader`, `related`), `Confidence` tam eşlemede 1, diğerlerinde 0,7–0,9'dur.
- **Strava `sex` alanı `USER.BiologicalSex`'e gidiyor**, çakışma kuralı yok (Apple ile Strava farklı değer verirse hangisi geçerli belirsiz).
- **Strava `DEVICE`:** Strava yalnızca `device_name` verir. `DEVICE.DeviceID` yapay anahtar, `Name` bu metin. Aynı adlı iki fiziksel cihaz ayırt edilemez.

## 5. Doğrulama

### 5.1 Kaynak diyagramlar

Üç diyagramda da her zayıf varlığın tanımlayıcı ilişkisi var ve zayıf tarafı (1,1); her güçlü varlığın anahtarı var; alt sınıfların kendi anahtarı yok; her bağlantıda (min,max) var. Üçü de katılım kısıtını aynı yöne yazıyor (kısıt, yanındaki varlığın katılımı), bu yüzden birleştirmede çevirme gerekmedi.

| Platform | Alanların karşılaştırıldığı kaynak |
|---|---|
| HC | AndroidX kayıt sınıfları (`Device`, `Metadata`, `ExerciseSessionRecord`, `ExerciseLap`, `ExerciseSegment`, `ExerciseRoute.Location`, `SleepSessionRecord`, `BloodPressureRecord`, `BloodGlucoseRecord`, `Vo2MaxRecord`, `HeartRateRecord`). İzin ve öncelik kayıt sınıfı değildir; kaynağı Health Connect yardım sayfalarıdır. |
| Apple | HealthKit geliştirici sayfaları (`HKDevice`, `HKWorkout`, `HKWorkoutActivity`, `HKActivitySummary`). Toplam mesafe ve enerji `WORKOUT` niteliği yapılmadı, `statistics(for:)` ile ilişkili örneklerden gelir. |
| Strava | Strava API v3 modelleri (athlete, activity, lap, segment, segment effort, gear, club, zones, stream, comment) |

### 5.2 Birleşik modelin kapsaması

Kaynaklardaki her nitelik ve ilişkinin birleşik modelde karşılığı var. HC'ye özgü birkaç alan (kan basıncı vücut pozisyonu, glikoz öğün ilişkisi, VO2 yöntemi gibi) `RECORD.Metadata`'ya, izin ve birim alanları ilgili varlık ve ilişkilere dönüştü. Hiçbir katılım kısıtı kaynaktakinden daha katı değil. Gevşeyen 5 kısıt, başka bir platformun izin vermesinden geliyor:

| Kaynak kısıtı | Birleşik | Neden gevşedi |
|---|---|---|
| Apple `CREATES.SAMPLE (1,1)` | `CREATED_BY_REVISION.RECORD (0,1)` | HC ve Strava kayıtlarının sürümü yok. |
| Apple `CONTAINS.WORKOUT (1,M)` | `HAS_SEGMENT.WORKOUT (0,M)` | HC ve Strava antrenmanında segment olmayabilir. |
| Apple `HAS_POINT.WORKOUT_ROUTE (1,M)` | `HAS_ROUTE_POINT.WORKOUT (0,M)` | Rota kabı kalktı, rotasız antrenman olabilir. |
| Strava `HAS_STREAM.STREAM (1,1)` | `ATTACHED_TO.MEASUREMENT (0,M)` | Apple ölçümü birden çok antrenmana bağlanabilir. |
| Strava `HAS_POINT.STREAM (1,M)` | `HAS_POINT.MEASUREMENT (0,M)` | Apple ölçümünün noktası olmayabilir. |

### 5.3 Açık noktalar

- `DEVICE.SensorType` hiçbir platform API'sinde yok; proje tanımı istediği için tutuldu.
- Strava `watts` ve `kilojoules` alanları yalnızca bisiklet aktivitelerinde dolar. Ekipmanın `distance` alanının başlangıç mesafesini içerip içermediği dokümanda yazmıyor.
- Strava aktivite bölgeleri abonelik özelliğidir, her hesapta gelmez.
- Eşleme puanları ve çift antrenman kuralı takım kararıdır, kaynaktan doğrulanacak bir bilgi değildir.
