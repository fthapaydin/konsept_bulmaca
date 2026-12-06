import 'package:material_ui/material_ui.dart';
import '../core/theme/app_theme.dart';
import '../features/notebook/word_notebook_screen.dart';
import '../models/puzzle_models.dart';
import '../state/app_state.dart';
import '../utils/turkish_text.dart';
import '../widgets/background_canvas.dart';
import '../widgets/rewards_center_sheet.dart';
import 'background_gallery_screen.dart';
import 'game_screen.dart';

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
                  expandedHeight: 176,
                  pinned: true,
                  backgroundColor: AppPalette.ink,
                  foregroundColor: AppPalette.card,
                  title: Text(
                    pack.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.3,
                    ),
                  ),
                  actions: [
                    Center(
                      child: InkWell(
                        onTap: () => showRewardsCenterSheet(
                          context,
                          appState,
                          initialTab: 1,
                        ),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4.5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppPalette.brassBright
                                  .withValues(alpha: 0.45),
                            ),
                          ),
                          child: Text(
                            '${appState.coins} Altın',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w900,
                              color: AppPalette.brassBright,
                            ),
                          ),
                        ),
                      ),
                    ),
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
                    IconButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                BackgroundGalleryScreen(appState: appState),
                          ),
                        );
                      },
                      icon: const Icon(Icons.palette_outlined, size: 20),
                      tooltip: 'Arka Planlar',
                    ),
                  ],
                  flexibleSpace: FlexibleSpaceBar(
                    background: Container(
                      color: AppPalette.ink,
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
                              Wrap(
                                spacing: 7,
                                runSpacing: 6,
                                children: [
                                  _HeaderTag(
                                    label: '$completed/${pack.levels.length} Seviye',
                                  ),
                                  _HeaderTag(
                                    label:
                                        '$openUnsolved/${AppState.maxOpenLevelsPerPack} Açık',
                                    highlight: !canUnlockMore,
                                  ),
                                  _HeaderTag(
                                    label: '$earnedStars/$maxStars Yıldız',
                                  ),
                                ],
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
                          backgroundColor: AppPalette.ink,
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
                              ? 'Devam Et — Seviye ${pack.levels[nextPlayableIdx].level}: ${pack.levels[nextPlayableIdx].title}'
                              : 'Oyna — Seviye ${pack.levels[nextPlayableIdx].level}: ${pack.levels[nextPlayableIdx].title}',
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
                if (hasLockedLevels)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: canUnlockMore
                              ? AppPalette.card
                              : AppPalette.brassSoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: canUnlockMore
                                ? AppPalette.hairline
                                : AppPalette.brassBorder,
                          ),
                        ),
                        child: Text(
                          canUnlockMore
                              ? 'Aynı anda en fazla ${AppState.maxOpenLevelsPerPack} açık bulmaca olabilir ($openUnsolved/${AppState.maxOpenLevelsPerPack}). Kilitli bir bölüme dokunup Altın ile hemen açabilirsin.'
                              : 'Bu kategoride $openUnsolved/${AppState.maxOpenLevelsPerPack} açık bulmaca dolu. Yeni bölüm açmak için açık olanlardan birini tamamla.',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: canUnlockMore
                                ? AppPalette.inkSoft
                                : AppPalette.brass,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                  sliver: SliverGrid.builder(
                    itemCount: pack.levels.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 11,
                      crossAxisSpacing: 11,
                      childAspectRatio: 1.05,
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
          const SnackBar(
            content: Text(
              'Bu kategoride aynı anda en fazla ${AppState.maxOpenLevelsPerPack} açık bulmaca olabilir. Yeni bulmaca almak için açık olanlardan birini tamamla.',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            backgroundColor: AppPalette.ink,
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
          side: const BorderSide(color: AppPalette.hairline),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SEVİYE ${puzzle.level} • ${puzzle.difficulty.toUpperCase()}',
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.0,
                  color: AppPalette.brass,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                puzzle.title,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: AppPalette.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${puzzle.gridSizeLabel} • ${puzzle.entries.length} kelime • Açık kota: $openUnsolved/${AppState.maxOpenLevelsPerPack} → ${openUnsolved + 1}/${AppState.maxOpenLevelsPerPack}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppPalette.inkSoft,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Bakiyen: ${appState.coins} Altın • ${appState.score} Puan',
                style: const TextStyle(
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
                    backgroundColor: AppPalette.ink,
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
                    side: const BorderSide(color: AppPalette.hairlineStrong),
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
                  child: const Text(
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
          backgroundColor: res.success ? AppPalette.ink : AppPalette.error,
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

class _HeaderTag extends StatelessWidget {
  const _HeaderTag({required this.label, this.highlight = false});

  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
      decoration: BoxDecoration(
        color: highlight
            ? AppPalette.brassBright.withValues(alpha: 0.18)
            : Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: highlight
              ? AppPalette.brassBright.withValues(alpha: 0.55)
              : Colors.white.withValues(alpha: 0.16),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: highlight ? AppPalette.brassBright : Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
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
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isHighlighted
                  ? AppPalette.brass
                  : completed
                      ? AppPalette.correct.withValues(alpha: 0.45)
                      : AppPalette.hairline,
              width: isHighlighted ? 1.8 : 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: !unlocked
                          ? AppPalette.hairlineStrong
                          : completed
                              ? AppPalette.correct
                              : isHighlighted
                                  ? AppPalette.ink
                                  : AppPalette.cardMuted,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    alignment: Alignment.center,
                    child: !unlocked
                        ? const Icon(
                            Icons.lock_outline_rounded,
                            size: 16,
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
                              fontSize: 13.5,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: unlocked
                          ? AppPalette.paper
                          : AppPalette.hairline.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(color: AppPalette.hairline),
                    ),
                    child: Text(
                      puzzle.gridSizeLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: unlocked
                            ? AppPalette.inkSoft
                            : AppPalette.inkMuted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                puzzle.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: unlocked ? AppPalette.ink : AppPalette.inkMuted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${puzzle.difficulty} • ${puzzle.entries.length} kelime',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppPalette.inkMuted,
                ),
              ),
              const Spacer(),
              if (completed)
                Row(
                  children: [
                    ...List.generate(
                      3,
                      (i) => Icon(
                        i < stars
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 16,
                        color: i < stars
                            ? AppPalette.brassBright
                            : AppPalette.hairlineStrong,
                      ),
                    ),
                    const Spacer(),
                    if (saved?.bestTimeSeconds != null)
                      Flexible(
                        child: Text(
                          TurkishText.formatDuration(saved!.bestTimeSeconds!),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppPalette.inkSoft,
                          ),
                        ),
                      ),
                  ],
                )
              else if (inProgress)
                const Text(
                  'Devam Et',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppPalette.brass,
                  ),
                )
              else if (unlocked)
                Text(
                  isHighlighted ? 'Sıradaki' : 'Açık',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: isHighlighted ? AppPalette.brass : AppPalette.inkSoft,
                  ),
                )
              else if (canUnlockMore)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppPalette.brassSoft,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppPalette.brassBorder),
                  ),
                  child: Text(
                    '$coinCost Altın ile Aç',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppPalette.brass,
                    ),
                  ),
                )
              else
                const Text(
                  'Maks. ${AppState.maxOpenLevelsPerPack} açık',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppPalette.inkMuted,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
