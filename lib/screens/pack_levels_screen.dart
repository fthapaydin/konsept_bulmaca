import 'package:material_ui/material_ui.dart';
import '../core/theme/app_theme.dart';
import '../features/notebook/word_notebook_screen.dart';
import '../models/puzzle_models.dart';
import '../state/app_state.dart';
import '../utils/turkish_text.dart';
import '../widgets/background_canvas.dart';
import '../widgets/rewards_center_sheet.dart';
import 'game_screen.dart';
import '../widgets/screen_header.dart';

class PackLevelsScreen extends StatelessWidget {
  const PackLevelsScreen({
    super.key,
    required this.pack,
    required this.appState,
  });

  final ConceptPack pack;
  final AppState appState;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final completed = appState.completedCountForPack(pack);
        final earnedStars = appState.starsForPack(pack);
        final maxStars = appState.maxStarsForPack(pack);
        final openUnsolved = appState.openUnsolvedCountForPack(pack);
        final canUnlockMore = appState.canUnlockMoreLevelsInPack(pack);
        final hasLockedLevels = completed + openUnsolved < pack.levels.length;

        int? nextPlayableIdx;
        for (var i = 0; i < pack.levels.length; i++) {
          if (appState.isLevelUnlocked(pack, i) &&
              !appState.isLevelCompleted(pack.levels[i])) {
            nextPlayableIdx = i;
            break;
          }
        }

        return Scaffold(
          backgroundColor: Colors.transparent,
          body: BackgroundCanvas(
            background: appState.selectedBackground,
            conceptSurfaceColor: AppPalette.paper,
            conceptPrimaryColor: AppPalette.brass,
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverAppBar(
                  // Açıklama (2 satır) + ilerleme satırı büyük yazı boyutunda
                  // da taşmasın diye yükseklik metin ölçeğiyle büyür.
                  expandedHeight: 80 +
                      62 *
                          (MediaQuery.textScalerOf(context).scale(14) / 14),
                  pinned: true,
                  backgroundColor: AppPalette.inkFill,
                  foregroundColor: AppPalette.onInk,
                  title: Text(
                    pack.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.3,
                    ),
                  ),
                  actions: [
                    Center(
                      child: CoinBalanceChip(
                        coins: appState.coins,
                        isDark: true,
                        onTap: () => showRewardsCenterSheet(
                          context,
                          appState,
                          initialTab: 1,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    if (pack.language == 'en')
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  WordNotebookScreen(appState: appState),
                            ),
                          );
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: AppPalette.brassBright,
                        ),
                        child: const Text(
                          'Sözlük',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                  ],
                  flexibleSpace: FlexibleSpaceBar(
                    background: Container(
                      color: AppPalette.inkFill,
                      child: SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 54, 20, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                pack.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.8),
                                  fontSize: 13,
                                  height: 1.32,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                '$completed/${pack.levels.length} seviye • $earnedStars/$maxStars yıldız',
                                style: const TextStyle(
                                  color: AppPalette.brassBright,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (nextPlayableIdx != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                      child: FilledButton(
                        onPressed: () => _openLevel(context, nextPlayableIdx!),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppPalette.inkFill,
                          foregroundColor: AppPalette.brassBright,
                          padding: const EdgeInsets.symmetric(
                            vertical: 14,
                            horizontal: 16,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          appState
                                      .stateFor(pack.levels[nextPlayableIdx].id)
                                      ?.hasProgress ==
                                  true
                              ? 'Devam Et: Seviye ${pack.levels[nextPlayableIdx].level}'
                              : 'Oyna: Seviye ${pack.levels[nextPlayableIdx].level}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                // Açıklama yalnızca kota dolduğunda gösterilir; aksi halde
                // kilitli kartlardaki "Altın ile Aç" etiketi kendini anlatıyor.
                if (hasLockedLevels && !canUnlockMore)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: AppPalette.brassSoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppPalette.brassBorder),
                        ),
                        child: Text(
                          'Aynı anda en fazla ${AppState.maxOpenLevelsPerPack} açık bulmacan olabilir. Yenisini açmak için birini bitir.',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppPalette.brass,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                  sliver: SliverGrid.builder(
                    itemCount: pack.levels.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 9,
                      crossAxisSpacing: 9,
                      mainAxisExtent: (88 *
                              (MediaQuery.textScalerOf(context).scale(14) / 14)
                                  .clamp(1.0, 1.45))
                          .ceilToDouble(),
                    ),
                    itemBuilder: (context, index) {
                      final puzzle = pack.levels[index];
                      final unlocked = appState.isLevelUnlocked(pack, index);
                      final saved = appState.stateFor(puzzle.id);
                      final isNext = index == nextPlayableIdx;
                      final coinCost = AppState.coinCostForLevel(puzzle);

                      return _LevelTile(
                        puzzle: puzzle,
                        unlocked: unlocked,
                        saved: saved,
                        isHighlighted: isNext,
                        canUnlockMore: canUnlockMore,
                        coinCost: coinCost,
                        onTap: () {
                          if (!unlocked) {
                            _handleLockedTap(
                              context,
                              index: index,
                              openUnsolved: openUnsolved,
                              canUnlockMore: canUnlockMore,
                            );
                            return;
                          }
                          _openLevel(context, index);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleLockedTap(
    BuildContext context, {
    required int index,
    required int openUnsolved,
    required bool canUnlockMore,
  }) async {
    final puzzle = pack.levels[index];
    if (!canUnlockMore) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Aynı anda en fazla ${AppState.maxOpenLevelsPerPack} açık bulmacan olabilir. Yenisini açmak için birini bitir.',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            backgroundColor: AppPalette.inkFill,
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }

    final coinCost = AppState.coinCostForLevel(puzzle);
    final scoreCost = AppState.scoreCostForLevel(puzzle);

    final choice = await showDialog<String>(
      context: context,
      builder: (dCtx) => Dialog(
        backgroundColor: AppPalette.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppPalette.hairline),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Seviye ${puzzle.level} · ${puzzle.difficulty}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppPalette.brass,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                puzzle.title,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: AppPalette.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${puzzle.gridSizeLabel}, ${puzzle.entries.length} kelime',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppPalette.inkSoft,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Bakiyen: ${appState.coins} Altın, ${appState.score} Puan',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppPalette.inkMuted,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(dCtx).pop('coins'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppPalette.inkFill,
                    foregroundColor: AppPalette.brassBright,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    '$coinCost Altın ile Aç',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(dCtx).pop('score'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppPalette.ink,
                    side: BorderSide(color: AppPalette.hairlineStrong),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    '$scoreCost Puan ile Aç',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.of(dCtx).pop(),
                  child: Text(
                    'Vazgeç',
                    style: TextStyle(
                      color: AppPalette.inkMuted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (choice == null || !context.mounted) return;
    final res = await appState.unlockLevelWithCurrency(
      pack,
      index,
      useScore: choice == 'score',
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            res.message,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          backgroundColor: res.success ? AppPalette.inkFill : AppPalette.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    if (res.success) {
      _openLevel(context, index);
    }
  }

  void _openLevel(BuildContext context, int index) {
    final puzzle = pack.levels[index];
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(
          puzzle: puzzle,
          storageKey: puzzle.id,
          language: pack.language,
          packTitle: pack.name,
          primaryColor: AppPalette.brass,
          secondaryColor: AppPalette.ink,
          surfaceColor: AppPalette.paper,
          isDaily: false,
          appState: appState,
          pack: pack,
          levelIndex: index,
        ),
      ),
    );
  }
}

class _LevelTile extends StatelessWidget {
  const _LevelTile({
    required this.puzzle,
    required this.unlocked,
    required this.saved,
    required this.isHighlighted,
    required this.canUnlockMore,
    required this.coinCost,
    required this.onTap,
  });

  final CrosswordPuzzle puzzle;
  final bool unlocked;
  final PuzzleSaveState? saved;
  final bool isHighlighted;
  final bool canUnlockMore;
  final int coinCost;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final completed = saved?.completed ?? false;
    final inProgress = saved?.hasProgress ?? false;
    final stars = saved?.stars ?? 0;

    return Material(
      color: unlocked ? AppPalette.card : AppPalette.cardMuted,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          padding: const EdgeInsets.fromLTRB(11, 9, 11, 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: isHighlighted
                  ? AppPalette.brass
                  : completed
                      ? AppPalette.correct.withValues(alpha: 0.42)
                      : AppPalette.hairline,
              width: isHighlighted ? 1.6 : 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: !unlocked
                          ? AppPalette.hairlineStrong
                          : completed
                              ? AppPalette.correct
                              : isHighlighted
                                  ? AppPalette.inkFill
                                  : AppPalette.cardMuted,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    alignment: Alignment.center,
                    child: !unlocked
                        ? Icon(
                            Icons.lock_outline_rounded,
                            size: 14,
                            color: AppPalette.inkSoft,
                          )
                        : Text(
                            puzzle.level.toString().padLeft(2, '0'),
                            style: TextStyle(
                              color: completed
                                  ? Colors.white
                                  : isHighlighted
                                      ? AppPalette.brassBright
                                      : AppPalette.ink,
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: _buildStatusTrailing(
                        completed: completed,
                        inProgress: inProgress,
                        stars: stars,
                      ),
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    puzzle.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: unlocked ? AppPalette.ink : AppPalette.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    '${puzzle.gridSizeLabel} · ${puzzle.difficulty}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: AppPalette.inkMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusTrailing({
    required bool completed,
    required bool inProgress,
    required int stars,
  }) {
    if (completed) {
      return FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ...List.generate(
              3,
              (i) => Icon(
                i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
                size: 13.5,
                color: i < stars
                    ? AppPalette.brassBright
                    : AppPalette.hairlineStrong,
              ),
            ),
            if (saved?.bestTimeSeconds != null) ...[
              const SizedBox(width: 5),
              Text(
                TurkishText.formatDuration(saved!.bestTimeSeconds!),
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: AppPalette.inkSoft,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ],
        ),
      );
    }
    if (inProgress) {
      return Text(
        'Devam Et',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: AppPalette.brass,
        ),
      );
    }
    if (unlocked) {
      if (!isHighlighted) return const SizedBox.shrink();
      return Text(
        'Sıradaki',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: AppPalette.brass,
        ),
      );
    }
    if (canUnlockMore) {
      return FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          '$coinCost Altın ile Aç',
          maxLines: 1,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            color: AppPalette.brass,
          ),
        ),
      );
    }
    return Text(
      'Maks. ${AppState.maxOpenLevelsPerPack} açık',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w700,
        color: AppPalette.inkMuted,
      ),
    );
  }
}
