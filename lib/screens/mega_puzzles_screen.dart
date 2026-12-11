import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../core/theme/app_theme.dart';
import '../models/puzzle_models.dart';
import '../state/app_state.dart';
import '../utils/turkish_text.dart';
import '../widgets/background_canvas.dart';
import '../widgets/screen_header.dart';
import 'game_screen.dart';

class MegaPuzzlesScreen extends StatelessWidget {
  const MegaPuzzlesScreen({super.key, required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final activeBg = appState.selectedBackground;
        final isDark = activeBg.isDark;
        final items = appState.megaBank?.items ?? const <MegaPuzzleItem>[];

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: isDark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: BackgroundCanvas(
              background: activeBg,
              child: SafeArea(
                child: Column(
                  children: [
                    ScreenHeader(
                      title: 'Dev Bulmacalar',
                      isDark: isDark,
                      trailing: [
                        CoinBalanceChip(coins: appState.coins, isDark: isDark),
                      ],
                    ),
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                        physics: const BouncingScrollPhysics(),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final unlocked = appState.isMegaUnlocked(item);
                          final saved = appState.stateFor(item.puzzle.id);
                          return _MegaPuzzleCard(
                            item: item,
                            unlocked: unlocked,
                            saved: saved,
                            totalSolved: appState.totalSolvedPuzzles,
                            onPlay: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => GameScreen(
                                    key: ValueKey<String>(item.puzzle.id),
                                    puzzle: item.puzzle,
                                    storageKey: item.puzzle.id,
                                    language: item.language,
                                    packTitle: item.puzzle.title,
                                    primaryColor: AppPalette.brass,
                                    secondaryColor: AppPalette.ink,
                                    surfaceColor: AppPalette.paper,
                                    isDaily: false,
                                    rewardMultiplier: item.rewardMultiplier,
                                    appState: appState,
                                  ),
                                ),
                              );
                            },
                            onUnlockTap: () => _showUnlockDialog(context, item),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _showUnlockDialog(
    BuildContext context,
    MegaPuzzleItem item,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${item.puzzle.title} (${item.puzzle.gridSizeLabel})'),
        content: Text(
          '${item.requiredSolved} bulmaca çözünce ücretsiz açılır (şu an ${appState.totalSolvedPuzzles}/${item.requiredSolved}). İstersen hemen de açabilirsin.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Vazgeç'),
          ),
          OutlinedButton(
            onPressed: () async {
              final res = await appState.unlockMegaEarly(item, useScore: true);
              if (ctx.mounted) Navigator.of(ctx).pop();
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      content: Text(res.message),
                      backgroundColor:
                          res.success ? AppPalette.ink : AppPalette.error,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
              }
            },
            child: Text('${item.earlyUnlockScore} Puan'),
          ),
          FilledButton(
            onPressed: () async {
              final res = await appState.unlockMegaEarly(item, useScore: false);
              if (ctx.mounted) Navigator.of(ctx).pop();
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      content: Text(res.message),
                      backgroundColor:
                          res.success ? AppPalette.ink : AppPalette.error,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
              }
            },
            child: Text('${item.earlyUnlockCoins} Altın'),
          ),
        ],
      ),
    );
  }
}

class _MegaPuzzleCard extends StatelessWidget {
  const _MegaPuzzleCard({
    required this.item,
    required this.unlocked,
    required this.saved,
    required this.totalSolved,
    required this.onPlay,
    required this.onUnlockTap,
  });

  final MegaPuzzleItem item;
  final bool unlocked;
  final PuzzleSaveState? saved;
  final int totalSolved;
  final VoidCallback onPlay;
  final VoidCallback onUnlockTap;

  @override
  Widget build(BuildContext context) {
    final puzzle = item.puzzle;
    final completed = saved?.completed ?? false;
    final inProgress = saved?.hasProgress ?? false;
    final progress = (totalSolved / item.requiredSolved).clamp(0.0, 1.0);

    return Material(
      color: AppPalette.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: unlocked ? onPlay : onUnlockTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: unlocked ? AppPalette.brassBorder : AppPalette.hairline,
              width: unlocked ? 1.3 : 1.0,
            ),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
                decoration: BoxDecoration(
                  color: unlocked
                      ? AppPalette.inkFill
                      : AppPalette.inkFill.withValues(alpha: 0.6),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(15),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            puzzle.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${puzzle.gridSizeLabel} • ${puzzle.entries.length} kelime',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.78),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!unlocked)
                      const Icon(
                        Icons.lock_outline_rounded,
                        color: Colors.white70,
                        size: 20,
                      )
                    else
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppPalette.brassBright,
                        size: 22,
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 11, 14, 12),
                child: unlocked
                    ? Row(
                        children: [
                          if (completed) ...[
                            ...List.generate(
                              3,
                              (i) => Icon(
                                i < (saved?.stars ?? 0)
                                    ? Icons.star_rounded
                                    : Icons.star_outline_rounded,
                                size: 17,
                                color: AppPalette.brassBright,
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (saved?.bestTimeSeconds != null)
                              Text(
                                TurkishText.formatDuration(
                                  saved!.bestTimeSeconds!,
                                ),
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppPalette.inkSoft,
                                  fontSize: 12,
                                ),
                              ),
                          ] else if (inProgress)
                            Text(
                              'Devam ediyor',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppPalette.brass,
                              ),
                            ),
                          const Spacer(),
                          Text(
                            completed ? 'Tekrar' : 'Oyna',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                              color: AppPalette.brass,
                            ),
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${totalSolved.clamp(0, item.requiredSolved)}/${item.requiredSolved} bulmaca çöz',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppPalette.inkSoft,
                                  ),
                                ),
                              ),
                              Text(
                                'veya ${item.earlyUnlockCoins} Altın',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: AppPalette.brass,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 5,
                              backgroundColor: AppPalette.cardMuted,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                AppPalette.brass,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
