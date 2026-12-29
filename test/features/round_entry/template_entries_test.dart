import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazboz/core/router/app_router.dart';
import 'package:yazboz/data/db/app_database.dart';
import 'package:yazboz/data/repositories/game_models.dart';
import 'package:yazboz/data/repositories/game_repository.dart';
import 'package:yazboz/domain/models/game_config.dart';
import 'package:yazboz/domain/models/rule_set.dart';
import 'package:yazboz/domain/rules/batak_rules.dart';
import 'package:yazboz/domain/rules/okey101_rules.dart';
import 'package:yazboz/domain/rules/okey_rules.dart';
import 'package:yazboz/domain/rules/pisti_rules.dart';
import 'package:yazboz/domain/rules/tavla_rules.dart';
import 'package:yazboz/features/round_entry/entry_widgets.dart';

import '../../helpers.dart';

const four = ['Ayşe', 'Mehmet', 'Zeynep', 'Can'];
const two = ['Ayşe', 'Mehmet'];

Future<int> createGame(
  AppDatabase db,
  GameTemplate template,
  RuleSet rules,
  List<String> names, {
  PlayMode mode = PlayMode.individual,
}) => GameRepository(db).createGame(
  config: GameConfig(
    template: template,
    seatCount: names.length,
    playMode: mode,
  ),
  rules: rules,
  playerNames: names,
);

Future<StoredRound> onlyRound(AppDatabase db, int id) async =>
    ((await GameRepository(
      db,
    ).loadGame(id)) as GameLoaded).snapshot.rounds.single;

Future<void> openEntry(WidgetTester tester, AppDatabase db, int id) async {
  await pumpApp(tester, db: db, location: AppRoutes.game(id));
  await tester.tap(find.text('El Ekle'));
  await tester.pumpAndSettle();
}

/// Sayfa içinde görünür yapıp dokunur.
Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pump();
}

/// Sayfadaki [text] yazılı [index]. öğe (aynı isim birden çok bölümde var).
Finder inSheet(String text, [int index = 0]) => find
    .descendant(of: find.byType(BottomSheet), matching: find.text(text))
    .at(index);

Future<void> press(WidgetTester tester, String keys) async {
  for (final key in keys.split('')) {
    await tester.tap(
      key == 'v'
          ? find.byTooltip('Sonraki oyuncuya geç')
          : find.descendant(
              of: find.bySemanticsLabel('Sayı tuşları'),
              matching: find.text(key),
            ),
    );
    await tester.pump();
  }
}

Future<void> save(WidgetTester tester) async {
  // Yeni elde "Eli Kaydet", düzenlenen elde "Değişikliği Kaydet".
  final add = find.widgetWithText(FilledButton, 'Eli Kaydet');
  await tester.tap(
    add.evaluate().isNotEmpty
        ? add
        : find.widgetWithText(FilledButton, 'Değişikliği Kaydet'),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('Tavla', () {
    testApp('kazanan seçilmeden kaydedilmez, hata çözüm söyler', (
      tester,
      db,
    ) async {
      final id = await createGame(
        db,
        GameTemplate.tavla,
        const TavlaRuleSet(),
        two,
      );
      await openEntry(tester, db, id);
      await save(tester);
      expect(find.text('Eli kazananı seç.'), findsOneWidget);
    });

    testApp('mars ve küp puanı çarpar', (tester, db) async {
      final id = await createGame(
        db,
        GameTemplate.tavla,
        const TavlaRuleSet(doublingCube: true),
        two,
      );
      await openEntry(tester, db, id);
      await tapOn(tester, inSheet('Mehmet'));
      await tapOn(tester, inSheet('Mars'));
      await tapOn(tester, inSheet('x4'));
      await save(tester);

      final round = await onlyRound(db, id);
      expect(round.round.result.points, [0, 8]);
      expect(round.round.result.multiplier, 4);
    });
  });

  group('Okey', () {
    testApp('bölümler adım sırasıyla, gösterge en altta ve isteğe bağlı', (
      tester,
      db,
    ) async {
      final id = await createGame(
        db,
        GameTemplate.okey,
        const OkeyRuleSet(),
        four,
      );
      await openEntry(tester, db, id);
      final who = find.bySemanticsLabel(RegExp(r'^1\. adım: Kim bitirdi\?'));
      final how = find.bySemanticsLabel(RegExp(r'^2\. adım: Nasıl bitirdi\?'));
      final indicator = find.bySemanticsLabel(
        RegExp(r'österge gösteren, varsa'),
      );
      expect(who, findsOneWidget);
      expect(how, findsOneWidget);
      expect(indicator, findsOneWidget);
      final y = [
        for (final f in [who, how, indicator]) tester.getTopLeft(f).dy,
      ];
      expect(y, orderedEquals([...y]..sort()));
    });

    testApp('bitiş puanının diğerlerinden düştüğü başlıkta yazar', (
      tester,
      db,
    ) async {
      final id = await createGame(
        db,
        GameTemplate.okey,
        const OkeyRuleSet(),
        four,
      );
      await openEntry(tester, db, id);
      expect(
        find.textContaining('Nasıl bitirdi? · diğerlerinden düşer'),
        findsOneWidget,
      );
    });

    testApp('küçük ekran ve büyük yazıda bitiş seçenekleri taşmaz', (
      tester,
      db,
    ) async {
      final id = await createGame(
        db,
        GameTemplate.okey,
        const OkeyRuleSet(),
        four,
      );
      await pumpApp(
        tester,
        db: db,
        location: AppRoutes.game(id),
        size: const Size(320, 568),
        textScale: 2,
      );
      await tester.tap(find.text('El Ekle'));
      await tester.pumpAndSettle();
      for (final label in [
        'Normal',
        'Okey atarak',
        'Çift dizerek',
        'Çift dizip okey atarak',
      ]) {
        await tapOn(tester, inSheet(label));
        await tester.pumpAndSettle();
      }
      await tapOn(tester, inSheet('Kimse bitiremedi'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testApp('eşlide bitiş puanı rakip takımdan düşer', (tester, db) async {
      final id = await createGame(
        db,
        GameTemplate.okey,
        const OkeyRuleSet(),
        four,
        mode: PlayMode.pairs,
      );
      await openEntry(tester, db, id);
      expect(
        find.textContaining('Nasıl bitirdi? · rakip takımdan düşer'),
        findsOneWidget,
      );
      expect(
        find.textContaining('her biri için rakip takımdan −1'),
        findsOneWidget,
      );
    });

    testApp('kimse bitiremedi seçilince bitiş bölümü yumuşakça kapanır', (
      tester,
      db,
    ) async {
      final id = await createGame(
        db,
        GameTemplate.okey,
        const OkeyRuleSet(),
        four,
      );
      await openEntry(tester, db, id);
      final how = find.textContaining('Nasıl bitirdi?');
      final indicator = find.textContaining('Elin başında gösterge');
      await tapOn(tester, inSheet('Mehmet'));
      await tapOn(tester, inSheet('Çift dizerek'));
      final before = tester.getTopLeft(indicator).dy;

      await tapOn(tester, inSheet('Kimse bitiremedi'));
      await tester.pump(const Duration(milliseconds: 100));
      // Kapanırken bölüm hâlâ görünür ve gösterge yolun yarısındadır.
      expect(how, findsOneWidget);
      final midway = tester.getTopLeft(indicator).dy;
      expect(midway, lessThan(before));
      await tester.pumpAndSettle();
      expect(how, findsNothing);
      expect(tester.getTopLeft(indicator).dy, lessThan(midway));

      // Bitiren yeniden seçilince bölüm seçili bitiş türüyle geri gelir.
      await tapOn(tester, inSheet('Mehmet'));
      await tester.pumpAndSettle();
      expect(how, findsOneWidget);
      await save(tester);
      expect((await onlyRound(db, id)).round.result.points, [-4, 0, -4, -4]);
    });

    testApp('azaltılmış harekette bitiş bölümü anında kapanır', (
      tester,
      db,
    ) async {
      final id = await createGame(
        db,
        GameTemplate.okey,
        const OkeyRuleSet(),
        four,
      );
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await openEntry(tester, db, id);
      await tapOn(tester, inSheet('Kimse bitiremedi'));
      await tester.pump();
      expect(find.textContaining('Nasıl bitirdi?'), findsNothing);
    });

    testApp('göstergede birden çok kişi seçilebildiği yazar ve işler', (
      tester,
      db,
    ) async {
      final id = await createGame(
        db,
        GameTemplate.okey,
        const OkeyRuleSet(),
        four,
      );
      await openEntry(tester, db, id);
      expect(
        find.textContaining(
          'Elin başında gösterge gösteren (varsa) · birden çok kişi '
          'seçilebilir, her biri için diğerlerinden −1',
        ),
        findsOneWidget,
      );
      await tapOn(tester, inSheet('Kimse bitiremedi'));
      await tester.pumpAndSettle();
      await tapOn(tester, inSheet('Ayşe', 1));
      await tapOn(tester, inSheet('Can', 1));
      await save(tester);
      expect((await onlyRound(db, id)).round.result.points, [-1, -2, -2, -1]);
    });

    testApp('bitiren, bitiş türü ve gösterge birlikte hesaplanır', (
      tester,
      db,
    ) async {
      final id = await createGame(
        db,
        GameTemplate.okey,
        const OkeyRuleSet(),
        four,
      );
      await openEntry(tester, db, id);
      await tapOn(tester, inSheet('Mehmet'));
      await tapOn(tester, inSheet('Okey atarak'));
      // İkinci "Zeynep" gösterge bölümünde.
      await tapOn(tester, inSheet('Zeynep', 1));
      expect(
        find.bySemanticsLabel('Ayşe −5, Mehmet −1, Zeynep −4, Can −5'),
        findsOneWidget,
      );
      await save(tester);
      expect((await onlyRound(db, id)).round.result.points, [-5, -1, -4, -5]);
    });

    testApp('kimse bitiremediyse sadece gösterge işler', (tester, db) async {
      final id = await createGame(
        db,
        GameTemplate.okey,
        const OkeyRuleSet(),
        four,
      );
      await openEntry(tester, db, id);
      await save(tester);
      expect(find.textContaining('Eli bitireni seç'), findsOneWidget);

      expect(find.textContaining('Nasıl bitirdi?'), findsOneWidget);
      await tapOn(tester, inSheet('Kimse bitiremedi'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Nasıl bitirdi?'), findsNothing);
      await tapOn(tester, inSheet('Ayşe', 1));
      await save(tester);
      expect((await onlyRound(db, id)).round.result.points, [0, -1, -1, -1]);
    });
  });

  group('Pişti', () {
    testApp('sayaçlar ve tek sahipli kartlarla hesaplanır', (tester, db) async {
      final id = await createGame(
        db,
        GameTemplate.pisti,
        const PistiRuleSet(),
        two,
      );
      await openEntry(tester, db, id);
      await tapOn(tester, find.byTooltip('Ayşe: Pişti artır'));
      for (var i = 0; i < 3; i++) {
        await tapOn(tester, find.byTooltip('Ayşe: As artır'));
      }
      await save(tester);
      expect(find.textContaining('Kart çoğunluğunu alanı seç'), findsOneWidget);

      // Kart çoğunluğu: Ayşe, Sinek 2: Mehmet, Karo 10: Ayşe.
      Finder tile(String name, int index) =>
          find.widgetWithText(ChoiceTile, name).at(index);
      await tapOn(tester, tile('Ayşe', 0));
      await save(tester);
      expect(find.text('Sinek 2\'yi alanı seç.'), findsOneWidget);
      await tapOn(tester, tile('Mehmet', 1));
      await tapOn(tester, tile('Ayşe', 2));
      await save(tester);

      final input = (await onlyRound(db, id)).round.input as PistiCountInput;
      // Mehmet'in ası 4'ten kalanla doldu.
      expect(input.counts.map((c) => c.aces), [3, 1]);
      expect((await onlyRound(db, id)).round.result.points, [19, 3]);
    });

    testApp('bölümler adım numaralı soru ve kural puanıyla görünür', (
      tester,
      db,
    ) async {
      final id = await createGame(
        db,
        GameTemplate.pisti,
        const PistiRuleSet(ace: 2, clubTwo: 5),
        two,
      );
      await openEntry(tester, db, id);
      for (final label in [
        '1. adım: Kaç pişti yaptı?, her biri +10',
        '2. adım: Kaç vale piştisi yaptı?, her biri +20',
        '3. adım: Kaç as aldı?, her biri +2 · kalan: 4 as',
        '4. adım: Kaç vale aldı?, her biri +1 · kalan: 4 vale',
        '5. adım: En çok kart kimde?, +3',
        "6. adım: Sinek 2'yi kim aldı?, +5",
        "7. adım: Karo 10'u kim aldı?, +3",
      ]) {
        expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
      }
    });

    testApp('as ve valede kalan ve fazla canlı görünür', (tester, db) async {
      final id = await createGame(
        db,
        GameTemplate.pisti,
        const PistiRuleSet(),
        two,
      );
      await openEntry(tester, db, id);
      expect(
        find.bySemanticsLabel(
          '3. adım: Kaç as aldı?, her biri +1 · kalan: 4 as',
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          '4. adım: Kaç vale aldı?, her biri +1 · kalan: 4 vale',
        ),
        findsOneWidget,
      );

      await tapOn(tester, find.byTooltip('Ayşe: As artır'));
      // Mehmet'in ası 4'ten kalanla doldu.
      expect(
        find.bySemanticsLabel(
          '3. adım: Kaç as aldı?, her biri +1 · kalan: 0 as',
        ),
        findsOneWidget,
      );

      // Fazlası kaydetmeyi beklemeden söylenir.
      await tapOn(tester, find.byTooltip('Mehmet: As artır'));
      expect(
        find.text('Destede 4 as var, şu an toplam 5. Birinin sayısını azalt.'),
        findsOneWidget,
      );
    });

    testApp('bu elin puanı seçimler bitmeden canlı görünür', (
      tester,
      db,
    ) async {
      final id = await createGame(
        db,
        GameTemplate.pisti,
        const PistiRuleSet(),
        two,
      );
      await openEntry(tester, db, id);
      Finder preview(String text) => find.descendant(
        of: find.byType(PointsPreview),
        matching: find.text(text),
      );
      await tapOn(tester, find.byTooltip('Ayşe: Pişti artır'));
      expect(preview('10'), findsOneWidget);
      expect(preview('0'), findsOneWidget);

      // Ayşe 3 as, Mehmet'e kalan 1 as yazılır.
      for (var i = 0; i < 3; i++) {
        await tapOn(tester, find.byTooltip('Ayşe: As artır'));
      }
      expect(preview('13'), findsOneWidget);
      expect(preview('1'), findsOneWidget);

      // As 4'ü geçince puan gösterilmez.
      await tapOn(tester, find.byTooltip('Mehmet: As artır'));
      expect(preview('–'), findsNWidgets(2));
    });

    testApp('SE boyutunda ve büyük yazıda eşli oyunda taşmaz', (
      tester,
      db,
    ) async {
      final id = await createGame(
        db,
        GameTemplate.pisti,
        const PistiRuleSet(),
        four,
        mode: PlayMode.pairs,
      );
      await pumpApp(
        tester,
        db: db,
        location: AppRoutes.game(id),
        size: const Size(375, 667),
        textScale: 2,
      );
      await tester.tap(find.text('El Ekle'));
      await tester.pumpAndSettle();
      // Fazla as uyarısı da sığar.
      for (var i = 0; i < 4; i++) {
        await tapOn(tester, find.byTooltip('Ayşe & Zeynep: As artır'));
      }
      await tapOn(tester, find.byTooltip('Mehmet & Can: As artır'));
      expect(tester.takeException(), isNull);
      await tapOn(tester, find.text('Puanı yaz'));
      expect(tester.takeException(), isNull);
    });

    testApp('doğrudan puan girilebilir', (tester, db) async {
      final id = await createGame(
        db,
        GameTemplate.pisti,
        const PistiRuleSet(),
        two,
      );
      await openEntry(tester, db, id);
      expect(
        find.text('Pişti ve kartları say, puanı uygulama hesaplar.'),
        findsOneWidget,
      );
      await tapOn(tester, find.text('Puanı yaz'));
      expect(find.text('Sıradaki: Mehmet'), findsOneWidget);
      expect(
        find.text('Masada hesaplanan puanı doğrudan yaz.'),
        findsOneWidget,
      );
      await press(tester, '25v7');
      await save(tester);
      expect((await onlyRound(db, id)).round.result.points, [25, 7]);
    });

    testApp('son elin modu yeni elde seçili gelir', (tester, db) async {
      final id = await createGame(
        db,
        GameTemplate.pisti,
        const PistiRuleSet(),
        two,
      );
      await GameRepository(db).addRound(id, const PistiDirectInput([12, 4]));
      await openEntry(tester, db, id);
      expect(find.bySemanticsLabel('Sayı tuşları'), findsOneWidget);
      expect(
        find.text('Masada hesaplanan puanı doğrudan yaz.'),
        findsOneWidget,
      );
    });
  });

  group('Batak', () {
    /// [name] satırına dokunur (odak oraya geçer).
    Future<void> focusRow(WidgetTester tester, String name) =>
        tapOn(tester, find.bySemanticsLabel(RegExp('^$name, aldığı el')));

    /// Alttaki çiplerden [count] seçilir; odak sıradakine geçer.
    Future<void> pick(WidgetTester tester, int count) async {
      // Küçük ekranda çipler kayan içerikte durur.
      await tapOn(tester, find.bySemanticsLabel('$count el'));
      await tester.pumpAndSettle();
    }

    Finder chipsScroll() => find.descendant(
      of: find.byType(SingleChildScrollView),
      matching: find.bySemanticsLabel('0 el'),
    );

    Finder row(String name, String value) =>
        find.bySemanticsLabel(RegExp('^$name, aldığı el: $value'));

    testApp('son oyuncu kalanla dolar, batan ihale eksi yazar', (
      tester,
      db,
    ) async {
      final id = await createGame(
        db,
        GameTemplate.batak,
        const BatakRuleSet(),
        four,
      );
      await openEntry(tester, db, id);
      await save(tester);
      expect(find.text('İhaleyi alanı seç.'), findsOneWidget);

      await tapOn(tester, inSheet('Zeynep'));
      for (var i = 0; i < 3; i++) {
        await tapOn(tester, find.byTooltip('İhaleyi artır'));
      }
      // Odak Ayşe'de başlar; her seçimde sıradakine geçer.
      expect(find.bySemanticsLabel('Ayşe kaç el aldı?'), findsOneWidget);
      expect(find.text('Dağıtılacak: 13 el kaldı'), findsOneWidget);
      await pick(tester, 2);
      expect(find.bySemanticsLabel('Mehmet kaç el aldı?'), findsOneWidget);
      expect(find.text('Dağıtılacak: 11 el kaldı'), findsOneWidget);
      await pick(tester, 3);
      expect(find.text('Dağıtılacak: 8 el kaldı'), findsOneWidget);
      expect(row('Can', 'boş'), findsOneWidget);
      await pick(tester, 7);
      expect(find.text('İhale 8 · battı'), findsOneWidget);
      // Can'a kalan 1 el kendiliğinden yazılır.
      expect(row('Can', '1, kalan eller yazıldı'), findsOneWidget);
      expect(find.text('Dağıtılacak el kalmadı'), findsOneWidget);
      await save(tester);
      expect((await onlyRound(db, id)).round.result.points, [2, 3, -8, 1]);
    });

    testApp('çipler 0\'dan dağıtımdaki el sayısına kadar', (tester, db) async {
      final id = await createGame(
        db,
        GameTemplate.batak,
        const BatakRuleSet(mode: BatakMode.plain),
        ['Ayşe', 'Mehmet', 'Can'],
      );
      await openEntry(tester, db, id);
      expect(find.bySemanticsLabel('0 el'), findsOneWidget);
      expect(find.bySemanticsLabel('17 el'), findsOneWidget);
      expect(find.bySemanticsLabel('18 el'), findsNothing);
      // Yer varsa çipler tuş takımı gibi altta sabit durur.
      expect(chipsScroll(), findsNothing);
    });

    testApp('toplam tutmazsa kaç olması gerektiğini söyler', (
      tester,
      db,
    ) async {
      final id = await createGame(
        db,
        GameTemplate.batak,
        const BatakRuleSet(mode: BatakMode.plain),
        ['Ayşe', 'Mehmet', 'Can'],
      );
      await openEntry(tester, db, id);
      expect(
        find.textContaining('İhaleyi kim aldı?', findRichText: true),
        findsNothing,
      );
      // Tek bölüm olduğundan adım numarası yok.
      expect(find.bySemanticsLabel(RegExp(r'^Kaç el aldı\?')), findsOneWidget);
      await pick(tester, 1);
      // Son oyuncu elle seçilince artık kendiliğinden dolmaz: 1 + 0 + 17.
      await focusRow(tester, 'Can');
      await pick(tester, 17);
      // Kaydetmeden önce sayaç fazlayı söyler.
      expect(find.text('1 el fazla, toplam 17 olmalı'), findsOneWidget);
      await save(tester);
      expect(
        find.text('Toplam el sayısı 17 olmalı, şu an 18.'),
        findsOneWidget,
      );
      // Hata kaydet denendikten sonra canlı güncellenir.
      await focusRow(tester, 'Mehmet');
      await pick(tester, 1);
      expect(row('Can', '17'), findsOneWidget);
      expect(
        find.text('Toplam el sayısı 17 olmalı, şu an 19.'),
        findsOneWidget,
      );
    });

    testApp('ihalelide bölümler numaralı soru, koz en altta ve varsa', (
      tester,
      db,
    ) async {
      final id = await createGame(
        db,
        GameTemplate.batak,
        const BatakRuleSet(),
        four,
      );
      await openEntry(tester, db, id);
      final steps = [
        find.bySemanticsLabel('1. adım: İhaleyi kim aldı?'),
        find.bySemanticsLabel(RegExp(r'^2\. adım: İhale kaç\?')),
        find.bySemanticsLabel(RegExp(r'^3\. adım: Kaç el aldı\?')),
        find.bySemanticsLabel('4. adım: Koz hangisi?, varsa'),
      ];
      for (final step in steps) {
        expect(step, findsOneWidget);
      }
      // Koz puanı etkilemediği için el sayılarının altında.
      expect(
        tester.getTopLeft(steps[3]).dy,
        greaterThan(tester.getTopLeft(steps[2]).dy),
      );
    });

    testApp('eşlide takım başına el girilir', (tester, db) async {
      final id = await createGame(
        db,
        GameTemplate.batak,
        const BatakRuleSet(),
        four,
        mode: PlayMode.pairs,
      );
      await openEntry(tester, db, id);
      await tapOn(tester, inSheet('Mehmet'));
      await pick(tester, 5);
      // Mehmet & Can'a kalan 8 yazılır; ihale 5 tuttu.
      expect(find.text('İhale 5 · tuttu'), findsOneWidget);
      await save(tester);
      expect((await onlyRound(db, id)).round.result.points, [5, 8]);
    });

    testApp('düzenlenen elde son sütun kendiliğinden değişmez', (
      tester,
      db,
    ) async {
      final id = await createGame(
        db,
        GameTemplate.batak,
        const BatakRuleSet(mode: BatakMode.plain),
        ['Ayşe', 'Mehmet', 'Can'],
      );
      final round = await GameRepository(db)
          .addRound(id, const BatakRoundInput(tricks: [5, 6, 6]));
      await pumpApp(tester, db: db, location: AppRoutes.game(id));
      await tester.tap(find.byKey(ValueKey('round-$round')));
      await tester.pumpAndSettle();
      expect(row('Ayşe', '5'), findsOneWidget);
      await pick(tester, 4);
      expect(row('Can', '6'), findsOneWidget);
    });

    testApp('3 kişide 18 çip küçük ekran ve büyük yazıda taşmaz', (
      tester,
      db,
    ) async {
      final id = await createGame(
        db,
        GameTemplate.batak,
        const BatakRuleSet(),
        const ['Uzun İsimli Oyuncu 1', 'Uzun İsimli Oyuncu 2', 'Oyuncu 3'],
      );
      await pumpApp(
        tester,
        db: db,
        location: AppRoutes.game(id),
        size: const Size(320, 568),
        textScale: 2,
      );
      await tester.tap(find.text('El Ekle'));
      await tester.pumpAndSettle();
      // Sabit alan satırlara yer bırakmayacağı için çipler kayan içerikte.
      expect(chipsScroll(), findsOneWidget);
      // Odaktaki satır kaymış olabilir; kimin için seçildiği yazılır.
      expect(find.text('Uzun İsimli Oyuncu 1 kaç el aldı?'), findsOneWidget);
      await pick(tester, 17);
      expect(find.text('Uzun İsimli Oyuncu 2 kaç el aldı?'), findsOneWidget);
      await pick(tester, 0);
      expect(row('Oyuncu 3', '0'), findsOneWidget);
      for (final chip in [0, 17]) {
        final size = tester.getSize(find.bySemanticsLabel('$chip el'));
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }
      expect(tester.takeException(), isNull);
    });
  });

  for (final template in [GameTemplate.okey101, GameTemplate.batak]) {
    testApp('${template.name}: küçük ekran ve büyük yazıda taşma yok', (
      tester,
      db,
    ) async {
      final id = await createGame(
        db,
        template,
        template == GameTemplate.okey101
            ? const Okey101RuleSet()
            : const BatakRuleSet(),
        const [
          'Uzun İsimli Oyuncu 1',
          'Uzun İsimli Oyuncu 2',
          'Uzun İsimli Oyuncu 3',
          'Uzun İsimli Oyuncu 4',
        ],
      );
      await pumpApp(
        tester,
        db: db,
        location: AppRoutes.game(id),
        size: const Size(320, 568),
        textScale: 2,
      );
      await tester.tap(find.text('El Ekle'));
      await tester.pumpAndSettle();
      await tapOn(tester, inSheet('Uzun İsimli Oyuncu 2'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
