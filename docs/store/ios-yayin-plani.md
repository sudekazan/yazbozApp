# iOS yayın planı (Yazboz 1.0.0)

Durum (2026-12-06): App Store Connect bilgileri doldu, header ve arama görselleri yüklendi, build 1 yüklendi; `flutter analyze` temiz, 520 test geçti. App Store Connect'te kayıt var ("Yazboz - Skor Defteri", 6840089235), 6 ekran görüntüsü yüklü. Android bu planın dışında.

Her adımın yanında kimin yapacağı yazıyor. "Claude" olan adımlar için yeni bir oturumda "iOS yayın planında N. adımı yap" demen yeter.

## 1. Kodda son düzeltmeler

- [x] **1.1 Gizlilik bildirimi** (2026-12-03). `ios/Runner/PrivacyInfo.xcprivacy` eklendi ve Xcode projesine kaynak olarak bağlandı. `sqlite3.framework`'ün kullandığı iki API grubunu beyan ediyor: dosya zaman damgası (C617.1) ve disk alanı (E174.1). Takip, veri toplama yok. IPA içinde olduğu doğrulandı.
- [x] **1.2 Ekran yönü** (2026-12-03). Sude'nin kararıyla iPhone'da sadece dikey; `ios/Runner/Info.plist`'te yatay yönler kaldırıldı.
- [ ] **1.3 Açılış ekranı rengi** (isteğe bağlı, Sude karar verir). Koyu temada açılırken bir an beyaz parlıyor. Ret sebebi değil; ilk sürümde kalabilir.
- [ ] **1.4 101'de dört satır** (isteğe bağlı, Sude karar verir). Dört oyuncu satırı aynı anda görünmüyor, kaydırmak gerekiyor. İlk sürümde kalabilir.

## 2. Web sayfaları (App Store Connect ikisini de zorunlu istiyor)

- [x] **2.1 İletişim e-postası** (2026-12-03). Gizlilik politikasına yazıldı.
- [x] **2.2 Destek sayfası** (2026-12-03). `docs/store/destek.html` hazırlandı: uygulama ne yapar, iletişim, sık sorulanlar. Gizlilik sayfasına `gizlilik-politikasi.html` adıyla bağlantı veriyor.
- [x] **2.3 Sayfalar yayında** (2026-12-03). GitHub Pages, `main` dalı `docs` klasörü:
  - Gizlilik: https://sudekazan.github.io/yazbozApp/store/gizlilik-politikasi.html
  - Destek: https://sudekazan.github.io/yazbozApp/store/destek.html

## 3. Gerçek iPhone'da son deneme

- [ ] **3.1 Release modda kur** (Sude). Telefon Mac'e bağlıyken: `flutter run --release`
- [ ] **3.2 Şunları dene** (Sude):
  - Her oyundan (Okey, 101, Batak, Pişti, Tavla, Serbest) birer oyun aç, birkaç el gir, bir eli düzenle, sonra sil ve Geri Al'a bas.
  - Uygulamayı tamamen kapatıp aç: oyunlar duruyor mu?
  - Koyu tema: Ayarlar > Ekran ve Parlaklık > Koyu.
  - Büyük yazı: Ayarlar > Erişilebilirlik > Ekran ve Metin Boyutu > Daha Büyük Metin, en büyüğe çek. Tablo ve el girişinde taşma var mı?
  - Hareketi azalt: Ayarlar > Erişilebilirlik > Hareket > Hareketi Azalt.
  - Tabloyu Paylaş: görsel doğru görünüyor mu, WhatsApp'a gidiyor mu?
  - Oyun sırasında ekran kendi kendine kararıyor mu (kararmaması lazım)? Titreşim hissediliyor mu?
- [ ] **3.3 Bulduğun sorunları yaz** (Sude). Varsa Claude düzeltir, 1. adımdaki kontroller tekrar yapılır.

## 4. App Store Connect bilgileri (Sude)

`docs/store/app-store-tr.md` taslağını açıp oradan kopyala. Önce taslağı onayla ya da değiştirmesini iste.

- [x] **4.1 Metinler** (2026-12-06, Claude API ile). `app-store-tr.md`'deki açıklama ve tanıtım metni; alt başlık "Okey, 101, Batak, Pişti, Tavla", anahtar kelimeler buna göre güncellendi.
- [x] **4.2 Adresler** (2026-12-06, Claude API ile). 2.3'teki iki bağlantı.
- [x] **4.3 Kategori** (2026-12-06, Claude API ile). Birincil Araçlar, ikincil Eğlence.
- [x] **4.4 Telif satırı** (2026-12-06, Claude API ile). Tarifly'deki gibi. Üçüncü taraf içerik beyanı: kullanmıyor.
- [x] **4.5 Uygulama Gizliliği** (2026-12-06, Sude onayıyla tarayıcıdan). "Veri Toplanmıyor" yayımlandı.
- [x] **4.6 Yaş derecelendirmesi** (2026-12-06, Claude API ile). Her soruya "yok/hayır"; sonuç 4+.
- [x] **4.7 Fiyat ve bulunabilirlik** (2026-12-06, Claude API ile). Ücretsiz; Çin hariç 174 ülke (Çin ICP kayıt numarası ister), yeni ülkelere otomatik açılır.
- [x] **4.8 İnceleme bilgileri** (2026-12-06, Claude API ile). İletişim bilgileri Tarifly'den kopyalandı, giriş gerekmiyor, İngilizce not: internetsiz, hesapsız, veri cihazda, kumar simülasyonu değil.
- [x] **4.9 Sürüm yayınlama şekli** (2026-12-06). Onaylanınca otomatik.
- [ ] **4.10 Ekran görüntülerine son bakış:** 6 görsel yüklü. İstersen 101 görselini yenile (2. ve 3. elde kimse bitirmemiş görünüyor).

## 5. Kodu toparla (Claude, Sude onaylayınca)

- [x] **5.1** (2026-12-06) `dart format .` değişiklik yok, `flutter analyze` temiz, 520 test geçti.
- [x] **5.2** (2026-12-03) 1. ve 2. adımdaki değişiklikler commit edildi.
- [x] **5.3** (2026-12-03) Push edildi, PR #7 (`ux-iyilestirme` → `main`) birleştirildi; PR #5 de onunla birleşmiş sayıldı. Bundan sonraki işler `main` üzerinde.

## 6. Derle ve yükle

- [x] **6.1 IPA derle** (2026-12-06): `flutter build ipa`. Sürüm 1.0.0, build numarası 1 (ilk yükleme için uygun).
- [x] **6.2 Yükle** (2026-12-06, Sude onayıyla `xcrun altool` ile; tek uyarı: Nisan 2027'den sonra Xcode 27 gerekecek). İki yol var:
  - Transporter uygulaması: `build/ios/ipa/Yazboz.ipa` dosyasını sürükle bırak.
  - Ya da Claude, Team API anahtarıyla `xcrun altool` ile yükler.
- [x] **6.3 İşlenmesini bekle** (2026-12-11, API ile bakıldı: işlendi, App Store'a uygun). 10-30 dakika sürer. Apple'dan "ITMS-…" ile başlayan bir uyarı e-postası gelirse Claude'a göster.

## 7. TestFlight ile son kontrol (Sude)

- [x] **7.1** (2026-12-11) App Store Connect > TestFlight'ta build görünsün, kendini iç test kullanıcısı olarak ekle.
- [x] **7.2** (2026-12-11, Sude denedi, sorun yok) iPhone'a TestFlight uygulamasıyla kur; bir oyunu baştan sona oyna. Bu, mağazadaki halinin aynısı.

## 8. İncelemeye gönder (Sude)

- [x] **8.1** (2026-12-11, Claude API ile; şifreleme beyanı Info.plist'ten "yok") Sürüm 1.0 sayfasında "Build" bölümüne 7'deki build'i ekle.
- [ ] **8.2** Eksik alan uyarısı kalmadığını gör, "İncelemeye Gönder"e bas.
- [ ] **8.3** Ret gelirse ret metnini Claude'a göster; düzeltme yapılınca build numarası 2 olur, 6. adımdan devam edilir.

## 9. Yayından sonra (Claude, onayla)

- [ ] **9.1** `main`'e `v1.0.0` etiketi koy ve push et.
- [ ] **9.2** `CLAUDE.md` "Son kararlar"a yayın tarihini ve verilen kararları (ekran yönü vb.) ekle.
