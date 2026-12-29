import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/models/round.dart';
import '../../domain/rules/tavla_rules.dart';
import '../../l10n/generated/app_localizations.dart';
import '../common/score_format.dart';
import 'entry_widgets.dart';
import 'round_form.dart';

/// Tavla: kazanan, Normal ya da Mars, katlama küpü açıksa küp değeri.
class TavlaEntry extends RoundForm {
  const TavlaEntry({required super.game, super.editing, super.key});

  @override
  RoundFormState<TavlaEntry> createState() => _TavlaEntryState();
}

class _TavlaEntryState extends RoundFormState<TavlaEntry> {
  late final _rules = game.rules as TavlaRuleSet;
  late int? _winner = editingInput<TavlaRoundInput>()?.winnerSeat;
  late TavlaWin _win = editingInput<TavlaRoundInput>()?.win ?? TavlaWin.normal;
  late int _cube = editingInput<TavlaRoundInput>()?.cube ?? 1;

  @override
  List<String> formErrors(AppLocalizations l10n) => [
    if (_winner == null) l10n.errorWinnerRequired,
  ];

  @override
  RoundInput buildInput() => TavlaRoundInput(
    winnerSeat: _winner ?? 0,
    win: _win,
    cube: _rules.doublingCube ? _cube : 1,
  );

  /// Bu seçimle kazananın alacağı puan ("4 puan"); küp kapalıyken çarpan 1.
  String _points(AppLocalizations l10n, TavlaWin win, int cube) {
    final base = switch (win) {
      TavlaWin.normal => _rules.normalPoints,
      TavlaWin.mars => _rules.marsPoints,
    };
    final multiplier = _rules.doublingCube ? cube : 1;
    return l10n.pointsCount(formatPoints(base * multiplier));
  }

  @override
  Widget buildBody(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EntrySection(
          step: 1,
          label: l10n.whoWonLabel,
          child: ChoiceGrid(
            columns: 2,
            children: [
              for (var seat = 0; seat < seatNames.length; seat++)
                ChoiceTile(
                  label: seatNames[seat],
                  selected: _winner == seat,
                  onTap: () => change(() => _winner = seat),
                ),
            ],
          ),
        ),
        EntrySection(
          step: 2,
          label: l10n.howWonLabel,
          // Normal önceden seçili gelir; dokunmadan kaydedilebileceği yazar.
          hint: widget.editing != null
              ? null
              : l10n.tavlaDefaultChoiceHint(l10n.tavlaNormal),
          child: _PointsChoiceGrid(
            choices: [
              _PointsChoice(
                label: l10n.tavlaNormal,
                points: _points(l10n, TavlaWin.normal, _cube),
                selected: _win == TavlaWin.normal,
                onTap: () => change(() => _win = TavlaWin.normal),
              ),
              _PointsChoice(
                label: l10n.tavlaMars,
                points: _points(l10n, TavlaWin.mars, _cube),
                selected: _win == TavlaWin.mars,
                onTap: () => change(() => _win = TavlaWin.mars),
              ),
            ],
          ),
        ),
        if (_rules.doublingCube)
          EntrySection(
            step: 3,
            label: l10n.tavlaCubeLabel,
            hint: widget.editing != null
                ? null
                : l10n.tavlaDefaultChoiceHint(l10n.tavlaCubeNotDoubled),
            child: _PointsChoiceGrid(
              choices: [
                for (final value in TavlaRuleSet.cubeValues)
                  _PointsChoice(
                    label: value == 1
                        ? l10n.tavlaCubeNotDoubled
                        : l10n.multiplierBadge(value),
                    points: _points(l10n, _win, value),
                    selected: _cube == value,
                    onTap: () => change(() => _cube = value),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Puanı yanında yazan seçenek.
class _PointsChoice {
  const _PointsChoice({
    required this.label,
    required this.points,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String points;
  final bool selected;
  final VoidCallback onTap;
}

/// Yanında puan yazan düğmeler. Ad ve puan iki sütuna sığmıyorsa (dar ekran,
/// büyük yazı) düğmeler alt alta dizilir; tek sütuna da sığmıyorsa puan adın
/// altına iner. Böylece ne ad kısalır ne de satır taşar.
class _PointsChoiceGrid extends StatelessWidget {
  const _PointsChoiceGrid({required this.choices});

  final List<_PointsChoice> choices;

  /// [ChoiceTile] içindeki yatay boşluklar ve tik ikonu.
  static const double _tileChrome =
      AppSpacing.sm * 2 + AppSizes.iconSmall + AppSpacing.xxs + AppSpacing.xs;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(fontWeight: AppTypography.semibold);
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    double widthOf(String text) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textScaler: scaler,
        textDirection: direction,
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    final need = choices
        .map((c) => widthOf(c.label) + widthOf(c.points) + _tileChrome)
        .reduce(math.max);
    return LayoutBuilder(
      builder: (context, constraints) {
        final twoColumns = need * 2 + AppSpacing.xs <= constraints.maxWidth;
        final inline = need <= constraints.maxWidth;
        return ChoiceGrid(
          columns: twoColumns ? 2 : 1,
          children: [
            for (final choice in choices)
              ChoiceTile(
                label: inline
                    ? choice.label
                    : '${choice.label}\n${choice.points}',
                value: inline ? choice.points : null,
                selected: choice.selected,
                onTap: choice.onTap,
              ),
          ],
        );
      },
    );
  }
}
