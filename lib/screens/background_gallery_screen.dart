import 'package:material_ui/material_ui.dart';
import '../core/theme/app_theme.dart';
import '../models/background_models.dart';
import '../state/app_state.dart';
import '../widgets/background_canvas.dart';
import '../widgets/screen_header.dart';

class BackgroundGalleryScreen extends StatelessWidget {
  const BackgroundGalleryScreen({super.key, required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final activeBg = appState.selectedBackground;
        final isDark = activeBg.isDark;

        return Scaffold(
          backgroundColor: Colors.transparent,
          body: BackgroundCanvas(
            background: activeBg,
            child: SafeArea(
              child: Column(
                children: [
                  ScreenHeader(
                    title: 'Arka Planlar',
                    subtitle:
                        '${appState.unlockedBackgroundCount}/${BackgroundCatalog.all.length} açık',
                    isDark: isDark,
                    trailing: [
                      CoinBalanceChip(coins: appState.coins, isDark: isDark),
                    ],
                  ),
                  if (appState.isDarkTheme && !appState.chosenBackground.isDark)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                      child: Text(
                        'Koyu tema açıkken açık renkli arka planların yerine '
                        'Gece Yarısı gösterilir.',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.white70 : AppPalette.inkMuted,
                        ),
                      ),
                    ),
                  Expanded(
                    child: GridView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                      physics: const BouncingScrollPhysics(),
                      itemCount: BackgroundCatalog.all.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        mainAxisExtent: (184 *
                                (MediaQuery.textScalerOf(context).scale(14) /
                                        14)
                                    .clamp(1.0, 1.38))
                            .ceilToDouble(),
                      ),
                      itemBuilder: (context, index) {
                        final bg = BackgroundCatalog.all[index];
                        final unlocked = appState.isBackgroundUnlocked(bg);
                        final selected =
                            appState.chosenBackground.id == bg.id;
                        final currentMetric =
                            appState.backgroundMetricValue(bg.unlockMetric);

                        return _BackgroundCard(
                          background: bg,
                          unlocked: unlocked,
                          selected: selected,
                          currentMetric: currentMetric,
                          canAffordCoins: appState.coins >= bg.coinCost,
                          canAffordScore: appState.score >= bg.scoreCost,
                          onSelect: () async {
                            await appState.selectBackground(bg.id);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  SnackBar(
                                    content: Text('${bg.name} seçildi.'),
                                    duration:
                                        const Duration(milliseconds: 1400),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                            }
                          },
                          onUnlockOptions: () =>
                              _showUnlockChoiceDialog(context, bg),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _showUnlockChoiceDialog(
    BuildContext context,
    AppBackground bg,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(bg.name),
        content: Text(
          'Ücretsiz açmak için: ${bg.unlockRequirementLabel}\n\nYa da hemen aç:',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Kapat'),
          ),
          OutlinedButton(
            onPressed: () async {
              final res = await appState.unlockBackgroundWithScore(bg);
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
            child: Text('${bg.scoreCost} Puan'),
          ),
          FilledButton(
            onPressed: () async {
              final res = await appState.unlockBackgroundWithCoins(bg);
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
            child: Text('${bg.coinCost} Altın'),
          ),
        ],
      ),
    );
  }
}

class _BackgroundCard extends StatelessWidget {
  const _BackgroundCard({
    required this.background,
    required this.unlocked,
    required this.selected,
    required this.currentMetric,
    required this.canAffordCoins,
    required this.canAffordScore,
    required this.onSelect,
    required this.onUnlockOptions,
  });

  final AppBackground background;
  final bool unlocked;
  final bool selected;
  final int currentMetric;
  final bool canAffordCoins;
  final bool canAffordScore;
  final VoidCallback onSelect;
  final VoidCallback onUnlockOptions;

  @override
  Widget build(BuildContext context) {
    final target = background.unlockTarget;
    final progress =
        target <= 0 ? 1.0 : (currentMetric / target).clamp(0.0, 1.0);

    return Material(
      color: AppPalette.card,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: unlocked ? onSelect : onUnlockOptions,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppPalette.ink : AppPalette.hairline,
              width: selected ? 1.8 : 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 76,
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(13),
                  ),
                  child: BackgroundCanvas(
                    background: background,
                    child: Stack(
                      children: [
                        Center(
                          child: _MiniGridPreview(
                            accentColor: AppPalette.brass,
                            locked: !unlocked,
                          ),
                        ),
                        if (selected)
                          Positioned(
                            top: 6,
                            right: 6,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: AppPalette.inkFill,
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: const Text(
                                'Seçili',
                                style: TextStyle(
                                  color: AppPalette.brassBright,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          )
                        else if (!unlocked)
                          Positioned(
                            top: 6,
                            right: 6,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color:
                                    AppPalette.inkFill.withValues(alpha: 0.62),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.lock_outline_rounded,
                                size: 12,
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        background.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: AppPalette.ink,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        background.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          height: 1.2,
                          color: AppPalette.inkMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const Spacer(),
                      if (unlocked)
                        Text(
                          selected ? 'Şu an seçili' : 'Uygula',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: selected
                                ? AppPalette.ink
                                : AppPalette.brass,
                          ),
                        )
                      else ...[
                        Text(
                          '${background.unlockRequirementLabel} (${currentMetric.clamp(0, target)}/$target)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9.8,
                            fontWeight: FontWeight.w700,
                            color: AppPalette.inkSoft,
                          ),
                        ),
                        const SizedBox(height: 3),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 3.5,
                            backgroundColor: AppPalette.cardMuted,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AppPalette.brass,
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 3),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: canAffordScore
                                      ? AppPalette.paper
                                      : AppPalette.cardMuted,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: canAffordScore
                                        ? AppPalette.inkSoft
                                        : AppPalette.hairline,
                                  ),
                                ),
                                child: Text(
                                  '${background.scoreCost} P',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 9.8,
                                    fontWeight: FontWeight.w800,
                                    color: canAffordScore
                                        ? AppPalette.ink
                                        : AppPalette.inkMuted,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 3),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: canAffordCoins
                                      ? AppPalette.brassSoft
                                      : AppPalette.cardMuted,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: canAffordCoins
                                        ? AppPalette.brassBorder
                                        : AppPalette.hairline,
                                  ),
                                ),
                                child: Text(
                                  '${background.coinCost} Altın',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 9.8,
                                    fontWeight: FontWeight.w800,
                                    color: canAffordCoins
                                        ? AppPalette.brass
                                        : AppPalette.inkMuted,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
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

class _MiniGridPreview extends StatelessWidget {
  const _MiniGridPreview({
    required this.accentColor,
    required this.locked,
  });

  final Color accentColor;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    Widget cell(String ch, {bool highlight = false}) {
      return Container(
        width: 18,
        height: 18,
        margin: const EdgeInsets.all(1.2),
        decoration: BoxDecoration(
          color: highlight ? accentColor : AppPalette.card,
          borderRadius: BorderRadius.circular(3.5),
        ),
        alignment: Alignment.center,
        child: Text(
          ch,
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w900,
            color: highlight ? Colors.white : AppPalette.ink,
          ),
        ),
      );
    }

    Widget darkBlock() => const SizedBox(width: 20.4, height: 20.4);

    return MediaQuery.withNoTextScaling(
      child: Opacity(
        opacity: locked ? 0.72 : 0.96,
        child: Container(
          padding: const EdgeInsets.all(3.5),
          decoration: BoxDecoration(
            color: AppPalette.inkFill.withValues(alpha: 0.90),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  cell('K', highlight: true),
                  cell('A'),
                  cell('R'),
                  cell('E'),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  darkBlock(),
                  darkBlock(),
                  cell('L'),
                  cell('İ'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
