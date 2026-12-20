# BIM302 – Dijital Sağlık ve Fitness Veri Entegrasyonu

Üç platform (Google Health Connect, Strava, Apple HealthKit) tek bir veri modelinde birleştirildi. Bu klasörde analizler, EER diyagramları, ilişkisel şema ve PostgreSQL scriptleri var.

## İçindekiler

```
bim302-proje/
├── README.md
├── BIM302_Project_Report.docx              proje raporu (şablon üzerinde)
├── 01-analiz/
│   ├── data-requirements-health-connect.md   Health Connect veri gereksinimleri (İngilizce)
│   ├── data-requirements-strava.md           Strava veri gereksinimleri (İngilizce)
│   └── data-requirements-apple-health.md     Apple HealthKit veri gereksinimleri (İngilizce)
├── 02-eer/
│   ├── health-connect.drawio / -eer.png      tekil EER (23 varlık)
│   ├── apple-health.drawio   / -eer.png      tekil EER (15 varlık)
│   ├── strava.drawio         / -eer.png      tekil EER (14 varlık, sadeleştirilmiş)
│   ├── entegre.drawio / entegre-eer.png / entegre-eer.svg   entegre EER (37 varlık, 41 ilişki)
│   └── entegrasyon-yaklasimi.md              ortak varlıklar, eşleme, birim, çift kayıt kararları
├── 03-mantiksal/
│   └── iliskisel-sema.md / .txt / .png / .svg   9 adımla, 3 iterasyonda ilişkisel şema (52 tablo)
└── 04-sql/
    ├── 01_ddl.sql               52 tablo, 71 FK, 9 UNIQUE, indeksler, 5 görünüm (türetilmiş nitelikler)
    ├── 02_triggers_checks.sql   3 ana trigger (record, strava_activity, lap) + 1 yardımcı (hesap platformu), 5 CHECK kısıtı
    ├── 03_data.sql              685 satır sentetik veri (4 kullanıcı, 8 hesap); trigger ve CHECK'ler yüklemede denetler
    ├── 04_dml_tests.sql         3 tabloda INSERT/UPDATE/DELETE, trigger ve CHECK testleri
    ├── 05_queries.sql           konu başına bir sorgu (Bölüm 6-7) ve bir görünüm
    └── calistir.sh              01-05 dosyalarını numara sırasıyla çalıştırır
```

## SQL'i çalıştırma (PostgreSQL 16)

```bash
cd 04-sql
./calistir.sh                      # veritabanı adı: health_integration
./calistir.sh baska_veritabani     # istersen başka ad
```

Elle çalıştırmak için: `createdb health_integration`, sonra her dosya için `psql -v ON_ERROR_STOP=1 -d health_integration -f 0X_....sql` (numara sırasıyla). 01 tabloları önce siler, bu yüzden hepsi baştan çalıştırılabilir. Trigger ve CHECK'ler veriden önce tanımlandığı için örnek verinin her satırı yüklenirken denetlenir; 04'teki değişiklikler sonunda geri alınır, veri değişmez. "does not exist, skipping" satırları ilk çalıştırmada normaldir.

## Hangi dosya hangi puan kalemi

| Kalem | Dosyalar |
|---|---|
| Analiz (12) | `01-analiz/` |
| 3 tekil EER (15) | `02-eer/health-connect`, `apple-health`, `strava` |
| Entegre EER (23) | `02-eer/entegre.*`, `entegrasyon-yaklasimi.md` |
| Mantıksal model (18) | `03-mantiksal/iliskisel-sema.*` |
| Uygulama (32) | `04-sql/` |
| Rapor | `BIM302_Project_Report.docx` |

## Tasarımın kısa özeti

- **Ortak çekirdek:** `USER` → `PLATFORM_ACCOUNT` (bir kişi birden çok platformda hesap sahibi olabilir). `RECORD` üst sınıfı `WORKOUT`, `MEASUREMENT`, `MEASUREMENT_GROUP`, `SLEEP_SESSION` alt sınıflarına ayrılır.
- **Aktivite adları:** her platformun yerel türü (`NATIVE_ACTIVITY_TYPE`) ortak bir sınıflandırmaya (`ACTIVITY_TYPE`, hiyerarşik) güven puanıyla eşlenir.
- **Birimler:** değer ortak birimde (metre, saniye, kcal) saklanır, orijinal değer ve birim ayrıca tutulur. Zamanlar UTC, saat dilimi ayrı sütunlarda.
- **Aynı antrenman iki kaynaktan gelirse:** `WORKOUT_GROUP` (en az 2 antrenman, eşleşme puanı, tek ana kayıt).
- **Mantıksal şema:** Elmasri–Navathe 9 adım, 3 iterasyon. FK'nin bakacağı tablo henüz açılmadıysa yapı sonraki iterasyona kalır.

## Notlar

1. Diyagramların kaynağı `.drawio` dosyalarıdır, görseller onlardan üretildi.
2. Vekil anahtarlar `<tablo>_id` biçimindedir (`record_id`, `device_id`, …). Sabit kodlar doğal anahtar olarak kaldı (`platform_code`, `unit_code`, `activity_code`, `type_code`).
3. Veri tamamen sentetiktir, gerçek kişisel veri yoktur.
