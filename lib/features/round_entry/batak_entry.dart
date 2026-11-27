import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/models/round.dart';
import '../../domain/rules/batak_rules.dart';
import '../../l10n/generated/app_localizations.dart';
import '../common/haptics.dart';
import '../common/number_stepper.dart';
import '../common/score_format.dart';
import 'entry_widgets.dart';
import 'number_entry.dart';
import 'number_fields.dart';
import 'round_form.dart';

/// Batak: ihaleliyse ihaleyi alan ve ihale; her oyuncunun (eşlide
/// takımın) aldığı el; en altta isteğe bağlı koz.
///
/// El sayısı alttaki 0…el sayısı çiplerinden tek dokunuşla seçilir, odak
/// sıradakine geçer. Diğerleri yazılınca son sütun kalanla dolar;
/// değiştirilebilir.
class BatakEntry extends RoundForm {
  const BatakEntry({required super.game, super.editing, super.key});

  @override
  RoundFormState<BatakEntry> createState() => _BatakEntryState();
}

class _BatakEntryState extends RoundFormState<BatakEntry> {
  late final _rules = game.rules as BatakRuleSet;
  late final bool _bidding = _rules.mode == BatakMode.bidding;
  late final int _perDeal = BatakGameRules.tricksPerDeal(game.config);
  late final int _units = game.engine.units(game.config).length;
  late final BatakRoundInput? _old = editingInput<BatakRoundInput>();

  late int? _bidder = _old?.bidderSeat;
  late int _bid = _old?.bid ?? _rules.minBid;
  late BatakSuit? _trump = _old?.trump;
  late final NumberFields _fields = NumberFields([
    for (var unit = 0; unit < _units; unit++)
      _old != null && _old.tricks.length == _units
          ? NumberEntry.fromValue(_old.tricks[unit])
          : const NumberEntry(),
  ]);

  /// Son sütun elle seçildiyse artık kendiliğinden dolmaz.
  late bool _lastTouched = _old != null;

  /// Son sütundaki sayı kalanla kendiliğinden yazıldı.
  bool _lastAuto = false;

  int get _last => _units - 1;

  /// Boş alan 0 sayılır.
  List<int> get _tricks => [for (final entry in _fields.entries) entry.value];

  void _pick(int value) => change(() {
    final unit = _fields.focus;
    _fields.entries[unit] = NumberEntry.fromValue(value);
    if (unit == _last) {
      _lastTouched = true;
      _lastAuto = false;
      return;
    }
    _fillLast();
    _fields.focusOn(context, unit + 1);
  });

  /// Son sütun dışındakilerin hepsi yazıldıysa kalanı son sütuna yazar.
  void _fillLast() {
    if (_lastTouched) return;
    final others = _fields.entries.take(_last);
    if (others.any((entry) => entry.isEmpty)) return;
    final taken = others.fold(0, (sum, entry) => sum + entry.value);
    _fields.entries[_last] = NumberEntry.fromValue(
      (_perDeal - taken).clamp(0, _perDeal),
    );
    _lastAuto = true;
  }

  @override
  RoundInput buildInput() => BatakRoundInput(
    bidderSeat: _bidding ? _bidder : null,
    bid: _bidding ? _bid : null,
    trump: _bidding ? _trump : null,
    tricks: _tricks,
  );

  @override
  bool get showsPreview => false;

  String _suitLabel(AppLocalizations l10n, BatakSuit suit) => switch (suit) {
    BatakSuit.clubs => l10n.suitClubs,
    BatakSuit.diamonds => l10n.suitDiamonds,
    BatakSuit.hearts => l10n.suitHearts,
    BatakSuit.spades => l10n.suitSpades,
  };

  @override
  Widget buildKeypad(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final focus = _fields.focus;
    final entry = _fields.entries[focus];
    // Kimin için seçildiğini odaktaki satır gösterir (çerçeve ve imleç);
    // küçük ekranda yer kalsın diye başlık sadece ekran okuyucuya söylenir.
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
          child: _TricksCounter(
            left: _perDeal - _tricks.fold(0, (sum, t) => sum + t),
            total: _perDeal,
          ),
        ),
        Semantics(
          container: true,
          label: l10n.tricksPickerTitle(unitNames[focus]),
          child: _TrickChips(
            max: _perDeal,
            selected: entry.isEmpty ? null : entry.value,
            onPick: _pick,
          ),
        ),
      ],
    );
  }

  @override
  Widget buildBody(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final points = previewPoints;
    final bidderUnit = _bidder == null
        ? null
        : game.engine
              .units(game.config)
              .indexWhere((u) => u.contains(_bidder!));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_bidding) ...[
          EntrySection(
            step: 1,
            label: l10n.bidderLabel,
            child: ChoiceGrid(
              columns: 2,
              children: [
                for (var seat = 0; seat < seatNames.length; seat++)
                  ChoiceTile(
                    label: seatNames[seat],
                    selected: _bidder == seat,
                    onTap: () => change(() => _bidder = seat),
                  ),
              ],
            ),
          ),
          EntrySection(
            step: 2,
            label: l10n.bidLabel,
            hint: l10n.bidRange(_rules.minBid, _perDeal),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: NumberStepper(
                value: _bid,
                min: _rules.minBid,
                max: _perDeal,
                decreaseLabel: l10n.decreaseBid,
                increaseLabel: l10n.increaseBid,
                onChanged: (v) => change(() => _bid = v),
              ),
            ),
          ),
        ],
        EntrySection(
          // Düz Batak'ta tek bölüm var; numara verilmez.
          step: _bidding ? 3 : null,
          label: l10n.tricksLabel,
          hint: l10n.tricksTotalHint(_perDeal),
          child: Column(
            children: [
              for (var unit = 0; unit < _units; unit++)
                _TricksRow(
                  key: _fields.keys[unit],
                  name: unitNames[unit],
                  entry: _fields.entries[unit],
                  focused: _fields.focus == unit,
                  note: [
                    if (_bidding &&
                        unit == bidderUnit &&
                        !_fields.entries[unit].isEmpty)
                      _fields.entries[unit].value >= _bid
                          ? l10n.bidMade(_bid)
                          : l10n.bidFailed(_bid),
                    if (unit == _last && _lastAuto) l10n.tricksAutoFilled,
                  ],
                  points: points == null ? '–' : formatPoints(points[unit]),
                  onTap: () => change(() => _fields.focusOn(context, unit)),
                ),
            ],
          ),
        ),
        // Koz puanı etkilemez; bilgi için en altta.
        if (_bidding)
          EntrySection(
            step: 4,
            label: l10n.trumpLabel,
            optional: true,
            child: ChoiceGrid(
              columns: 4,
              children: [
                for (final suit in BatakSuit.values)
                  ChoiceTile(
                    label: _suitLabel(l10n, suit),
                    selected: _trump == suit,
                    onTap: () =>
                        change(() => _trump = _trump == suit ? null : suit),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Bir oyuncunun (eşlide takımın) satırı: ad, altında ihale durumu gibi
/// notlar, aldığı el ve bu eldeki puanı. Dokununca odak bu satıra geçer.
class _TricksRow extends StatelessWidget {
  const _TricksRow({
    required this.name,
    required this.entry,
    required this.focused,
    required this.note,
    required this.points,
    required this.onTap,
    super.key,
  });

  final String name;
  final NumberEntry entry;
  final bool focused;
  final List<String> note;
  final String points;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      selected: focused,
      label: [
        l10n.tricksRowSemantics(name, numberFieldSemantics(l10n, entry)),
        ...note,
      ].join(', '),
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                      for (final line in note)
                        Text(
                          line,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                NumberFieldBox(entry: entry, focused: focused),
                SizedBox(
                  width: AppSizes.entryPointsWidth,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerEnd,
                    child: Text(
                      points,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontFeatures: AppTypography.tabularFigures,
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

/// Canlı sayaç: "Dağıtılacak: 3 el kaldı". Toplam aşılınca hata renginde
/// ikonla "2 el fazla" der; renge dayanmaz.
class _TricksCounter extends StatelessWidget {
  const _TricksCounter({required this.left, required this.total});

  /// Dağıtımdan henüz yazılmayan el; eksiyse fazla yazılan.
  final int left;
  final int total;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final over = left < 0;
    final color = over ? scheme.error : scheme.onSurfaceVariant;
    final text = over
        ? l10n.tricksOver(-left, total)
        : left == 0
        ? l10n.tricksAllDealt
        : l10n.tricksRemaining(left);
    return Semantics(
      liveRegion: true,
      label: text,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (over) ...[
            Icon(Icons.error_outline, color: color, size: AppSizes.iconSmall),
            const SizedBox(width: AppSpacing.xxs),
          ],
          Flexible(
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: color,
                fontFeatures: AppTypography.tabularFigures,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 0'dan [max]'a sayı çipleri. Sütun sayısı genişliğe göre seçilir (çip
/// 48 dp'den dar olmaz); satırlar dengeli dolar.
class _TrickChips extends StatelessWidget {
  const _TrickChips({
    required this.max,
    required this.selected,
    required this.onPick,
  });

  final int max;
  final int? selected;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = AppSpacing.xxs;
      final count = max + 1;
      final fit =
          ((constraints.maxWidth + gap) / (AppSizes.minTouchTarget + gap))
              .floor()
              .clamp(1, count);
      final rows = (count / fit).ceil();
      final columns = (count / rows).ceil();
      // Tam sayıya yuvarlanır ki kayan nokta artığı son çipi alt satıra
      // atmasın.
      final width = ((constraints.maxWidth - gap * (columns - 1)) / columns)
          .floorToDouble();
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (var value = 0; value <= max; value++)
            SizedBox(
              width: math.max(width, AppSizes.minTouchTarget),
              child: _TrickChip(
                value: value,
                selected: selected == value,
                onTap: () => onPick(value),
              ),
            ),
        ],
      );
    },
  );
}

class _TrickChip extends ConsumerWidget {
  const _TrickChip({
    required this.value,
    required this.selected,
    required this.onTap,
  });

  final int value;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ink = selected ? scheme.onPrimaryContainer : scheme.onSurface;
    void tap() {
      ref.lightHaptic();
      onTap();
    }

    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: AppLocalizations.of(context).tricksChoice(value),
      excludeSemantics: true,
      onTap: tap,
      child: Material(
        color: selected ? scheme.primaryContainer : scheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          side: selected
              ? BorderSide(color: scheme.primary, width: AppSizes.focusOutline)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: tap,
          child: SizedBox(
            height: AppSizes.keypadKeyHeight,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$value',
                  style: theme.extension<ScoreTextTheme>()!.key.copyWith(
                    color: ink,
                    fontFeatures: AppTypography.tabularFigures,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
