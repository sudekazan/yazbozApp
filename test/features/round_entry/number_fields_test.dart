import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazboz/app/providers.dart';
import 'package:yazboz/core/theme/app_dimensions.dart';
import 'package:yazboz/core/theme/app_theme.dart';
import 'package:yazboz/data/repositories/settings_repository.dart';
import 'package:yazboz/features/round_entry/number_entry.dart';
import 'package:yazboz/features/round_entry/number_fields.dart';
import 'package:yazboz/features/round_entry/number_keypad.dart';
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

  group('tuş takımı', () {
    testWidgets('sonraki tuşunda sıradaki oyuncunun adı yazar', (tester) async {
      await pumpKeypad(tester, names: ['Ayşe', 'Mehmet', 'Can']);
      expect(find.text('Sıradaki: Mehmet'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Sonraki oyuncuya geç, Sıradaki: Mehmet'),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Sonraki oyuncuya geç'));
      await tester.pump();
      expect(find.text('Sıradaki: Can'), findsOneWidget);

      // Son alanda tuş pasif ve isim yazmaz.
      await tester.tap(find.byTooltip('Sonraki oyuncuya geç'));
      await tester.pump();
      expect(find.textContaining('Sıradaki'), findsNothing);
      expect(find.bySemanticsLabel('Sonraki oyuncuya geç'), findsOneWidget);
    });

    testWidgets('isim verilmezse sadece ok görünür', (tester) async {
      await pumpKeypad(tester);
      expect(find.textContaining('Sıradaki'), findsNothing);
      expect(find.byTooltip('Sonraki oyuncuya geç'), findsOneWidget);
    });

    testWidgets('SE boyutunda tuşlar 48 dp altına inmez', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpKeypad(tester, names: ['Ayşe', 'Mehmet Ali Yılmaz']);
      final keys = find.descendant(
        of: find.byType(NumberKeypad),
        matching: find.byType(InkWell),
      );
      expect(keys, findsNWidgets(14));
      for (final key in keys.evaluate()) {
        final size = (key.renderObject! as RenderBox).size;
        expect(size.height, greaterThanOrEqualTo(AppSizes.minTouchTarget));
        expect(size.width, greaterThanOrEqualTo(AppSizes.minTouchTarget));
      }
      expect(tester.takeException(), isNull);
    });
  });
}

/// Üç alanlı tuş takımı; odak değişimini kendi tutar.
Future<void> pumpKeypad(WidgetTester tester, {List<String>? names}) =>
    tester.pumpWidget(
      ProviderScope(
        overrides: [
          appSettingsProvider.overrideWithValue(
            const AsyncData(AppSettingsData()),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: _KeypadHarness(names: names),
            ),
          ),
        ),
      ),
    );

class _KeypadHarness extends StatefulWidget {
  const _KeypadHarness({this.names});

  final List<String>? names;

  @override
  State<_KeypadHarness> createState() => _KeypadHarnessState();
}

class _KeypadHarnessState extends State<_KeypadHarness> {
  late final fields = NumberFields([
    for (var i = 0; i < (widget.names?.length ?? 3); i++) const NumberEntry(),
  ]);

  @override
  Widget build(BuildContext context) =>
      fields.keypad(context, change: setState, names: widget.names);
}
