import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazboz/core/theme/app_theme.dart';
import 'package:yazboz/features/round_entry/entry_widgets.dart';
import 'package:yazboz/l10n/generated/app_localizations.dart';

Future<void> pumpSection(
  WidgetTester tester, {
  int? step,
  bool optional = false,
  String? hint,
}) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.light(),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: EntrySection(
        label: 'Kim bitirdi?',
        step: step,
        optional: optional,
        hint: hint,
        child: const SizedBox(),
      ),
    ),
  ),
);

String headerText(WidgetTester tester) =>
    tester.widget<RichText>(find.byType(RichText)).text.toPlainText();

void main() {
  group('EntrySection', () {
    testWidgets('varsayılan başlıkta numara ve işaret yok', (tester) async {
      await pumpSection(tester);
      expect(headerText(tester), 'Kim bitirdi?');
      expect(find.bySemanticsLabel('Kim bitirdi?'), findsOneWidget);
    });

    testWidgets('adım numarası başlığın önünde yazar', (tester) async {
      await pumpSection(tester, step: 1);
      expect(headerText(tester), '1 · Kim bitirdi?');
      expect(find.bySemanticsLabel('1. adım: Kim bitirdi?'), findsOneWidget);
    });

    testWidgets('isteğe bağlı bölümde "(varsa)" yazar', (tester) async {
      await pumpSection(tester, step: 3, optional: true, hint: 'x2');
      expect(headerText(tester), '3 · Kim bitirdi? (varsa) · x2');
      expect(
        find.bySemanticsLabel('3. adım: Kim bitirdi?, varsa, x2'),
        findsOneWidget,
      );
    });

    testWidgets('başlık ekran okuyucuda başlık olarak işaretli', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpSection(tester, step: 2);
      expect(
        tester.getSemantics(find.bySemanticsLabel('2. adım: Kim bitirdi?')),
        matchesSemantics(label: '2. adım: Kim bitirdi?', isHeader: true),
      );
      handle.dispose();
    });
  });
}
