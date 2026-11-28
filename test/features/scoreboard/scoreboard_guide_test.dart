import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yazboz/domain/models/game_config.dart';
import 'package:yazboz/features/scoreboard/scoreboard_guide.dart';
import 'package:yazboz/l10n/generated/app_localizations.dart';

void main() {
  test('her şablonda dört adım var, ikinci adım şablona özel', () async {
    final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
    final middles = <String>{};
    for (final template in GameTemplate.values) {
      final steps = howToSteps(l10n, template);
      expect(steps, hasLength(4));
      expect(steps.first, l10n.howToStepAdd);
      expect(steps.last, l10n.howToStepPlayer);
      middles.add(steps[1]);
    }
    expect(middles, hasLength(GameTemplate.values.length));
  });
}
