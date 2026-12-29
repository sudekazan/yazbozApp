import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazboz/core/router/app_router.dart';
import 'package:yazboz/domain/rules/batak_rules.dart';
import 'package:yazboz/domain/rules/okey101_rules.dart';
import 'package:yazboz/domain/rules/okey_rules.dart';
import 'package:yazboz/domain/rules/pisti_rules.dart';
import 'package:yazboz/domain/rules/tavla_rules.dart';
import 'package:yazboz/l10n/generated/app_localizations.dart';

import '../../helpers.dart';

void main() {
  testApp('altı şablon isim ve açıklamasıyla iki sütunda listelenir', (
    tester,
    db,
  ) async {
    await pumpApp(tester, db: db, location: AppRoutes.newGame);
    for (final (name, description) in const [
      (
        'Serbest',
        'Kim kazanır, sen seçersin: en yüksek ya da en düşük toplam.',
      ),
      (
        'Okey',
        "20 puanla başlanır; biri 0'a inince en çok puanı kalan kazanır.",
      ),
      ('101 Okey', '9 el sonunda toplamı en düşük olan kazanır.'),
      ('Tavla', '5 sayıya ilk ulaşan kazanır; mars 2 sayı.'),
      ('Pişti', 'Biri 151 puana ulaşınca en çok puanı olan kazanır.'),
      ('Batak', '11 el sonunda en çok puanı olan kazanır.'),
    ]) {
      expect(find.text(name), findsOneWidget);
      expect(find.text(description), findsOneWidget);
    }
    final serbest = tester.getTopLeft(find.text('Serbest'));
    final okey = tester.getTopLeft(find.text('Okey'));
    expect(okey.dy, serbest.dy, reason: 'aynı satırda');
    expect(okey.dx, greaterThan(serbest.dx));
  });

  test('açıklamalardaki sayılar varsayılan kurallarla aynı', () {
    final l10n = lookupAppLocalizations(const Locale('tr'));
    const okey = OkeyRuleSet();
    const okey101 = Okey101RuleSet();
    const tavla = TavlaRuleSet();
    const pisti = PistiRuleSet();
    const batak = BatakRuleSet();
    expect(
      l10n.templateOkeyDescription,
      startsWith('${okey.startingPoints} puanla'),
    );
    expect(l10n.templateOkey101Description, startsWith('${okey101.rounds} el'));
    expect(l10n.templateTavlaDescription, startsWith('${tavla.target} sayıya'));
    expect(
      l10n.templateTavlaDescription,
      endsWith('mars ${tavla.marsPoints} sayı.'),
    );
    expect(l10n.templatePistiDescription, contains('${pisti.target} puana'));
    expect(batak.length, BatakLength.rounds);
    expect(l10n.templateBatakDescription, startsWith('${batak.rounds} el'));
  });

  testApp('şablona dokununca o şablonun kurulumu açılır', (tester, db) async {
    await pumpApp(tester, db: db, location: AppRoutes.newGame);
    await tester.tap(find.text('Pişti'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Pişti'), findsOneWidget);
  });

  testApp('bilinmeyen şablon adresi bulunamadı ekranına düşer', (
    tester,
    db,
  ) async {
    await pumpApp(tester, db: db, location: '/new/poker');
    expect(find.text('Sayfa bulunamadı'), findsOneWidget);
  });

  testApp('küçük ekranda büyük yazıyla taşma olmaz', (tester, db) async {
    await pumpApp(
      tester,
      db: db,
      location: AppRoutes.newGame,
      size: const Size(375, 667),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
  });
}
