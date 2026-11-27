import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yazboz/core/router/app_router.dart';
import 'package:yazboz/data/db/app_database.dart';
import 'package:yazboz/data/repositories/game_models.dart';
import 'package:yazboz/data/repositories/game_repository.dart';
import 'package:yazboz/domain/models/game_config.dart';
import 'package:yazboz/domain/rules/tavla_rules.dart';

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
    expect(find.textContaining('3 · '), findsOneWidget);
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
}
