-- =============================================================================
-- 05_queries.sql  ·  Konu konu SELECT sorguları ve görünüm  ·  PostgreSQL 16
-- 01_ddl.sql ... 04_dml_tests.sql dosyalarından sonra çalıştırılır.
-- Her konu için bir sorgu vardır (Elmasri & Navathe, Bölüm 6 ve 7).
--
--   no  konu                                          bölüm
--   --  --------------------------------------------  -----
--    1  SELECT-FROM-WHERE (tek tablo)                   6
--    2  İki tablo: JOIN ... ON                          6
--    3  Takma ad: aynı tabloyu iki kez kullanma         6
--    4  Yıldız (*): bütün sütunlar                      6
--    5  DISTINCT                                        6
--    6  UNION                                           6
--    7  EXCEPT                                          6
--    8  INTERSECT                                       6
--    9  LIKE ve BETWEEN                                 6
--   10  SELECT içinde aritmetik                         6
--   11  ORDER BY (WHERE'siz sorgu)                      6
--   12  IS NULL / IS NOT NULL, çok tablolu JOIN         7
--   13  İç içe sorgu: NOT IN                            7
--   14  > ALL ile karşılaştırma                         7
--   15  İlişkili (correlated) iç içe sorgu              7
--   16  EXISTS ve NOT EXISTS                            7
--   17  "Hepsi" sorgusu: NOT EXISTS ( ... EXCEPT ... )  7
--   18  Açık küme IN (...) ve AS ile adlandırma         7
--   19  NATURAL JOIN                                    7
--   20  LEFT OUTER JOIN                                 7
--   21  Toplama fonksiyonları (COUNT, SUM, MAX, ...)    7
--   22  Boolean değerler üzerinde toplama               7
--   23  GROUP BY                                        7
--   24  HAVING                                          7
--   25  WITH, WHERE ile HAVING birlikte                 7
--   26  CASE                                            7
--   27  WITH RECURSIVE                                  7
--   28  CREATE VIEW                                     7
--
-- Bu dosyada olmayan konular:
--   CREATE TABLE, PRIMARY/FOREIGN KEY    -> 01_ddl.sql
--   DROP TABLE                           -> 01_ddl.sql (baştaki DROP TABLE IF EXISTS satırları)
--   CREATE TRIGGER                       -> 02_triggers_checks.sql
--   ALTER TABLE, CHECK                   -> 02_triggers_checks.sql (ALTER TABLE ... ADD CONSTRAINT)
--   INSERT / UPDATE / DELETE             -> 04_dml_tests.sql
--   CREATE ASSERTION ve UNIQUE(sorgu)    -> PostgreSQL bu ikisini desteklemiyor. Assertion ile
--                                           yazılacak kurallar 02_triggers_checks.sql'deki
--                                           tetikleyicilerle sağlanıyor.
-- =============================================================================


-- -----------------------------------------------------------------------------
-- 1 · SELECT-FROM-WHERE (tek tablo)
-- Soru: Apple Health günlük aktivite özetlerinde aynı gün içinde hem aktif kalori,
-- hem egzersiz süresi, hem de ayakta durma hedefinin üçünü birden tutturan hesapları;
-- tarih ve yakılan aktif enerji bilgisiyle birlikte getir.
-- -----------------------------------------------------------------------------
SELECT A.ACCOUNT_ID,A.SUMMARY_DATE,A.ACTIVE_ENERGY_BURNED
FROM ACTIVITY_SUMMARY AS A
WHERE (A.active_energy_burned>=A.active_energy_burned_goal)
AND (A.apple_exercise_time>=A.apple_exercise_time_goal)
AND (A.apple_stand_hours>=A.apple_stand_hours_goal);


-- -----------------------------------------------------------------------------
-- 2 · İki tablo: JOIN ... ON
-- Soru: Biyolojik cinsiyeti 'female' olan ve Apple platformunda hesabı bulunan
-- kullanıcıların kullanıcı kimliğini, doğum tarihini ve platformdaki external hesap
-- kimliğini listele.
-- -----------------------------------------------------------------------------
SELECT U.user_id,U.date_of_birth,P.external_account_id
FROM APP_USER AS U JOIN PLATFORM_ACCOUNT AS P ON U.user_id=P.user_id
WHERE U.biological_sex='female' AND P.platform_code='apple_health';


-- -----------------------------------------------------------------------------
-- 3 · Takma ad: aynı tabloyu iki kez kullanma
-- Soru: Üst türü olan her aktivite türünün adı ve üst türünün adı.
-- ACTIVITY_TYPE iki farklı takma adla (A ve U) iki ayrı tablo gibi kullanılır.
-- -----------------------------------------------------------------------------
SELECT A.activity_code, A.name AS type_name, U.name AS parent_type_name
FROM   ACTIVITY_TYPE AS A, ACTIVITY_TYPE AS U
WHERE  A.parent_activity_code = U.activity_code;


-- -----------------------------------------------------------------------------
-- 4 · Yıldız (*): bütün sütunlar
-- Soru: Sistemde kayıtlı kullanıcıların ID, doğum tarihi ve biyolojik cinsiyet
-- bilgilerini listele. Yalnızca 1990 yılından önce doğmuş kullanıcıları getir.
-- -----------------------------------------------------------------------------
SELECT * FROM APP_USER
WHERE EXTRACT(YEAR FROM(date_of_birth)) <1990;


-- -----------------------------------------------------------------------------
-- 5 · DISTINCT
-- Soru: Strava antrenmanlarında kullanılan birbirinden farklı yerel aktivite türleri.
-- DISTINCT olmadan aynı tür (ör. 'Run') her antrenman için bir kez daha yazılır.
-- -----------------------------------------------------------------------------
SELECT DISTINCT native_code
FROM   WORKOUT
WHERE  platform_code = 'strava';


-- -----------------------------------------------------------------------------
-- 6 · UNION
-- Soru: Strava veya Apple Health platformlarından en az birinde bulunan native
-- activity type isimlerini listele.
-- -----------------------------------------------------------------------------
SELECT N.native_name
FROM NATIVE_ACTIVITY_TYPE AS N
WHERE N.platform_code='strava'
UNION
SELECT M.native_name
FROM NATIVE_ACTIVITY_TYPE AS M
WHERE M.platform_code='apple_health';


-- -----------------------------------------------------------------------------
-- 7 · EXCEPT
-- Soru: Ortak aktivite kataloğumuzda bulunan ancak Strava tarafından desteklenmeyen
-- aktivite türlerini listele. Sonuçta yalnızca aktivite kodu ve adı bulunsun.
-- -----------------------------------------------------------------------------
SELECT A.activity_code,A.name FROM ACTIVITY_TYPE AS A
EXCEPT
SELECT A.activity_code ,A.name
FROM ACTIVITY_TYPE AS A JOIN MAPS_TO_ACTIVITY AS M ON A.activity_code=M.activity_code
WHERE M.platform_code='strava';


-- -----------------------------------------------------------------------------
-- 8 · INTERSECT
-- Soru: Apple Health ve Health Connect platformlarının ikisinde de karşılığı bulunan
-- ortak aktivite türlerini listele.
-- -----------------------------------------------------------------------------
SELECT A.activity_code,A.name
FROM ACTIVITY_TYPE AS A JOIN MAPS_TO_ACTIVITY AS M ON A.activity_code=M.activity_code
WHERE M.platform_code='apple_health'
INTERSECT
SELECT A.activity_code,A.name
FROM ACTIVITY_TYPE AS A JOIN MAPS_TO_ACTIVITY AS M ON A.activity_code=M.activity_code
WHERE M.platform_code='health_connect';


-- -----------------------------------------------------------------------------
-- 9 · LIKE ve BETWEEN
-- Soru: Aktivitelere yazılmış yorumlarda metninde 'run' geçenleri bul. Yorumun
-- oluşturulma tarihi 1 Ekim 2026 ile 30 Kasım 2026 arasında olmalı. Yorum metnini
-- ve oluşturulma tarihini göster.
-- created_at saat de tuttuğu için aralık 1 Ekim 00:00 ile 30 Kasım 23:59:59 arası
-- yazıldı; yalnızca '2026-11-30' yazılsaydı 30 Kasım'ın gün içi yorumları dışarıda kalırdı.
-- -----------------------------------------------------------------------------
SELECT C.comment_text,C.created_at FROM ACTIVITY_COMMENT AS C
WHERE C.comment_text LIKE '%run%'
AND C.created_at BETWEEN '2026-10-01 00:00:00+03:00' AND '2026-11-30 23:59:59+03:00';


-- -----------------------------------------------------------------------------
-- 10 · SELECT içinde aritmetik
-- Soru: İçinde 'pause' olayı geçen antrenmanların başlığını, duraklatmanın kaç saniye
-- sürdüğünü (iki zaman arasındaki farkı saniyeye çevirerek) ve varsa bu duraklatmaya
-- ait ek metadata bilgisini (meta_key, meta_value) listele.
-- -----------------------------------------------------------------------------
SELECT W.title,EXTRACT(EPOCH FROM (WE.end_time - WE.start_time)) AS event_duration_time ,M.meta_key,M.meta_value
FROM WORKOUT AS W
JOIN WORKOUT_EVENT AS WE ON W.record_id=WE.workout_id
LEFT JOIN WORKOUT_EVENT_METADATA AS M ON WE.workout_id=M.workout_id AND WE.event_no=M.event_no
WHERE WE.event_type='pause';


-- -----------------------------------------------------------------------------
-- 11 · ORDER BY (WHERE'siz sorgu)
-- Soru: Veritabanındaki bütün workout kayıtlarını listele. Sonuçları en yeni workout
-- en üstte olacak şekilde sırala.
-- WHERE olmadığı için bütün antrenmanlar gelir. "En yeni" antrenmanın başladığı an
-- olduğu için start_time'a göre sıralanır (last_modified kaydın düzenlenme zamanıdır).
-- -----------------------------------------------------------------------------
SELECT W.title,R.start_time,R.end_time,EXTRACT(EPOCH FROM (R.end_time - R.start_time)) AS duration ,W.total_distance_m,W.active_energy_kcal,W.platform_code
FROM RECORD AS R JOIN WORKOUT AS W ON W.record_id=R.record_id
ORDER BY R.start_time DESC;


-- -----------------------------------------------------------------------------
-- 12 · IS NOT NULL, üç tablolu JOIN
-- Soru: Farklı platformlarda kaydedilmiş aynı workout'lar (eşleşme grupları).
-- group_id doluysa antrenman bir eşleşme grubundadır; grupta tek bir master kayıt vardır.
-- -----------------------------------------------------------------------------
select w.record_id, group_id, pa.user_id, pa.account_id, title, match_score, is_master, pa.platform_code
from workout w join record r on r.record_id = w.record_id
join platform_account pa on r.account_id = pa.account_id
where group_id is not null;


-- -----------------------------------------------------------------------------
-- 13 · İç içe sorgu: NOT IN
-- Soru: Kayıt kaydetmemiş device'lar (sahibiyle birlikte).
-- record.device_id boş olabilir. Alt sorgu tek bir NULL döndürse NOT IN hiçbir satır
-- vermez (NULL ile karşılaştırma UNKNOWN olur), bu yüzden alt sorguya IS NOT NULL eklendi.
-- -----------------------------------------------------------------------------
select ow.user_id, d.device_id, d.name
from owns_device ow join device d on ow.device_id = d.device_id
where d.device_id not in (
	select r.device_id
	from record r
	where r.device_id is not null
);


-- -----------------------------------------------------------------------------
-- 14 · > ALL ile karşılaştırma
-- Soru: Bütün Apple Health antrenmanlarından daha uzun mesafeli antrenmanlar.
-- Mesafesi boş Apple antrenmanları alt sorgudan çıkarılır; listede bir NULL olsa
-- > ALL hiçbir satır için TRUE olamazdı.
-- -----------------------------------------------------------------------------
SELECT W.record_id, W.platform_code, W.title, W.total_distance_m
FROM   WORKOUT AS W
WHERE  W.total_distance_m > ALL (SELECT W2.total_distance_m
                                 FROM   WORKOUT AS W2
                                 WHERE  W2.platform_code = 'apple_health'
                                        AND W2.total_distance_m IS NOT NULL);


-- -----------------------------------------------------------------------------
-- 15 · İlişkili (correlated) iç içe sorgu
-- Soru: Her hesapta, o hesabın kendi ortalama mesafesinden daha uzun olan antrenmanlar.
-- Alt sorgu dıştaki satırın hesabını (R.account_id) kullandığı için her satır için
-- yeniden hesaplanır.
-- -----------------------------------------------------------------------------
SELECT R.account_id, W.record_id, W.title, W.total_distance_m
FROM   WORKOUT AS W, RECORD AS R
WHERE  W.record_id = R.record_id
  AND  W.total_distance_m > (SELECT AVG(W2.total_distance_m)
                             FROM   WORKOUT AS W2, RECORD AS R2
                             WHERE  W2.record_id = R2.record_id
                                    AND R2.account_id = R.account_id)
ORDER BY R.account_id, W.record_id;


-- -----------------------------------------------------------------------------
-- 16 · EXISTS ve NOT EXISTS
-- Soru: Strava hesabı olan ama Apple Health hesabı olmayan kullanıcılar.
-- -----------------------------------------------------------------------------
SELECT U.user_id, U.date_of_birth
FROM   APP_USER AS U
WHERE  EXISTS (SELECT *
               FROM   PLATFORM_ACCOUNT AS P
               WHERE  P.user_id = U.user_id AND P.platform_code = 'strava')
  AND  NOT EXISTS (SELECT *
                   FROM   PLATFORM_ACCOUNT AS P
                   WHERE  P.user_id = U.user_id AND P.platform_code = 'apple_health');


-- -----------------------------------------------------------------------------
-- 17 · "Hepsi" sorgusu: NOT EXISTS ( ... EXCEPT ... )
-- Soru: Üç platformun hepsinde karşılığı olan ortak aktivite türleri.
-- Okunuşu: bütün platformlardan, bu türün eşlendiği platformlar çıkarılınca geriye
-- hiçbir platform kalmıyorsa tür her platformda vardır.
-- -----------------------------------------------------------------------------
SELECT A.activity_code, A.name
FROM   ACTIVITY_TYPE AS A
WHERE  NOT EXISTS ( (SELECT P.platform_code
                     FROM   PLATFORM AS P)
                    EXCEPT
                    (SELECT M.platform_code
                     FROM   MAPS_TO_ACTIVITY AS M
                     WHERE  M.activity_code = A.activity_code) );


-- -----------------------------------------------------------------------------
-- 18 · Açık küme IN (...) ve AS ile sütun adlandırma
-- Soru: Strava'nın bisiklet türlerinden ('Ride', 'VirtualRide', 'MountainBikeRide')
-- birinde kaydedilmiş aktiviteler.
-- -----------------------------------------------------------------------------
SELECT W.record_id, W.title AS activity_title, W.native_code AS strava_type,
       W.total_distance_m AS distance_m
FROM   WORKOUT AS W
WHERE  W.platform_code = 'strava'
       AND W.native_code IN ('Ride', 'VirtualRide', 'MountainBikeRide');


-- -----------------------------------------------------------------------------
-- 19 · NATURAL JOIN
-- Soru: 8 numaralı hesabın (Apple) antrenmanlarının başlığı, başlangıç ve bitiş zamanı.
-- NATURAL JOIN aynı adı taşıyan bütün sütunları eşitler: WORKOUT ile RECORD'da
-- bunlar record_id, platform_code ve account_id'dir.
-- -----------------------------------------------------------------------------
SELECT title, start_time, end_time
FROM   (WORKOUT NATURAL JOIN RECORD)
WHERE  account_id = 8;


-- -----------------------------------------------------------------------------
-- 20 · LEFT OUTER JOIN
-- Soru: Device'lar kaç workout kaydetti? Hiç workout kaydetmeyen device'lar 0 ile görünsün.
-- r.type_code = 'workout' koşulu ON içinde: WHERE'e yazılsaydı eşi olmayan device'ların
-- satırları elenir ve OUTER JOIN'in faydası kalmazdı.
-- -----------------------------------------------------------------------------
select d.device_id, d.name, count(record_id)
from device d left outer join record r on r.device_id = d.device_id and r.type_code = 'workout'
group by d.device_id
order by d.device_id;


-- -----------------------------------------------------------------------------
-- 21 · Toplama fonksiyonları: COUNT, SUM, MAX, MIN, AVG
-- Soru: Bütün antrenmanların sayısı ile toplam, en uzun, en kısa ve ortalama mesafesi.
-- COUNT(*) bütün satırları sayar; SUM, MAX, MIN ve AVG mesafesi boş olanları atlar.
-- -----------------------------------------------------------------------------
SELECT COUNT(*)              AS workout_count,
       SUM(total_distance_m) AS total_m,
       MAX(total_distance_m) AS longest_m,
       MIN(total_distance_m) AS shortest_m,
       AVG(total_distance_m) AS average_m
FROM   WORKOUT;


-- -----------------------------------------------------------------------------
-- 22 · Boolean değerler üzerinde toplama
-- Soru: Her eşleşme grubunda bütün kayıtların eşleşme skoru 0.95 ve üstü mü, ve grupta
-- en az bir Health Connect kaydı var mı?
-- Kitaptaki ALL fonksiyonunun PostgreSQL'deki adı EVERY, SOME'ınki BOOL_OR'dur.
-- -----------------------------------------------------------------------------
SELECT group_id, COUNT(*) AS workout_count,
       EVERY(match_score >= 0.95)                AS all_strong_matches,
       BOOL_OR(platform_code = 'health_connect') AS has_health_connect
FROM   WORKOUT
WHERE  group_id IS NOT NULL
GROUP BY group_id
ORDER BY group_id;


-- -----------------------------------------------------------------------------
-- 23 · GROUP BY
-- Soru: Apple Health kaynaklı kayıtlarda, kaydı oluşturan uygulama sürümü, donanım ürün
-- tipi ve işletim sistemi sürümüne göre kaçar adet kayıt oluşturulduğunu bul ve en
-- çoktan en aza doğru sırala.
-- SOURCE_REVISION yalnızca Apple Health kayıtlarında var; birleştirme bu yüzden
-- kayıtları kendiliğinden Apple ile sınırlar.
-- -----------------------------------------------------------------------------
SELECT S.version,S.product_type,S.os_version,COUNT(*) AS record_count
FROM RECORD AS R JOIN SOURCE_REVISION AS S ON R.platform_code=S.platform_code AND R.app_identifier=S.app_identifier AND R.revision_no=S.revision_no
GROUP BY S.version,S.product_type,S.os_version
ORDER BY record_count DESC;


-- -----------------------------------------------------------------------------
-- 24 · HAVING (dört tablolu JOIN ile)
-- Soru: 1'den fazla kudos almış Strava aktiviteleri ve sahiplerinin adı.
-- -----------------------------------------------------------------------------
select w.record_id, w.title, sa.first_name, count(*)
from gives_kudos gk join workout w on gk.activity_id = w.record_id
join record r on w.record_id = r.record_id
join strava_account sa on r.account_id = sa.account_id
group by w.record_id, sa.first_name
having count(*)>1
order by record_id;


-- -----------------------------------------------------------------------------
-- 25 · WITH, WHERE ile HAVING birlikte
-- Soru: 5'ten fazla antrenmanı olan hesaplarda, 400 kcal'den fazla yakılan antrenman sayısı.
-- "5'ten fazla antrenman" grubun bütününe bakar (HAVING); "400 kcal'den fazla" tek tek
-- antrenmana bakar (WHERE). İkisi aynı sorguya yazılırsa HAVING yalnızca 400 kcal'i aşan
-- antrenmanları sayar ve sonuç yanlış olur; bu yüzden önce WITH ile hesaplar seçilir.
-- -----------------------------------------------------------------------------
WITH BIG_ACCOUNTS (account_id) AS
   (SELECT R.account_id
    FROM   RECORD AS R
    WHERE  R.type_code = 'workout'
    GROUP BY R.account_id
    HAVING COUNT(*) > 5)
SELECT R.account_id, COUNT(*) AS high_kcal_workouts
FROM   RECORD AS R, WORKOUT AS W
WHERE  R.record_id = W.record_id
       AND W.active_energy_kcal > 400
       AND R.account_id IN (SELECT B.account_id FROM BIG_ACCOUNTS AS B)
GROUP BY R.account_id
ORDER BY R.account_id;


-- -----------------------------------------------------------------------------
-- 26 · CASE
-- Soru: Health Connect antrenmanlarını ortalama nabza göre yoğunluk sınıfına ayır.
-- -----------------------------------------------------------------------------
SELECT record_id, title, avg_heart_rate_bpm,
       CASE WHEN avg_heart_rate_bpm IS NULL THEN 'unknown'
            WHEN avg_heart_rate_bpm < 120   THEN 'light'
            WHEN avg_heart_rate_bpm < 150   THEN 'moderate'
            ELSE 'high'
       END AS intensity
FROM   WORKOUT
WHERE  platform_code = 'health_connect'
ORDER BY record_id;


-- -----------------------------------------------------------------------------
-- 27 · WITH RECURSIVE
-- Soru: Ortak aktivite türü ağacı: en üst türlerden başlayarak her türün derinliği (depth).
-- İlk SELECT üst türü olmayanları (depth = 1) alır; ikinci SELECT bulunanların alt
-- türlerini ekler ve yeni satır gelmeyene kadar tekrarlar. Bizim katalogda ağaç iki
-- seviyeli olduğu için tekrar ikinci turda biter; daha derin bir ağaçta da aynı sorgu çalışır.
-- -----------------------------------------------------------------------------
WITH RECURSIVE TYPE_TREE (activity_code, name, depth) AS
   (SELECT activity_code, name, 1
    FROM   ACTIVITY_TYPE
    WHERE  parent_activity_code IS NULL
    UNION
    SELECT A.activity_code, A.name, T.depth + 1
    FROM   ACTIVITY_TYPE AS A, TYPE_TREE AS T
    WHERE  A.parent_activity_code = T.activity_code)
SELECT *
FROM   TYPE_TREE
ORDER BY depth, activity_code;


-- -----------------------------------------------------------------------------
-- 28 · CREATE VIEW
-- Soru: Her Strava aktivitesinin aldığı kudos sayısını tutan bir görünüm oluştur ve
-- görünümü sorgula. LEFT OUTER JOIN sayesinde hiç kudos almamış aktiviteler 0 ile görünür.
-- -----------------------------------------------------------------------------
drop view if exists activity_kudo_count;

create or replace view activity_kudo_count as
select w.record_id, w.title, sac.first_name, sac.last_name, count(gk.activity_id) as kudo_count
from strava_activity sa join workout w on sa.record_id = w.record_id
join record r on w.record_id = r.record_id
join strava_account sac on r.account_id = sac.account_id
left outer join gives_kudos gk on gk.activity_id = sa.record_id
group by w.record_id, sac.first_name, sac.last_name;

select * from activity_kudo_count order by record_id;
