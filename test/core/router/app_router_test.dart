import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazboz/core/router/app_router.dart';
import 'package:yazboz/data/db/app_database.dart';

import '../../helpers.dart';

Future<void> openApp(WidgetTester tester, AppDatabase db, {String? at}) =>
    pumpApp(tester, db: db, location: at ?? AppRoutes.home);

void main() {
  testApp('Ana sayfadan oyun seçimine gidilir, geri tuşu ana sayfaya döner', (
    tester,
    db,
  ) async {
    await openApp(tester, db);
    await tester.tap(find.text('Yeni Oyun Kur'));
    await tester.pumpAndSettle();
    expect(find.text('Oyun Seç'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Yeni Oyun Kur'), findsOneWidget);
  });

  testApp('Ayarlar ikonu ayarlar ekranını açar ve etiketi vardır', (
    tester,
    db,
  ) async {
    await openApp(tester, db);
    final settings = find.byTooltip('Ayarlar');
    expect(settings, findsOneWidget);

    await tester.tap(settings);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Ayarlar'), findsOneWidget);
  });

  // go_router geçişi `material_ui`'daki MaterialApp'e bakarak seçer; uygulama
  // başka bir MaterialApp kullanırsa ekranlar animasyonsuz açılır.
  testApp('Ekranlar standart geçiş animasyonuyla açılır', (tester, db) async {
    await openApp(tester, db);
    await tester.tap(find.byTooltip('Ayarlar'));
    await tester.pumpAndSettle();
    final route = ModalRoute.of(
      tester.element(find.widgetWithText(AppBar, 'Ayarlar')),
    )!;
    expect(route.settings, isA<MaterialPage<void>>());
    expect(route.transitionDuration, greaterThan(Duration.zero));
    // Hazır metinler de material_ui'den gelir; Türkçe kalmalı.
    expect(find.byTooltip('Geri'), findsOneWidget);
  });

  testApp('iPhone\'da sol kenardan kaydırınca önceki ekrana dönülür', (
    tester,
    db,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await openApp(tester, db);
      await tester.tap(find.byTooltip('Ayarlar'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Ayarlar'), findsOneWidget);

      await tester.dragFrom(const Offset(5, 400), const Offset(300, 0));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Ayarlar'), findsNothing);
      expect(find.text('Yeni Oyun Kur'), findsOneWidget);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  final screens = {
    AppRoutes.setup('okey'): 'Okey',
    AppRoutes.game(3): 'Skor Tablosu',
    AppRoutes.gameOver(3): 'Oyun Sonu',
  };
  for (final MapEntry(key: location, value: title) in screens.entries) {
    testApp('$location adresi "$title" ekranını açar', (tester, db) async {
      await openApp(tester, db, at: location);
      expect(find.text(title), findsOneWidget);
    });
  }

  for (final bad in ['/yok', '/game/abc', '/game/0', '/game/-4/result']) {
    testApp('Geçersiz adres ($bad) çökmeden "bulunamadı" ekranı gösterir', (
      tester,
      db,
    ) async {
      await openApp(tester, db, at: bad);
      expect(find.text('Sayfa bulunamadı'), findsOneWidget);

      await tester.tap(find.text('Ana Sayfaya Dön'));
      await tester.pumpAndSettle();
      expect(find.text('Yeni Oyun Kur'), findsOneWidget);
    });
  }
}
