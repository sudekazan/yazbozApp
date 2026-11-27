import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yazboz/core/theme/app_dimensions.dart';
import 'package:yazboz/core/theme/app_theme.dart';
import 'package:yazboz/features/round_entry/number_entry.dart';
import 'package:yazboz/features/round_entry/number_fields.dart';
import 'package:yazboz/l10n/generated/app_localizations.dart';

Future<void> pumpBox(
  WidgetTester tester, {
  NumberEntry entry = const NumberEntry(),
  bool focused = true,
  bool enabled = true,
  bool reduceMotion = false,
}) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.light(),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: Scaffold(
          body: Center(
            child: NumberFieldBox(
              entry: entry,
              focused: focused,
              enabled: enabled,
            ),
          ),
        ),
      ),
    ),
  ),
);

double cursorOpacity(WidgetTester tester) => tester
    .widget<Opacity>(
      find.descendant(
        of: find.byType(BlinkingCursor),
        matching: find.byType(Opacity),
      ),
    )
    .opacity;

void main() {
  group('imleç', () {
    testWidgets('odaktaki alanda vurgu renginde görünür', (tester) async {
      await pumpBox(tester, entry: NumberEntry.fromValue(12));
      expect(find.byType(BlinkingCursor), findsOneWidget);
      final box = tester.widget<ColoredBox>(
        find.descendant(
          of: find.byType(BlinkingCursor),
          matching: find.byType(ColoredBox),
        ),
      );
      expect(box.color, AppTheme.light().colorScheme.primary);
    });

    testWidgets('yaklaşık 1 sn döngüyle yanıp söner', (tester) async {
      await pumpBox(tester);
      expect(cursorOpacity(tester), 1);
      await tester.pump(AppDurations.cursorBlink);
      expect(cursorOpacity(tester), 0);
      await tester.pump(AppDurations.cursorBlink);
      expect(cursorOpacity(tester), 1);
    });

    testWidgets('azaltılmış harekette sabit durur', (tester) async {
      await pumpBox(tester, reduceMotion: true);
      for (var i = 0; i < 3; i++) {
        await tester.pump(AppDurations.cursorBlink);
        expect(cursorOpacity(tester), 1);
      }
    });

    testWidgets('odakta olmayan ve pasif alanda görünmez', (tester) async {
      await pumpBox(tester, focused: false);
      expect(find.byType(BlinkingCursor), findsNothing);
      await pumpBox(tester, enabled: false);
      expect(find.byType(BlinkingCursor), findsNothing);
    });
  });

  group('boş alan', () {
    testWidgets('gri 0 yerine soluk ipucu gösterir', (tester) async {
      await pumpBox(tester, focused: false);
      expect(find.text('yaz'), findsOneWidget);
      expect(find.text('0'), findsNothing);
    });

    testWidgets('değeri olan alanda ipucu yok', (tester) async {
      await pumpBox(tester, entry: NumberEntry.fromValue(0));
      expect(find.text('0'), findsOneWidget);
      expect(find.text('yaz'), findsNothing);
    });

    testWidgets('pasif alanda ipucu yerine çizgi görünür', (tester) async {
      await pumpBox(tester, enabled: false);
      expect(find.text('–'), findsOneWidget);
      expect(find.text('yaz'), findsNothing);
    });

    testWidgets('ekran okuyucu boş alana "boş" der', (tester) async {
      await pumpBox(tester);
      final l10n = AppLocalizations.of(
        tester.element(find.byType(NumberFieldBox)),
      );
      expect(numberFieldSemantics(l10n, const NumberEntry()), 'boş');
      expect(
        numberFieldSemantics(l10n, const NumberEntry(negative: true)),
        '−',
      );
      expect(numberFieldSemantics(l10n, NumberEntry.fromValue(-12)), '−12');
    });
  });
}
