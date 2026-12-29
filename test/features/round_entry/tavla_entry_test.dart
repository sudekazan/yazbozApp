import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazboz/core/router/app_router.dart';
import 'package:yazboz/data/db/app_database.dart';
import 'package:yazboz/data/repositories/game_models.dart';
import 'package:yazboz/data/repositories/game_repository.dart';
import 'package:yazboz/domain/models/game_config.dart';
import 'package:yazboz/domain/rules/tavla_rules.dart';
import 'package:yazboz/features/round_entry/entry_widgets.dart';

import '../../helpers.dart';

const two = ['Ayşe', 'Mehmet'];

Future<int> tavlaGame(AppDatabase db, TavlaRuleSet rules) =>
    GameRepository(db).createGame(
      config: const GameConfig(template: GameTemplate.tavla, seatCount: 2),
      rules: rules,
      playerNames: two,
    );

Future<void> openEntry(
  WidgetTester tester,
  AppDatabase db,
  int id, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  await pumpApp(
    tester,
    db: db,
    location: AppRoutes.game(id),
    size: size,
    textScale: textScale,
  );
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

Finder inSheet(String text) => find
    .descendant(of: find.byType(BottomSheet), matching: find.text(text))
    .first;

/// [label] yazan seçim düğmesindeki puan metni.
String tileValue(WidgetTester tester, String label) {
  final texts = tester.widgetList<Text>(
    find.descendant(
      of: find.widgetWithText(ChoiceTile, label),
      matching: find.byType(Text),
    ),
  );
  return texts.map((t) => t.data).firstWhere((d) => d != label)!;
}

void main() {
  testApp('bölümler adım numarasıyla başlar', (tester, db) async {
    final id = await tavlaGame(db, const TavlaRuleSet());
    await openEntry(tester, db, id);
    expect(find.text('1 · Kim kazandı?'), findsOneWidget);
    expect(find.textContaining('2 · Nasıl kazandı?'), findsOneWidget);
    expect(find.textContaining('3 · '), findsNothing);
  });

  testApp('küp açıksa üçüncü adım küp olur', (tester, db) async {
    final id = await tavlaGame(db, const TavlaRuleSet(doublingCube: true));
    await openEntry(tester, db, id);
    expect(
      find.text(
        '3 · Katlama küpü kaç oldu? · değiştirmezsen Katlanmadı sayılır',
      ),
      findsOneWidget,
    );
  });

  testApp('küp hiç çevrilmediyse Katlanmadı seçili gelir', (tester, db) async {
    final id = await tavlaGame(db, const TavlaRuleSet(doublingCube: true));
    await openEntry(tester, db, id);
    expect(find.text('x1'), findsNothing);
    expect(tileValue(tester, 'Katlanmadı'), '1 puan');
    expect(
      tester
          .widget<ChoiceTile>(find.widgetWithText(ChoiceTile, 'Katlanmadı'))
          .selected,
      isTrue,
    );
  });

  testApp('Normal önceden seçili; dokunmadan kaydedince Normal sayılır', (
    tester,
    db,
  ) async {
    final id = await tavlaGame(db, const TavlaRuleSet());
    await openEntry(tester, db, id);
    expect(
      find.textContaining('değiştirmezsen Normal sayılır'),
      findsOneWidget,
    );
    await tapOn(tester, inSheet('Mehmet'));
    await tapOn(tester, find.widgetWithText(FilledButton, 'Eli Kaydet'));
    await tester.pumpAndSettle();
    final game = (await GameRepository(db).loadGame(id)) as GameLoaded;
    expect(game.snapshot.rounds.single.round.result.points, [0, 1]);
  });

  testApp('düzenlenen elde varsayılan notu görünmez', (tester, db) async {
    final id = await tavlaGame(db, const TavlaRuleSet());
    final round = await GameRepository(db)
        .addRound(id, const TavlaRoundInput(winnerSeat: 0, win: TavlaWin.mars));
    await pumpApp(tester, db: db, location: AppRoutes.game(id));
    await tester.tap(find.byKey(ValueKey('round-$round')));
    await tester.pumpAndSettle();
    expect(find.text('2 · Nasıl kazandı?'), findsOneWidget);
    expect(find.textContaining('değiştirmezsen'), findsNothing);
  });

  testApp('Normal ve Mars kazananın alacağı puanı kurallardan yazar', (
    tester,
    db,
  ) async {
    final id = await tavlaGame(
      db,
      const TavlaRuleSet(normalPoints: 3, marsPoints: 5),
    );
    await openEntry(tester, db, id);
    expect(tileValue(tester, 'Normal'), '3 puan');
    expect(tileValue(tester, 'Mars'), '5 puan');
  });

  testApp('küp düğmeleri seçilen galibiyetle çarpılmış puanı yazar', (
    tester,
    db,
  ) async {
    final id = await tavlaGame(db, const TavlaRuleSet(doublingCube: true));
    await openEntry(tester, db, id);
    expect(tileValue(tester, 'x4'), '4 puan');
    await tapOn(tester, inSheet('Mars'));
    expect(tileValue(tester, 'x4'), '8 puan');
    expect(tileValue(tester, 'x64'), '128 puan');

    await tapOn(tester, inSheet('x4'));
    expect(tileValue(tester, 'Mars'), '8 puan');
    expect(tileValue(tester, 'Normal'), '4 puan');
  });

  testApp('sığdığında Normal ve Mars yan yana durur', (tester, db) async {
    final id = await tavlaGame(db, const TavlaRuleSet(doublingCube: true));
    // Test fontunda her harf kare çizilir; gerçek fontta 320 dp yeter.
    await openEntry(tester, db, id, size: const Size(600, 900));
    expect(tester.takeException(), isNull);
    expect(
      tester.getTopLeft(find.widgetWithText(ChoiceTile, 'Mars')).dy,
      tester.getTopLeft(find.widgetWithText(ChoiceTile, 'Normal')).dy,
    );
  });

  testApp('SE boyutu ve büyük yazıda düğmeler alt alta dizilir, taşmaz', (
    tester,
    db,
  ) async {
    final id = await tavlaGame(db, const TavlaRuleSet(doublingCube: true));
    await openEntry(tester, db, id, size: const Size(320, 568), textScale: 2);
    await tapOn(tester, inSheet('Mehmet'));
    await tapOn(tester, find.textContaining('Mars\n'));
    await tapOn(tester, find.textContaining('x64'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // Puan adın altına iner, ad kısalmaz.
    expect(find.text('x64\n128 puan'), findsOneWidget);
    expect(
      tester.getTopLeft(find.textContaining('Mars\n')).dy,
      greaterThan(tester.getTopLeft(find.textContaining('Normal\n')).dy),
    );
  });
}
