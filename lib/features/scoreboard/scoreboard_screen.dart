import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_dimensions.dart';
import '../../data/repositories/game_models.dart';
import '../../data/repositories/game_repository.dart' show UndoKind;
import '../../l10n/generated/app_localizations.dart';
import '../common/bottom_action_bar.dart';
import '../common/game_problem.dart';
import '../common/keep_awake.dart';
import '../common/template_labels.dart';
import '../round_entry/round_entry_sheet.dart';
import 'scoreboard_dialogs.dart';
import 'scoreboard_guide.dart';
import 'scoreboard_logic.dart';
import 'scoreboard_table.dart';

/// Skor tablosu: oyunun ana ekranı.
class ScoreboardScreen extends ConsumerWidget {
  const ScoreboardScreen({required this.gameId, super.key});

  final int gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return switch (ref.watch(gameByIdProvider(gameId))) {
      AsyncData(value: GameLoaded(:final snapshot)) => KeepAwake(
        child: _Scoreboard(snapshot),
      ),
      AsyncData(value: GameNotFound()) => GameProblem(
        title: l10n.scoreboardTitle,
        message: l10n.gameNotFoundMessage,
      ),
      AsyncData(value: GameUnreadable()) || AsyncError() => GameProblem(
        title: l10n.scoreboardTitle,
        message: l10n.gameUnreadableMessage,
      ),
      // 100 ms'den kısa sürdüğü için yükleme göstergesi yok.
      _ => Scaffold(appBar: AppBar()),
    };
  }
}

enum _MenuItem { rules, dealerIndicator, restart, finish }

class _Scoreboard extends ConsumerStatefulWidget {
  const _Scoreboard(this.game);

  final GameSnapshot game;

  @override
  ConsumerState<_Scoreboard> createState() => _ScoreboardState();
}

class _ScoreboardState extends ConsumerState<_Scoreboard> {
  final _scroll = ScrollController();

  /// Yeni el eklenince tablo en alta kaysın diye son görülen el sayısı.
  int? _shownRounds;

  GameSnapshot get _game => widget.game;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final view = buildScoreboard(_game);
    _followNewRounds(view.roundsPlayed);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          gameTitle(l10n, _game.config.template, _game.config.playMode),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (!view.isReadOnly)
            IconButton(
              tooltip: l10n.undoTooltip,
              icon: const Icon(Icons.undo),
              onPressed: _game.canUndo ? _undo : null,
            ),
          _menu(view),
          const SizedBox(width: AppSpacing.xxs),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight:
                    constraints.maxHeight * AppSizes.scoreHeaderMaxHeightFactor,
              ),
              child: SingleChildScrollView(
                child: ScoreHeader(
                  view: view,
                  onColumnTap: view.isReadOnly
                      ? null
                      : (column) => _openPlayer(view, column),
                ),
              ),
            ),
            Expanded(child: _rows(view)),
          ],
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: view.isOver
            ? FilledButton(
                onPressed: () => context.go(AppRoutes.gameOver(_game.id)),
                child: Text(l10n.showResultButton),
              )
            : FilledButton.icon(
                onPressed: _openEntry,
                icon: const Icon(Icons.add),
                label: Text(l10n.addRoundButton),
              ),
      ),
    );
  }

  Widget _rows(ScoreboardView view) {
    if (view.rows.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.screen),
        children: [
          if (!view.isReadOnly) HowToCard(template: _game.config.template),
        ],
      );
    }
    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        0,
        AppSpacing.screen,
        AppSpacing.lg,
      ),
      itemCount: view.rows.length,
      itemBuilder: (context, index) => switch (view.rows[index]) {
        final RoundScoreRow row => RoundTile(
          key: ValueKey('round-${row.roundId}'),
          row: row,
          onTap: view.isReadOnly
              ? null
              : () => _openEntry(roundId: row.roundId),
          onDelete: view.isReadOnly ? null : () => _deleteRound(row.roundId),
        ),
        final SeatChangeRow row => SeatChangeNote(row: row),
      },
    );
  }

  Widget _menu(ScoreboardView view) {
    final l10n = AppLocalizations.of(context);
    final editable = !view.isReadOnly;
    return PopupMenuButton<_MenuItem>(
      tooltip: l10n.gameMenuTooltip,
      icon: const Icon(Icons.more_vert),
      onSelected: (item) => switch (item) {
        _MenuItem.rules => showRulesSheet(
          context,
          template: _game.config.template,
          rules: _game.rules,
        ),
        _MenuItem.dealerIndicator =>
          ref
              .read(gameRepositoryProvider)
              .setDealerIndicator(_game.id, enabled: !_game.dealerIndicator),
        _MenuItem.restart => _restart(),
        _MenuItem.finish => _finish(),
      },
      itemBuilder: (context) => [
        PopupMenuItem(value: _MenuItem.rules, child: Text(l10n.menuShowRules)),
        if (editable && view.showsDealer)
          CheckedPopupMenuItem(
            value: _MenuItem.dealerIndicator,
            checked: _game.dealerIndicator,
            child: Text(l10n.menuDealerIndicator),
          ),
        if (editable && view.roundsPlayed > 0)
          PopupMenuItem(
            value: _MenuItem.restart,
            child: Text(l10n.menuRestart),
          ),
        if (editable && !view.isOver && view.roundsPlayed > 0)
          PopupMenuItem(
            value: _MenuItem.finish,
            child: Text(l10n.menuFinishGame),
          ),
      ],
    );
  }

  /// Yeni el eklenince listeyi en alta kaydırır; açılışta da son eller
  /// görünsün diye en alttan başlar.
  void _followNewRounds(int rounds) {
    final previous = _shownRounds;
    _shownRounds = rounds;
    if (previous != null && rounds <= previous) return;
    final animate = previous != null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final end = _scroll.position.maxScrollExtent;
      final duration = AppDurations.resolve(context, AppDurations.long);
      if (animate && duration > Duration.zero) {
        _scroll.animateTo(end, duration: duration, curve: Curves.easeOut);
      } else {
        _scroll.jumpTo(end);
      }
    });
  }

  // --------------------------------------------------------------- eylemler

  /// El girişini açar; [roundId] verilirse o eli düzenler. Kayıt oyunu
  /// bitirdiyse sonuç ekranına geçer.
  Future<void> _openEntry({int? roundId}) async {
    final repo = ref.read(gameRepositoryProvider);
    final wasOver = _game.status.isFinished;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final result = await showRoundEntrySheet(
      context,
      game: _game,
      editing: roundId == null
          ? null
          : _game.rounds.firstWhere((r) => r.id == roundId),
    );
    if (!mounted) return;
    switch (result) {
      case RoundEntryResult.closed:
        return;
      case RoundEntryResult.deleteRequested:
        if (roundId != null) await _deleteRound(roundId);
        return;
      case RoundEntryResult.saved:
        break;
    }
    if (wasOver) return;
    final load = await repo.loadGame(_game.id);
    if (!mounted) return;
    if (load is GameLoaded && load.snapshot.status.isFinished) {
      context.go(AppRoutes.gameOver(_game.id));
      return;
    }
    if (roundId == null) await _showEditTipOnce();
  }

  /// İlk el kaydedilince "Düzeltmek için satıra dokun" ipucu bir kez görünür;
  /// gösterildiği ayarlarda saklanır.
  Future<void> _showEditTipOnce() async {
    final repo = ref.read(settingsRepositoryProvider);
    final settings = await repo.load();
    if (settings.editHintShown || !mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).editRoundTip),
          persist: false,
        ),
      );
    await repo.save(settings.copyWith(editHintShown: true));
  }

  /// Son işlemi geri alır ve neyin geri alındığını söyler; düzenlenen el
  /// ekranın dışında kalsa da kullanıcı ne olduğunu bilsin.
  Future<void> _undo() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final rounds = _game.rounds;
    messenger.hideCurrentSnackBar();
    final undone = await ref.read(gameRepositoryProvider).undoLast(_game.id);
    if (undone == null || !mounted) return;
    final index = rounds.indexWhere((r) => r.id == undone.roundId);
    final number = index + 1;
    final message = switch (undone.kind) {
      UndoKind.roundAdded when index >= 0 => l10n.undoRoundAdded(number),
      UndoKind.roundEdited when index >= 0 => l10n.undoRoundEdited(number),
      UndoKind.roundDeleted => l10n.undoRoundDeleted,
      UndoKind.seatingChanged => l10n.undoSeatingChanged,
      UndoKind.dealerChanged => l10n.undoDealerChanged,
      _ => l10n.undoGeneric,
    };
    messenger.showSnackBar(SnackBar(content: Text(message), persist: false));
  }

  Future<void> _deleteRound(int roundId) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(gameRepositoryProvider);
    final number = _game.rounds.indexWhere((r) => r.id == roundId) + 1;
    final confirmed = await confirmAction(
      context,
      title: l10n.deleteRoundTitle(number),
      message: l10n.deleteRoundMessage,
      confirmLabel: l10n.deleteRoundButton,
    );
    if (!confirmed) return;
    await repo.deleteRound(roundId);
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.roundDeletedMessage(number)),
          persist: false,
          action: SnackBarAction(
            label: l10n.undoButton,
            onPressed: () => repo.undo(_game.id),
          ),
        ),
      );
  }

  Future<void> _openPlayer(ScoreboardView view, ScoreColumn column) async {
    final l10n = AppLocalizations.of(context);
    final repo = ref.read(gameRepositoryProvider);
    final choice = await showPlayerSheet(
      context,
      column: column,
      canMakeDealer: view.showsDealer && _game.dealerIndicator,
    );
    if (choice == null || !mounted) return;
    final (action, seat) = choice;
    final current = column.names[column.seats.indexOf(seat)];
    final names = _game.currentNames;
    final otherNames = [
      for (var i = 0; i < names.length; i++)
        if (i != seat) names[i],
    ];
    switch (action) {
      case PlayerAction.makeDealer:
        await repo.setDealer(_game.id, seat);
      case PlayerAction.replace:
        final name = await showDialog<String>(
          context: context,
          builder: (context) => PlayerNameDialog(
            title: l10n.replacePlayerButton,
            label: l10n.newPlayerNameLabel,
            helper: l10n.replacePlayerHelper(view.roundsPlayed + 1),
            otherNames: otherNames,
          ),
        );
        if (name != null) await repo.replacePlayer(_game.id, seat, name);
      case PlayerAction.rename:
        final name = await showDialog<String>(
          context: context,
          builder: (context) => PlayerNameDialog(
            title: l10n.renamePlayerButton,
            label: l10n.playerNameLabel,
            helper: l10n.renamePlayerHelper,
            otherNames: otherNames,
            initialName: current,
          ),
        );
        if (name != null && name != current) {
          await repo.renamePlayer(_game.id, seat, name);
        }
    }
  }

  Future<void> _restart() async {
    final l10n = AppLocalizations.of(context);
    final repo = ref.read(gameRepositoryProvider);
    final confirmed = await confirmAction(
      context,
      title: l10n.restartTitle(_game.rounds.length),
      message: l10n.restartMessage,
      confirmLabel: l10n.restartButton,
    );
    if (!confirmed) return;
    if (mounted) ScaffoldMessenger.of(context).hideCurrentSnackBar();
    await repo.restartGame(_game.id);
  }

  Future<void> _finish() async {
    final l10n = AppLocalizations.of(context);
    final repo = ref.read(gameRepositoryProvider);
    final confirmed = await confirmAction(
      context,
      title: l10n.finishTitle,
      message: l10n.finishMessage,
      confirmLabel: l10n.menuFinishGame,
    );
    if (!confirmed) return;
    await repo.finishGame(_game.id);
    if (mounted) context.go(AppRoutes.gameOver(_game.id));
  }
}
