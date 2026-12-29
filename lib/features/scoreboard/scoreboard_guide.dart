import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/models/game_config.dart';
import '../../l10n/generated/app_localizations.dart';

/// "Nasıl yazılır?" kartının adımları; orta adım şablona göre değişir.
List<String> howToSteps(AppLocalizations l10n, GameTemplate template) => [
  l10n.howToStepAdd,
  switch (template) {
    GameTemplate.free => l10n.howToStepFree,
    GameTemplate.okey => l10n.howToStepOkey,
    GameTemplate.okey101 => l10n.howToStepOkey101,
    GameTemplate.tavla => l10n.howToStepTavla,
    GameTemplate.pisti => l10n.howToStepPisti,
    GameTemplate.batak => l10n.howToStepBatak,
  },
  l10n.howToStepSave,
  l10n.howToStepPlayer,
];

/// Hiç el yokken tablonun yerinde duran kısa rehber.
class HowToCard extends StatelessWidget {
  const HowToCard({required this.template, super.key});

  final GameTemplate template;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final steps = howToSteps(l10n, template);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(l10n.howToTitle, style: theme.textTheme.titleMedium),
            ),
            for (var i = 0; i < steps.length; i++)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Semantics(
                  container: true,
                  label: l10n.howToStepSemantics(i + 1, steps[i]),
                  excludeSemantics: true,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: AppSpacing.lg,
                        child: Text(
                          '${i + 1}',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: scheme.primary,
                            fontFeatures: AppTypography.tabularFigures,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          steps[i],
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
