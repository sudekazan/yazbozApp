import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazboz/core/router/app_router.dart';
import 'package:yazboz/domain/models/game_config.dart';
import 'package:yazboz/domain/rules/okey101_rules.dart';

import '../../helpers.dart';
import 'template_entries_test.dart'
    show createGame, four, inSheet, onlyRound, openEntry, press, save, tapOn;

void main() {
  group('101', () {
    testApp('kalan taşlar, açamayan, çift ve ceza kaydedilir', (
      tester,
      db,
    ) async {
      final id = await createGame(
        db,
        GameTemplate.okey101,
        const Okey101RuleSet(),
        four,
      );
      await openEntry(tester, db, id);
      await tapOn(tester, inSheet('Mehmet'));
      await tapOn(tester, inSheet('Okeyle ×2'));
      expect(find.text('Bitirdi'), findsOneWidget);

      // Odak ilk yazılabilir alanda (Ayşe); Zeynep açamadı, Can çiftten açtı.
      await press(tester, '38');
      await tapOn(tester, find.widgetWithText(FilterChip, 'Açamadı').at(1));
      await tapOn(
        tester,
        find.widgetWithText(FilterChip, 'Çiftten açtı').at(2),
      );
      await press(tester, 'v10');

      await tapOn(tester, find.text('Ceza Ekle'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Zeynep'),
        ),
      );
      await tester.tap(find.text('İşler taş atma'));
      await tester.pump();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(TextButton, 'Ceza Ekle'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Zeynep · İşler taş atma +101'), findsOneWidget);

      await save(tester);
      final round = await onlyRound(db, id);
      final input = round.round.input as Okey101RoundInput;
      expect(input.finisherSeat, 1);
      expect(input.withOkey, isTrue);
      expect(input.players.map((p) => (p.state, p.remaining)), [
        (Okey101PlayerState.opened, 38),
        (Okey101PlayerState.opened, 0),
        (Okey101PlayerState.notOpened, 0),
        (Okey101PlayerState.openedPairs, 10),
      ]);
      expect(input.penalties.single.seat, 2);
      expect(round.round.result.multiplier, 2);
    });

    testApp('eşlide bitirenin eşi alan yazmaz', (tester, db) async {
      final id = await createGame(
        db,
        GameTemplate.okey101,
        const Okey101RuleSet(),
        four,
        mode: PlayMode.pairs,
      );
      await openEntry(tester, db, id);
      await tapOn(tester, inSheet('Ayşe'));
      expect(find.text('Eşi bitirdi, 0 yazar'), findsOneWidget);
      // Odak Mehmet'te; Zeynep atlanır, ↓ Can'a geçer.
      await press(tester, '5v7');
      await save(tester);
      final input = (await onlyRound(db, id)).round.input as Okey101RoundInput;
      expect(input.players.map((p) => p.remaining), [0, 5, 0, 7]);
    });

    testApp('bölümler adım numarasıyla, isteğe bağlılar (varsa) ile görünür', (
      tester,
      db,
    ) async {
      final id = await createGame(
        db,
        GameTemplate.okey101,
        const Okey101RuleSet(),
        four,
      );
      await openEntry(tester, db, id);
      expect(find.text('1 · Kim bitirdi?'), findsOneWidget);
      expect(
        find.textContaining('2 · Elinde kalan taşların toplamı'),
        findsOneWidget,
      );
      expect(find.textContaining('Cezalar (varsa)'), findsOneWidget);
      // Cezalar kapalı başlar: ceza yok, düğme görünür.
      expect(find.byType(InputChip), findsNothing);
      expect(find.text('Ceza Ekle'), findsOneWidget);

      await tapOn(tester, inSheet('Mehmet'));
      expect(find.textContaining('Nasıl bitirdi? (varsa)'), findsOneWidget);
    });

    testApp('bitiren seçilince ilk alana kayar ve odak oraya geçer', (
      tester,
      db,
    ) async {
      final id = await createGame(
        db,
        GameTemplate.okey101,
        const Okey101RuleSet(),
        four,
      );
      await pumpApp(
        tester,
        db: db,
        location: AppRoutes.game(id),
        size: const Size(320, 568),
        textScale: 1.5,
      );
      await tester.tap(find.text('El Ekle'));
      await tester.pumpAndSettle();
      // Mehmet bitirir; ilk yazılabilir alan Ayşe'nin (odak zaten oradaydı).
      await tapOn(tester, inSheet('Mehmet'));
      await tester.pumpAndSettle();

      final view = tester.getRect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(SingleChildScrollView),
        ),
      );
      final field = tester.getRect(
        find.bySemanticsLabel(RegExp('^Ayşe kalan taş toplamı')),
      );
      expect(view.top <= field.top && field.bottom <= view.bottom, isTrue);
      await press(tester, '7');
      expect(
        find.bySemanticsLabel(RegExp('^Ayşe kalan taş toplamı, 7')),
        findsOneWidget,
      );
    });

    testApp('el puanı yazdıkça satırda görünür', (tester, db) async {
      final id = await createGame(
        db,
        GameTemplate.okey101,
        const Okey101RuleSet(),
        four,
      );
      await openEntry(tester, db, id);
      // Bitiren seçilmeden puan hesaplanamaz; ipucu başlıkta.
      expect(
        find.textContaining('puan, bitiren seçilince görünür'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp('^bu el')), findsNothing);

      await tapOn(tester, inSheet('Mehmet'));
      expect(
        find.textContaining('puan, bitiren seçilince görünür'),
        findsNothing,
      );
      expect(find.bySemanticsLabel('bu el −101'), findsOneWidget);
      await press(tester, '3');
      expect(find.bySemanticsLabel('bu el 3'), findsOneWidget);
      await press(tester, '8');
      expect(find.bySemanticsLabel('bu el 38'), findsOneWidget);
      await tapOn(tester, inSheet('Okeyle ×2'));
      expect(find.bySemanticsLabel('bu el 76'), findsOneWidget);
      expect(find.bySemanticsLabel('bu el −202'), findsOneWidget);
    });

    testApp('tuş takımı sıradaki oyuncuyu adıyla söyler', (tester, db) async {
      final id = await createGame(
        db,
        GameTemplate.okey101,
        const Okey101RuleSet(),
        four,
      );
      await openEntry(tester, db, id);
      expect(find.text('Sıradaki: Mehmet'), findsOneWidget);
      // Bitiren yazmaz; sıra onu atlar.
      await tapOn(tester, inSheet('Mehmet'));
      expect(find.text('Sıradaki: Zeynep'), findsOneWidget);
    });

    testApp('çarpanlar sade adla görünür, toplam çarpan yazılır', (
      tester,
      db,
    ) async {
      final id = await createGame(
        db,
        GameTemplate.okey101,
        const Okey101RuleSet(),
        four,
      );
      await openEntry(tester, db, id);
      await tapOn(tester, inSheet('Mehmet'));
      expect(find.textContaining('· birden çok seçilebilir'), findsOneWidget);
      expect(find.text('Elden ×2'), findsOneWidget);
      expect(find.text('Çiftten ×2'), findsOneWidget);

      await tapOn(tester, inSheet('Okeyle ×2'));
      expect(find.textContaining('toplam ×2'), findsOneWidget);
      await tapOn(tester, inSheet('Elden ×2'));
      // Çarpanlar birbiriyle çarpılır.
      expect(find.textContaining('toplam ×4'), findsOneWidget);
    });
  });
}
