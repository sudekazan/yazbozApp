# Yazboz

Okey, 101 Okey, Batak, Pişti, Tavla ve serbest oyunlarda skoru kâğıt kalem yerine telefonda tutan, puanı kurallara göre kendisi hesaplayan Flutter uygulaması.

**Durum:** iPhone sürümü (1.0) [App Store'da](https://apps.apple.com/tr/app/yazboz-skor-defteri/id6840089235). Android sürümü mağazada değil. İnternet, hesap ve reklam yok; veriler cihazda kalır.

<p>
  <img src="docs/store/ekran-goruntuleri/02-oyunlar.png" width="200" alt="Oyun seçimi ekranı: Serbest, Okey, 101 Okey, Tavla, Pişti ve Batak">
  <img src="docs/store/ekran-goruntuleri/01-skor-tablosu.png" width="200" alt="Dört oyunculu eşli 101 Okey skor tablosu">
  <img src="docs/store/ekran-goruntuleri/04-oyun-sonu.png" width="200" alt="Oyun sonu ekranı: kazanan takım ve final sıralaması">
</p>

## Mimari

```mermaid
flowchart LR
  UI["Ekranlar<br/>lib/features"] --> Repo["Kayıt katmanı<br/>lib/data/repositories"]
  Repo --> Rules["Puan motoru, saf Dart<br/>lib/domain/rules"]
  UI --> Rules
  Repo --> DB[("SQLite, drift<br/>lib/data/db")]
```

Puan motoru ekranlardan ve veritabanından habersizdir; her oyunun kuralı ayrı dosyadadır. Durum yönetimi Riverpod, gezinme go_router ile. Ayrıntı: [docs/plan.md](docs/plan.md).

## Üç zor karar

1. **Toplam değil, ham girdi saklanır.** Her elde ne girildiyse (kim bitirdi, nasıl bitirdi, kaç taş kaldı) hesaplanan el puanıyla birlikte kaydedilir; oyun toplamı hiç kaydedilmez, ellerden hesaplanır. Böylece yanlış girilen bir el açılıp düzeltilebilir ve puanı kurallarla yeniden hesaplanır. Bedeli: her oyunun girdi biçimini ayrıca tanımlamak gerekir. ([tables.dart](lib/data/db/tables.dart))
2. **Geri alma veritabanında durur.** El ekleme, düzenleme, silme, oyuncu ve dağıtıcı değişikliği, tersine çevirecek bilgiyle aynı işlem (transaction) içinde kaydedilir; ikisi birlikte yazılır ya da hiç yazılmaz. Uygulama kapansa da kayıt kalır. Oyun başına son 50 işlem tutulur, bozuk kayıt uygulamayı çökertmez. ([game_repository.dart](lib/data/repositories/game_repository.dart))
3. **Veritabanı geçişi test edilir.** Veriler yalnızca cihazda olduğu için bozuk bir güncelleme skorları silebilir. Her şema sürümünün dökümü repodadır; test, eski sürümle veritabanı kurup güncel sürüme geçirir, oyunların ve ayarların korunduğunu doğrular. ([migration_test.dart](test/drift/app_database/migration_test.dart))

## Kurulum

Flutter 3.47 (stable) gerekir; Android için JDK 17, iOS için Xcode.

```bash
flutter pub get
dart run build_runner build
flutter run
```

Üretilen `*.g.dart` dosyaları repoya girmez; `lib/data/db/tables.dart` değişince `build_runner` yeniden çalıştırılır. Mağaza build'i: [docs/surum.md](docs/surum.md).

## Testler

```bash
flutter analyze
flutter test
```

Puan motorları, veritabanı, geçişler ve ekranlar test edilir. CI her push ve PR'da biçim, analiz ve testlerin yanında gizli bilgi (gitleaks), bilinen açık (osv-scanner) ve release APK izin kontrolünü çalıştırır. Denetim notları: [SECURITY_REVIEW.md](SECURITY_REVIEW.md).

## Bilinen sınırlar

- Android sürümü CI'da derleniyor ama gerçek cihazda denenmedi.
- Cihazlar arası eşitleme yok; aynı oyun iki telefondan birlikte tutulamaz.
- Arayüz yalnızca Türkçe.
- 101 Okey'de el girerken dört oyuncu satırı aynı anda görünmez, kaydırmak gerekir.

## Yapay zekâ kullanımı

Kod, Claude Code ile birlikte yazıldı; commit'lerdeki ortak yazar satırları bunu gösterir. Oyun kuralları, kapsam ve tasarım kararları Sude Kazan'a ait; kararlar [CLAUDE.md](CLAUDE.md) dosyasında tarihleriyle duruyor.
