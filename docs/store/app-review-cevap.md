# App Review cevabı (Guideline 2.1 - Information Needed)

Durum (2026-12-12): Sürüm 1.0 (build 1) 2026-12-11'de "2.1 Information Needed" ile geri döndü. Kodda hata bulunmadı; Apple ekran kaydı ve uygulama hakkında bilgi istiyor. Yeni build gerekmiyor.

Yapılacaklar:
1. [x] Ekran kaydı çekildi (2026-12-12), Google Drive'a "bağlantıya sahip herkes" olarak yüklendi.
2. [x] Notes alanı (Sürüm 1.0 → App Review Information) API ile bu metinle güncellendi, video linki en üstte (2026-12-12).
3. [ ] App Store Connect → Yazboz → App Review sayfasındaki ret mesajına "Cevap metni"ni yapıştır, `[VIDEO_LINK]` yerine Drive linkini koy, gönder.

Video linki repoya yazılmadı (repo herkese açık); link App Store Connect'teki Notes alanında duruyor.

## Ekran kaydı (Sude, iPhone'da)

- iPhone'da en son iOS olsun (Ayarlar → Genel → Yazılım Güncelleme'de güncelleme kalmasın). Apple bunu açıkça istiyor.
- TestFlight'taki 1.0.0 (1) build'ini kullan; incelemeye giden build bu.
- Kayıtta kişisel bildirim çıkmasın diye Rahatsız Etme'yi aç.
- Yazboz'u uygulama değiştiriciden tamamen kapat. Kayıt uygulamanın açılışıyla başlamalı.
- Denetim Merkezi'nden Ekran Kaydı'nı başlat, ana ekranda Yazboz ikonuna dokun.
- Akış (1-2 dakika yeter):
  1. Ana sayfa → "Yeni Oyun Kur" → "Okey".
  2. 4 oyuncu adı yaz, kuralları kısaca göster → "Oyunu Başlat".
  3. "El Ekle" → puanları gir → "Eli Kaydet". 2-3 el ekle.
  4. Bir satıra dokunup eli düzelt, "Değişikliği Kaydet".
  5. Üstteki geri al ikonuyla son işlemi geri al.
  6. Sağ üst menü → "Oyunu Bitir" → sonuç ekranı.
  7. "Tabloyu Paylaş" → paylaşım sayfasını göster, kapat.
  8. "Rövanş Yap" ile yeni oyunun başladığını göster, ana sayfaya dön; "Biten Oyunlar" bölümünü göster.
  9. Ayarlar (dişli ikon) → tema ve diğer ayarları göster.
- Kaydı durdur; video Fotoğraflar'a düşer.

## Cevap metni (App Review sayfasına yapıştır)

```text
Hello,

Thank you for reviewing Yazboz. The requested information is below. It has also been added to the Notes field of the App Review Information section.

1. Screen recording
[VIDEO_LINK]
The video was recorded on a physical iPhone running the latest iOS, using the submitted build 1.0 (1). It starts with launching the app and shows the typical flow: setting up a game, entering players, adding and editing rounds, undo, finishing the game, sharing the score table, starting a rematch and the settings screen. The app has no account registration or login, no user-generated content shared with other users, and no paid content.

2. Purpose and target audience
"Yazboz" is the Turkish word for a paper score sheet. The app is a digital score sheet for card and board games commonly played in Turkey: Okey, 101, Batak, Pisti and Tavla (backgammon), plus a free mode for any other game. It is for people who play these games with family and friends and usually keep score with pen and paper. Players enter each round in a few taps; the app applies the scoring rules of the chosen game (penalties, multipliers, bids), keeps the running totals, shows who deals next and declares the winner. The app does not play or simulate the games, and it involves no betting, real money or prizes.

3. Setup and main features
No login, credentials or sample files are needed. The interface is in Turkish; button names are given in quotes with their meaning.
- On the home screen, tap "Yeni Oyun Kur" (Set Up New Game).
- Choose a game, for example "Okey". The rules can be adjusted on the setup screen.
- Enter the player names and tap "Oyunu Başlat" (Start Game).
- On the score table, tap "El Ekle" (Add Round), enter the points and tap "Eli Kaydet" (Save Round). Totals are calculated automatically.
- Tap a row to edit a round, tap a player's name to replace the player. The undo icon in the top bar reverts the last action.
- The menu in the top right has "Oyunu Bitir" (Finish Game). The result screen offers "Tabloyu Paylaş" (Share Table, the standard iOS share sheet) and "Rövanş Yap" (Rematch).
- Finished games are listed under "Biten Oyunlar" (Finished Games) on the home screen. The gear icon opens Settings (theme, keep screen on, haptics).

4. External services
None. The app works fully offline and makes no network requests. There are no accounts, analytics, ads or third-party services. All games are stored only on the device. Sharing the score table uses the standard iOS share sheet, and the user chooses where it goes.

5. Regional differences
The app works the same in all regions. There are no region-specific features or content. The interface is in Turkish.

6. Regulated industry or third-party material
Not applicable. The app is a score keeper, not in a regulated industry, and contains no protected third-party material. Okey, 101, Batak, Pisti and Tavla are traditional games.

7. In-App Purchase
None. The app is free, with no in-app purchases, subscriptions or ads.
```
