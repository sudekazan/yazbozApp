# Sürüm Çıkarma

App Store adımlarının tamamı `docs/store/ios-yayin-plani.md` dosyasında; burada yalnızca build komutları ve Android imzası var.

## Android imzası

`android/key.properties.example` dosyasını `android/key.properties` adıyla kopyalayıp kendi anahtar bilgilerinle doldur. Bu dosya ve anahtar dosyaları (`*.jks`, `*.keystore`) git'e girmez. `key.properties` yoksa release build debug anahtarıyla imzalanır; bu çıktı mağazaya yüklenemez.

## Build komutları

Kod karartma (obfuscation) açık, hata ayıklama sembolleri ayrı klasöre yazılır:

```bash
flutter build appbundle --release --obfuscate --split-debug-info=build/debug-info/android
```

```bash
flutter build ipa --release --obfuscate --split-debug-info=build/debug-info/ios
```

`build/debug-info/` içindeki sembol dosyalarını her sürüm için sakla; çökme kayıtlarını okunur hale getirmek için gerekir. Bu klasör git'e girmez.

## İzin kontrolü

Release APK'da `INTERNET` izni olmamalı. CI bunu her push'ta denetler. Yerelde kontrol için:

```bash
flutter build apk --release
```

```bash
scripts/check_release_permissions.sh
```
