import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_typography.dart';
import '../../l10n/generated/app_localizations.dart';
import '../common/score_format.dart';
import '../common/template_labels.dart';
import 'scoreboard_logic.dart';

/// Tablonun altındaki bilgi: "4/9 el · 5 el kaldı", "2 el · Hedef 100".
String scoreboardProgress(AppLocalizations l10n, ScoreboardView view) {
  final played = view.roundsPlayed;
  final roundsLeft = view.roundsLeft;
  final target = view.target;
  if (view.isReadOnly) {
    return l10n.scoreboardInfo(
      l10n.scoreboardFinished,
      l10n.homeRoundCount(played),
    );
  }
  if (roundsLeft != null) {
    return l10n.scoreboardInfo(
      l10n.homeRoundsOfTotal(played, played + roundsLeft),
      l10n.scoreboardRoundsLeft(roundsLeft),
    );
  }
  if (target != null) {
    return l10n.scoreboardInfo(
      l10n.homeRoundCount(played),
      l10n.scoreboardTarget(target),
    );
  }
  return l10n.homeRoundCount(played);
}

/// Üstte sabit duran başlık: isimler, büyük toplamlar, lider ve dağıtıcı;
/// altında kazanma yönü ve el/hedef bilgisi.
class ScoreHeader extends StatelessWidget {
  const ScoreHeader({required this.view, this.onColumnTap, super.key});

  final ScoreboardView view;

  /// Sütuna dokunulunca (ya da uzun basılınca); salt okunur tabloda `null`.
  final ValueChanged<ScoreColumn>? onColumnTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.xxs,
          AppSpacing.screen,
          AppSpacing.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(width: AppSizes.roundNumberColumn),
                for (final column in view.columns)
                  Expanded(
                    child: _ColumnHeader(
                      column: column,
                      onTap: onColumnTap == null
                          ? null
                          : () => onColumnTap!(column),
                    ),
                  ),
              ],
            ),
            if (view.teamTotals.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  const SizedBox(width: AppSizes.roundNumberColumn),
                  for (final team in view.teamTotals)
                    Expanded(child: _TeamTotal(team)),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.xs),
            _GameInfo(view),
          ],
        ),
      ),
    );
  }
}

/// "↓ En az puan kazanır          4/9 el · 5 el kaldı". Dar ekranda ve büyük
/// yazıda iki satıra iner.
class _GameInfo extends StatelessWidget {
  const _GameInfo(this.view);

  final ScoreboardView view;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final direction = view.highestWins
        ? l10n.scoreboardHighestWins
        : l10n.scoreboardLowestWins;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xxs,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: Icon(
                view.highestWins ? Icons.arrow_upward : Icons.arrow_downward,
                size: AppSizes.iconSmall,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: AppSpacing.xxs),
            Flexible(
              child: Text(
                direction,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        Text(
          scoreboardProgress(l10n, view),
          style: theme.textTheme.titleSmall?.copyWith(
            fontFeatures: AppTypography.tabularFigures,
          ),
        ),
      ],
    );
  }
}

class _ColumnHeader extends StatelessWidget {
  const _ColumnHeader({required this.column, required this.onTap});

  final ScoreColumn column;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final score = theme.extension<ScoreTextTheme>()!;

    final label = [
      l10n.columnSemantics(
        columnName(l10n, column.names),
        formatPoints(column.total),
      ),
      if (column.isLeader) l10n.leaderSemantics,
      if (column.dealerSeat != null)
        l10n.dealerSemantics(
          column.names[column.seats.indexOf(column.dealerSeat!)],
        ),
    ].join(', ');

    return Semantics(
      button: onTap != null,
      label: label,
      // Alt öğeler dışlandığı için dokunma eylemi burada da verilir.
      onTap: onTap,
      onTapHint: onTap == null ? null : l10n.playerOptionsHint,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: column.isLeader
              ? BorderSide(
                  color: scheme.onSurface,
                  width: AppSizes.leaderOutline,
                )
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          onLongPress: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizes.minTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xxs,
                vertical: AppSpacing.xs,
              ),
              child: Column(
                children: [
                  // Tek oyunculu sütunda ikonlar ismin üstündeki satırda durur;
                  // yoksa dar sütunda isim "Oy…" diye kısalır.
                  if (column.seats.length == 1)
                    _Badges(
                      isLeader: column.isLeader,
                      isDealer: column.dealerSeat != null,
                    ),
                  for (var i = 0; i < column.seats.length; i++)
                    _NameLine(
                      name: column.names[i],
                      isLeader:
                          column.seats.length > 1 && column.isLeader && i == 0,
                      isDealer:
                          column.seats.length > 1 &&
                          column.dealerSeat == column.seats[i],
                    ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      formatPoints(column.total),
                      maxLines: 1,
                      style: score.total,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Lider kupası ve dağıtıcı kartı için sabit yükseklikte satır; ikon yoksa da
/// yer tutar, böylece sütunlar hizalı kalır.
class _Badges extends StatelessWidget {
  const _Badges({required this.isLeader, required this.isDealer});

  final bool isLeader;
  final bool isDealer;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface;
    return SizedBox(
      height: AppSizes.iconSmall,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (isLeader)
            Icon(
              Icons.emoji_events_outlined,
              size: AppSizes.iconSmall,
              color: color,
            ),
          if (isLeader && isDealer) const SizedBox(width: AppSpacing.xs),
          if (isDealer)
            Icon(Icons.style_outlined, size: AppSizes.iconSmall, color: color),
        ],
      ),
    );
  }
}

/// İsim satırı: lider tacı, isim (sığmazsa kısalır), dağıtıcı kartı.
class _NameLine extends StatelessWidget {
  const _NameLine({
    required this.name,
    required this.isLeader,
    required this.isDealer,
  });

  final String name;
  final bool isLeader;
  final bool isDealer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurface;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLeader) ...[
          Icon(
            Icons.emoji_events_outlined,
            size: AppSizes.iconSmall,
            color: color,
          ),
          const SizedBox(width: AppSpacing.xxs),
        ],
        Flexible(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall,
          ),
        ),
        if (isDealer) ...[
          const SizedBox(width: AppSpacing.xxs),
          Icon(Icons.style_outlined, size: AppSizes.iconSmall, color: color),
        ],
      ],
    );
  }
}

/// Eşli 101'de takım toplamı; sütunların altında ince bir satır.
class _TeamTotal extends StatelessWidget {
  const _TeamTotal(this.team);

  final TeamTotal team;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final names = columnName(l10n, team.names);
    final total = formatPoints(team.total);
    return Semantics(
      label: [
        l10n.teamTotalSemantics(names, total),
        if (team.isLeader) l10n.leaderSemantics,
      ].join(', '),
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (team.isLeader) ...[
            Icon(
              Icons.emoji_events_outlined,
              size: AppSizes.iconSmall,
              color: scheme.onSurface,
            ),
            const SizedBox(width: AppSpacing.xxs),
          ],
          Flexible(
            child: Text(
              names,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            total,
            style: theme.textTheme.titleSmall?.copyWith(
              fontFeatures: AppTypography.tabularFigures,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bir elin satırı: el numarası, varsa çarpan rozeti ve puanlar.
class RoundTile extends StatelessWidget {
  const RoundTile({required this.row, this.onTap, this.onDelete, super.key});

  final RoundScoreRow row;
  final VoidCallback? onTap;

  /// Uzun basınca; salt okunur tabloda `null`.
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final score = theme.extension<ScoreTextTheme>()!;

    final scores = [
      for (var unit = 0; unit < row.points.length; unit++)
        l10n.nameAndPoints(
          columnName(l10n, row.names[unit]),
          formatPoints(row.points[unit]),
        ),
    ].join(', ');
    final label = row.multiplier > 1
        ? l10n.roundMultiplierSemantics(row.number, row.multiplier, scores)
        : l10n.roundSemantics(row.number, scores);

    return Semantics(
      label: label,
      onTap: onTap,
      onTapHint: onTap == null ? null : l10n.editRoundHint,
      excludeSemantics: true,
      customSemanticsActions: {
        CustomSemanticsAction(label: l10n.deleteRoundButton): ?onDelete,
      },
      child: InkWell(
        onTap: onTap,
        onLongPress: onDelete,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizes.scoreRowMinHeight,
            ),
            child: Row(
              children: [
                SizedBox(
                  width: AppSizes.roundNumberColumn,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${row.number}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontFeatures: AppTypography.tabularFigures,
                          ),
                        ),
                        if (row.multiplier > 1)
                          _MultiplierBadge(row.multiplier),
                      ],
                    ),
                  ),
                ),
                for (final points in row.points)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xxs,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          formatPoints(points),
                          maxLines: 1,
                          style: score.cell,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MultiplierBadge extends StatelessWidget {
  const _MultiplierBadge(this.multiplier);

  final int multiplier;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
        child: Text(
          AppLocalizations.of(context).multiplierBadge(multiplier),
          style: theme.textTheme.labelSmall?.copyWith(
            fontFeatures: AppTypography.tabularFigures,
          ),
        ),
      ),
    );
  }
}

/// "5. elden itibaren: Ayşe → Mehmet" notu.
class SeatChangeNote extends StatelessWidget {
  const SeatChangeNote({required this.row, super.key});

  final SeatChangeRow row;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final change = row.change;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppSizes.seatNoteMinHeight,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xxs,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            children: [
              ExcludeSemantics(
                child: Icon(
                  Icons.swap_horiz,
                  size: AppSizes.iconSmall,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  AppLocalizations.of(context)
                      .seatChangeNote(change.fromRound, change.from, change.to),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
